part of '../../main.dart';

class BoqViewScreen extends StatelessWidget {
  final Proj p;
  const BoqViewScreen(this.p, {super.key});
  @override
  Widget build(BuildContext c) {
    final rows = mergeBoq(p);
    return Scaffold(
      appBar: AppBar(title: const Text('المقايسة المدمجة')),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        for (final r in rows)
          Card(
            child: ListTile(
              title: Text(('${r['no']}'.isEmpty ? '' : '${r['no']} - ') + '${r['d']}', style: _hs),
              subtitle: Text('${fmt(r['q'] as num)} ${r['u']}${r['k'] == 'أصلي' || r['new'] == true ? '' : '  (الأصلي ${fmt(r['orig'] as num)})'}${r['pr'] == null ? '' : '  •  السعر ${nf(r['pr'])}'}'),
              trailing: Chip(label: Text('${r['tag']}', style: const TextStyle(fontSize: 11, color: Colors.white)), backgroundColor: tagColor('${r['k']}'), visualDensity: VisualDensity.compact),
            ),
          ),
        if (rows.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('لا توجد بنود مقايسة بعد.')),
      ]),
    );
  }
}

class DocsTab extends StatefulWidget {
  final Proj p;
  const DocsTab(this.p, {super.key});
  @override
  State<DocsTab> createState() => _DocsS();
}

class _DocsS extends State<DocsTab> {
  List<Map<String, dynamic>> docs = [];
  String f = 'الكل';

  @override
  void initState() {
    super.initState();
    docs = loadList(widget.p, 'docs');
  }

  void save() => saveList(widget.p, 'docs', docs);

  Future<void> add() async {
    final opts = [['رسومات', ''], ['مقايسة', ''], ['مذكرة استحداث', 'استحداث'], ['مذكرة استحداث', 'تجاوز'], ['مذكرة استحداث', 'إلغاء']];
    final kind = await showModalBottomSheet<List<String>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(12), child: Text('نوع المستند', style: bold)),
          for (final o in opts) ListTile(title: Text(o[1].isEmpty ? o[0] : '${o[0]} — ${o[1]}'), onTap: () => Navigator.pop(ctx, o)),
        ]),
      ),
    );
    if (kind == null) return;
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null) return;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/p_${widget.p.id}/docs')..createSync(recursive: true);
    final pdfNames = <String>[];
    for (final x in r.files) {
      if (x.path == null) continue;
      final to = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_${x.name}';
      await File(x.path!).copy(to);
      final d = <String, dynamic>{'cat': kind[0], 'sub': kind[1], 'name': x.name, 'path': to, 'date': today()};
      docs.add(d);
      save();
      if (canImport(d)) {
        await importDoc(d);
      } else if (ext(d) == 'pdf' && (kind[0] == 'مقايسة' || kind[0] == 'مذكرة استحداث')) {
        pdfNames.add(x.name);
      }
    }
    save();
    if (mounted) setState(() {});
    if (pdfNames.isNotEmpty && mounted) {
      await msg(context, 'الملف PDF اتحفظ وبيتفتح للعرض، لكن التطبيق ما بيقراش بنوده (مفيش ذكاء اصطناعي جواه). ابعت الـ PDF لـ Claude في المحادثة وهيرجّعلك ملف JSON، ارفعه هنا بنفس النوع وهتتدمج البنود تلقائيًا.');
    }
  }

  String ext(Map<String, dynamic> d) => '${d['path']}'.split('.').last.toLowerCase();

  bool canImport(Map<String, dynamic> d) => (ext(d) == 'xlsx' || ext(d) == 'json') && (d['cat'] == 'مقايسة' || d['cat'] == 'مذكرة استحداث');

  Future<void> open(Map<String, dynamic> d) async {
    final path = '${d['path']}';
    if (!File(path).existsSync()) { snack(context, 'الملف غير موجود'); return; }
    final e = ext(d);
    final name = '${d['name']}';
    if (e == 'pdf') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => PdfViewScreen(path, name)));
    } else if (e == 'dxf') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => DxfViewScreen(path, name)));
    } else if (['jpg', 'jpeg', 'png', 'webp'].contains(e)) {
      await showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.file(File(path)))));
    } else if (e == 'dwg') {
      await msg(context, 'ملف DWG صيغة مغلقة من AutoCAD ومش بيتعرض جوه التطبيق. احفظه من AutoCAD بصيغة PDF أو DXF وارفعه، وهيتعرض مضبوط.');
    } else {
      await Share.shareXFiles([XFile(path)]);
    }
  }

  Future<void> importDoc(Map<String, dynamic> d) async {
    final path = '${d['path']}';
    try {
      List<Map<String, dynamic>> items;
      if (ext(d) == 'xlsx') {
        items = tableToItems(await readXlsx(path));
      } else {
        items = (jsonDecode(await File(path).readAsString()) as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
      items = items.where((e) => '${e['d'] ?? ''}'.isNotEmpty && e['q'] is num).toList();
      if (items.isEmpty) throw 'empty';
      final isMemo = d['cat'] == 'مذكرة استحداث';
      final key = isMemo ? 'memo' : 'bq';
      final l = loadList(widget.p, key)..removeWhere((e) => e['doc'] == path);
      for (final it in items) {
        final m = Map<String, dynamic>.from(it);
        m['doc'] = path;
        if (isMemo) m['k'] = memoKind('${it['k'] ?? ''}', '${d['sub']}');
        l.add(m);
      }
      saveList(widget.p, key, l);
      if (mounted) { setState(() {}); snack(context, 'تم استيراد ${items.length} بند في ${isMemo ? 'مذكرة ${d['sub']}' : 'المقايسة'}'); }
    } catch (_) {
      if (mounted) await msg(context, 'تعذّر قراءة البنود. لازم الملف Excel فيه أعمدة (البند، الوحدة، الكمية، السعر) أو JSON. لو المقايسة PDF ابعتها للمساعد (Claude) وهو يحوّلها.');
    }
  }

  IconData icon(Map<String, dynamic> d) {
    switch (ext(d)) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'dxf':
      case 'dwg': return Icons.architecture;
      case 'xlsx': return Icons.table_chart;
      case 'jpg':
      case 'jpeg':
      case 'png': return Icons.image;
      default: return Icons.insert_drive_file;
    }
  }

  @override
  Widget build(BuildContext c) {
    final m = mergeBoq(widget.p);
    final cnt = <String, int>{};
    for (final r in m) { cnt['${r['k']}'] = (cnt['${r['k']}'] ?? 0) + 1; }
    final cats = ['الكل', 'رسومات', 'مقايسة', 'مذكرة استحداث'];
    final shown = docs.where((d) => f == 'الكل' || d['cat'] == f).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المقايسة المدمجة (${m.length} بند)', style: bold),
            Wrap(spacing: 6, children: [
              for (final k in ['أصلي', 'استحداث', 'تجاوز', 'إلغاء'])
                Chip(label: Text('$k ${cnt[k] ?? 0}', style: const TextStyle(fontSize: 12, color: Colors.white)), backgroundColor: tagColor(k), visualDensity: VisualDensity.compact),
            ]),
            const Text('ارفع المقايسة ومذكرات الاستحداث/التجاوز/الإلغاء (Excel أو JSON) وهتتدمج وتتصنف تلقائيًا فور الرفع. الـ PDF ابعته لـ Claude يحوّله لـ JSON الأول.', style: _small),
            Row(children: [
              OutlinedButton.icon(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => BoqViewScreen(widget.p))), icon: const Icon(Icons.table_rows), label: const Text('عرض')),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () async {
                  if (await confirm(c, 'مسح بنود المقايسة والمذكرات المستوردة؟ (المستندات نفسها هتفضل)')) {
                    saveList(widget.p, 'bq', []);
                    saveList(widget.p, 'memo', []);
                    setState(() {});
                  }
                },
                child: const Text('مسح البنود'),
              ),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: add, icon: const Icon(Icons.attach_file), label: const Text('رفع مستند (رسومات / مقايسة / مذكرة)')),
      const SizedBox(height: 8),
      Wrap(spacing: 6, children: [for (final t in cats) ChoiceChip(label: Text(t), selected: f == t, onSelected: (_) => setState(() => f = t))]),
      if (shown.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('لا توجد مستندات.', style: TextStyle(color: Colors.grey))),
      for (final d in shown)
        Card(
          child: ListTile(
            leading: Icon(icon(d)),
            title: Text('${d['name']}', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${d['sub'].toString().isEmpty ? d['cat'] : '${d['cat']} — ${d['sub']}'} • ${d['date']}'),
            onTap: () => open(d),
            trailing: PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'open') { await open(d); }
                if (v == 'share') { await Share.shareXFiles([XFile('${d['path']}')]); }
                if (v == 'import') { await importDoc(d); }
                if (v == 'del') {
                  if (await confirm(c, 'حذف المستند؟')) {
                    try { await File('${d['path']}').delete(); } catch (_) {}
                    docs.remove(d);
                    save();
                    if (mounted) setState(() {});
                  }
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'open', child: Text('فتح')),
                const PopupMenuItem(value: 'share', child: Text('مشاركة')),
                if (canImport(d)) const PopupMenuItem(value: 'import', child: Text('استيراد البنود للمقايسة')),
                const PopupMenuItem(value: 'del', child: Text('حذف')),
              ],
            ),
          ),
        ),
    ]);
  }
}

class PdfViewScreen extends StatefulWidget {
  final String path, name;
  const PdfViewScreen(this.path, this.name, {super.key});
  @override
  State<PdfViewScreen> createState() => _PdfVS();
}

class _PdfVS extends State<PdfViewScreen> {
  final pages = <Uint8List>[];
  bool done = false;
  String? err;
  int cur = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final bytes = await File(widget.path).readAsBytes();
      await for (final pg in Printing.raster(bytes, dpi: 100)) {
        final png = await pg.toPng();
        if (!mounted) return;
        setState(() => pages.add(png));
        if (pages.length >= 40) break;
      }
    } catch (e) {
      err = '$e';
    }
    if (mounted) setState(() => done = true);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(
          title: Text('${widget.name}${pages.isEmpty ? '' : '  (${cur + 1}/${pages.length}${done ? '' : '+'})'}', overflow: TextOverflow.ellipsis),
          actions: [IconButton(icon: const Icon(Icons.share), onPressed: () => Share.shareXFiles([XFile(widget.path)]))],
        ),
        body: err != null && pages.isEmpty
            ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('تعذّر عرض الملف\n$err', textAlign: TextAlign.center)))
            : pages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : PageView.builder(
                    itemCount: pages.length,
                    onPageChanged: (i) => setState(() => cur = i),
                    itemBuilder: (_, i) => InteractiveViewer(maxScale: 8, child: Center(child: Image.memory(pages[i], fit: BoxFit.contain))),
                  ),
      );
}
