part of 'main.dart';

class Home extends StatefulWidget {
  final Lic? lic;
  const Home({super.key, this.lic});
  @override
  State<Home> createState() => _HomeS();
}

class _HomeS extends State<Home> {
  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w)).then((_) { if (mounted) setState(() {}); });

  Future<void> _approvals() async {
    var ok = false;
    try {
      ok = (await const MethodChannel('eea/launcher').invokeMethod<bool>('launch', {'pkg': kApprovalsPkg, 'label': 'اعتمادات أعمال الكهرباء'})) ?? false;
    } catch (_) {}
    if (!ok && mounted) await msg(context, 'تعذّر فتح تطبيق «اعتمادات أعمال الكهرباء». اتأكد إنه متثبّت، ولو متثبّت ابعتلي لقطة الشاشة.');
  }

  Future<void> _solarPro() async {
    var ok = false;
    try {
      ok = (await const MethodChannel('eea/launcher').invokeMethod<bool>('launch', {'pkg': '', 'label': 'Solar Pro'})) ?? false;
    } catch (_) {}
    if (!ok && mounted) await msg(context, 'تعذّر فتح تطبيق «Solar Pro Egypt». اتأكد إنه متثبّت، ولو متثبّت ابعتلي لقطة باسمه زي ما ظاهر على الموبايل.');
  }

  Widget _menu(Lic? lic) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: kInk),
        onSelected: (v) async {
          if (v == 'solar') _go(const SolarScr());
          if (v == 'exp') await exportBackup(context);
          if (v == 'imp') { await importBackup(context); if (mounted) setState(() {}); }
          if (v == 'dic') await voiceDict(context);
          if (v == 'about') await aboutDlg(context, lic);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'solar', child: Text('حاسبة ومحطات الطاقة الشمسية')),
          PopupMenuItem(value: 'exp', child: Text('نسخة احتياطية (تصدير)')),
          PopupMenuItem(value: 'imp', child: Text('استيراد نسخة احتياطية')),
          PopupMenuItem(value: 'dic', child: Text('قاموس تصحيح الصوت')),
          PopupMenuItem(value: 'about', child: Text('عن التطبيق / التفعيل')),
        ],
      );

  @override
  Widget build(BuildContext c) {
    final l = widget.lic;
    final trial = (l != null && l.st != LicSt.active) ? ' • تجريبي: ${l.left} يوم' : '';
    return Scaffold(
      backgroundColor: kPaper,
      body: Column(children: [
        Hdr('مساعد مهندس كهرباء', 'اختار القسم اللي عايز تشتغل عليه$trial', Icons.bolt, back: false, trailing: Container(width: 44, height: 44, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: _menu(l))),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 12), children: [
            DashCard(const Icon(Icons.school_outlined, size: 36, color: Color(0xFF7A5600)), 'مدارسي', 'إنشاء • صيانة • إزالة • تحديث الموقف التنفيذي', const Color(0xFFFFF1C2), () => _go(const SchoolsScr())),
            const SizedBox(height: 14),
            DashCard(
              const SizedBox(
                width: 40,
                height: 40,
                child: Stack(children: [
                  Align(alignment: Alignment.center, child: Icon(Icons.calculate_outlined, size: 34, color: Color(0xFF1E3A8A))),
                  Positioned(bottom: 0, left: 0, child: Icon(Icons.edit, size: 16, color: Color(0xFF1E3A8A))),
                ]),
              ),
              'قايمة أسعار الهيئة',
              'بنود وأسعار الهيئة للبحث والمراجعة',
              const Color(0xFFDCE7FF),
              () => _go(const PriceListScr()),
            ),
            const SizedBox(height: 14),
            DashCard(const Icon(Icons.electrical_services_outlined, size: 36, color: Color(0xFF14532D)), 'الخامات المعتمدة', 'مرتبطة بتطبيق اعتمادات أعمال الكهرباء', const Color(0xFFD8F2E2), _approvals),
            const SizedBox(height: 14),
            DashCard(const Icon(Icons.wb_sunny_outlined, size: 36, color: Color(0xFF9A4A00)), 'الطاقة الشمسية', 'يفتح تطبيق Solar Pro Egypt', const Color(0xFFFFE3C2), _solarPro),
            const SizedBox(height: 14),
            DashCard(const Icon(Icons.edit_note, size: 36, color: Color(0xFF5B21B6)), 'إعداد مقايسة صيانة', 'نموذج ببيانات المدرسة وبنود من قايمة الأسعار', const Color(0xFFEADCFB), () => _go(const MaintScr())),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: OutlinedButton.icon(
                onPressed: () => devDlg(c, l),
                icon: const Icon(Icons.info_outline, size: 18),
                label: const Text('عن المطور'),
                style: OutlinedButton.styleFrom(foregroundColor: kInk, backgroundColor: Colors.white, side: const BorderSide(color: kLine), shape: const StadiumBorder()),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class SchoolsScr extends StatefulWidget {
  const SchoolsScr({super.key});
  @override
  State<SchoolsScr> createState() => _SchoolsS();
}

class _SchoolsS extends State<SchoolsScr> {
  String _n(String t) => '${projs.where((p) => p.type == t).length} مدرسة';
  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w)).then((_) { if (mounted) setState(() {}); });
  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: Column(children: [
          const Hdr('مدارسي', 'اختار نوع المدارس', Icons.school_outlined),
          if (projs.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLine)),
                child: const Text('لسه مفيش مدارس. ابدأ بـ «تحديث الموقف التنفيذي» علشان تستورد ملف الموقف.', style: TextStyle(color: kMute, height: 1.6)),
              ),
            ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: .95,
              padding: const EdgeInsets.all(20),
              children: [
                SchoolTile(Icons.domain, 'مدارس الإنشاء', _n('إنشاء'), const Color(0xFFDCE7FF), const Color(0xFF1E3A8A), () => _go(const ListScr('إنشاء'))),
                SchoolTile(Icons.build_outlined, 'مدارس الصيانة', _n('صيانة'), const Color(0xFFFFF1C2), const Color(0xFF7A5600), () => _go(const ListScr('صيانة'))),
                SchoolTile(Icons.delete_outline, 'مدارس الإزالة', _n('إزالة'), const Color(0xFFFADCDC), const Color(0xFF9A1F1F), () => _go(const ListScr('إزالة'))),
                SchoolTile(Icons.sync, 'تحديث الموقف التنفيذي', 'استيراد الملفات', const Color(0xFFD8F2E2), const Color(0xFF14532D), () => _go(const UpdateScr())),
              ],
            ),
          ),
        ]),
      );
}

class UpdateScr extends StatefulWidget {
  const UpdateScr({super.key});
  @override
  State<UpdateScr> createState() => _UpdateS();
}

class _UpdateS extends State<UpdateScr> {
  Future<void> _import(String k) async {
    final r = await FilePicker.platform.pickFiles(type: (k == 'xlsx' || k == 'pdf') ? FileType.custom : FileType.any, allowedExtensions: k == 'xlsx' ? ['xlsx'] : (k == 'pdf' ? ['pdf'] : null));
    final path = r?.files.single.path;
    if (path == null) return;
    try {
      if (k == 'pdf' || path.toLowerCase().endsWith('.pdf')) {
        if (mounted) await msg(context, 'ملف PDF الممسوح ضوئيًا لازم يتحول لملف بيانات الأول. ابعته للمساعد (Claude) وهو يرجعلك ملف JSON، وبعدين اختاره من هنا.');
        return;
      }
      if (k == 'xlsx') {
        final l = toProjs(await readXlsx(path));
        if (l.isEmpty) throw 'empty';
        await prefs.setString('status', jsonEncode(l));
        await loadStatus();
        if (mounted) { setState(() {}); snack(context, 'تم تحديث الموقف التنفيذي: ${projs.length} مدرسة'); }
      } else {
        await _applyJson(await File(path).readAsString());
      }
    } catch (e) {
      if (mounted) await msg(context, k == 'xlsx' ? 'ما قدرتش أقرأ جدول الموقف التنفيذي من ملف Excel. تأكد إن فيه عناوين الأعمدة (المدرسة، الرقم التعريفي...).' : (e is String && e != 'bad' ? e : 'الملف غير صالح، لازم يكون ملف بيانات الموقف التنفيذي (JSON).'));
    }
  }

  Future<void> _applyJson(String s) async {
    final j = jsonDecode(s);
    if (j is Map && j['items'] != null) throw 'ده ملف مستخلص، مكانه تبويب الصرف جوه المدرسة. هنا المطلوب ملف الموقف التنفيذي (status.json).';
    if (j is! List) throw 'bad';
    await prefs.setString('status', s);
    await loadStatus();
    if (mounted) { setState(() {}); snack(context, 'تم تحديث الموقف التنفيذي: ${projs.length} مدرسة'); }
  }

  Future<void> _paste() async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('لصق بيانات الموقف التنفيذي'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('افتح ملف status.json كنص، انسخ كل محتواه، والصقه هنا.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            TextField(controller: t, maxLines: 6, decoration: dec('النص')),
            TextButton.icon(
              onPressed: () async {
                final d = await Clipboard.getData('text/plain');
                t.text = d?.text ?? '';
              },
              icon: const Icon(Icons.paste),
              label: const Text('لصق من الحافظة'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تحميل')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _applyJson(t.text.trim());
    } catch (e) {
      if (mounted) await msg(context, e is String && e != 'bad' ? e : 'النص غير صالح. لازم يكون محتوى status.json كامل.');
    }
  }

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
            const Text('اختار نوع الملف', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 12),
            _row(ctx, 'xlsx', 'ملف إكسل', '.xlsx'),
            _row(ctx, 'pdf', 'ملف PDF', '.pdf'),
            _row(ctx, 'json', 'ملف JSON', '.json'),
            TextButton.icon(onPressed: () => Navigator.pop(ctx, 'paste'), icon: const Icon(Icons.content_paste), label: const Text('لصق بيانات JSON يدويًا')),
          ]),
        ),
      ),
    );
    if (k == null) return;
    if (k == 'paste') {
      await _paste();
    } else {
      await _import(k);
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: Column(children: [
          const Hdr('تحديث الموقف التنفيذي', 'الموقف الحالي للمدارس', Icons.sync),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Text(projs.isEmpty ? 'لسه مفيش بيانات. استورد ملف الموقف التنفيذي علشان المدارس تظهر.' : 'البيانات الحالية: ${projs.length} مدرسة. استورد ملف جديد علشان تحدّث الموقف.', style: const TextStyle(fontSize: 14.5, height: 1.8, color: kMute)),
              const SizedBox(height: 16),
              Material(
                color: kYel,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _sheet,
                  child: const SizedBox(
                    height: 72,
                    child: Row(children: [
                      SizedBox(width: 18),
                      Icon(Icons.file_upload_outlined, color: kInk, size: 28),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('استيراد البيانات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk)),
                          Text('إكسل • PDF • JSON', style: TextStyle(fontSize: 13, color: kInk)),
                        ]),
                      ),
                      Icon(Icons.chevron_left, color: kInk),
                      SizedBox(width: 14),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      );
}

class BoqPick extends StatefulWidget {
  const BoqPick({super.key});
  @override
  State<BoqPick> createState() => _BoqPickS();
}

class _BoqPickS extends State<BoqPick> {
  String q = '';
  @override
  Widget build(BuildContext c) {
    final l = projs.where((p) => q.isEmpty || p.name.contains(q) || p.id.contains(q)).toList();
    return Scaffold(
      backgroundColor: kPaper,
      body: Column(children: [
        const Hdr('المقايسة', 'اختار المدرسة', Icons.calculate_outlined),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: TextField(onChanged: (v) => setState(() => q = v.trim()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث باسم المدرسة أو رقمها', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16))))),
        ),
        Expanded(
          child: projs.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('لسه مفيش مدارس. حدّث الموقف التنفيذي الأول من «مدارسي».', textAlign: TextAlign.center, style: TextStyle(color: kMute, height: 1.7))))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final p = l[i];
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ProjScr(p, initial: 4))),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
                                  const SizedBox(height: 2),
                                  Text('${p.id} • ${p.type}', style: const TextStyle(color: kMute, fontSize: 13)),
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
}

class ListScr extends StatelessWidget {
  final String t;
  const ListScr(this.t, {super.key});
  @override
  Widget build(BuildContext c) {
    final l = projs.where((p) => p.type == t).toList();
    return Scaffold(
      backgroundColor: kPaper,
      body: Column(children: [
        Hdr('مدارس $t', '${l.length} مدرسة', t == 'إنشاء' ? Icons.domain : t == 'صيانة' ? Icons.build_outlined : Icons.delete_outline),
        Expanded(
          child: l.isEmpty
              ? const Center(child: Text('مفيش مدارس في القسم ده', style: TextStyle(color: kMute)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final p = l[i];
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Material(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kLine)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ProjScr(p))),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk)),
                              Text('${p.id} • ${p.st}', style: const TextStyle(color: kMute, fontSize: 13)),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(value: (p.pc ?? 0) / 100, minHeight: 8, borderRadius: BorderRadius.circular(4)),
                              const SizedBox(height: 2),
                              Text('${p.pc ?? 0}%'),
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
}
