part of '../main.dart';

// ===================== التفعيل أونلاين (Appwrite) =====================
const kAwEndpoint = 'https://fra.cloud.appwrite.io/v1';
const kAwProject = '6b14e92e000fd9783b7e';
const kAwDb = '6b2ffee6002324e0b3ce';
const kAwTable = 'activation';
const kOfflineDays = 7; // أقصى مدة شغل من غير نت بعد آخر تحقق

/// آخر يوم صلاحية محسوب لنهايته
bool notExpired(String date, DateTime now) {
  final d = DateTime.tryParse(date.trim());
  return d != null && now.isBefore(DateTime(d.year, d.month, d.day + 1));
}

/// يرجع تاريخ الانتهاء، أو '' لو الجهاز مش مسجل، أو null لو مفيش اتصال
Future<String?> fetchExpiry(String id) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(Uri.parse('$kAwEndpoint/tablesdb/$kAwDb/tables/$kAwTable/rows/$id'));
    req.headers.set('X-Appwrite-Project', kAwProject);
    final res = await req.close().timeout(const Duration(seconds: 10));
    final body = jsonDecode(await res.transform(utf8.decoder).join()) as Map;
    if (res.statusCode == 200) return '${body['expiry_date'] ?? ''}';
    if (body['type'] == 'row_not_found') return '';
    debugPrint('Appwrite ${res.statusCode}: ${body['message']}');
    return null;
  } catch (e) {
    debugPrint('Activation check failed: $e');
    return null;
  } finally {
    client.close(force: true);
  }
}

Future<Lic> checkLic() async {
  final id = await deviceId();
  final now = DateTime.now();
  final remote = await fetchExpiry(id);
  if (remote != null) {
    await prefs.setString('lic_expiry', remote);
    await prefs.setInt('lic_checked', now.millisecondsSinceEpoch);
  }
  final checked = prefs.getInt('lic_checked') ?? 0;
  final age = now.millisecondsSinceEpoch - checked;
  // age سالب معناه إن ساعة الجهاز اترجعت
  final fresh = remote != null || (age >= 0 && age < kOfflineDays * 86400000);
  final ok = fresh && notExpired(prefs.getString('lic_expiry') ?? '', now);
  return Lic(ok ? LicSt.active : LicSt.expired, 0, id);
}
