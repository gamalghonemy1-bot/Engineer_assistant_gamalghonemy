part of 'main.dart';

// ======================= الحماية والتفعيل والنسخ الاحتياطي =======================
const kPin = '123456';
const kOwnerPhone = '201027488896';
const kSecret = 'x8ayhsA0jfnxpM2nSyAiUpTB66fBvRUY';
const kTrialDays = 7;

enum LicSt { active, trial, expired }

class Lic {
  final LicSt st;
  final int left;
  final String id;
  const Lic(this.st, this.left, this.id);
}

String cleanId(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

String groupId(String s) {
  final c = cleanId(s);
  return [for (var i = 0; i < c.length; i += 4) c.substring(i, math.min(i + 4, c.length))].join('-');
}

String actCode(String id) {
  final h = Hmac(sha256, utf8.encode(kSecret)).convert(utf8.encode(cleanId(id))).toString().toUpperCase();
  return '${h.substring(0, 4)}-${h.substring(4, 8)}-${h.substring(8, 12)}';
}

Future<String> deviceId() async {
  final saved = prefs.getString('dev_id');
  if (saved != null && saved.length >= 8) return saved;
  var id = '';
  try {
    id = cleanId(await AndroidId().getId() ?? '');
  } catch (_) {}
  if (id.length < 8) {
    final r = math.Random.secure();
    id = List.generate(16, (_) => '0123456789ABCDEF'[r.nextInt(16)]).join();
  }
  await prefs.setString('dev_id', id);
  return id;
}

Future<Lic> checkLic() async {
  final id = await deviceId();
  final act = prefs.getString('lic_act');
  if (act != null && cleanId(act) == cleanId(actCode(id))) return Lic(LicSt.active, 0, id);
  final now = DateTime.now().millisecondsSinceEpoch;
  final seen = prefs.getInt('lic_seen') ?? 0;
  var start = prefs.getInt('lic_start');
  if (start == null) {
    start = now;
    await prefs.setInt('lic_start', now);
  }
  final eff = math.max(now, seen);
  if (eff > seen) await prefs.setInt('lic_seen', eff);
  final used = ((eff - start) / 86400000).floor();
  final left = kTrialDays - used;
  return Lic(left > 0 ? LicSt.trial : LicSt.expired, left > 0 ? left : 0, id);
}

Future<bool> tryActivate(String id, String code) async {
  if (code.trim().isNotEmpty && cleanId(code) == cleanId(actCode(id))) {
    await prefs.setString('lic_act', code.trim());
    return true;
  }
  return false;
}

Future<void> askActivation(BuildContext c, String id) async {
  final text = 'السلام عليكم م/ جمال غنيمي،\nأرغب في تفعيل تطبيق "مساعد مهندس كهرباء".\nرقم الجهاز: ${groupId(id)}';
  final uri = Uri.parse('https://wa.me/$kOwnerPhone?text=${Uri.encodeComponent(text)}');
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && c.mounted) snack(c, 'ما قدرتش أفتح واتساب. ابعت رقم الجهاز على 01027488896');
  } catch (_) {
    if (c.mounted) snack(c, 'ما قدرتش أفتح واتساب. ابعت رقم الجهاز على 01027488896');
  }
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateS();
}

class _GateS extends State<Gate> {
  bool pin = false;
  Lic? lic;

  Future<void> _check() async {
    final l = await checkLic();
    if (mounted) setState(() => lic = l);
  }

  @override
  Widget build(BuildContext c) {
    if (!pin) return WelcomePage(onOk: () { setState(() => pin = true); _check(); });
    final l = lic;
    if (l == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (l.st == LicSt.expired) return LockPage(l.id, onDone: _check);
    return Home(lic: l);
  }
}

class WelcomePage extends StatefulWidget {
  final VoidCallback onOk;
  const WelcomePage({super.key, required this.onOk});
  @override
  State<WelcomePage> createState() => _WelcomeS();
}

class _WelcomeS extends State<WelcomePage> {
  final t = TextEditingController();
  String err = '';

  void go() {
    if (t.text.trim() == kPin) {
      widget.onOk();
    } else {
      setState(() => err = 'رقم السر غير صحيح');
      t.clear();
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        backgroundColor: kPaper,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
              child: Column(children: [
                Container(width: 112, height: 112, decoration: const BoxDecoration(color: kInk, shape: BoxShape.circle), child: const Icon(Icons.bolt, color: kYel, size: 62)),
                const SizedBox(height: 26),
                const Text('مساعد مهندس كهرباء', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 8),
                const Text('إدارة المدارس والمقايسات والخامات المعتمدة بدقة وسهولة', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.7, color: kMute)),
                const SizedBox(height: 28),
                const Text('مع تحياتي', style: TextStyle(fontSize: 15, color: kMute)),
                const SizedBox(height: 2),
                const Text('مهندس جمال غنيمي', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: contactBox(Icons.phone_outlined, kCallNo, () => openUrlExt('tel:$kCallNo'))),
                  const SizedBox(width: 10),
                  Expanded(child: contactBox(Icons.chat_outlined, kWaNo, () => openUrlExt('https://wa.me/$kOwnerPhone'))),
                ]),
                const SizedBox(height: 18),
                TextField(
                  controller: t,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  onSubmitted: (_) => go(),
                  decoration: const InputDecoration(labelText: 'رقم السر', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(16)))),
                ),
                if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err, style: const TextStyle(color: Colors.red))),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kInk, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: go,
                    child: const Text('ابدأ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

class LockPage extends StatefulWidget {
  final String id;
  final VoidCallback onDone;
  const LockPage(this.id, {super.key, required this.onDone});
  @override
  State<LockPage> createState() => _LockS();
}

class _LockS extends State<LockPage> {
  final t = TextEditingController();
  String err = '';

  Future<void> go() async {
    if (await tryActivate(widget.id, t.text)) {
      widget.onDone();
    } else {
      setState(() => err = 'كود التفعيل غير صحيح');
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
        appBar: AppBar(title: const Text('انتهت الفترة التجريبية')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 10),
          const Icon(Icons.lock_clock, size: 72, color: Colors.orange),
          const SizedBox(height: 10),
          const Text('انتهت مدة التجربة (7 أيام). للاستمرار اطلب التفعيل من مالك البرنامج م/ جمال غنيمي.', textAlign: TextAlign.center, style: bold),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                const Text('رقم جهازك', style: _small),
                SelectableText(groupId(widget.id), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                TextButton.icon(
                  onPressed: () { Clipboard.setData(ClipboardData(text: groupId(widget.id))); snack(c, 'اتنسخ رقم الجهاز'); },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('نسخ'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(onPressed: () => askActivation(c, widget.id), icon: const Icon(Icons.chat), label: const Text('طلب التفعيل عبر واتساب')),
          const SizedBox(height: 22),
          const Text('عندك كود تفعيل؟', style: bold),
          const SizedBox(height: 8),
          TextField(controller: t, textCapitalization: TextCapitalization.characters, decoration: dec('كود التفعيل (XXXX-XXXX-XXXX)')),
          if (err.isNotEmpty) Text(err, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: go, child: const Text('تفعيل')),
        ]),
      );
}
