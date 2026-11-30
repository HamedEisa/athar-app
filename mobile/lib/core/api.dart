import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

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
  static Map<String, String> _h() {
    final t = Supabase.instance.client.auth.currentSession?.accessToken;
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
  static Future get(String p) async => _res(await _send(() => http.get(Uri.parse('$apiUrl$p'), headers: _h())));
  static Future post(String p, [Map? b]) async => _res(await _send(() => http.post(Uri.parse('$apiUrl$p'), headers: _h(), body: jsonEncode(b ?? {}))));
  static Future patch(String p, Map b) async => _res(await http.patch(Uri.parse('$apiUrl$p'), headers: _h(), body: jsonEncode(b)));
  static Future delete(String p) async => _res(await http.delete(Uri.parse('$apiUrl$p'), headers: _h()));
}
