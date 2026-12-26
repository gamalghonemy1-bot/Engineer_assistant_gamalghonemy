part of '../../main.dart';

class SigScreen extends StatefulWidget {
  const SigScreen({super.key});
  @override
  State<SigScreen> createState() => _SigS();
}

class _SigS extends State<SigScreen> {
  final pts = <List<Offset>>[];
  final gk = GlobalKey();

  Future<void> save() async {
    if (pts.isEmpty) return;
    final b = gk.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    if (mounted) Navigator.pop(context, bd!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('توقيع مهندس الكهرباء'), actions: [TextButton(onPressed: () => setState(pts.clear), child: const Text('مسح'))]),
        body: Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: RepaintBoundary(
                key: gk,
                child: Container(
                  color: Colors.white,
                  child: GestureDetector(
                    onPanStart: (d) => setState(() => pts.add([d.localPosition])),
                    onPanUpdate: (d) => setState(() => pts.last.add(d.localPosition)),
                    child: CustomPaint(painter: _SigP(pts), size: Size.infinite),
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: FilledButton(onPressed: save, child: const Text('حفظ التوقيع'))),
        ]),
      );
}

class _SigP extends CustomPainter {
  final List<List<Offset>> pts;
  _SigP(this.pts);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.black..strokeWidth = 2.5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    for (final l in pts) {
      if (l.length == 1) { c.drawPoints(ui.PointMode.points, l, p); continue; }
      final path = Path()..moveTo(l.first.dx, l.first.dy);
      for (final o in l.skip(1)) { path.lineTo(o.dx, o.dy); }
      c.drawPath(path, p);
    }
  }
  @override
  bool shouldRepaint(_SigP o) => true;
}

Future<Uint8List> buildPdf(Proj p, String ex, List<Map<String, dynamic>> rows, Uint8List? sig, String eng) async {
  final reg = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bld = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: reg, bold: bld));
  pw.Widget cell(String t, {bool b = false, bool fill = false}) => pw.Container(
        color: fill ? PdfColors.grey300 : null,
        padding: const pw.EdgeInsets.all(4),
        alignment: pw.Alignment.center,
        child: pw.Text(t, textDirection: pw.TextDirection.rtl, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 10, fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal)),
      );
  pw.Widget table(List<String> head, List<List<String>> data, List<double> w) => pw.Table(
        border: pw.TableBorder.all(width: .5),
        columnWidths: {for (var i = 0; i < w.length; i++) i: pw.FlexColumnWidth(w[w.length - 1 - i])},
        children: [
          pw.TableRow(children: head.reversed.map((h) => cell(h, b: true, fill: true)).toList()),
          for (final r in data) pw.TableRow(children: r.reversed.map((x) => cell(x)).toList()),
        ],
      );
  pw.Widget sigBox(String title, {Uint8List? img, String name = ''}) => pw.Column(children: [
        pw.Text(title, textDirection: pw.TextDirection.rtl, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.SizedBox(height: 50, width: 120, child: img == null ? null : pw.Image(pw.MemoryImage(img), fit: pw.BoxFit.contain)),
        pw.Container(width: 130, height: .6, color: PdfColors.black),
        pw.SizedBox(height: 3),
        pw.Text(name, textDirection: pw.TextDirection.rtl, style: const pw.TextStyle(fontSize: 10)),
      ]);
  final tot = totals(rows);
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    margin: const pw.EdgeInsets.all(28),
    build: (c) => [
      pw.Center(child: pw.Text('حصر الأعمال الكهربائية - مستخلص $ex', textDirection: pw.TextDirection.rtl, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold))),
      pw.SizedBox(height: 6),
      pw.Text('المدرسة: ${p.name}   |   الرقم التعريفي: ${p.id}   |   النوع: ${p.type}', textDirection: pw.TextDirection.rtl),
      pw.Text('المقاول: ${p.cn}   |   التاريخ: ${today()}', textDirection: pw.TextDirection.rtl),
      pw.SizedBox(height: 10),
      table(
        ['م', 'الدور', 'الفراغ', 'البند', 'الوحدة', 'الكمية', 'النوع'],
        [for (var i = 0; i < rows.length; i++) ['${i + 1}', '${rows[i]['fl']}', '${rows[i]['sp']}', '${rows[i]['d']}', '${rows[i]['u']}', fmt(rows[i]['q']), '${rows[i]['k']}']],
        [.6, 1.4, 1.6, 4, 1, 1, 1],
      ),
      pw.SizedBox(height: 14),
      pw.Text('إجمالي البنود', textDirection: pw.TextDirection.rtl, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      table(
        ['م', 'البند', 'الوحدة', 'الإجمالي'],
        [for (var i = 0; i < tot.length; i++) ['${i + 1}', '${tot[i][0]}', '${tot[i][1]}', fmt(tot[i][2] as num)]],
        [.6, 5, 1, 1.4],
      ),
      pw.SizedBox(height: 34),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
        children: [sigBox('رئيس القسم'), sigBox('مهندس الكهرباء', img: sig, name: eng), sigBox('المشرف')],
      ),
    ],
  ));
  return doc.save();
}

List<int> buildXlsx(Proj p, String ex, List<Map<String, dynamic>> rows, String eng) {
  String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
  final sb = StringBuffer();
  var n = 0;
  void row(List<dynamic> cells) {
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
  row(['حصر الأعمال الكهربائية - ${p.name}']);
  row(['الرقم التعريفي', p.id, 'نوع المستخلص', ex, 'التاريخ', today()]);
  row([]);
  row(['م', 'الدور', 'الفراغ', 'البند', 'الوحدة', 'الكمية', 'النوع']);
  for (var i = 0; i < rows.length; i++) {
    final x = rows[i];
    row([i + 1, x['fl'], x['sp'], x['d'], x['u'], x['q'], x['k']]);
  }
  row([]);
  row(['إجمالي البنود']);
  row(['م', 'البند', 'الوحدة', 'الإجمالي']);
  final tot = totals(rows);
  for (var i = 0; i < tot.length; i++) {
    row([i + 1, tot[i][0], tot[i][1], tot[i][2]]);
  }
  row([]);
  row(['المشرف', '', 'مهندس الكهرباء: $eng', '', 'رئيس القسم']);
  row(['............', '', '............', '', '............']);
  const ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  final a = Archive();
  void put(String name, String body) {
    final b = utf8.encode(body);
    a.addFile(ArchiveFile(name, b.length, b));
  }
  const head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  put('[Content_Types].xml', '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>');
  put('_rels/.rels', '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>');
  put('xl/workbook.xml', '$head<workbook xmlns="$ns" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="الحصر" sheetId="1" r:id="rId1"/></sheets></workbook>');
  put('xl/_rels/workbook.xml.rels', '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>');
  put('xl/worksheets/sheet1.xml', '$head<worksheet xmlns="$ns"><sheetViews><sheetView rightToLeft="1" workbookViewId="0"/></sheetViews><cols><col min="1" max="1" width="14" customWidth="1"/><col min="2" max="3" width="22" customWidth="1"/><col min="4" max="4" width="46" customWidth="1"/><col min="5" max="7" width="14" customWidth="1"/></cols><sheetData>${sb.toString()}</sheetData></worksheet>');
  return ZipEncoder().encode(a)!;
}
