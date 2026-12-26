part of '../../main.dart';

// شاشة الإهداء: تظهر مع كل فتح للتطبيق
class Dedication extends StatefulWidget {
  const Dedication({super.key});
  @override
  State<Dedication> createState() => _DedicationS();
}

class _DedicationS extends State<Dedication> {
  final _logo = base64Decode(_logoB64);

  Widget _t(String s, double size, {Color color = kInk, FontWeight w = FontWeight.w400}) =>
      Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: size, color: color, fontWeight: w, height: 1.6));

  Widget _card(String name, String job, {int flex = 1}) => Expanded(
        flex: flex,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: kLine)),
          child: Column(children: [_t('المهندس', 13, color: kMute), _t(name, 19, w: FontWeight.w700), _t(job, 12, color: kMute)]),
        ),
      );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: kPaper,
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(1, -.6), radius: 1.1, colors: [Color(0xFF4A2118), kPaper])),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (c, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                          child: Image.memory(_logo, width: 140, height: 138, fit: BoxFit.contain),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(children: [
                            _t('إهداء إلى', 28, color: kYel, w: FontWeight.w700),
                            _t('السيد اللواء', 17, color: kMute),
                            _t('يسري الديب', 46, w: FontWeight.w800),
                            _t('رئيس الهيئة العامة للأبنية التعليمية', 18, w: FontWeight.w700),
                            _t('مساعد وزير التربية والتعليم لشؤون الهيئة', 14, color: kMute),
                          ]),
                        ),
                        Column(children: [
                          Row(children: [_card('ميمي محمد', 'مدير عام التكميلي'), const SizedBox(width: 12), _card('أحمد مرسي', 'مدير عام منطقة الشرقية')]),
                          const SizedBox(height: 12),
                          Row(children: [const Spacer(), _card('أحمد السبع', 'رئيس قسم الكهرباء بالشرقية', flex: 2), const Spacer()]),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(20), border: Border.all(color: kYel)),
                            child: Column(children: [
                              _t('وإلى زملائي وزميلاتي', 17, color: kYel, w: FontWeight.w700),
                              _t('مهندسي ومشرفي الكهرباء بالهيئة العامة للأبنية التعليمية', 15),
                            ]),
                          ),
                          const SizedBox(height: 20),
                          DecoratedBox(
                            decoration: BoxDecoration(gradient: kGrad, borderRadius: BorderRadius.circular(32)),
                            child: TextButton(
                              onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const Gate())),
                              style: TextButton.styleFrom(foregroundColor: kOnAccent, minimumSize: const Size.fromHeight(60)),
                              child: const Text('دخول التطبيق', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              _t('مع تحياتي', 13, color: kMute),
                              _t('م. جمال غنيمي', 18, w: FontWeight.w700),
                            ]),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
