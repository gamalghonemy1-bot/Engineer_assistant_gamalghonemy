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

List<Map<String, dynamic>> loadPrices() {
  final s = prefs.getString('price_list');
  if (s == null) return [];
  try {
    return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  } catch (_) {
    return [];
  }
}

// تقسيم وصف البند إلى أجزاء (أ، ب، ج، د)
List<MapEntry<String, String>> panelParts(String d) {
  final m = RegExp(r'(^|[\s:،.؛(])([أابجد])\s*[\)\-–]').allMatches(d).toList();
  if (m.isEmpty) return [MapEntry('', d.trim())];
  final head = d.substring(0, m.first.start).trim();
  return [
    if (head.isNotEmpty) MapEntry('', head),
    for (var i = 0; i < m.length; i++)
      MapEntry(m[i].group(2) == 'ا' ? 'أ' : m[i].group(2)!, d.substring(m[i].end, i + 1 < m.length ? m[i + 1].start : d.length).trim()),
  ];
}

bool _words(String text, String term) => nz(term).split(' ').every((w) => RegExp(r'^\d+$').hasMatch(w) ? RegExp('(?<![0-9])$w(?![0-9])').hasMatch(text) : text.contains(w));

bool panelMatch(String d, String main, String sub) {
  final p = panelParts(d);
  String pick(bool Function(String k, String t) f) => p.where((x) => f(x.key, nz(x.value))).map((x) => nz(x.value)).join(' ');
  final m = pick((k, t) => k == 'أ' || (k.isEmpty && (t.contains('عموم') || t.contains('رييسي') || t.contains('رئيسي'))));
  final b = pick((k, t) => (k.isNotEmpty && k != 'أ') || (k.isEmpty && t.contains('فرعي')));
  return (main.isEmpty || (m.isNotEmpty && _words(m, main))) && (sub.isEmpty || (b.isNotEmpty && _words(b, sub)));
}

class PriceListScr extends StatefulWidget {
  const PriceListScr({super.key});
  @override
  State<PriceListScr> createState() => _PriceS();
}

class _PriceS extends State<PriceListScr> {
  List<Map<String, dynamic>> items = loadPrices();
  String q = '';
  String qm = '';
  String qs = '';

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
        final j = jsonDecode(await File(path).readAsString());
        if (j is! List) throw 'bad';
        l = j.map((e) => Map<String, dynamic>.from(e)).where((e) => '${e['d'] ?? ''}'.isNotEmpty && e['pr'] is num).toList();
      }
      if (l.isEmpty) throw 'empty';
      await prefs.setString('price_list', jsonEncode(l));
      if (mounted) { setState(() => items = l); snack(context, 'تم استيراد ${l.length} بند في قايمة الأسعار'); }
    } catch (_) {
      if (mounted) await msg(context, 'تعذّر قراءة قايمة الأسعار. لازم تكون Excel فيها أعمدة (البند، الوحدة، السعر) أو JSON فيه (no, d, u, pr).');
    }
  }

  @override
  Widget build(BuildContext c) {
    final qd = dg(q).replaceAll(RegExp(r'[^0-9]'), '');
    final numQ = q.isNotEmpty && RegExp(r'^[0-9٠-٩/\-.\s]+$').hasMatch(q) && qd.isNotEmpty;
    final l = items.where((e) {
      if ((qm.isNotEmpty || qs.isNotEmpty) && !panelMatch('${e['d']}', qm, qs)) return false;
      if (q.isEmpty) return true;
      if ('${e['d']}'.contains(q) || '${e['no']}'.contains(q)) return true;
      return numQ && dg('${e['no']}').replaceAll(RegExp(r'[^0-9]'), '').contains(qd);
    }).toList();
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
            child: TextField(onChanged: (v) => setState(() => q = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث بالبند أو الكود (مثال: 6010120)', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: TextField(onChanged: (v) => setState(() => qm = v.trim()), decoration: const InputDecoration(labelText: 'القاطع العمومي / الرئيسي (مثال: ثلاثي 100)', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: TextField(onChanged: (v) => setState(() => qs = v.trim()), decoration: const InputDecoration(labelText: 'القواطع الفرعية (مثال: أحادي 16)', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))))),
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
                        for (final x in panelParts('${e['d']}'))
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (x.key.isNotEmpty) ...[CircleAvatar(radius: 12, backgroundColor: kYel, child: Text(x.key, style: const TextStyle(fontSize: 13, color: kInk))), const SizedBox(width: 8)],
                              Expanded(child: Text(x.value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: kInk, height: 1.5))),
                            ]),
                          ),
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
