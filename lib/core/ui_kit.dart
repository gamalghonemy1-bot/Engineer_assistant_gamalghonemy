part of '../main.dart';

// ======================= تصميم (ب) =======================
const kInk = Color(0xFFF4F3F8);
const kPaper = Color(0xFF0C0B0F);
const kHead = Color(0xFF2A2238);
const kYel = Color(0xFFFFA24A);
const kMute = Color(0xFFB9B8C4);
const kLine = Color(0xFF34333D);
const kCard = Color(0xFF1C1B22);
const kOnAccent = Color(0xFF160F1F);
const kGrad = LinearGradient(colors: [Color(0xFF8B7BFF), Color(0xFFFF6B6B), Color(0xFFFFA24A)]);
const kCallNo = '01125095956';
const kWaNo = '01027488896';
// اسم حزمة تطبيق اعتمادات أعمال الكهرباء (يتحدد لما يتبعت)
const kApprovalsPkg = 'com.malath.ehtemadat';

Future<void> openUrlExt(String u) async {
  try {
    await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Widget iconBox(Widget child, Color bg, double s) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(s * .3)),
      child: Center(child: child),
    );

Widget contactBox(IconData i, String n, VoidCallback f) => Material(
      color: kCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kLine)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: f,
        child: SizedBox(
          height: 56,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(i, size: 20, color: const Color(0xFF6EE7A8)),
            const SizedBox(width: 8),
            Directionality(textDirection: TextDirection.ltr, child: Text(n, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk))),
          ]),
        ),
      ),
    );

class Hdr extends StatelessWidget {
  final String title, sub;
  final IconData icon;
  final bool back;
  final Widget? trailing;
  const Hdr(this.title, this.sub, this.icon, {super.key, this.back = true, this.trailing});
  @override
  Widget build(BuildContext c) {
    final top = MediaQuery.of(c).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 18),
      decoration: const BoxDecoration(color: kHead, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
      child: Row(children: [
        if (back)
          Material(
            color: kCard,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kLine)),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.maybePop(c),
              child: const SizedBox(width: 44, height: 44, child: Icon(Icons.arrow_forward_rounded, color: kInk)),
            ),
          )
        else
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.bolt, color: kYel, size: 26),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk, height: 1.3)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 13.5, color: Color(0xFFB9B8C4))),
          ]),
        ),
        const SizedBox(width: 10),
        trailing ?? Container(width: 44, height: 44, decoration: const BoxDecoration(color: kCard, shape: BoxShape.circle), child: Icon(icon, color: kInk)),
      ]),
    );
  }
}

class DashCard extends StatelessWidget {
  final Widget icon;
  final String title, sub;
  final Color bg;
  final VoidCallback onTap;
  const DashCard(this.icon, this.title, this.sub, this.bg, this.onTap, {super.key});
  @override
  Widget build(BuildContext c) => Material(
        color: kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: kLine)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              iconBox(icon, bg, 68),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: kInk)),
                  const SizedBox(height: 3),
                  Text(sub, style: const TextStyle(fontSize: 13.5, height: 1.5, color: kMute)),
                ]),
              ),
              Container(width: 36, height: 36, decoration: const BoxDecoration(color: kPaper, shape: BoxShape.circle), child: const Icon(Icons.chevron_left, color: kInk)),
            ]),
          ),
        ),
      );
}

class SchoolTile extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final Color bg, fg;
  final VoidCallback onTap;
  const SchoolTile(this.icon, this.title, this.sub, this.bg, this.fg, this.onTap, {super.key});
  @override
  Widget build(BuildContext c) => Material(
        color: kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: kLine)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              iconBox(Icon(icon, size: 32, color: fg), bg, 60),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kInk, height: 1.35)),
              const SizedBox(height: 3),
              Text(sub, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: kMute)),
            ]),
          ),
        ),
      );
}

Future<void> devDlg(BuildContext c, Lic? lic) => showDialog(
      context: c,
      builder: (ctx) => AlertDialog(
        title: const Text('عن المطور'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('م / جمال غنيمي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Text('ملاذ للبرمجيات', style: TextStyle(color: kMute)),
          const SizedBox(height: 14),
          contactBox(Icons.phone_outlined, kCallNo, () => openUrlExt('tel:$kCallNo')),
          const SizedBox(height: 8),
          contactBox(Icons.chat_outlined, '$kWaNo  (واتساب)', () => openUrlExt('https://wa.me/$kOwnerPhone')),
        ]),
        actions: [
          TextButton(onPressed: () { Navigator.pop(ctx); aboutDlg(c, lic); }, child: const Text('التفعيل والترخيص')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
        ],
      ),
    );
