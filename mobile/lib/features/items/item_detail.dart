import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api.dart';
import '../../core/strings.dart';

class ItemDetail extends StatelessWidget {
  final Map item; const ItemDetail({super.key, required this.item});
  Future<void> _req(BuildContext c) async {
    final m = ScaffoldMessenger.of(c);
    try { await Api.post('/items/${item['id']}/requests', {}); m.showSnackBar(const SnackBar(content: Text('تم إرسال طلبك. هيوصل إشعار لصاحب الغرض'))); }
    catch (e) { m.showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر الإرسال'))); }
  }
  Future<void> _report(BuildContext c) async {
    final m = ScaffoldMessenger.of(c);
    try { await Api.post('/reports', {'target_type': 'item', 'target_id': item['id'], 'reason': 'إعلان مخالف'}); m.showSnackBar(const SnackBar(content: Text('تم إرسال البلاغ'))); } catch (_) {}
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(item['title']), actions: [IconButton(icon: const Icon(Icons.flag), tooltip: 'إبلاغ', onPressed: () => _report(context))]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      if ((item['photos'] as List).isNotEmpty) SizedBox(height: 220, child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final p in item['photos']) Padding(padding: const EdgeInsets.all(4), child: Image.network(Supabase.instance.client.storage.from('item-photos').getPublicUrl(p), errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)))])),
      Text(freeLabel, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text('الحالة: ${conditions[item['condition']]}'), Text('المنطقة: ${item['area']}'),
      Text('طريقة التسليم: ${pickup[item['pickup_preference'] ?? item['pickup_pref']] ?? ''}'),
      Text('المتبرع: ${item['owner_anon']} (الاسم يظهر فقط بعد موافقة الطرفين)'),
      const SizedBox(height: 12), Text(item['description'] ?? ''),
      const SizedBox(height: 24),
      FilledButton(onPressed: () => _req(context), child: const Text('اطلب الغرض')),
    ]));
}
