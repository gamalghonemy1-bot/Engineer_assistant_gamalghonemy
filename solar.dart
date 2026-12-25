part of 'main.dart';

double? _numIn(String s) => double.tryParse(dg(s).replaceAll(',', '.').trim());

Future<void> openAnyFile(BuildContext context, String path, String name) async {
  if (!File(path).existsSync()) {
    snack(context, 'الملف غير موجود');
    return;
  }
  final e = path.split('.').last.toLowerCase();
  if (e == 'pdf') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PdfViewScreen(path, name)));
  } else if (e == 'dxf') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => DxfViewScreen(path, name)));
  } else if (['jpg', 'jpeg', 'png', 'webp'].contains(e)) {
    await showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.file(File(path)))));
  } else {
    await Share.shareXFiles([XFile(path)]);
  }
}

class SolarScr extends StatelessWidget {
  const SolarScr({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: Column(children: [
          const Hdr('الطاقة الشمسية', 'حاسبة التصميم وملفات المحطات', Icons.wb_sunny_outlined),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              DashCard(const Icon(Icons.calculate_outlined, size: 36, color: Color(0xFF9A4A00)), 'حاسبة النظام الشمسي', 'القدرة والألواح والإنفرتر والقاطع والكابل', const Color(0xFFFFE3C2), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const SolarCalcScr()))),
              const SizedBox(height: 14),
              DashCard(const Icon(Icons.folder_open_outlined, size: 36, color: Color(0xFF14532D)), 'ملفات المحطات', 'بيانات المحطات الشمسية ومرفقاتها', const Color(0xFFD8F2E2), () => Navigator.push(c, MaterialPageRoute(builder: (_) => const SolarFilesScr()))),
            ]),
          ),
        ]),
      );
}

class SolarCalcScr extends StatefulWidget {
  const SolarCalcScr({super.key});
  @override
  State<SolarCalcScr> createState() => _SolarCalcS();
}

class _SolarCalcS extends State<SolarCalcScr> {
  final load = TextEditingController();
  final sun = TextEditingController(text: '5.5');
  final pr = TextEditingController(text: '0.80');
  final pw1 = TextEditingController(text: '550');
  final ratio = TextEditingController(text: '1.15');
  final der = TextEditingController(text: '0.87');
  List<List<String>> res = [];

  static const invs = [3, 5, 6, 8, 10, 12, 15, 20, 25, 30, 40, 50, 60, 80, 100, 110, 125, 150, 200, 250];
  static const brk = [16, 20, 25, 32, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800];
  static const cs = [4, 6, 10, 16, 25, 35, 50, 70, 95, 120, 150, 185, 240];
  static const amp = [42, 54, 75, 100, 127, 158, 192, 246, 298, 346, 395, 450, 538];

  void calc() {
    final kwh = _numIn(load.text), h = _numIn(sun.text), p = _numIn(pr.text), w = _numIn(pw1.text), r = _numIn(ratio.text), d = _numIn(der.text);
    if (kwh == null || kwh <= 0 || h == null || h <= 0 || p == null || p <= 0 || w == null || w <= 0 || r == null || r <= 0 || d == null || d <= 0) {
      snack(context, 'ادخل أرقام صحيحة في كل الخانات');
      return;
    }
    final kwpReq = kwh / (h * p);
    final n = (kwpReq * 1000 / w).ceil();
    final kwp = n * w / 1000;
    final acNeed = kwp / r;
    final inv = invs.firstWhere((x) => x >= acNeed, orElse: () => acNeed.ceil());
    final iac = inv * 1000 / (math.sqrt(3) * 400);
    final b = brk.firstWhere((x) => x >= iac * 1.25, orElse: () => (iac * 1.25).ceil());
    var cable = 'أكبر من 240 مم² (كابلات على التوازي)';
    for (var i = 0; i < cs.length; i++) {
      if (amp[i] * d >= b) {
        cable = '${cs[i]} مم² نحاس XLPE (3 فازات)';
        break;
      }
    }
    final yearly = kwp * h * 365 * p;
    setState(() => res = [
          ['قدرة حقل الألواح المطلوبة', '${kwpReq.toStringAsFixed(2)} kWp'],
          ['عدد الألواح (${w.round()} وات)', '$n لوح'],
          ['قدرة الحقل الفعلية', '${kwp.toStringAsFixed(2)} kWp'],
          ['سعة الإنفرتر المقترحة', '$inv kW (3 فاز 400 فولت)'],
          ['تيار الخرج المتردد', '${iac.toStringAsFixed(1)} أمبير'],
          ['قاطع الخرج (125% من التيار)', '$b أمبير'],
          ['كابل الخرج (تقريبي)', cable],
          ['المساحة التقريبية للألواح', '${(n * 2.3 * 1.35).round()} م²'],
          ['الإنتاج السنوي التقريبي', '${yearly.round()} kWh'],
          ['الإنتاج الشهري التقريبي', '${(yearly / 12).round()} kWh'],
          ['نسبة تغطية الحمل', '${(yearly / (kwh * 365) * 100).round()}%'],
        ]);
  }

  Widget _f(String l, TextEditingController c) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l, filled: true, fillColor: Colors.white, border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14))))),
      );

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: Column(children: [
          const Hdr('حاسبة النظام الشمسي', 'تقدير مبدئي لنظام مربوط بالشبكة', Icons.wb_sunny_outlined),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              _f('الاستهلاك اليومي (كيلوواط ساعة / يوم)', load),
              Row(children: [Expanded(child: _f('ساعات الذروة الشمسية', sun)), const SizedBox(width: 10), Expanded(child: _f('كفاءة النظام (PR)', pr))]),
              Row(children: [Expanded(child: _f('قدرة اللوح (وات)', pw1)), const SizedBox(width: 10), Expanded(child: _f('نسبة DC/AC', ratio))]),
              _f('معامل تصحيح الكابل للحرارة', der),
              SizedBox(
                height: 52,
                child: FilledButton.icon(onPressed: calc, icon: const Icon(Icons.calculate_outlined), label: const Text('احسب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), style: FilledButton.styleFrom(backgroundColor: kYel, foregroundColor: kInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
              ),
              if (res.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
                  child: Column(children: [
                    for (final r in res)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(flex: 5, child: Text(r[0], style: const TextStyle(color: kMute, height: 1.4))),
                          Expanded(flex: 5, child: Text(r[1], style: const TextStyle(fontWeight: FontWeight.bold, color: kInk, height: 1.4))),
                        ]),
                      ),
                  ]),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: res.map((r) => '${r[0]}: ${r[1]}').join('\n')));
                    if (mounted) snack(context, 'اتنسخت النتيجة');
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('نسخ النتيجة'),
                ),
                const Text('الأرقام دي تقدير مبدئي للتصميم. القاطع والكابل من جدول تحمل XLPE تقريبي، والتصميم النهائي بيتراجع بالكود المصري وشروط شركة الكهرباء وبيانات الإنفرتر واللوح الفعلية.', style: TextStyle(fontSize: 12.5, color: kMute, height: 1.7)),
              ],
            ]),
          ),
        ]),
      );
}

List<Map<String, dynamic>> loadSolar() {
  final s = prefs.getString('solar_st');
  if (s == null) return [];
  try {
    return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  } catch (_) {
    return [];
  }
}

Future<void> saveSolar(List<Map<String, dynamic>> l) => prefs.setString('solar_st', jsonEncode(l));

Future<Map<String, String>?> stationDlg(BuildContext c, {Map<String, dynamic>? init}) async {
  final n = TextEditingController(text: '${init?['name'] ?? ''}');
  final loc = TextEditingController(text: '${init?['loc'] ?? ''}');
  final kw = TextEditingController(text: '${init?['kw'] ?? ''}');
  final note = TextEditingController(text: '${init?['note'] ?? ''}');
  final ok = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: Text(init == null ? 'محطة جديدة' : 'تعديل بيانات المحطة'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: dec('اسم المحطة / المدرسة')),
          const SizedBox(height: 8),
          TextField(controller: loc, decoration: dec('الموقع')),
          const SizedBox(height: 8),
          TextField(controller: kw, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: dec('القدرة (kWp)')),
          const SizedBox(height: 8),
          TextField(controller: note, maxLines: 3, decoration: dec('ملاحظات')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
      ],
    ),
  );
  if (ok != true || n.text.trim().isEmpty) return null;
  return {'name': n.text.trim(), 'loc': loc.text.trim(), 'kw': dg(kw.text.trim()), 'note': note.text.trim()};
}

class SolarFilesScr extends StatefulWidget {
  const SolarFilesScr({super.key});
  @override
  State<SolarFilesScr> createState() => _SolarFilesS();
}

class _SolarFilesS extends State<SolarFilesScr> {
  List<Map<String, dynamic>> items = loadSolar();

  Future<void> _add() async {
    final r = await stationDlg(context);
    if (r == null) return;
    items.add({...r, 'files': <Map<String, dynamic>>[]});
    await saveSolar(items);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        floatingActionButton: FloatingActionButton.extended(onPressed: _add, backgroundColor: kYel, foregroundColor: kInk, icon: const Icon(Icons.add), label: const Text('محطة جديدة')),
        body: Column(children: [
          Hdr('ملفات المحطات', items.isEmpty ? 'لسه مفيش محطات' : '${items.length} محطة', Icons.folder_open_outlined),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('اضغط «محطة جديدة» وسجّل بيانات المحطة، وبعدين ضيف ملفاتها.', textAlign: TextAlign.center, style: TextStyle(color: kMute, height: 1.8))))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final e = items[i];
                      final fl = (e['files'] as List?)?.length ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => SolarStationScr(i))).then((_) { if (mounted) setState(() => items = loadSolar()); }),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${e['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
                                    const SizedBox(height: 3),
                                    Text('${'${e['kw'] ?? ''}'.isEmpty ? '' : '${e['kw']} kWp • '}${'${e['loc'] ?? ''}'.isEmpty ? '' : '${e['loc']} • '}$fl ملف', style: const TextStyle(color: kMute, fontSize: 13)),
                                  ]),
                                ),
                                const Icon(Icons.chevron_left, color: kInk),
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

class SolarStationScr extends StatefulWidget {
  final int i;
  const SolarStationScr(this.i, {super.key});
  @override
  State<SolarStationScr> createState() => _SolarStationS();
}

class _SolarStationS extends State<SolarStationScr> {
  List<Map<String, dynamic>> all = loadSolar();
  Map<String, dynamic> get e => all[widget.i];
  List<Map<String, dynamic>> get files => ((e['files'] as List?) ?? []).map((x) => Map<String, dynamic>.from(x)).toList();

  Future<void> _save() async {
    await saveSolar(all);
    if (mounted) setState(() {});
  }

  Future<void> _addFiles() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null) return;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/solar');
    await dir.create(recursive: true);
    final l = files;
    for (final f in r.files) {
      if (f.path == null) continue;
      final to = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_${f.name}';
      await File(f.path!).copy(to);
      l.add({'name': f.name, 'path': to, 'date': today()});
    }
    e['files'] = l;
    await _save();
  }

  @override
  Widget build(BuildContext c) {
    final fl = files;
    return Scaffold(
      backgroundColor: kPaper,
      floatingActionButton: FloatingActionButton.extended(onPressed: _addFiles, backgroundColor: kYel, foregroundColor: kInk, icon: const Icon(Icons.attach_file), label: const Text('إضافة ملفات')),
      body: Column(children: [
        Hdr('${e['name']}', '${'${e['kw'] ?? ''}'.isEmpty ? '' : '${e['kw']} kWp'}${'${e['loc'] ?? ''}'.isEmpty ? '' : ' • ${e['loc']}'}', Icons.wb_sunny_outlined),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 90), children: [
            if ('${e['note'] ?? ''}'.isNotEmpty) Container(padding: const EdgeInsets.all(14), margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)), child: Text('${e['note']}', style: const TextStyle(height: 1.7, color: kInk))),
            Row(children: [
              TextButton.icon(
                onPressed: () async {
                  final r = await stationDlg(c, init: e);
                  if (r == null) return;
                  e.addAll(r);
                  await _save();
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('تعديل البيانات'),
              ),
              TextButton.icon(
                onPressed: () async {
                  if (!await confirm(c, 'تحذف المحطة وملفاتها؟')) return;
                  for (final f in fl) {
                    try { File('${f['path']}').deleteSync(); } catch (_) {}
                  }
                  all.removeAt(widget.i);
                  await saveSolar(all);
                  if (mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text('حذف المحطة', style: TextStyle(color: Colors.red)),
              ),
            ]),
            if (fl.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('مفيش ملفات لسه.', textAlign: TextAlign.center, style: TextStyle(color: kMute))),
            for (var k = 0; k < fl.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kLine)),
                  child: ListTile(
                    leading: const Icon(Icons.insert_drive_file_outlined, color: kInk),
                    title: Text('${fl[k]['name']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${fl[k]['date'] ?? ''}'),
                    onTap: () => openAnyFile(c, '${fl[k]['path']}', '${fl[k]['name']}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await confirm(c, 'تحذف الملف؟')) return;
                        try { File('${fl[k]['path']}').deleteSync(); } catch (_) {}
                        final l = files..removeAt(k);
                        e['files'] = l;
                        await _save();
                      },
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
