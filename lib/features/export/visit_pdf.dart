part of '../../main.dart';

Future<Uint8List> buildVisitPdf(Proj p, Map v, bool withImages) async {
  final reg = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Regular.ttf'));
  final bld = pw.Font.ttf(await rootBundle.load('assets/fonts/Amiri-Bold.ttf'));
  final doc = pw.Document(theme: pw.ThemeData.withFont(base: reg, bold: bld));
  final eng = prefs.getString('eng_name') ?? '';
  final dl = (v['dist'] as List?) ?? [];
  final nl = (v['notes'] as List?) ?? [];
  final carried = nl.where((n) => n['c'] == true).toList();
  final fresh = nl.where((n) => n['c'] != true).toList();

  pw.Widget tx(String t, {double sz = 12, bool b = false, PdfColor? col}) => pw.Text(t,
      textDirection: pw.TextDirection.rtl,
      textAlign: pw.TextAlign.right,
      style: pw.TextStyle(fontSize: sz, fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal, color: col));
  String stx(dynamic s) => s == true ? 'تم' : (s == false ? 'لم يتم' : 'لم يُراجع');
  PdfColor scol(dynamic s) => s == true ? PdfColors.green800 : (s == false ? PdfColors.red800 : PdfColors.grey700);
  pw.Widget head(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Container(width: double.infinity, color: PdfColors.grey300, padding: const pw.EdgeInsets.all(4), child: tx(t, sz: 14, b: true)),
      );
  List<pw.MemoryImage> loadImgs(dynamic x) {
    final out = <pw.MemoryImage>[];
    for (final path in imgList(x)) {
      try {
        final f = File(path);
        if (f.existsSync()) out.add(pw.MemoryImage(f.readAsBytesSync()));
      } catch (_) {}
    }
    return out;
  }

  List<pw.Widget> imgRows(String label, List<pw.MemoryImage> im) {
    final rows = <pw.Widget>[];
    for (var i = 0; i < im.length; i += 3) {
      final chunk = im.skip(i).take(3).toList();
      rows.add(pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6),
        child: pw.Row(children: [
          for (final m in chunk)
            pw.Padding(
              padding: const pw.EdgeInsets.only(right: 8),
              child: pw.Column(children: [
                pw.SizedBox(width: 160, height: 120, child: pw.Image(m, fit: pw.BoxFit.contain)),
                pw.SizedBox(height: 2),
                tx(label, sz: 9),
              ]),
            ),
        ]),
      ));
    }
    return rows;
  }

  List<pw.Widget> noteBlock(Map n, int idx, bool review) {
    final w = <pw.Widget>[];
    w.add(pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8),
      child: tx('$idx - ${n['t']}${review ? '   [${stx(n['s'])}]' : ''}', sz: 12, b: review && n['s'] == false, col: review ? scol(n['s']) : null),
    ));
    if (withImages) {
      w.addAll(imgRows('قبل', loadImgs(n['b'])));
      w.addAll(imgRows('بعد', loadImgs(n['a'])));
    }
    return w;
  }

  final reviewed = [...dl, ...carried];
  final ok = reviewed.where((e) => e['s'] == true).length;
  final no = reviewed.where((e) => e['s'] == false).length;

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    textDirection: pw.TextDirection.rtl,
    margin: const pw.EdgeInsets.all(28),
    build: (c) => [
      pw.Center(child: tx('ملخص المرور الفني', sz: 18, b: true)),
      pw.SizedBox(height: 6),
      tx('المدرسة: ${p.name}   |   الرقم التعريفي: ${p.id}   |   النوع: ${p.type}'),
      tx('المقاول: ${p.cn}   |   تاريخ المرور: ${v['date']}'),
      tx('تم: $ok   |   لم يتم: $no   |   لم يُراجع: ${reviewed.length - ok - no}', b: true),
      head('مراجعة توزيع الشغل'),
      if (dl.isEmpty) tx('لا توجد نقاط.', sz: 11),
      if (dl.isNotEmpty)
        pw.Table(
          border: pw.TableBorder.all(width: .5),
          columnWidths: {0: const pw.FlexColumnWidth(1.2), 1: const pw.FlexColumnWidth(6)},
          children: [
            for (final d in dl)
              pw.TableRow(children: [
                pw.Container(padding: const pw.EdgeInsets.all(4), alignment: pw.Alignment.center, child: tx(stx(d['s']), sz: 11, b: true, col: scol(d['s']))),
                pw.Padding(padding: const pw.EdgeInsets.all(4), child: tx('${d['t']}', sz: 11)),
              ]),
          ],
        ),
      head('ملاحظات المرور السابق (متابعة)'),
      if (carried.isEmpty) tx('لا توجد.', sz: 11),
      for (var i = 0; i < carried.length; i++) ...noteBlock(carried[i], i + 1, true),
      head('ملاحظات جديدة'),
      if (fresh.isEmpty) tx('لا توجد.', sz: 11),
      for (var i = 0; i < fresh.length; i++) ...noteBlock(fresh[i], i + 1, false),
      pw.SizedBox(height: 24),
      tx('مهندس الكهرباء: $eng', b: true),
    ],
  ));
  return doc.save();
}
