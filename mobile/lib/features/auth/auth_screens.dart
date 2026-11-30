import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api.dart';
import '../../core/strings.dart';

class LoginScreen extends StatefulWidget { const LoginScreen({super.key}); @override State<LoginScreen> createState() => _L(); }
class _L extends State<LoginScreen> {
  final email = TextEditingController(), pass = TextEditingController();
  bool busy = false;
  Future<void> go() async {
    setState(() => busy = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: pass.text);
      // لو التسجيل وقف قبل إنشاء الملف الشخصي، نكمله هنا
      try { await Api.get('/me'); }
      on ApiError catch (e) {
        if (e.code == 403 && e.message.contains('profile required')) {
          final vs = await Api.get('/villages');
          await Api.post('/profile', {'full_name': email.text.trim().split('@').first, 'phone': '', 'area': '', 'village_id': vs.isNotEmpty ? vs[0]['id'] : null});
        }
      }
    }
    on AuthException { _msg('الإيميل أو الباسورد غلط'); }
    catch (_) { _msg('تأكد من الاتصال بالإنترنت، والسيرفر ممكن ياخد دقيقة يصحى'); }
    if (mounted) setState(() => busy = false);
  }
  void _msg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: ListView(padding: const EdgeInsets.all(24), children: [
    const SizedBox(height: 48),
    Text(appName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayMedium),
    Text(tagline, textAlign: TextAlign.center),
    const SizedBox(height: 32),
    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
    const SizedBox(height: 12),
    TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
    const SizedBox(height: 20),
    FilledButton(onPressed: busy ? null : go, child: busy ? const CircularProgressIndicator() : const Text('تسجيل الدخول')),
    TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())), child: const Text('حساب جديد')),
  ])));
}

class RegisterScreen extends StatefulWidget { const RegisterScreen({super.key}); @override State<RegisterScreen> createState() => _R(); }
class _R extends State<RegisterScreen> {
  final name = TextEditingController(), email = TextEditingController(), phone = TextEditingController(), pass = TextEditingController(), area = TextEditingController();
  bool busy = false;
  Future<void> go() async {
    if (pass.text.length < 8 || name.text.trim().length < 2) { _m('اكتب الاسم وباسورد من 8 حروف على الأقل'); return; }
    setState(() => busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      try { await auth.signUp(email: email.text.trim(), password: pass.text); }
      on AuthException catch (e) {
        // الحساب اتعمل قبل كده (مثلاً المحاولة الأولى وقفت قبل ما تكتمل): ندخل بيه ونكمل
        if (!e.message.toLowerCase().contains('already')) rethrow;
      }
      if (auth.currentSession == null) { await auth.signInWithPassword(email: email.text.trim(), password: pass.text); }
      final vs = await Api.get('/villages');
      try {
        await Api.post('/profile', {'full_name': name.text.trim(), 'phone': phone.text.trim(), 'area': area.text.trim(), 'village_id': vs.isNotEmpty ? vs[0]['id'] : null});
      } on ApiError catch (e) { if (e.code != 409) rethrow; }
      if (mounted) Navigator.pop(context);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      _m(m.contains('invalid login') ? 'الإيميل ده مسجل قبل كده بباسورد تاني. جرّب تسجيل الدخول' : m.contains('rate') ? 'محاولات كتيرة، استنى شوية' : 'تعذر إنشاء الحساب (${e.message})');
    } catch (e) { _m(e is ApiError ? e.arabic : 'تعذر الاتصال بالسيرفر، حاول تاني (${e.runtimeType})'); }
    if (mounted) setState(() => busy = false);
  }
  void _m(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('حساب جديد')), body: ListView(padding: const EdgeInsets.all(24), children: [
    TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم بالكامل')),
    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
    TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الموبايل')),
    TextField(controller: area, decoration: const InputDecoration(labelText: 'المنطقة (مثلاً: كنيسة دمشيت)')),
    TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور (8 حروف على الأقل)')),
    const SizedBox(height: 8),
    const Text('اسمك ورقمك لا يظهران لأي شخص قبل أن توافق أنت والطرف الآخر على بدء التسليم.'),
    const SizedBox(height: 16),
    FilledButton(onPressed: busy ? null : go, child: const Text('إنشاء الحساب')),
  ]));
}
