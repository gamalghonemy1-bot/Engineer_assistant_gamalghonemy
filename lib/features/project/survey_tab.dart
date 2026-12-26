part of '../../main.dart';

const exs = ['جاري 1', 'جاري 2', 'شبه ختامي', 'ختامي'];

class BoqTab extends StatefulWidget {
  final Proj p;
  const BoqTab(this.p, {super.key});
  @override
  State<BoqTab> createState() => _BoqS();
}

class _BoqS extends State<BoqTab> {
  final fl = TextEditingController(), spc = TextEditingController(), d = TextEditingController();
  final u = TextEditingController(), q = TextEditingController(), eng = TextEditingController();
  String kind = 'مقاس';
  int ex = 0;
  List<Map<String, dynamic>> rows = [];
  final dic = Dictator();
  String? on;

  @override
  void dispose() {
    dic.stop();
    super.dispose();
  }
  bool auto = false;
  Uint8List? sig;
  String get key => 'boq_${widget.p.id}_$ex';

  @override
  void initState() {
    super.initState();
    load();
    eng.text = prefs.getString('eng_name') ?? '';
    final s = prefs.getString('eng_sig');
    if (s != null) sig = base64Decode(s);
  }

  void load() {
    final j = prefs.getString(key);
    rows = j == null ? [] : (jsonDecode(j) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  void save() => prefs.setString(key, jsonEncode(rows));

  void add() {
    final n = num.tryParse(dg(q.text));
    if (d.text.trim().isEmpty || n == null) { snack(context, 'اكتب البند والكمية'); return; }
    setState(() {
      rows.add({'fl': fl.text.trim(), 'sp': spc.text.trim(), 'd': d.text.trim(), 'u': u.text.trim(), 'q': n, 'k': kind, 'dt': today()});
      d.clear(); u.clear(); q.clear();
    });
    save();
  }

  void onItem(String t) {
    final r = parseItem(t);
    setState(() {
      d.text = r['d'];
      if (r['q'] != null) { u.text = r['u']; q.text = fmt(r['q']); }
    });
    if (r['q'] == null) {
      snack(context, 'قول كلمة "بالعدد" وبعدها الكمية');
    } else if (auto) {
      add();
    }
  }

  Future<void> mic(String tag, void Function(String) cb) async {
    if (on != null) {
      final was = on;
      await dic.stop();
      if (mounted) setState(() => on = null);
      if (was == tag) return;
    }
    setState(() => on = tag);
    final ok = await dic.start((t) {
      cb(t);
      dic.stop();
      if (mounted) setState(() => on = null);
    }, changed: () {
      if (mounted) setState(() { if (!dic.active) on = null; });
    });
    if (!ok && mounted) {
      setState(() => on = null);
      snack(context, dic.err.isEmpty ? 'الميكروفون غير متاح' : dic.err);
    }
  }

  Widget micBtn(String tag, void Function(String) cb) => IconButton(
      onPressed: () => mic(tag, cb), icon: Icon(on == tag ? Icons.stop_circle : Icons.mic, color: on == tag ? Colors.red : null));

  Future<Uint8List> _pdf() => buildPdf(widget.p, exs[ex], rows, sig, eng.text.trim());

  bool _empty() {
    if (rows.isEmpty) { snack(context, 'لا توجد بنود في هذا المستخلص'); return true; }
    return false;
  }

  Future<void> printIt() async {
    if (_empty()) return;
    await Printing.layoutPdf(onLayout: (_) => _pdf(), name: 'hasr_${widget.p.id}_${ex + 1}');
  }

  Future<void> sharePdf() async {
    if (_empty()) return;
    await Printing.sharePdf(bytes: await _pdf(), filename: 'hasr_${widget.p.id}_${ex + 1}.pdf');
  }

  Future<void> xlsx() async {
    if (_empty()) return;
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/hasr_${widget.p.id}_${ex + 1}.xlsx');
    await f.writeAsBytes(buildXlsx(widget.p, exs[ex], rows, eng.text.trim()));
    await Share.shareXFiles([XFile(f.path)], text: 'حصر ${widget.p.name} - ${exs[ex]}');
  }

  Future<void> sign() async {
    final b = await Navigator.push<Uint8List>(context, MaterialPageRoute(builder: (_) => const SigScreen()));
    if (b != null) {
      prefs.setString('eng_sig', base64Encode(b));
      setState(() => sig = b);
    }
  }

  @override
  Widget build(BuildContext c) {
    final run = <String, num>{};
    final cum = <num>[];
    for (final r in rows) {
      final k = '${r['d']}|${r['u']}';
      run[k] = (run[k] ?? 0) + (r['q'] as num);
      cum.add(run[k]!);
    }
    final tot = totals(rows);
    return ListView(padding: const EdgeInsets.all(14), children: [
      DropdownButtonFormField<int>(
        value: ex,
        decoration: dec('نوع المستخلص'),
        items: [for (var i = 0; i < exs.length; i++) DropdownMenuItem(value: i, child: Text(exs[i]))],
        onChanged: (v) => setState(() { ex = v!; load(); }),
      ),
      const SizedBox(height: 10),
      if (on != null) Text('🎤 ${dic.partial.isEmpty ? 'اتكلم…' : dic.partial}', style: const TextStyle(color: Colors.red)),
      Row(children: [Expanded(child: TextField(controller: fl, decoration: dec('الدور'))), micBtn('fl', (t) => setState(() => fl.text = t.trim()))]),
      const SizedBox(height: 8),
      Row(children: [Expanded(child: TextField(controller: spc, decoration: dec('الفراغ'))), micBtn('sp', (t) => setState(() => spc.text = t.trim()))]),
      const SizedBox(height: 8),
      const Text('قول اسم البند ثم "بالعدد" ثم الكمية. مثال: نقطة إنارة بالعدد 12', style: TextStyle(color: Colors.grey)),
      Row(children: [Expanded(child: TextField(controller: d, decoration: dec('البند'))), micBtn('d', onItem)]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(controller: u, decoration: dec('الوحدة'))),
        const SizedBox(width: 8),
        Expanded(child: TextField(controller: q, keyboardType: TextInputType.number, decoration: dec('الكمية'))),
      ]),
      Row(children: [
        DropdownButton<String>(value: kind, items: ['مقاس', 'تقديري'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setState(() => kind = v!)),
        const Spacer(),
        FilledButton(onPressed: add, child: const Text('إضافة')),
      ]),
      SwitchListTile(dense: true, title: const Text('إضافة تلقائية بعد الصوت'), value: auto, onChanged: (v) => setState(() => auto = v)),
      const Divider(),
      Text('بنود المستخلص (${rows.length})', style: bold),
      for (var i = 0; i < rows.length; i++)
        ListTile(
          dense: true,
          title: Text('${rows[i]['d']}'),
          subtitle: Text('${rows[i]['fl']} • ${rows[i]['sp']}\n${fmt(rows[i]['q'])} ${rows[i]['u']} • إجمالي البند حتى الآن: ${fmt(cum[i])} • ${rows[i]['k']}'),
          isThreeLine: true,
          trailing: IconButton(icon: const Icon(Icons.close), onPressed: () { setState(() => rows.removeAt(i)); save(); }),
        ),
      if (tot.isNotEmpty) ...[
        const Divider(),
        const Text('الإجمالي', style: bold),
        for (final t in tot)
          ListTile(dense: true, title: Text('${t[0]}'), trailing: Text('${fmt(t[2] as num)} ${t[1]}', style: bold)),
      ],
      const Divider(),
      TextField(controller: eng, onChanged: (v) => prefs.setString('eng_name', v), decoration: dec('اسم مهندس الكهرباء (للتوقيع)')),
      const SizedBox(height: 8),
      Row(children: [
        OutlinedButton.icon(onPressed: sign, icon: const Icon(Icons.draw), label: Text(sig == null ? 'توقيع إلكتروني' : 'تغيير التوقيع')),
        const SizedBox(width: 12),
        if (sig != null) Image.memory(sig!, height: 48),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(onPressed: printIt, icon: const Icon(Icons.print), label: const Text('طباعة')),
        OutlinedButton.icon(onPressed: sharePdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('PDF')),
        OutlinedButton.icon(onPressed: xlsx, icon: const Icon(Icons.table_chart), label: const Text('Excel')),
      ]),
    ]);
  }
}

List<List<dynamic>> totals(List<Map<String, dynamic>> rows) {
  final m = <String, List<dynamic>>{};
  for (final r in rows) {
    final k = '${r['d']}|${r['u']}';
    final e = m.putIfAbsent(k, () => [r['d'], r['u'], 0.0]);
    e[2] = (e[2] as num) + (r['q'] as num);
  }
  return m.values.toList();
}

final Map<String, num> _words = {
  for (final e in {
    'صفر': 0, 'واحد': 1, 'واحدة': 1, 'اتنين': 2, 'اثنين': 2, 'اثنان': 2, 'تلاتة': 3, 'ثلاثة': 3, 'تلات': 3, 'اربعة': 4, 'أربعة': 4, 'اربع': 4,
    'خمسة': 5, 'خمس': 5, 'ستة': 6, 'ست': 6, 'سبعة': 7, 'سبع': 7, 'تمانية': 8, 'ثمانية': 8, 'تمان': 8, 'تسعة': 9, 'تسع': 9, 'عشرة': 10, 'عشر': 10,
    'احداشر': 11, 'حداشر': 11, 'اتناشر': 12, 'اثناعشر': 12, 'تلتاشر': 13, 'اربعتاشر': 14, 'خمستاشر': 15, 'ستاشر': 16, 'سبعتاشر': 17, 'تمنتاشر': 18, 'تسعتاشر': 19,
    'عشرين': 20, 'عشرون': 20, 'تلاتين': 30, 'ثلاثين': 30, 'اربعين': 40, 'أربعين': 40, 'خمسين': 50, 'ستين': 60, 'سبعين': 70, 'تمانين': 80, 'ثمانين': 80, 'تسعين': 90,
    'ميه': 100, 'مية': 100, 'مائة': 100, 'ميت': 100, 'ميتين': 200, 'مئتين': 200, 'مائتين': 200, 'تلتمية': 300, 'ثلاثمائة': 300, 'ربعمية': 400, 'اربعمائة': 400,
    'خمسمية': 500, 'خمسمائة': 500, 'ستمية': 600, 'ستمائة': 600, 'سبعمية': 700, 'سبعمائة': 700, 'تمنمية': 800, 'ثمانمائة': 800, 'تسعمية': 900, 'تسعمائة': 900,
    'الف': 1000, 'ألف': 1000, 'الفين': 2000, 'ألفين': 2000,
  }.entries)
    nz(e.key): e.value,
};

num? spokenNum(String s) {
  num sum = 0;
  var got = false;
  for (final w in s.split(RegExp(r'\s+')).where((e) => e.isNotEmpty)) {
    final n = num.tryParse(w);
    if (n != null) { sum += n; got = true; continue; }
    var x = nz(w);
    if (!_words.containsKey(x) && x.startsWith('و') && _words.containsKey(x.substring(1))) x = x.substring(1);
    final v = _words[x];
    if (v == null) { if (got) break; continue; }
    sum += v;
    got = true;
  }
  return got ? sum : null;
}

Map<String, dynamic> parseItem(String raw) {
  final t = dg(raw);
  const keys = {'بالعدد': 'عدد', 'بالمتر الطولي': 'م.ط', 'بالمتر': 'متر', 'بالمجموعة': 'مجموعة', 'بالطقم': 'طقم'};
  var at = -1;
  var kw = '';
  for (final e in keys.entries) {
    final i = t.indexOf(e.key);
    if (i >= 0 && (at < 0 || i < at || (i == at && e.key.length > kw.length))) { at = i; kw = e.key; }
  }
  if (at < 0) return {'d': t.trim(), 'u': '', 'q': null};
  return {'d': t.substring(0, at).trim(), 'u': keys[kw]!, 'q': spokenNum(t.substring(at + kw.length).trim())};
}

String today() {
  final d = DateTime.now();
  return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
}
