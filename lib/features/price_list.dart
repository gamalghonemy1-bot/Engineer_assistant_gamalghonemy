part of '../main.dart';

List<Map<String, dynamic>> tableToPrices(List<List<String>> rows) {
  final m = <String, int>{};
  final out = <Map<String, dynamic>>[];
  num? pn(String s) => num.tryParse(dg(s).replaceAll(',', '').trim());
  String at(List<String> r, String k) {
    final i = m[k];
    return (i == null || i >= r.length) ? '' : r[i].trim();
  }
  for (final r in rows) {
    final j = r.map(nz).toList();
    final hasD = j.any((h) => h.contains('البند') || h.contains('الوصف') || h.contains('البيان'));
    final hasP = j.any((h) => h.contains('السعر') || h.contains('الفئه'));
    if (hasD && hasP) {
      m.clear();
      for (var i = 0; i < j.length; i++) {
        final h = j[i];
        void s(String k, bool ok) { if (ok && !m.containsKey(k)) m[k] = i; }
        final isNo = h == 'م' || h.contains('رقم') || h.contains('كود');
        s('no', isNo);
        s('d', !isNo && (h.contains('البند') || h.contains('الوصف') || h.contains('البيان')));
        s('u', h.contains('الوحده'));
        s('pr', h.contains('السعر') || h.contains('الفئه'));
      }
      continue;
    }
    if (!m.containsKey('d') || !m.containsKey('pr')) continue;
    final d = at(r, 'd');
    final p = pn(at(r, 'pr'));
    if (d.isEmpty || p == null) continue;
    out.add({'no': at(r, 'no'), 'd': d, 'u': at(r, 'u'), 'pr': p});
  }
  return out;
}

// يقبل: قايمة مباشرة أو {items:[...]}، وبأسماء حقول (no,d,u,pr) أو (code,name,unit,price)
List<Map<String, dynamic>> jsonToPrices(dynamic j) {
  final src = j is Map ? (j['items'] ?? j['data'] ?? j['rows']) : j;
  if (src is! List) throw 'bad';
  String s(dynamic v) => (v ?? '').toString().trim();
  final out = <Map<String, dynamic>>[];
  for (final e in src) {
    if (e is! Map) continue;
    final d = s(e['d'] ?? e['name'] ?? e['desc'] ?? e['description']);
    final raw = e['pr'] ?? e['price'] ?? e['rate'];
    final pr = raw is num ? raw : num.tryParse(dg(s(raw)).replaceAll(',', ''));
    if (d.isEmpty || pr == null) continue;
    out.add({'no': s(e['no'] ?? e['code']), 'd': d, 's': s(e['s'] ?? e['spec']), 'u': s(e['u'] ?? e['unit']), 'pr': pr});
  }
  return out;
}

List<Map<String, dynamic>> loadPrices() {
  final s = prefs.getString('price_list');
  if (s == null) return [];
  try {
    return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  } catch (_) {
    return [];
  }
}

// توحيد رقم البند: 06/01/02/42 = 6/1/2/42 = 6010242
String codeKey(String v) {
  final parts = dg(v).split(RegExp(r'[/\\\-]')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  final joined = parts.length > 1 ? parts.map((p) => p.padLeft(2, '0')).join() : parts.join();
  return joined.replaceFirst(RegExp(r'^0+'), '');
}

// بحث برقم البند، أو بكلمة أو أكتر في البند والمواصفات
bool matchPrice(Map<String, dynamic> e, String q) {
  if (q.trim().isEmpty) return true;
  if (RegExp(r'^[0-9\s/\\\-]+$').hasMatch(dg(q))) {
    final d = dg(q).trim(), no = codeKey('${e['no'] ?? ''}');
    for (final k in [codeKey(d.replaceAll(RegExp(r'\s+'), '')), codeKey(d.replaceAll(RegExp(r'\s+'), '/'))]) {
      if (k.isNotEmpty && no.startsWith(k)) return true;
    }
  }
  final text = nz(dg('${e['d']} ${e['s'] ?? ''}'));
  return nz(dg(q)).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).every(text.contains);
}

// قاطع مستخرج من توصيف اللوحة
class Brk {
  final bool main;
  final int lo, hi;
  final String count, pole;
  Brk(this.main, this.lo, this.hi, this.count, this.pole);
  String get amp => lo == hi ? '$lo' : '$lo–$hi';
  String get line => '${count.isEmpty ? '' : 'عدد $count × '}$pole $amp أمبير';
}

final _brkCache = Expando<List<Brk>>();

List<Brk> breakersOf(Map<String, dynamic> e) => _brkCache[e] ??= parseBreakers('${e['d']} ${e['s'] ?? ''}');

// كل قيمة "أمبير" في مكونات اللوحة = قاطع، ونوعه من الكلام اللي قبلها
List<Brk> parseBreakers(String text) {
  final t = nz(text);
  final start = t.indexOf(RegExp(r'تتكون|مكونه من'));
  final body = start < 0 ? t : t.substring(start);
  final swap = t.contains('استبدال القاطع الرئيسي');
  final re = RegExp(r'(\d+)(?:\s*(?:[-–—:]|الي|حتي)\s*(\d+))?[\s()]*(?:امبير|امبيير|amp\b|a\b)(?!\s*/)', caseSensitive: false);
  final out = <Brk>[];
  var prev = 0;
  bool? last;
  for (final a in re.allMatches(body)) {
    final ctx = body.substring(prev, a.start);
    prev = a.end;
    bool isMain;
    if (swap || ctx.contains('رئيس') || ctx.contains('عموم')) {
      isMain = true;
    } else if (ctx.contains('فرع') || ctx.contains('قاطع') || ctx.contains('قواطع')) {
      isMain = false;
    } else if (last != null && ctx.length < 30) {
      isMain = last;
    } else {
      continue;
    }
    last = isMain;
    final x = int.parse(a[1]!), y = int.parse(a[2] ?? a[1]!);
    final counts = RegExp(r'عدد[\s()]*(\d+|واحد)').allMatches(ctx).toList();
    var n = counts.isEmpty ? '' : counts.last[1]!;
    if (n == 'واحد') n = '1';
    final pole = ctx.contains('احادي') ? 'أحادي' : (ctx.contains('ثنائي') ? 'ثنائي' : (ctx.contains('ثلاثي') ? 'ثلاثي' : (ctx.contains('رباعي') ? 'رباعي' : 'قاطع')));
    final b = Brk(isMain, x < y ? x : y, x < y ? y : x, n, pole);
    if (!swap || !out.any((o) => o.line == b.line)) out.add(b);
  }
  return out;
}

// ينضّف كلام الميكروفون: رقم البند يتلزق، والأمبير أرقام بس
String cleanSpoken(String said, bool amp) {
  var v = dg(said).replaceAll(RegExp(r'شرطه|شرطة|سلاش'), ' ').replaceAll(RegExp(r'[.،,]+$'), '').trim();
  if (amp) return RegExp(r'\d+').allMatches(v).map((m) => m[0]!).join(' ');
  if (RegExp(r'^[0-9\s/\\\-.،,]+$').hasMatch(v)) v = v.replaceAll(RegExp(r'[\s.،,]+'), '');
  return v;
}

List<int> amps(String q) => RegExp(r'\d+').allMatches(dg(q)).map((m) => int.parse(m[0]!)).toList();

bool matchPanel(Map<String, dynamic> e, String mainQ, String subQ) {
  final b = breakersOf(e);
  if (b.isEmpty) return false;
  bool has(bool main, int v) => b.any((x) => x.main == main && v >= x.lo && v <= x.hi);
  return amps(mainQ).every((v) => has(true, v)) && amps(subQ).every((v) => has(false, v));
}

class PriceListScr extends StatefulWidget {
  const PriceListScr({super.key});
  @override
  State<PriceListScr> createState() => _PriceS();
}

class _PriceS extends State<PriceListScr> {
  List<Map<String, dynamic>> items = loadPrices();
  String q = '';
  bool panels = false;
  final qc = TextEditingController(), mc = TextEditingController(), sc = TextEditingController();
  final dic = Dictator();
  TextEditingController? live;

  @override
  void dispose() {
    dic.stop();
    qc.dispose();
    mc.dispose();
    sc.dispose();
    super.dispose();
  }

  Future<void> _mic(TextEditingController t) async {
    final same = live == t && dic.active;
    if (dic.active) await dic.stop();
    if (same || !mounted) return;
    live = t;
    final ok = await dic.start((said) {
      if (mounted) setState(() { t.text = cleanSpoken(said, t != qc); q = qc.text.trim(); });
    }, changed: () { if (mounted) setState(() {}); });
    if (!ok && mounted) snack(context, 'الميكروفون غير متاح');
  }

  Widget _field(TextEditingController t, String hint) => TextField(
        controller: t,
        onChanged: (_) => setState(() => q = qc.text.trim()),
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: kCard,
          border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
          suffixIcon: IconButton(tooltip: 'بحث صوتي', onPressed: () => _mic(t), icon: Icon(live == t && dic.active ? Icons.stop_circle : Icons.mic, color: live == t && dic.active ? Colors.red : kYel)),
        ),
      );

  List<Widget> _breakers(Map<String, dynamic> e) {
    Widget group(String title, bool main) => !breakersOf(e).any((x) => x.main == main) ? const SizedBox.shrink() : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: kYel)),
            for (final b in breakersOf(e).where((x) => x.main == main)) Text(b.line, style: const TextStyle(fontSize: 14, color: kInk, height: 1.7)),
          ]),
        );
    return [group('أ — القاطع العمومي', true), group('ب — القواطع الفرعية', false)];
  }

  Widget _row(BuildContext ctx, String k, String name, String hint) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: kCard,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kLine)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pop(ctx, k),
            child: SizedBox(
              height: 60,
              child: Row(children: [
                const SizedBox(width: 16),
                iconBox(const Icon(Icons.insert_drive_file_outlined, color: kInk), const Color(0xFF33281A), 40),
                const SizedBox(width: 12),
                Expanded(child: Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk))),
                Directionality(textDirection: TextDirection.ltr, child: Text(hint, style: const TextStyle(fontSize: 13, color: kMute))),
                const SizedBox(width: 16),
              ]),
            ),
          ),
        ),
      );

  Future<void> _sheet() async {
    final k = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFF34333D), borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 14),
            const Text('استيراد قايمة الأسعار', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 12),
            _row(ctx, 'xlsx', 'ملف إكسل', '.xlsx'),
            _row(ctx, 'pdf', 'ملف PDF', '.pdf'),
            _row(ctx, 'json', 'ملف JSON', '.json'),
          ]),
        ),
      ),
    );
    if (k != null) await _import(k);
  }

  Future<void> _import(String k) async {
    final r = await FilePicker.platform.pickFiles(type: (k == 'xlsx' || k == 'pdf') ? FileType.custom : FileType.any, allowedExtensions: k == 'xlsx' ? ['xlsx'] : (k == 'pdf' ? ['pdf'] : null));
    final path = r?.files.single.path;
    if (path == null) return;
    try {
      if (k == 'pdf' || path.toLowerCase().endsWith('.pdf')) {
        if (mounted) await msg(context, 'ملف PDF لازم يتحول لملف بيانات الأول. ابعته للمساعد (Claude) وهو يرجعلك ملف JSON، وبعدين اختاره من هنا.');
        return;
      }
      List<Map<String, dynamic>> l;
      if (k == 'xlsx') {
        l = tableToPrices(await readXlsx(path));
      } else {
        l = jsonToPrices(jsonDecode(await File(path).readAsString()));
      }
      if (l.isEmpty) throw 'empty';
      await prefs.setString('price_list', jsonEncode(l));
      if (mounted) { setState(() => items = l); snack(context, 'تم استيراد ${l.length} بند في قايمة الأسعار'); }
    } catch (_) {
      if (mounted) await msg(context, 'تعذّر قراءة قايمة الأسعار. لازم تكون Excel فيها أعمدة (البند، الوحدة، السعر) أو JSON فيه (no/code, d/name, u/unit, pr/price).');
    }
  }

  @override
  Widget build(BuildContext c) {
    final l = items.where((e) => matchPrice(e, q) && (!panels || matchPanel(e, mc.text, sc.text))).toList();
    return Scaffold(
      backgroundColor: kPaper,
      body: Column(children: [
        Hdr('قايمة أسعار الهيئة', items.isEmpty ? 'لسه ما اتستوردتش' : '${items.length} بند', Icons.price_change_outlined,
            trailing: Material(
              color: kYel,
              shape: const CircleBorder(),
              child: InkWell(customBorder: const CircleBorder(), onTap: _sheet, child: const SizedBox(width: 44, height: 44, child: Icon(Icons.file_upload_outlined, color: kInk))),
            )),
        if (items.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('استورد قايمة أسعار الهيئة (إكسل أو JSON) علشان تقدر تبحث في البنود والأسعار.', textAlign: TextAlign.center, style: TextStyle(color: kMute, height: 1.8)),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: _sheet, icon: const Icon(Icons.file_upload_outlined), label: const Text('استيراد قايمة الأسعار')),
                ]),
              ),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _field(qc, 'ابحث برقم البند أو بكلمة من التوصيف'),
              const SizedBox(height: 8),
              FilterChip(label: Text(panels ? 'بحث اللوحات • ${l.length}' : 'بحث اللوحات'), selected: panels, onSelected: (v) => setState(() => panels = v)),
              if (panels) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _field(mc, 'العمومي (أمبير)')),
                  const SizedBox(width: 8),
                  Expanded(child: _field(sc, 'الفرعي (أمبير)')),
                ]),
              ],
            ]),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final e = l[i];
                return Padding(
                  key: ObjectKey(e),
                  padding: const EdgeInsets.only(top: 10),
                  child: Material(
                    color: kCard,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if ('${e['no'] ?? ''}'.isNotEmpty) Directionality(textDirection: TextDirection.ltr, child: Text('${e['no']}', style: const TextStyle(fontSize: 12.5, color: kMute))),
                        Text('${e['d']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kInk, height: 1.5)),
                        if (panels) ..._breakers(e),
                        if (panels) ExpansionTile(tilePadding: EdgeInsets.zero, title: const Text('التوصيف كامل', style: TextStyle(fontSize: 13, color: kMute)), children: [Text('${e['s'] ?? ''}', style: const TextStyle(fontSize: 13, color: kMute, height: 1.6))]),
                        if (!panels && '${e['s'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${e['s']}', style: const TextStyle(fontSize: 13, color: kMute, height: 1.6))),
                        const SizedBox(height: 6),
                        Text('${(e['u'] ?? '').toString().isEmpty ? '' : '${e['u']} • '}${nf(e['pr'])} جنيه', style: const TextStyle(fontSize: 14, color: Color(0xFF6EE7A8), fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ]),
    );
  }
}
