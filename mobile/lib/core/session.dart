import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const _base = String.fromEnvironment('API_URL');

class SessionError implements Exception {
  final int code; final String message;
  SessionError(this.code, this.message);
  /// رسالة عربية مفهومة للمستخدم
  String get arabic {
    final m = message.toLowerCase();
    if (code == 0) return 'السيرفر بيصحى من النوم (بياخد حوالي دقيقة) أو النت ضعيف. استنى شوية وحاول تاني';
    if (code == 429) return 'محاولات كتيرة، استنى دقيقة وحاول تاني';
    if (m.contains('already')) return 'الإيميل ده مسجل قبل كده. جرّب تسجيل الدخول';
    if (m.contains('invalid login') || m.contains('invalid_credentials')) return 'الإيميل أو الباسورد غلط';
    if (m.contains('password')) return 'الباسورد ضعيف أو قصير (8 حروف على الأقل)';
    if (m.contains('email')) return 'الإيميل غير صحيح';
    return 'حصلت مشكلة، حاول مرة أخرى';
  }
  @override String toString() => arabic;
}

/// الجلسة بتتحفظ على الموبايل، وكل الاتصال بيعدي على سيرفر أثر فقط (من غير ما التطبيق يكلم أي موقع تاني)
class Session {
  static final signedIn = ValueNotifier<bool>(false);
  static String? token, _refresh, userId, email;
  static DateTime _exp = DateTime.fromMillisecondsSinceEpoch(0);
  static Future<void>? _refreshing;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('at'); _refresh = p.getString('rt'); userId = p.getString('uid'); email = p.getString('em');
    _exp = DateTime.fromMillisecondsSinceEpoch(p.getInt('exp') ?? 0);
    signedIn.value = token != null && _refresh != null;
  }

  static Future<void> _store(Map d) async {
    final p = await SharedPreferences.getInstance();
    token = d['access_token']; _refresh = d['refresh_token'];
    userId = (d['user'] ?? {})['id']; email = (d['user'] ?? {})['email'];
    _exp = DateTime.now().add(Duration(seconds: (d['expires_in'] ?? 3600) as int));
    await p.setString('at', token!); await p.setString('rt', _refresh!); await p.setString('uid', userId ?? ''); await p.setString('em', email ?? '');
    await p.setInt('exp', _exp.millisecondsSinceEpoch);
    signedIn.value = true;
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['at', 'rt', 'uid', 'em', 'exp']) { await p.remove(k); }
    token = null; _refresh = null; userId = null; email = null;
    signedIn.value = false;
  }

  static Future<Map> _call(String path, Map body) async {
    http.Response r;
    // السيرفر المجاني ممكن ياخد دقيقة يصحى: نستنى ونعيد مرة
    for (var i = 0;; i++) {
      try {
        r = await http.post(Uri.parse('$_base$path'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 75));
        break;
      } catch (_) { if (i == 1) throw SessionError(0, 'offline'); }
    }
    final d = r.body.isEmpty ? {} : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 400) throw SessionError(r.statusCode, d is Map ? '${d['detail'] ?? ''}' : '');
    return d as Map;
  }

  /// true = دخلنا فعلاً، false = لازم تأكيد الإيميل
  static Future<bool> signup(String em, String pass) async {
    final d = await _call('/auth/signup', {'email': em, 'password': pass});
    if (d['access_token'] == null) return false;
    await _store(d); return true;
  }
  static Future<void> login(String em, String pass) async => _store(await _call('/auth/login', {'email': em, 'password': pass}));

  /// يجدد التوكن لو قرّب ينتهي
  static Future<void> ensureFresh() async {
    if (token == null) return;
    if (_exp.difference(DateTime.now()).inSeconds > 60) return;
    _refreshing ??= () async {
      try { await _store(await _call('/auth/refresh', {'refresh_token': _refresh})); }
      on SessionError catch (e) { if (e.code == 400 || e.code == 401 || e.code == 422) await clear(); }
      finally { _refreshing = null; }
    }();
    await _refreshing;
  }
}
