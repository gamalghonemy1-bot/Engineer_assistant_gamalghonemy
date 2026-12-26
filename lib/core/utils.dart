part of '../main.dart';

String fd(DateTime d) => '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

Future<String?> askText(BuildContext c, String title, {String init = '', int lines = 1}) {
  final tc = TextEditingController(text: init);
  return showDialog<String>(
    context: c,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: TextField(controller: tc, maxLines: lines, autofocus: true, decoration: dec('')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, tc.text), child: const Text('تمام')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext c, String m) async =>
    (await showDialog<bool>(
      context: c,
      builder: (_) => AlertDialog(content: Text(m), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم')),
      ]),
    )) ==
    true;

Future<String?> pickPhoto(BuildContext c, String id) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: c,
    builder: (_) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.photo_camera), title: const Text('الكاميرا'), onTap: () => Navigator.pop(c, ImageSource.camera)),
        ListTile(leading: const Icon(Icons.photo_library), title: const Text('المعرض'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
      ]),
    ),
  );
  if (src == null) return null;
  final x = await ImagePicker().pickImage(source: src, imageQuality: 80, maxWidth: 1800);
  if (x == null) return null;
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}/p_$id')..createSync(recursive: true);
  final to = '${dir.path}/img_${DateTime.now().millisecondsSinceEpoch}.jpg';
  await File(x.path).copy(to);
  return to;
}

Widget thumb(BuildContext c, String? path, String label) {
  if (path == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(left: 8),
    child: Column(children: [
      InkWell(
        onTap: () => showDialog(context: c, builder: (_) => Dialog(child: InteractiveViewer(child: Image.file(File(path))))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(File(path), width: 90, height: 90, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 90, height: 90, child: Icon(Icons.broken_image))),
        ),
      ),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]),
  );
}

List<String> imgList(dynamic v) {
  if (v == null) return <String>[];
  if (v is List) return v.map((e) => '$e').toList();
  return <String>['$v'];
}

Widget _sb(String t, bool on, Color col, VoidCallback f) => InkWell(
      onTap: f,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: on ? col.withOpacity(.22) : null,
        child: Text(t, style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold, fontSize: 18, color: on ? col : Colors.grey)),
      ),
    );

Widget statusBox(bool? s, void Function(bool?) set) => Container(
      decoration: BoxDecoration(
        border: Border.all(width: 2, color: s == null ? Colors.grey : (s ? Colors.green : Colors.red)),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _sb('✓ تم', s == true, Colors.green, () => set(s == true ? null : true)),
        _sb('✗ لم يتم', s == false, Colors.red, () => set(s == false ? null : false)),
      ]),
    );

List<String> splitPoints(String t) =>
    t.split(RegExp(r'\s*(?:نقطة جديدة|نقطه جديده|التالي|التالى)\s*')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

List<String> cleanLines(String t) => t
    .split('\n')
    .map((e) => e.replaceFirst(RegExp(r'^\s*(?:[-•*]|\(?[0-9٠-٩]+\s*[.\-)])\s*'), '').trim())
    .where((e) => e.isNotEmpty)
    .toList();

String voiceErr(String code) {
  switch (code) {
    case 'init':
    case 'error_language_not_supported':
    case 'error_language_unavailable':
      return 'التعرف على الكلام بالعربي مش متاح. حدّث تطبيق Google وحمّل اللغة العربية من إعدادات الصوت.';
    case 'error_permission':
      return 'اسمح للتطبيق بالميكروفون من إعدادات الموبايل ثم التطبيقات.';
    case 'error_network':
    case 'error_network_timeout':
    case 'error_server':
      return 'التعرف محتاج إنترنت. أو حمّل حزمة العربية للتعرف بدون إنترنت من إعدادات Google ثم الصوت.';
    case 'error_audio':
    case 'error_busy':
      return 'الميكروفون مشغول أو فيه مشكلة، جرّب تاني.';
    default:
      return '';
  }
}

String fixAr(String t) {
  var s = t.trim();
  final raw = prefs.getString('voice_fix');
  if (raw != null) {
    try {
      (jsonDecode(raw) as Map).forEach((k, v) {
        if ('$k'.isNotEmpty) s = s.replaceAll('$k', '$v');
      });
    } catch (_) {}
  }
  const kw = {'ام سي سي بي': 'MCCB', 'أم سي سي بي': 'MCCB', 'ام سي بي': 'MCB', 'أم سي بي': 'MCB', 'ايه ال سي بي': 'ELCB', 'اي ال سي بي': 'ELCB', 'سي سي تي في': 'CCTV', 'يو بي اس': 'UPS', 'ام دي بي': 'MDB', 'بي في سي': 'PVC', 'ميلي متر': 'مم', 'ملي متر': 'مم', 'ملليمتر': 'مم', 'بعدد': 'بالعدد', 'بالعده': 'بالعدد', 'بالعدة': 'بالعدد', 'بالمتر طولي': 'بالمتر الطولي', 'بالمتر الطولى': 'بالمتر الطولي', 'بامتر': 'بالمتر', 'بالمجموعه': 'بالمجموعة'};
  kw.forEach((k, v) {
    s = s.replaceAll(k, v);
  });
  return s;
}

Future<void> msg(BuildContext c, String m) => showDialog(
    context: c,
    builder: (_) => AlertDialog(content: Text(m), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))]));

String nz(String s) => dg(s).replaceAll(RegExp(r'[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll(RegExp(r'\s+'), ' ').trim();

int colIndex(String ref) {
  var n = 0;
  for (final ch in ref.codeUnits) {
    if (ch >= 65 && ch <= 90) { n = n * 26 + (ch - 64); } else { break; }
  }
  return n - 1;
}

Future<List<List<String>>> readXlsx(String path) async {
  final z = ZipDecoder().decodeBytes(await File(path).readAsBytes());
  String? txt(ArchiveFile? f) => f == null ? null : utf8.decode(f.content as List<int>);
  final ss = <String>[];
  final sst = txt(z.findFile('xl/sharedStrings.xml'));
  if (sst != null) {
    for (final si in XmlDocument.parse(sst).findAllElements('si')) {
      ss.add(si.findAllElements('t').map((t) => t.innerText).join());
    }
  }
  final rows = <List<String>>[];
  final sheets = z.files.where((f) => f.name.startsWith('xl/worksheets/sheet') && f.name.endsWith('.xml')).toList();
  sheets.sort((a, b) => a.name.compareTo(b.name));
  for (final f in sheets) {
    for (final row in XmlDocument.parse(txt(f)!).findAllElements('row')) {
      final cells = <String>[];
      for (final c in row.findElements('c')) {
        final col = colIndex(c.getAttribute('r') ?? '');
        while (cells.length < col) { cells.add(''); }
        final t = c.getAttribute('t');
        final v = c.getElement('v')?.innerText ?? '';
        var val = v;
        if (t == 's') {
          val = ss[int.parse(v)];
        } else if (t == 'inlineStr') {
          val = c.findAllElements('t').map((x) => x.innerText).join();
        }
        cells.add(val);
      }
      rows.add(cells);
    }
  }
  return rows;
}

List<List<dynamic>> toProjs(List<List<String>> rows) {
  final m = <String, int>{};
  var type = 'إنشاء';
  final out = <List<dynamic>>[];
  String at(List<String> r, String k) {
    final i = m[k];
    return (i == null || i >= r.length) ? '' : r[i].trim();
  }
  num? pn(String s) => num.tryParse(dg(s).replaceAll(',', '').replaceAll('%', '').trim());
  num? pct(String s) {
    final v = pn(s);
    if (v == null) return null;
    return (v > 0 && v <= 1 && s.contains('.')) ? (v * 100).round() : v;
  }
  String dt(String s) {
    final v = pn(s);
    if (v != null && v > 20000 && v < 70000) {
      final d = DateTime(1899, 12, 30).add(Duration(days: v.toInt()));
      return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
    }
    return s;
  }
  for (final r in rows) {
    final j = r.map(nz).toList();
    final line = j.join(' ');
    if (line.contains('المدرسه') && line.contains('تعريفي')) {
      m.clear();
      for (var i = 0; i < j.length; i++) {
        final h = j[i];
        void s(String k, bool ok) { if (ok && !m.containsKey(k)) m[k] = i; }
        s('name', h.contains('المدرسه'));
        s('id', h.contains('تعريفي'));
        s('work', h.contains('نوع الاعمال'));
        s('cn', h.contains('المقاول'));
        s('sd', h.contains('تسليم'));
        s('e', h.contains('النهو'));
        s('eng', h.contains('المهندس'));
        s('v', h.contains('قيمه'));
        s('st', h.contains('الموقف'));
        s('pc', h.contains('نسبه الانجاز') && !h.contains('يوم'));
        s('pd', h.contains('المنصرف'));
        s('pp', h.contains('نسبه الصرف'));
      }
      continue;
    }
    if (m.isEmpty) continue;
    if (line.contains('مشروعات')) {
      if (line.contains('الانشاء')) { type = 'إنشاء'; }
      else if (line.contains('الصيانه')) { type = 'صيانة'; }
      else if (line.contains('الازاله')) { type = 'إزالة'; }
      continue;
    }
    final id = dg(at(r, 'id'));
    if (!RegExp(r'^\d{5,}$').hasMatch(id)) continue;
    out.add([at(r, 'name'), id, type, at(r, 'work'), 'من ملف Excel', at(r, 'cn'), dt(at(r, 'sd')), dt(at(r, 'e')), at(r, 'eng'), pn(at(r, 'v')), at(r, 'st'), pct(at(r, 'pc')), pn(at(r, 'pd')), pct(at(r, 'pp')), '']);
  }
  return out;
}
