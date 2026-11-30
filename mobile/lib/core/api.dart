import 'dart:convert';
import 'package:http/http.dart' as http;
import 'session.dart';

const apiUrl = String.fromEnvironment('API_URL');

class ApiError implements Exception {
  final int code; final String message;
  ApiError(this.code, this.message);
  // رسائل عربية للمستخدم
  String get arabic {
    switch (code) {
      case 401: return 'سجّل الدخول من جديد';
      case 403: return 'غير مسموح لك بهذا الإجراء';
      case 404: return 'غير موجود';
      case 409: return 'لا يمكن تنفيذ ذلك الآن (الحالة تغيّرت أو تم الطلب من قبل)';
      case 422: return 'البيانات غير صحيحة، راجعها وحاول تاني';
      case 429: return 'محاولات كتيرة، استنى شوية';
      case 0: return 'السيرفر بيصحى من النوم (بياخد حوالي دقيقة). استنى شوية وحاول تاني';
      default: return 'حصلت مشكلة، حاول مرة أخرى';
    }
  }
  @override String toString() => arabic;
}

class Api {
  static Future<Map<String, String>> _h() async {
    await Session.ensureFresh();
    final t = Session.token;
    return {'Content-Type': 'application/json', if (t != null) 'Authorization': 'Bearer $t'};
  }
  static dynamic _res(http.Response r) {
    if (r.statusCode >= 400) throw ApiError(r.statusCode, r.body);
    return jsonDecode(utf8.decode(r.bodyBytes));
  }
  // السيرفر المجاني بيصحى في حوالي دقيقة، فنستنى أكتر ونعيد المحاولة مرة
  static const _wait = Duration(seconds: 75);
  static Future<http.Response> _send(Future<http.Response> Function() f) async {
    for (var i = 0; i < 2; i++) {
      try { return await f().timeout(_wait); }
      catch (e) { if (i == 1) throw ApiError(0, 'offline'); }
    }
    throw ApiError(0, 'offline');
  }
  static Future get(String p) async { final h = await _h(); return _res(await _send(() => http.get(Uri.parse('$apiUrl$p'), headers: h))); }
  static Future post(String p, [Map? b]) async { final h = await _h(); return _res(await _send(() => http.post(Uri.parse('$apiUrl$p'), headers: h, body: jsonEncode(b ?? {})))); }
  static Future patch(String p, Map b) async { final h = await _h(); return _res(await _send(() => http.patch(Uri.parse('$apiUrl$p'), headers: h, body: jsonEncode(b)))); }
  static Future delete(String p) async { final h = await _h(); return _res(await _send(() => http.delete(Uri.parse('$apiUrl$p'), headers: h))); }
  /// رفع صورة عن طريق السيرفر. بيرجع مسار الصورة
  static Future<String> uploadImage(List<int> bytes, String contentType) async {
    final h = await _h(); h['Content-Type'] = contentType;
    final r = await _send(() => http.post(Uri.parse('$apiUrl/uploads'), headers: h, body: bytes));
    return _res(r)['path'] as String;
  }
  static String photoUrl(String path) => '$apiUrl/photos/$path';
}
