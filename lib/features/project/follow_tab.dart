part of 'main.dart';

class FollowTab extends StatefulWidget {
  final Proj p;
  const FollowTab(this.p, {super.key});
  @override
  State<FollowTab> createState() => _FollowS();
}

class _FollowS extends State<FollowTab> {
  int sec = 0;
  @override
  Widget build(BuildContext c) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('توزيع الشغل'), icon: Icon(Icons.groups)),
              ButtonSegment(value: 1, label: Text('مرور'), icon: Icon(Icons.fact_check)),
            ],
            selected: {sec},
            onSelectionChanged: (s) => setState(() => sec = s.first),
          ),
        ),
        Expanded(child: IndexedStack(index: sec, children: [WorkView(widget.p), VisitsView(widget.p)])),
      ]);
}

class WorkView extends StatefulWidget {
  final Proj p;
  const WorkView(this.p, {super.key});
  @override
  State<WorkView> createState() => _WorkS();
}

class _WorkS extends State<WorkView> {
  List<String> pts = [], imgs = [];
  final add = TextEditingController();
  final dic = Dictator();
  String get kp => 'work_${widget.p.id}';
  String get ki => 'workimg_${widget.p.id}';

  @override
  void initState() {
    super.initState();
    pts = prefs.getStringList(kp) ?? [];
    imgs = prefs.getStringList(ki) ?? [];
  }

  @override
  void dispose() {
    dic.stop();
    super.dispose();
  }

  void save() {
    prefs.setStringList(kp, pts);
    prefs.setStringList(ki, imgs);
  }

  void addPts(Iterable<String> l) {
    setState(() => pts.addAll(l.where((e) => e.trim().isNotEmpty)));
    save();
  }

  Future<void> dictate() async {
    if (dic.active) { await dic.stop(); return; }
    final ok = await dic.start((t) { if (mounted) addPts(splitPoints(t)); }, continuous: true, changed: () { if (mounted) setState(() {}); });
    if (!ok && mounted) snack(context, 'الميكروفون غير متاح');
  }

  Future<void> micOne() async {
    if (dic.active) { await dic.stop(); return; }
    final ok = await dic.start((t) { if (mounted) setState(() => add.text = add.text.isEmpty ? t : '${add.text} $t'); }, continuous: true, changed: () { if (mounted) setState(() {}); });
    if (!ok && mounted) snack(context, 'الميكروفون غير متاح');
  }

  Future<void> addImg() async {
    final path = await pickPhoto(context, widget.p.id);
    if (path != null) { setState(() => imgs.add(path)); save(); }
  }

  Future<void> pasteText() async {
    final t = await askText(context, 'الصق النص (كل سطر نقطة)', lines: 8);
    if (t != null) addPts(cleanLines(t));
  }

  Future<void> importTxt() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = r?.files.single.path;
    if (path == null) return;
    try {
      addPts(cleanLines(await File(path).readAsString()));
    } catch (_) {
      if (mounted) snack(context, 'الملف غير نصي');
    }
  }

  Future<void> edit(int i) async {
    final t = await askText(context, 'تعديل النقطة', init: pts[i], lines: 3);
    if (t != null && t.trim().isNotEmpty) { setState(() => pts[i] = t.trim()); save(); }
  }

  @override
  Widget build(BuildContext c) {
    final on = dic.active;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: addImg, icon: const Icon(Icons.image), label: const Text('استيراد صورة')),
        FilledButton.icon(
          onPressed: dictate,
          style: on ? FilledButton.styleFrom(backgroundColor: Colors.red) : null,
          icon: Icon(on ? Icons.stop : Icons.mic),
          label: Text(on ? 'إيقاف التسجيل' : 'تسجيل صوتي'),
        ),
        OutlinedButton.icon(onPressed: pasteText, icon: const Icon(Icons.paste), label: const Text('لصق نص')),
        OutlinedButton.icon(onPressed: importTxt, icon: const Icon(Icons.description), label: const Text('ملف نصي')),
      ]),
      if (on) Padding(padding: const EdgeInsets.only(top: 8), child: Text('🎤 ${dic.partial.isEmpty ? 'بسمعك... كل جملة بتبقى نقطة، أو قول نقطة جديدة بين النقاط' : dic.partial}', style: const TextStyle(color: Colors.red))),
      if (imgs.isNotEmpty) ...[
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < imgs.length; i++)
              Stack(children: [
                thumb(c, imgs[i], 'صورة ${i + 1}'),
                Positioned(top: 0, left: 0, child: InkWell(onTap: () { setState(() => imgs.removeAt(i)); save(); }, child: const Icon(Icons.cancel, color: Colors.red, size: 22))),
              ]),
          ]),
        ),
        const Text('الصورة للرجوع إليها. اكتب نقطها بالصوت أو الصق نصها.', style: TextStyle(color: Colors.grey, fontSize: 12)),
      ],
      const Divider(),
      Text('توزيع الشغل (${pts.length})', style: bold),
      for (var i = 0; i < pts.length; i++)
        ListTile(
          dense: true,
          leading: CircleAvatar(radius: 13, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
          title: Text(pts[i]),
          onTap: () => edit(i),
          trailing: IconButton(icon: const Icon(Icons.close), onPressed: () { setState(() => pts.removeAt(i)); save(); }),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(controller: add, decoration: dec('نقطة جديدة'))),
        IconButton(onPressed: micOne, icon: const Icon(Icons.mic)),
        FilledButton(onPressed: () { if (add.text.trim().isNotEmpty) { addPts([add.text.trim()]); add.clear(); } }, child: const Text('إضافة')),
      ]),
    ]);
  }
}

class VisitsView extends StatefulWidget {
  final Proj p;
  const VisitsView(this.p, {super.key});
  @override
  State<VisitsView> createState() => _VisitsS();
}

class _VisitsS extends State<VisitsView> {
  List<Map<String, dynamic>> vs = [];
  String get k => 'visits_${widget.p.id}';

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() {
    final j = prefs.getString(k);
    vs = j == null ? [] : (jsonDecode(j) as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> open(int i) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => VisitScreen(widget.p, i)));
    if (mounted) setState(load);
  }

  Future<void> newVisit() async {
    final work = prefs.getStringList('work_${widget.p.id}') ?? [];
    final prev = vs.isEmpty ? <dynamic>[] : (vs.first['notes'] as List);
    final v = <String, dynamic>{
      'date': today(),
      'dist': [for (final t in work) {'t': t, 's': null}],
      'notes': [
        for (final n in prev)
          if (n['s'] != true) {'t': n['t'], 's': null, 'b': imgList(n['b']), 'a': <String>[], 'c': true},
      ],
    };
    vs.insert(0, v);
    prefs.setString(k, jsonEncode(vs));
    await open(0);
  }

  @override
  Widget build(BuildContext c) => ListView(padding: const EdgeInsets.all(14), children: [
        FilledButton.icon(onPressed: newVisit, icon: const Icon(Icons.add), label: const Text('مرور جديد')),
        const SizedBox(height: 8),
        if (vs.isEmpty) const Text('لا توجد مرورات بعد.', style: TextStyle(color: Colors.grey)),
        for (var i = 0; i < vs.length; i++)
          Builder(builder: (_) {
            final all = [...(vs[i]['dist'] as List), ...(vs[i]['notes'] as List)];
            final ok = all.where((e) => e['s'] == true).length;
            final no = all.where((e) => e['s'] == false).length;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.event_note),
                title: Text('مرور ${vs[i]['date']}', style: bold),
                subtitle: Text('✓ $ok   ✗ $no   لم يُراجع ${all.length - ok - no}'),
                onTap: () => open(i),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await confirm(context, 'حذف هذا المرور؟')) {
                      setState(() => vs.removeAt(i));
                      prefs.setString(k, jsonEncode(vs));
                    }
                  },
                ),
              ),
            );
          }),
      ]);
}

class VisitScreen extends StatefulWidget {
  final Proj p;
  final int i;
  const VisitScreen(this.p, this.i, {super.key});
  @override
  State<VisitScreen> createState() => _VisitS();
}

class _VisitS extends State<VisitScreen> {
  List<Map<String, dynamic>> vs = [];
  late Map<String, dynamic> v;
  final nt = TextEditingController();
  final dic = Dictator();
  String get k => 'visits_${widget.p.id}';
  List get dist => v['dist'] as List;
  List get notes => v['notes'] as List;

  @override
  void initState() {
    super.initState();
    vs = (jsonDecode(prefs.getString(k) ?? '[]') as List).map((e) => Map<String, dynamic>.from(e)).toList();
    v = vs[widget.i];
  }

  @override
  void dispose() {
    dic.stop();
    super.dispose();
  }

  void save() => prefs.setString(k, jsonEncode(vs));

  Future<void> pickDate() async {
    final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (d != null) { setState(() => v['date'] = fd(d)); save(); }
  }

  Future<void> photo(Map n, String key) async {
    final path = await pickPhoto(context, widget.p.id);
    if (path != null) {
      setState(() {
        final l = imgList(n[key]);
        l.add(path);
        n[key] = l;
      });
      save();
    }
  }

  Future<void> editNote(Map n) async {
    final c = TextEditingController(text: '${n['t']}');
    final old = (n['h'] as List?) ?? [];
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الملحوظة'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: c, maxLines: null, decoration: dec('نص الملحوظة')),
            if (old.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 12), child: Text('النسخ السابقة (اضغط للاسترجاع)', style: bold)),
            for (final h in old.reversed) ListTile(title: Text('${h['t']}'), subtitle: Text('${h['d']}'), onTap: () => c.text = '${h['t']}'),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    if (!mounted || t == null || t.isEmpty || t == n['t']) return;
    setState(() {
      n['h'] = [...old, {'t': n['t'], 'd': today()}];
      n['t'] = t;
    });
    save();
  }

  Future<void> moveImg(Map n, String key, String path) async {
    final others = notes.where((x) => !identical(x, n)).toList();
    if (others.isEmpty) {
      snack(context, 'مفيش ملحوظة تانية في المرور ده');
      return;
    }
    final to = await showDialog<Map>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('انقل الصورة إلى'),
        children: [for (final x in others) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, x as Map), child: Text('${x['t']}'))],
      ),
    );
    if (!mounted || to == null) return;
    setState(() {
      n[key] = imgList(n[key])..remove(path);
      to[key] = imgList(to[key])..add(path);
    });
    save();
  }

  Future<void> viewImg(Map n, String key, String path) async {
    final act = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: InteractiveViewer(child: Image.file(File(path), errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(30), child: Icon(Icons.broken_image, size: 60))))),
          Wrap(alignment: WrapAlignment.center, children: [
            TextButton.icon(onPressed: () => Navigator.pop(ctx, 'del'), icon: const Icon(Icons.delete_outline), label: const Text('حذف')),
            TextButton.icon(onPressed: () => Navigator.pop(ctx, 'move'), icon: const Icon(Icons.drive_file_move_outline), label: const Text('نقل')),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ]),
        ]),
      ),
    );
    if (!mounted) return;
    if (act == 'move') await moveImg(n, key, path);
    if (act == 'del') {
      setState(() {
        final l = imgList(n[key]);
        l.remove(path);
        n[key] = l;
      });
      save();
    }
  }

  Widget vthumb(Map n, String key, String path, String label) => Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 6),
        child: Column(children: [
          InkWell(
            onTap: () => viewImg(n, key, path),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(File(path), width: 90, height: 90, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(width: 90, height: 90, child: Icon(Icons.broken_image))),
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12)),
        ]),
      );

  Future<void> exportPdf(bool images, bool share) async {
    try {
      final bytes = await buildVisitPdf(widget.p, v, images);
      final name = 'visit_${widget.p.id}_${'${v['date']}'.replaceAll('/', '-')}${images ? '' : '_text'}';
      if (share) {
        await Printing.sharePdf(bytes: bytes, filename: '$name.pdf');
      } else {
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
      }
    } catch (e) {
      if (mounted) snack(context, 'تعذر إنشاء PDF: $e');
    }
  }

  Future<void> exportMenu() async {
    final r = await showModalBottomSheet<int>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.share), title: const Text('إرسال PDF بالصور'), onTap: () => Navigator.pop(context, 1)),
          ListTile(leading: const Icon(Icons.share_outlined), title: const Text('إرسال PDF بدون صور (أخف)'), onTap: () => Navigator.pop(context, 2)),
          ListTile(leading: const Icon(Icons.print), title: const Text('طباعة بالصور'), onTap: () => Navigator.pop(context, 3)),
          ListTile(leading: const Icon(Icons.print_outlined), title: const Text('طباعة بدون صور'), onTap: () => Navigator.pop(context, 4)),
        ]),
      ),
    );
    if (r == null) return;
    await exportPdf(r == 1 || r == 3, r <= 2);
  }

  Future<void> mic() async {
    if (dic.active) { await dic.stop(); return; }
    final ok = await dic.start((t) { if (mounted) setState(() => nt.text = nt.text.isEmpty ? t : '${nt.text} $t'); }, continuous: true, changed: () { if (mounted) setState(() {}); });
    if (!ok && mounted) snack(context, 'الميكروفون غير متاح');
  }

  void addNote() {
    if (nt.text.trim().isEmpty) return;
    setState(() {
      notes.add({'t': nt.text.trim(), 's': null, 'b': null, 'a': null, 'c': false});
      nt.clear();
    });
    save();
  }

  Widget title(String t) => Padding(padding: const EdgeInsets.only(top: 16, bottom: 6), child: Text(t, style: bold));

  Widget distItem(Map d) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${d['t']}', style: const TextStyle(fontSize: 15)),
            const SizedBox(height: 8),
            statusBox(d['s'] as bool?, (s) { setState(() => d['s'] = s); save(); }),
          ]),
        ),
      );

  Widget noteCard(Map n, bool review) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text('${n['t']}', style: const TextStyle(fontSize: 15))),
              IconButton(icon: const Icon(Icons.edit, size: 20), tooltip: 'تعديل', onPressed: () => editNote(n)),
            ]),
            if (imgList(n['b']).isNotEmpty || imgList(n['a']).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(children: [
                  for (final x in imgList(n['b'])) vthumb(n, 'b', x, 'قبل'),
                  for (final x in imgList(n['a'])) vthumb(n, 'a', x, 'بعد'),
                ]),
              ),
            Wrap(spacing: 4, children: [
              TextButton.icon(onPressed: () => photo(n, 'b'), icon: const Icon(Icons.add_a_photo, size: 18), label: Text(imgList(n['b']).isEmpty ? 'صورة قبل' : '+ صورة قبل')),
              if (review) TextButton.icon(onPressed: () => photo(n, 'a'), icon: const Icon(Icons.add_a_photo_outlined, size: 18), label: Text(imgList(n['a']).isEmpty ? 'صورة بعد' : '+ صورة بعد')),
            ]),
            Row(children: [
              if (review) statusBox(n['s'] as bool?, (s) { setState(() => n['s'] = s); save(); }),
              const Spacer(),
              if (!review) IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { setState(() => notes.remove(n)); save(); }),
            ]),
          ]),
        ),
      );

  @override
  Widget build(BuildContext c) {
    final carried = notes.where((n) => n['c'] == true).toList();
    final fresh = notes.where((n) => n['c'] != true).toList();
    return Scaffold(
      appBar: AppBar(title: Text('مرور ${v['date']}'), actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), tooltip: 'ملخص المرور PDF', onPressed: exportMenu)]),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        ListTile(leading: const Icon(Icons.event), title: Text('التاريخ: ${v['date']}'), trailing: const Icon(Icons.edit), onTap: pickDate),
        title('مراجعة توزيع الشغل'),
        if (dist.isEmpty) const Text('أضف نقاط توزيع الشغل من تبويب "توزيع الشغل" قبل بدء المرور.', style: TextStyle(color: Colors.grey)),
        for (final d in dist) distItem(d),
        title('ملاحظات الزيارة السابقة'),
        if (carried.isEmpty) const Text('لا توجد ملاحظات مرحّلة.', style: TextStyle(color: Colors.grey)),
        for (final n in carried) noteCard(n, true),
        title('ملاحظات جديدة'),
        for (final n in fresh) noteCard(n, false),
        const SizedBox(height: 8),
        if (dic.active) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('🎤 ${dic.partial.isEmpty ? 'اتكلم… (اضغط ⏹ لما تخلص)' : dic.partial}', style: const TextStyle(color: Colors.red))),
        Row(children: [
          Expanded(child: TextField(controller: nt, decoration: dec('ملحوظة جديدة'))),
          IconButton(onPressed: mic, icon: Icon(dic.active ? Icons.stop_circle : Icons.mic, color: dic.active ? Colors.red : null)),
          FilledButton(onPressed: addNote, child: const Text('إضافة')),
        ]),
        const SizedBox(height: 30),
      ]),
    );
  }
}
