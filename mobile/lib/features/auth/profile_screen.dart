import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api.dart';
import '../items/item_form.dart';

class ProfileScreen extends StatefulWidget { const ProfileScreen({super.key}); @override State<ProfileScreen> createState() => _P(); }
class _P extends State<ProfileScreen> {
  late Future f = Future.wait([Api.get('/me'), Api.get('/items/mine')]);
  void _r() => setState(() => f = Future.wait([Api.get('/me'), Api.get('/items/mine')]));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return Center(child: TextButton(onPressed: _r, child: const Text('تعذر التحميل، أعد المحاولة')));
    final me = (s.data as List)[0] as Map; final items = (s.data as List)[1] as List;
    return ListView(padding: const EdgeInsets.all(12), children: [
      ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(me['full_name']), subtitle: Text('الكود المجهول: ${me['anon_code']}\n${me['area']}')),
      Text('الأغراض المعروضة: ${me['items_offered']} • التسليمات الناجحة: ${me['handovers']}'),
      const Divider(), const Text('إعلاناتي'),
      for (final it in items) Card(child: ListTile(title: Text(it['title']), subtitle: Text(it['status']),
        trailing: Wrap(children: [
          if (it['status'] == 'available') IconButton(icon: const Icon(Icons.edit), tooltip: 'تعديل', onPressed: () async { await Navigator.push(c, MaterialPageRoute(builder: (_) => ItemForm(existing: it))); _r(); }),
          if (it['status'] == 'available') IconButton(icon: const Icon(Icons.delete), tooltip: 'حذف', onPressed: () async { try { await Api.delete('/items/${it['id']}'); } catch (_) {} _r(); }),
        ]))),
      const Divider(),
      TextButton(onPressed: () async {
        final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(title: const Text('حذف الحساب'), content: const Text('هتتمسح بياناتك الشخصية وإعلاناتك المتاحة. مش هينفع نرجعها.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف نهائي'))]));
        if (ok == true) { await Api.delete('/me'); await Supabase.instance.client.auth.signOut(); }
      }, child: const Text('حذف حسابي', style: TextStyle(color: Colors.red))),
    ]);
  });
}
