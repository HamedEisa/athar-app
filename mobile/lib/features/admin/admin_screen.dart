import 'package:flutter/material.dart';
import '../../core/api.dart';

class AdminScreen extends StatefulWidget { const AdminScreen({super.key}); @override State<AdminScreen> createState() => _A(); }
class _A extends State<AdminScreen> {
  late Future f = Future.wait([Api.get('/admin/stats'), Api.get('/admin/reports')]);
  void _r() => setState(() => f = Future.wait([Api.get('/admin/stats'), Api.get('/admin/reports')]));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return const Center(child: Text('غير مسموح أو تعذر التحميل'));
    final st = (s.data as List)[0] as Map; final rs = (s.data as List)[1] as List;
    return ListView(padding: const EdgeInsets.all(12), children: [
      Text('المستخدمون: ${st['users']} • الأغراض: ${st['items']} • المتاحة: ${st['available']} • التسليمات: ${st['handovers']}'),
      const Divider(), const Text('البلاغات المفتوحة'),
      if (rs.isEmpty) const Text('لا توجد بلاغات'),
      for (final r in rs) Card(child: ListTile(title: Text('${r['target_type']}: ${r['reason']}'), trailing: Wrap(children: [
        if (r['target_type'] == 'item') IconButton(icon: const Icon(Icons.delete), tooltip: 'حذف الإعلان', onPressed: () async { await Api.post('/admin/items/${r['target_id']}/remove'); await Api.post('/admin/reports/${r['id']}/resolve'); _r(); }),
        if (r['target_type'] == 'user') IconButton(icon: const Icon(Icons.block), tooltip: 'إيقاف الحساب', onPressed: () async { await Api.post('/admin/users/${r['target_id']}/suspend'); await Api.post('/admin/reports/${r['id']}/resolve'); _r(); }),
        IconButton(icon: const Icon(Icons.check), tooltip: 'تم', onPressed: () async { await Api.post('/admin/reports/${r['id']}/resolve'); _r(); })]))),
    ]);
  });
}
