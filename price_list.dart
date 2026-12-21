part of 'main.dart';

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
    final k = codeKey(q);
    if (k.isNotEmpty && codeKey('${e['no'] ?? ''}').startsWith(k)) return true;
  }
  final text = nz(dg('${e['d']} ${e['s'] ?? ''}'));
  return nz(dg(q)).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).every(text.contains);
}

class PriceListScr extends StatefulWidget {
  const PriceListScr({super.key});
  @override
  State<PriceListScr> createState() => _PriceS();
}

class _PriceS extends State<PriceListScr> {
  List<Map<String, dynamic>> items = loadPrices();
  String q = '';

  Widget _row(BuildContext ctx, String k, String name, String hint) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kLine)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pop(ctx, k),
            child: SizedBox(
              height: 60,
              child: Row(children: [
                const SizedBox(width: 16),
                iconBox(const Icon(Icons.insert_drive_file_outlined, color: kInk), const Color(0xFFFFF1C2), 40),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFFD5D8DF), borderRadius: BorderRadius.circular(3)))),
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
    final l = items.where((e) => matchPrice(e, q)).toList();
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
            child: TextField(onChanged: (v) => setState(() => q = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث برقم البند أو بكلمة من التوصيف', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))))),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              itemCount: l.length,
              itemBuilder: (_, i) {
                final e = l[i];
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if ('${e['no'] ?? ''}'.isNotEmpty) Directionality(textDirection: TextDirection.ltr, child: Text('${e['no']}', style: const TextStyle(fontSize: 12.5, color: kMute))),
                        Text('${e['d']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kInk, height: 1.5)),
                        if ('${e['s'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${e['s']}', style: const TextStyle(fontSize: 13, color: kMute, height: 1.6))),
                        const SizedBox(height: 6),
                        Text('${(e['u'] ?? '').toString().isEmpty ? '' : '${e['u']} • '}${nf(e['pr'])} جنيه', style: const TextStyle(fontSize: 14, color: Color(0xFF14532D), fontWeight: FontWeight.w600)),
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
