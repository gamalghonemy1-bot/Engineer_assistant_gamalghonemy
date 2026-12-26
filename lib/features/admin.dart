part of '../main.dart';

// ===================== لوحة المدير =====================
// الحماية الحقيقية من صلاحيات جدول Appwrite، وفحص الإيميل هنا للواجهة بس
const kAdminEmail = 'mshrfkhrba@gmail.com';

Future<Map> awCall(String method, String path, [Map? body]) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await client.openUrl(method, Uri.parse('$kAwEndpoint$path'));
    req.headers.set('X-Appwrite-Project', kAwProject);
    final cookie = prefs.getString('adm_cookie');
    if (cookie != null) req.headers.set('cookie', cookie);
    if (body != null) {
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(body)));
    }
    final res = await req.close().timeout(const Duration(seconds: 15));
    final set = res.headers['set-cookie'];
    if (set != null && path == '/account/sessions/email') {
      await prefs.setString('adm_cookie', set.map((c) => c.split(';').first).join('; '));
    }
    final text = await res.transform(utf8.decoder).join();
    final data = text.isEmpty ? {} : jsonDecode(text) as Map;
    if (res.statusCode >= 300) throw '${data['message'] ?? res.statusCode}';
    return data;
  } finally {
    client.close(force: true);
  }
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});
  @override
  State<AdminPage> createState() => _AdminS();
}

class _AdminS extends State<AdminPage> {
  static const _rows = '/tablesdb/$kAwDb/tables/$kAwTable/rows';
  final mail = TextEditingController(text: kAdminEmail), pass = TextEditingController();
  List rows = [];
  bool logged = false, busy = false;

  @override
  void initState() {
    super.initState();
    if (prefs.getString('adm_cookie') != null) _run(_load);
  }

  @override
  void dispose() {
    mail.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _load() async {
    final me = await awCall('GET', '/account');
    if ('${me['email']}'.toLowerCase() != kAdminEmail) {
      await _logout();
      throw 'الحساب ده مش حساب المدير';
    }
    final q = Uri.encodeQueryComponent(jsonEncode({'method': 'limit', 'values': [500]}));
    final data = await awCall('GET', '$_rows?queries%5B%5D=$q');
    rows = (data['rows'] as List)..sort((a, b) => '${a['expiry_date']}'.compareTo('${b['expiry_date']}'));
    logged = true;
  }

  Future<void> _login() async {
    if (mail.text.trim().toLowerCase() != kAdminEmail) throw 'الإيميل ده ملوش صلاحية إدارة';
    await prefs.remove('adm_cookie');
    await awCall('POST', '/account/sessions/email', {'email': mail.text.trim(), 'password': pass.text});
    pass.clear();
    await _load();
  }

  Future<void> _logout() async {
    try {
      await awCall('DELETE', '/account/sessions/current');
    } catch (_) {}
    await prefs.remove('adm_cookie');
    logged = false;
    rows = [];
  }

  Future<void> _edit([Map? row]) async {
    var id = '${row?['\$id'] ?? ''}', name = '${row?['user_name'] ?? ''}';
    var date = DateTime.tryParse('${row?['expiry_date'] ?? ''}') ?? DateTime.now().add(const Duration(days: 365));
    String day(DateTime d) => d.toIso8601String().substring(0, 10);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(row == null ? 'تفعيل جهاز' : 'تعديل جهاز'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(initialValue: id, enabled: row == null, onChanged: (v) => id = v, decoration: dec('رقم الجهاز')),
              const SizedBox(height: 8),
              TextFormField(initialValue: name, onChanged: (v) => name = v, decoration: dec('الاسم')),
              const SizedBox(height: 8),
              Text('ينتهي: ${day(date)}'),
              Wrap(spacing: 8, children: [
                for (final e in {'+ شهر': 30, '+ سنة': 365}.entries)
                  ActionChip(label: Text(e.key), onPressed: () => set(() => date = (date.isAfter(DateTime.now()) ? date : DateTime.now()).add(Duration(days: e.value)))),
                ActionChip(label: const Text('إيقاف'), onPressed: () => set(() => date = DateTime.now().subtract(const Duration(days: 1)))),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final dev = cleanId(id);
    if (dev.length < 8) {
      snack(context, 'رقم الجهاز غير صحيح');
      return;
    }
    final data = {'device_id': dev, 'user_name': name.trim(), 'expiry_date': day(date)};
    await _run(() async {
      if (row == null) {
        await awCall('POST', _rows, {'rowId': dev, 'data': data, 'permissions': ['read("any")']});
      } else {
        await awCall('PATCH', '$_rows/$dev', {'data': data});
      }
      await _load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('لوحة المدير'), actions: [
          if (logged) IconButton(tooltip: 'تحديث', icon: const Icon(Icons.refresh), onPressed: busy ? null : () => _run(_load)),
          if (logged) IconButton(tooltip: 'خروج', icon: const Icon(Icons.logout), onPressed: busy ? null : () => _run(_logout)),
        ]),
        floatingActionButton: logged ? FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('جهاز')) : null,
        body: busy
            ? const Center(child: CircularProgressIndicator())
            : !logged
                ? ListView(padding: const EdgeInsets.all(20), children: [
                    TextField(controller: mail, keyboardType: TextInputType.emailAddress, decoration: dec('الإيميل')),
                    const SizedBox(height: 12),
                    TextField(controller: pass, obscureText: true, decoration: dec('كلمة السر')),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: () => _run(_login), child: const Text('دخول')),
                  ])
                : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 90), children: [
                    for (final r in rows)
                      Card(
                        child: ListTile(
                          title: Text('${r['user_name'] ?? ''}'),
                          subtitle: Text('${groupId('${r['\$id']}')}\nحتى ${r['expiry_date']}'),
                          isThreeLine: true,
                          trailing: Icon(notExpired('${r['expiry_date']}', DateTime.now()) ? Icons.check_circle : Icons.cancel, color: notExpired('${r['expiry_date']}', DateTime.now()) ? Colors.green : Colors.red),
                          onTap: () => _edit(r as Map),
                        ),
                      ),
                  ]),
      );
}
