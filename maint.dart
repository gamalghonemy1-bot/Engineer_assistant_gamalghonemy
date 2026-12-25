part of 'main.dart';

List<Map<String, dynamic>> loadMaint() {
  final s = prefs.getString('maint_boqs');
  if (s == null) return [];
  try {
    return (jsonDecode(s) as List).map((e) {
      final m = Map<String, dynamic>.from(e);
      m['items'] = ((m['items'] as List?) ?? []).map((x) => Map<String, dynamic>.from(x)).toList();
      return m;
    }).toList();
  } catch (_) {
    return [];
  }
}

Future<void> saveMaint(List<Map<String, dynamic>> l) => prefs.setString('maint_boqs', jsonEncode(l));

num _qn(dynamic v) => v is num ? v : (num.tryParse(dg('$v').replaceAll(',', '.').trim()) ?? 0);

num maintTotal(List items) => items.fold<num>(0, (a, e) => a + _qn(e['q']) * _qn(e['pr']));

String fmtN(num v) {
  final s = v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);
  final p = s.split('.');
  final i = p[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  return p.length > 1 ? '$i.${p[1]}' : i;
}

bool priceMatches(Map e, String q) {
  if (q.isEmpty) return true;
  if ('${e['d']}'.contains(q) || '${e['no']}'.contains(q)) return true;
  final qd = dg(q).replaceAll(RegExp(r'[^0-9]'), '');
  final numQ = RegExp(r'^[0-9٠-٩/\-.\s]+$').hasMatch(q) && qd.isNotEmpty;
  return numQ && dg('${e['no']}').replaceAll(RegExp(r'[^0-9]'), '').contains(qd);
}

Future<Uint8List> buildMaintPdf(Map<String, dynamic> m) async {
  final reg = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bld = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: reg, bold: bld));
  final items = ((m['items'] as List?) ?? []).map((x) => Map<String, dynamic>.from(x)).toList();
  pw.Widget tx(String t, {double sz = 11, bool b = false, pw.TextAlign al = pw.TextAlign.right}) => pw.Text(t, textDirection: pw.TextDirection.rtl, textAlign: al, style: pw.TextStyle(fontSize: sz, fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal));
  pw.Widget cell(String t, {bool b = false, bool fill = false, bool right = false}) => pw.Container(
        color: fill ? PdfColors.grey300 : null,
        padding: const pw.EdgeInsets.all(4),
        alignment: right ? pw.Alignment.centerRight : pw.Alignment.center,
        child: tx(t, sz: 10, b: b, al: right ? pw.TextAlign.right : pw.TextAlign.center),
      );
  // الأعمدة (من اليمين لليسار): م | الكود | البند | الوحدة | الكمية | الفئة | الإجمالي
  const w = [0.5, 1.3, 4.0, 0.9, 0.9, 1.1, 1.3];
  final head = ['م', 'الكود', 'البند', 'الوحدة', 'الكمية', 'الفئة', 'الإجمالي'];
  final rows = <pw.TableRow>[
    pw.TableRow(children: [for (var i = head.length - 1; i >= 0; i--) cell(head[i], b: true, fill: true)]),
    for (var i = 0; i < items.length; i++)
      pw.TableRow(children: [
        for (final c in [
          ['${i + 1}', false],
          ['${items[i]['no'] ?? ''}', false],
          ['${items[i]['d'] ?? ''}', true],
          ['${items[i]['u'] ?? ''}', false],
          [fmtN(_qn(items[i]['q'])), false],
          [fmtN(_qn(items[i]['pr'])), false],
          [fmtN(_qn(items[i]['q']) * _qn(items[i]['pr'])), false],
        ].reversed)
          cell(c[0] as String, right: c[1] as bool),
      ]),
  ];
  final eng = '${m['eng'] ?? ''}';
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    margin: const pw.EdgeInsets.all(28),
    build: (c) => [
      pw.Center(child: tx('مقايسة أعمال صيانة كهرباء', sz: 18, b: true)),
      pw.SizedBox(height: 8),
      tx('المدرسة: ${m['school'] ?? ''}   |   الكود: ${m['code'] ?? ''}', b: true),
      tx('الإدارة / المحافظة: ${m['adm'] ?? ''}   |   التاريخ: ${m['date'] ?? ''}'),
      tx('المقاول: ${m['contractor'] ?? ''}'),
      pw.SizedBox(height: 8),
      pw.Table(
        border: pw.TableBorder.all(width: .5),
        columnWidths: {for (var i = 0; i < w.length; i++) i: pw.FlexColumnWidth(w[w.length - 1 - i])},
        children: rows,
      ),
      pw.SizedBox(height: 8),
      tx('إجمالي المقايسة: ${fmtN(maintTotal(items))} جنيه', sz: 13, b: true),
      if ('${m['note'] ?? ''}'.isNotEmpty) ...[pw.SizedBox(height: 6), tx('ملاحظات: ${m['note']}')],
      pw.SizedBox(height: 28),
      tx('مهندس الكهرباء: $eng', b: true),
    ],
  ));
  return doc.save();
}

List<int> buildTableXlsx(String sheet, List<List<dynamic>> data) {
  String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  final sb = StringBuffer();
  var n = 0;
  for (final cells in data) {
    n++;
    sb.write('<row r="$n">');
    for (var i = 0; i < cells.length; i++) {
      final c = cells[i];
      final ref = '${String.fromCharCode(65 + i)}$n';
      if (c is num) {
        sb.write('<c r="$ref"><v>$c</v></c>');
      } else {
        sb.write('<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${esc(c.toString())}</t></is></c>');
      }
    }
    sb.write('</row>');
  }
  const ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  final a = Archive();
  void put(String name, String body) {
    final b = utf8.encode(body);
    a.addFile(ArchiveFile(name, b.length, b));
  }
  const head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  put('[Content_Types].xml', '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>');
  put('_rels/.rels', '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>');
  put('xl/workbook.xml', '$head<workbook xmlns="$ns" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="${esc(sheet)}" sheetId="1" r:id="rId1"/></sheets></workbook>');
  put('xl/_rels/workbook.xml.rels', '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>');
  put('xl/worksheets/sheet1.xml', '$head<worksheet xmlns="$ns"><sheetViews><sheetView rightToLeft="1" workbookViewId="0"/></sheetViews><cols><col min="1" max="1" width="8" customWidth="1"/><col min="2" max="2" width="16" customWidth="1"/><col min="3" max="3" width="60" customWidth="1"/><col min="4" max="7" width="14" customWidth="1"/></cols><sheetData>${sb.toString()}</sheetData></worksheet>');
  return ZipEncoder().encode(a)!;
}

List<int> buildMaintXlsx(Map<String, dynamic> m) {
  final items = ((m['items'] as List?) ?? []).map((x) => Map<String, dynamic>.from(x)).toList();
  final rows = <List<dynamic>>[
    ['مقايسة أعمال صيانة كهرباء'],
    ['المدرسة', '${m['school'] ?? ''}', 'الكود', '${m['code'] ?? ''}'],
    ['الإدارة / المحافظة', '${m['adm'] ?? ''}', 'التاريخ', '${m['date'] ?? ''}'],
    ['المقاول', '${m['contractor'] ?? ''}'],
    [],
    ['م', 'الكود', 'البند', 'الوحدة', 'الكمية', 'الفئة', 'الإجمالي'],
    for (var i = 0; i < items.length; i++) [i + 1, '${items[i]['no'] ?? ''}', '${items[i]['d'] ?? ''}', '${items[i]['u'] ?? ''}', _qn(items[i]['q']), _qn(items[i]['pr']), _qn(items[i]['q']) * _qn(items[i]['pr'])],
    [],
    ['', '', 'إجمالي المقايسة', '', '', '', maintTotal(items)],
    [],
    ['مهندس الكهرباء', '${m['eng'] ?? ''}'],
  ];
  return buildTableXlsx('مقايسة صيانة', rows);
}

class PricePicker extends StatefulWidget {
  final List<Map<String, dynamic>> all;
  const PricePicker(this.all, {super.key});
  @override
  State<PricePicker> createState() => _PricePickerS();
}

class _PricePickerS extends State<PricePicker> {
  String q = '';
  @override
  Widget build(BuildContext c) {
    final l = widget.all.where((e) => priceMatches(e, q)).toList();
    return Column(children: [
      const SizedBox(height: 12),
      Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFFD5D8DF), borderRadius: BorderRadius.circular(3))),
      Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(autofocus: true, onChanged: (v) => setState(() => q = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث بالبند أو الكود (مثال: 6010120)', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14))))),
      ),
      Expanded(
        child: ListView.builder(
          itemCount: l.length,
          itemBuilder: (_, i) {
            final e = l[i];
            return ListTile(
              title: Text('${e['d']}', style: const TextStyle(fontSize: 14.5, height: 1.5)),
              subtitle: Text('${e['no'] ?? ''}  •  ${e['u'] ?? ''}  •  ${nf(e['pr'])} جنيه'),
              onTap: () => Navigator.pop(c, e),
            );
          },
        ),
      ),
    ]);
  }
}

class MaintScr extends StatefulWidget {
  const MaintScr({super.key});
  @override
  State<MaintScr> createState() => _MaintS();
}

class _MaintS extends State<MaintScr> {
  List<Map<String, dynamic>> list = loadMaint();
  void _open(int? i) => Navigator.push(context, MaterialPageRoute(builder: (_) => MaintEdit(i))).then((_) { if (mounted) setState(() => list = loadMaint()); });
  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _open(null), backgroundColor: kYel, foregroundColor: kInk, icon: const Icon(Icons.add), label: const Text('مقايسة جديدة')),
        body: Column(children: [
          Hdr('إعداد مقايسة صيانة', list.isEmpty ? 'نموذج + بنود من قايمة الأسعار' : '${list.length} مقايسة محفوظة', Icons.edit_note),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('اضغط «مقايسة جديدة»، املا بيانات المدرسة، وضيف البنود من قايمة الأسعار.', textAlign: TextAlign.center, style: TextStyle(color: kMute, height: 1.8))))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final m = list[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => _open(i),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${'${m['school'] ?? ''}'.isEmpty ? 'مقايسة بدون اسم' : m['school']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
                                    const SizedBox(height: 3),
                                    Text('${m['date'] ?? ''} • ${(m['items'] as List).length} بند • ${fmtN(maintTotal(m['items'] as List))} جنيه', style: const TextStyle(color: kMute, fontSize: 13)),
                                  ]),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    if (!await confirm(c, 'تحذف المقايسة دي؟')) return;
                                    final l = loadMaint();
                                    l.removeWhere((e) => e['id'] == m['id']);
                                    await saveMaint(l);
                                    if (mounted) setState(() => list = loadMaint());
                                  },
                                ),
                              ]),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      );
}

class MaintEdit extends StatefulWidget {
  final int? idx;
  const MaintEdit(this.idx, {super.key});
  @override
  State<MaintEdit> createState() => _MaintEditS();
}

class _MaintEditS extends State<MaintEdit> {
  late Map<String, dynamic> m;
  final school = TextEditingController(), code = TextEditingController(), adm = TextEditingController(), date = TextEditingController(), eng = TextEditingController(), contractor = TextEditingController(), note = TextEditingController();
  int _uid = 0;

  List<Map<String, dynamic>> get items => (m['items'] as List).cast<Map<String, dynamic>>();

  @override
  void initState() {
    super.initState();
    final l = loadMaint();
    if (widget.idx != null && widget.idx! < l.length) {
      m = l[widget.idx!];
    } else {
      m = {'id': DateTime.now().millisecondsSinceEpoch, 'school': '', 'code': '', 'adm': '', 'date': today(), 'eng': prefs.getString('eng_name') ?? '', 'contractor': '', 'note': '', 'items': <Map<String, dynamic>>[]};
    }
    school.text = '${m['school']}';
    code.text = '${m['code']}';
    adm.text = '${m['adm']}';
    date.text = '${m['date']}';
    eng.text = '${m['eng']}';
    contractor.text = '${m['contractor']}';
    note.text = '${m['note']}';
  }

  Future<void> _save() async {
    m['school'] = school.text;
    m['code'] = code.text;
    m['adm'] = adm.text;
    m['date'] = date.text;
    m['eng'] = eng.text;
    m['contractor'] = contractor.text;
    m['note'] = note.text;
    final l = loadMaint();
    final k = l.indexWhere((e) => e['id'] == m['id']);
    if (k >= 0) {
      l[k] = m;
    } else {
      l.add(m);
    }
    await saveMaint(l);
  }

  Widget _tf(String l, TextEditingController c, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: c, maxLines: lines, onChanged: (_) => _save(), decoration: InputDecoration(labelText: l, filled: true, fillColor: Colors.white, border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14))))),
      );

  Future<void> _pickSchool() async {
    final l = projs.where((p) => p.type == 'صيانة').toList();
    final all = l.isEmpty ? projs : l;
    if (all.isEmpty) {
      await msg(context, 'مفيش مدارس. حدّث الموقف التنفيذي الأول.');
      return;
    }
    final p = await showDialog<Proj>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.isEmpty ? 'اختار المدرسة' : 'مدارس الصيانة'),
        children: [
          SizedBox(
            width: double.maxFinite,
            height: 380,
            child: ListView(children: [for (final x in all) ListTile(title: Text(x.name), subtitle: Text(x.id), onTap: () => Navigator.pop(ctx, x))]),
          ),
        ],
      ),
    );
    if (p == null) return;
    setState(() {
      school.text = p.name;
      code.text = p.id;
    });
    _save();
  }

  Future<void> _addFromList() async {
    final all = loadPrices();
    if (all.isEmpty) {
      await msg(context, 'قايمة الأسعار فاضية. استوردها الأول من الرئيسية ← قايمة أسعار الهيئة.');
      return;
    }
    final e = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SizedBox(height: MediaQuery.of(ctx).size.height * .88, child: PricePicker(all)),
    );
    if (e == null || !mounted) return;
    final q = await askText(context, 'الكمية', init: '1');
    if (q == null) return;
    final qq = _qn(q);
    if (qq <= 0) return;
    setState(() => items.add({'uid': ++_uid + DateTime.now().millisecondsSinceEpoch, 'no': '${e['no'] ?? ''}', 'd': '${e['d']}', 'u': '${e['u'] ?? ''}', 'q': qq, 'pr': _qn(e['pr'])}));
    _save();
  }

  Future<void> _addFree() async {
    final d = TextEditingController(), u = TextEditingController(), q = TextEditingController(text: '1'), pr = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('بند حر'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: d, maxLines: 3, decoration: dec('وصف البند')),
            const SizedBox(height: 8),
            TextField(controller: u, decoration: dec('الوحدة')),
            const SizedBox(height: 8),
            TextField(controller: q, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: dec('الكمية')),
            const SizedBox(height: 8),
            TextField(controller: pr, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: dec('الفئة (السعر)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
        ],
      ),
    );
    if (ok != true || d.text.trim().isEmpty) return;
    setState(() => items.add({'uid': ++_uid + DateTime.now().millisecondsSinceEpoch, 'no': '', 'd': d.text.trim(), 'u': u.text.trim(), 'q': _qn(q.text), 'pr': _qn(pr.text)}));
    _save();
  }

  Future<void> _exportPdf() async {
    await _save();
    try {
      await Printing.sharePdf(bytes: await buildMaintPdf(m), filename: 'maintenance_boq_${m['id']}.pdf');
    } catch (e) {
      if (mounted) snack(context, 'تعذر إنشاء PDF: $e');
    }
  }

  Future<void> _exportXlsx() async {
    await _save();
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/maintenance_boq_${m['id']}.xlsx');
      await f.writeAsBytes(buildMaintXlsx(m));
      await Share.shareXFiles([XFile(f.path)], text: 'مقايسة صيانة ${school.text}');
    } catch (e) {
      if (mounted) snack(context, 'تعذر إنشاء Excel: $e');
    }
  }

  Widget _itemCard(int i) {
    final x = items[i];
    final uid = x['uid'] ?? i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if ('${x['no'] ?? ''}'.isNotEmpty) Directionality(textDirection: TextDirection.ltr, child: Text('${x['no']}', style: const TextStyle(fontSize: 12.5, color: kMute))),
          Text('${x['d']}', style: const TextStyle(fontSize: 14.5, height: 1.5, fontWeight: FontWeight.bold, color: kInk)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextFormField(key: ValueKey('q$uid'), initialValue: fmtN(_qn(x['q'])).replaceAll(',', ''), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'الكمية (${x['u'] ?? ''})', isDense: true, border: const OutlineInputBorder()), onChanged: (v) { x['q'] = _qn(v); setState(() {}); _save(); })),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(key: ValueKey('p$uid'), initialValue: fmtN(_qn(x['pr'])).replaceAll(',', ''), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'الفئة', isDense: true, border: OutlineInputBorder()), onChanged: (v) { x['pr'] = _qn(v); setState(() {}); _save(); })),
            const SizedBox(width: 8),
            Expanded(child: Text('${fmtN(_qn(x['q']) * _qn(x['pr']))} جنيه', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF14532D)))),
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { setState(() => items.removeAt(i)); _save(); }),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: Column(children: [
          const Hdr('مقايسة صيانة', 'بيانات المدرسة والبنود', Icons.edit_note),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              const Text('بيانات المدرسة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kInk)),
              const SizedBox(height: 10),
              _tf('اسم المدرسة', school),
              Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: _pickSchool, icon: const Icon(Icons.school_outlined), label: const Text('اختيار من مدارسي'))),
              Row(children: [Expanded(child: _tf('الكود', code)), const SizedBox(width: 10), Expanded(child: _tf('التاريخ', date))]),
              _tf('الإدارة التعليمية / المحافظة', adm),
              _tf('المقاول', contractor),
              _tf('مهندس الكهرباء', eng),
              _tf('ملاحظات', note, lines: 2),
              const SizedBox(height: 6),
              Row(children: [
                const Expanded(child: Text('البنود', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kInk))),
                Text('${items.length} بند', style: const TextStyle(color: kMute)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: _addFromList, icon: const Icon(Icons.playlist_add), label: const Text('من قايمة الأسعار'), style: FilledButton.styleFrom(backgroundColor: kYel, foregroundColor: kInk))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton.icon(onPressed: _addFree, icon: const Icon(Icons.add), label: const Text('بند حر'))),
              ]),
              const SizedBox(height: 12),
              for (var i = 0; i < items.length; i++) _itemCard(i),
              if (items.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: kHead, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    const Expanded(child: Text('إجمالي المقايسة', style: TextStyle(fontWeight: FontWeight.bold, color: kInk))),
                    Text('${fmtN(maintTotal(items))} جنيه', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
                  ]),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: FilledButton.icon(onPressed: items.isEmpty ? null : _exportPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('PDF'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton.icon(onPressed: items.isEmpty ? null : _exportXlsx, icon: const Icon(Icons.table_chart_outlined), label: const Text('Excel'))),
              ]),
            ]),
          ),
        ]),
      );
}
