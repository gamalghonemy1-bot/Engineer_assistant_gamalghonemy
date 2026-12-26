import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat, PdfColors, PdfColor;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart' show Printing;
import 'package:crypto/crypto.dart';
import 'package:android_id/android_id.dart';
import 'package:url_launcher/url_launcher.dart';

part 'core/ui_kit.dart';
part 'core/activation.dart';
part 'features/admin.dart';
part 'features/dedication/dedication_screen.dart';
part 'features/dedication/logo_data.dart';
part 'features/home_screens.dart';
part 'features/price_list.dart';
part 'features/solar.dart';
part 'features/maint.dart';
part 'features/project/project_screen.dart';
part 'features/project/survey_tab.dart';
part 'features/export/signature_export.dart';
part 'core/utils.dart';
part 'features/export/visit_pdf.dart';
part 'core/voice.dart';
part 'features/project/follow_tab.dart';
part 'features/project/boq_spend.dart';
part 'features/project/docs_tab.dart';
part 'features/export/dxf_viewer.dart';
part 'features/license_gate.dart';
part 'features/backup_about.dart';

late SharedPreferences prefs;
List<Proj> projs = [];

class Proj {
  final List r;
  Proj(this.r);
  dynamic g(int i) => i < r.length ? r[i] : null;
  String t(int i) => (g(i) ?? '').toString();
  String get name => t(0);
  String get id => t(1);
  String get type => t(2);
  String get work => t(3);
  String get sec => t(4);
  String get cn => t(5);
  String get sd => t(6);
  String get e => t(7);
  String get eng => t(8);
  String get st => t(10);
  String get n => t(14);
  dynamic get v => g(9);
  dynamic get pd => g(12);
  num? get pc => g(11) as num?;
  num? get pp => g(13) as num?;
}

String dg(String s) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  return s.split('').map((c) { final i = a.indexOf(c); return i < 0 ? c : '$i'; }).join();
}
String fmt(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
String nf(dynamic v) => v == null ? '—' : v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
InputDecoration dec(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder());
void snack(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
const bold = TextStyle(fontWeight: FontWeight.bold, fontSize: 16);

Future<void> loadStatus() async {
  final s = prefs.getString('status');
  projs = s == null ? [] : (jsonDecode(s) as List).map((e) => Proj(e as List)).toList();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  await loadStatus();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'مساعد مهندس كهرباء',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: kPaper,
          colorScheme: ColorScheme.fromSeed(seedColor: kYel, brightness: Brightness.dark).copyWith(surface: kCard, onSurface: kInk, primary: kYel, onPrimary: kOnAccent, secondary: kYel, onSecondary: kOnAccent, secondaryContainer: kHead, onSecondaryContainer: kInk),
        ),
        builder: (c, w) => Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Dedication(),
      );
}
