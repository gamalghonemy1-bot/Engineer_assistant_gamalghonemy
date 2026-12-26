part of '../main.dart';

Future<void> aboutDlg(BuildContext c, Lic? l) async {
  final id = l?.id ?? await deviceId();
  final code = TextEditingController();
  final active = l != null && l.st == LicSt.active;
  if (!c.mounted) return;
  await showDialog(
    context: c,
    builder: (ctx) => AlertDialog(
      title: const Text('عن التطبيق'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('مساعد مهندس كهرباء\nالمالك: م/ جمال غنيمي'),
          const SizedBox(height: 8),
          Text(active ? 'الحالة: مفعّل ✅' : 'الحالة: نسخة تجريبية - متبقي ${l?.left ?? 0} يوم'),
          const SizedBox(height: 8),
          SelectableText('رقم الجهاز: ${groupId(id)}'),
          if (!active) ...[const SizedBox(height: 8), TextField(controller: code, decoration: dec('كود التفعيل'))],
        ]),
      ),
      actions: [
        if (!active) TextButton(onPressed: () => askActivation(c, id), child: const Text('طلب التفعيل')),
        if (!active)
          FilledButton(
            onPressed: () async {
              if (await tryActivate(id, code.text)) {
                if (ctx.mounted) Navigator.pop(ctx);
                if (c.mounted) snack(c, 'تم التفعيل. أعد فتح التطبيق');
              } else if (ctx.mounted) {
                snack(ctx, 'كود التفعيل غير صحيح');
              }
            },
            child: const Text('تفعيل'),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
      ],
    ),
  );
}

List<Widget> homeActions(BuildContext c, Lic? lic, VoidCallback refresh) => [
      if (lic != null)
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Chip(label: Text(lic.st == LicSt.active ? 'مفعّل' : 'تجريبي: ${lic.left} يوم', style: const TextStyle(fontSize: 11)), visualDensity: VisualDensity.compact),
          ),
        ),
      PopupMenuButton<String>(
        onSelected: (v) async {
          if (v == 'exp') await exportBackup(c);
          if (v == 'imp') { await importBackup(c); refresh(); }
          if (v == 'dic') await voiceDict(c);
          if (v == 'about') await aboutDlg(c, lic);
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'exp', child: Text('نسخة احتياطية (تصدير)')),
          PopupMenuItem(value: 'imp', child: Text('استيراد نسخة احتياطية')),
          PopupMenuItem(value: 'dic', child: Text('قاموس تصحيح الصوت')),
          PopupMenuItem(value: 'about', child: Text('عن التطبيق / التفعيل')),
        ],
      ),
    ];

bool _skipKey(String k) => k.startsWith('lic_') || k == 'dev_id';

Future<void> exportBackup(BuildContext c) async {
  try {
    final base = await getApplicationDocumentsDirectory();
    final data = <String, dynamic>{};
    for (final k in prefs.getKeys()) {
      if (_skipKey(k)) continue;
      final v = prefs.get(k);
      if (v is String) {
        data[k] = {'t': 's', 'v': v.replaceAll(base.path, '@DOCS@')};
      } else if (v is List) {
        data[k] = {'t': 'l', 'v': v.map((e) => '$e'.replaceAll(base.path, '@DOCS@')).toList()};
      }
    }
    final a = Archive();
    final pj = utf8.encode(jsonEncode({'v': 1, 'at': DateTime.now().toIso8601String(), 'prefs': data}));
    a.addFile(ArchiveFile('prefs.json', pj.length, pj));
    var n = 0;
    for (final f in base.listSync(recursive: true)) {
      if (f is! File) continue;
      final rel = f.path.substring(base.path.length + 1);
      final b = f.readAsBytesSync();
      a.addFile(ArchiveFile('files/$rel', b.length, b));
      n++;
    }
    final out = ZipEncoder().encode(a)!;
    final tmp = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 16).replaceAll(RegExp(r'[^0-9]'), '');
    final f = File('${tmp.path}/electric_backup_$stamp.zip');
    await f.writeAsBytes(out);
    await Share.shareXFiles([XFile(f.path)], text: 'نسخة احتياطية - مساعد مهندس كهرباء ($n ملف)');
  } catch (e) {
    if (c.mounted) await msg(c, 'تعذّر إنشاء النسخة الاحتياطية: $e');
  }
}

Future<int?> ask3(BuildContext c, String title, String body) => showDialog<int>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, 2), child: const Text('استبدال')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 1), child: const Text('دمج')),
        ],
      ),
    );

Map<String, dynamic> _mergeItem(Map a, Map b) {
  final m = Map<String, dynamic>.from(a);
  if (m['s'] == null && b['s'] != null) m['s'] = b['s'];
  for (final k in ['b', 'a']) {
    final u = imgList(m[k]);
    for (final x in imgList(b[k])) {
      if (!u.contains(x)) u.add(x);
    }
    if (u.isNotEmpty) m[k] = u;
  }
  return m;
}

List _mergeByText(List a, List b) {
  final out = a.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  for (final x in b) {
    final i = out.indexWhere((y) => '${y['t']}' == '${(x as Map)['t']}');
    if (i < 0) {
      out.add(Map<String, dynamic>.from(x));
    } else {
      out[i] = _mergeItem(out[i], x);
    }
  }
  return out;
}

List mergeList(String k, List a, List b) {
  final out = List.of(a);
  for (final x in b) {
    if (k.startsWith('visits_') && x is Map) {
      final i = out.indexWhere((y) => y is Map && '${y['date']}' == '${x['date']}');
      if (i < 0) {
        out.add(x);
      } else {
        final y = Map<String, dynamic>.from(out[i] as Map);
        y['notes'] = _mergeByText((y['notes'] as List?) ?? [], (x['notes'] as List?) ?? []);
        y['dist'] = _mergeByText((y['dist'] as List?) ?? [], (x['dist'] as List?) ?? []);
        out[i] = y;
      }
    } else if (x is Map && x['id'] != null) {
      if (!out.any((y) => y is Map && y['id'] == x['id'])) out.add(x);
    } else if (!out.any((y) => jsonEncode(y) == jsonEncode(x))) {
      out.add(x);
    }
  }
  if (k.startsWith('visits_')) out.sort((p, q) => '${q['date']}'.compareTo('${p['date']}'));
  return out;
}

String mergeVal(String k, String cur, String inc) {
  try {
    if (k == 'status') return cur;
    final a = jsonDecode(cur), b = jsonDecode(inc);
    if (a is List && b is List) return jsonEncode(mergeList(k, a, b));
    if (a is Map && b is Map) {
      final m = Map<String, dynamic>.from(a);
      b.forEach((kk, vv) { m.putIfAbsent('$kk', () => vv); });
      return jsonEncode(m);
    }
  } catch (_) {}
  return cur.isEmpty ? inc : cur;
}

Future<void> importBackup(BuildContext c) async {
  try {
    final r = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = r?.files.single.path;
    if (path == null) return;
    final z = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    final pf = z.findFile('prefs.json');
    if (pf == null) throw 'الملف مش نسخة احتياطية من التطبيق';
    if (!c.mounted) return;
    final mode = await ask3(c, 'استيراد نسخة احتياطية', 'دمج: يضيف الجديد بس ويحافظ على بياناتك الحالية.\nاستبدال: يحل بيانات النسخة محل بيانات الجهاز.');
    if (mode == null) return;
    final base = await getApplicationDocumentsDirectory();
    final inc = (jsonDecode(utf8.decode(pf.content as List<int>)) as Map)['prefs'] as Map;
    for (final f in z.files) {
      if (!f.isFile || !f.name.startsWith('files/')) continue;
      final out = File('${base.path}/${f.name.substring(6)}');
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(f.content as List<int>);
    }
    if (mode == 2) {
      for (final k in prefs.getKeys().toList()) {
        if (!_skipKey(k)) await prefs.remove(k);
      }
    }
    for (final k in inc.keys.cast<String>()) {
      final e = inc[k] as Map;
      if (e['t'] == 'l') {
        final l = (e['v'] as List).map((x) => '$x'.replaceAll('@DOCS@', base.path)).toList();
        final cur = prefs.getStringList(k);
        if (cur != null) {
          for (final x in l) { if (!cur.contains(x)) cur.add(x); }
          await prefs.setStringList(k, cur);
        } else {
          await prefs.setStringList(k, l);
        }
      } else {
        final v = '${e['v']}'.replaceAll('@DOCS@', base.path);
        final cur = prefs.getString(k);
        await prefs.setString(k, cur != null ? mergeVal(k, cur, v) : v);
      }
    }
    await loadStatus();
    if (c.mounted) snack(c, 'تم استيراد النسخة الاحتياطية. افتح المدارس من جديد لو مش ظاهرة');
  } catch (e) {
    if (c.mounted) await msg(c, 'تعذّر الاستيراد: $e');
  }
}

Future<void> voiceDict(BuildContext c) async {
  var m = <String, dynamic>{};
  try {
    m = Map<String, dynamic>.from(jsonDecode(prefs.getString('voice_fix') ?? '{}'));
  } catch (_) {}
  final a = TextEditingController(), b = TextEditingController();
  await showDialog(
    context: c,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: const Text('قاموس تصحيح الصوت'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('لو التطبيق بيكتب كلمة غلط باستمرار، اكتبها هنا وهيصححها تلقائيًا.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 6),
            TextField(controller: a, decoration: dec('اللي بيكتبه غلط')),
            const SizedBox(height: 6),
            TextField(controller: b, decoration: dec('الصح')),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () {
                final k = a.text.trim();
                if (k.isEmpty) return;
                m[k] = b.text.trim();
                prefs.setString('voice_fix', jsonEncode(m));
                a.clear();
                b.clear();
                set(() {});
              },
              child: const Text('إضافة'),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final e in m.entries.toList())
                  ListTile(
                    dense: true,
                    title: Text('${e.key}  ←  ${e.value}'),
                    trailing: IconButton(icon: const Icon(Icons.close), onPressed: () { m.remove(e.key); prefs.setString('voice_fix', jsonEncode(m)); set(() {}); }),
                  ),
              ]),
            ),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تم'))],
      ),
    ),
  );
}
