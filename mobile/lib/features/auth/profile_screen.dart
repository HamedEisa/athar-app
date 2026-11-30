import 'package:flutter/material.dart';
import '../../core/session.dart';
import '../../core/api.dart';
import '../admin/admin_screen.dart';
import '../legal/legal_screen.dart';

class ProfileScreen extends StatefulWidget { const ProfileScreen({super.key}); @override State<ProfileScreen> createState() => _P(); }
class _P extends State<ProfileScreen> {
  late Future f = Api.get('/me');
  void _r() => setState(() => f = Api.get('/me'));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return Center(child: TextButton(onPressed: _r, child: const Text('تعذر التحميل، أعد المحاولة')));
    final me = s.data as Map;
    final nm = '${me['full_name']}';
    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(child: CircleAvatar(radius: 40, backgroundColor: const Color(0xFFE8F5E9), child: Text(nm.isEmpty ? '؟' : nm.substring(0, 1), style: const TextStyle(fontSize: 32, color: Color(0xFF2E7D5B))))),
      const SizedBox(height: 8),
      Center(child: Text(nm, style: Theme.of(c).textTheme.titleLarge)),
      Center(child: Text('الكود المجهول: ${me['anon_code']} • ${me['area'] ?? ''}')),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text('${me['items_offered'] ?? 0}', style: Theme.of(c).textTheme.headlineSmall), const Text('أغراض عرضتها')])))),
        Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text('${me['handovers'] ?? 0}', style: Theme.of(c).textTheme.headlineSmall), const Text('تسليمات ناجحة')])))),
      ]),
      if (me['created_at'] != null) Center(child: Text('عضو منذ ${'${me['created_at']}'.split('T').first}')),
      const Divider(),
      if (me['role'] == 'admin') ListTile(leading: const Icon(Icons.admin_panel_settings), title: const Text('لوحة الإدارة'), trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('لوحة الإدارة')), body: const AdminScreen())))),
      ListTile(leading: const Icon(Icons.privacy_tip_outlined), title: const Text('الخصوصية وشروط الاستخدام'), trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => const LegalScreen()))),
      ListTile(leading: const Icon(Icons.logout), title: const Text('تسجيل الخروج'), onTap: () => Session.clear()),
      TextButton(onPressed: () async {
        final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(title: const Text('حذف الحساب'), content: const Text('هتتمسح بياناتك الشخصية وإعلاناتك المتاحة. مش هينفع نرجعها.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف نهائي'))]));
        if (ok == true) { await Api.delete('/me'); await Session.clear(); }
      }, child: const Text('حذف حسابي', style: TextStyle(color: Colors.red))),
    ]);
  });
}
