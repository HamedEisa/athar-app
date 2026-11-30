import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/strings.dart';
import '../chat/chat_screen.dart';

class RequestsScreen extends StatefulWidget { const RequestsScreen({super.key}); @override State<RequestsScreen> createState() => _Q(); }
class _Q extends State<RequestsScreen> {
  Future? f; @override void initState() { super.initState(); f = Api.get('/requests'); }
  void _r() => setState(() => f = Api.get('/requests'));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return Center(child: TextButton(onPressed: _r, child: const Text('تعذر التحميل، أعد المحاولة')));
    final rs = s.data as List;
    if (rs.isEmpty) return const Center(child: Text('لا توجد طلبات بعد'));
    return RefreshIndicator(onRefresh: () async => _r(), child: ListView(children: [for (final r in rs) _tile(c, r)]));
  });
  Widget _tile(BuildContext c, Map r) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(r['item_title'], style: Theme.of(c).textTheme.titleMedium),
    Text('${r['role'] == 'owner' ? 'أنت المتبرع' : 'أنت الطالب'} • ${statuses[r['status']]}'),
    Text(r['identity_revealed'] ? 'الطرف الآخر: ${r['other']['full_name']}' : 'الطرف الآخر: ${r['other']['anon_code']} (الهوية مخفية)'),
    if (r['cancel_reason'] != null) Text('سبب الإلغاء: ${r['cancel_reason']}'),
    Wrap(spacing: 8, children: [
      if (r['role'] == 'owner' && r['status'] == 'pending') ...[
        FilledButton(onPressed: () => _do(c, '/requests/${r['id']}/accept'), child: const Text('قبول')),
        OutlinedButton(onPressed: () => _do(c, '/requests/${r['id']}/reject'), child: const Text('رفض'))],
      if (r['status'] == 'accepted') ...[
        OutlinedButton(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ChatScreen(requestId: r['id']))), child: const Text('محادثة')),
        if (!r['my_start']) FilledButton(onPressed: () => _do(c, '/requests/${r['id']}/handover/start'), child: const Text('أوافق على بدء التسليم وكشف هويتي')),
        if (r['identity_revealed'] && r['my_phone_ok'] != true) OutlinedButton(onPressed: () => _do(c, '/requests/${r['id']}/phone/share'), child: const Text('أوافق على مشاركة رقم موبايلي')),
        if (r['identity_revealed'] && r['other']['phone'] != null) Text('رقم الطرف الآخر: ${r['other']['phone']}'),
        if (r['identity_revealed'] && !r['my_done']) FilledButton(onPressed: () => _do(c, '/requests/${r['id']}/handover/confirm'), child: const Text('تم التسليم')),
      ],
      if (r['status'] == 'accepted') TextButton(onPressed: () => _block(c, r['other']['anon_code'] as String), child: const Text('حظر')),
      if (r['status'] == 'pending' || r['status'] == 'accepted') TextButton(onPressed: () => _cancel(c, r['id']), child: const Text('إلغاء')),
    ]),
  ])));
  Future<void> _do(BuildContext c, String p) async {
    final m = ScaffoldMessenger.of(c);
    try { await Api.post(p); _r(); } catch (e) { m.showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر التنفيذ'))); }
  }
  Future<void> _block(BuildContext c, String code) async {
    final m = ScaffoldMessenger.of(c);
    try { await Api.post('/blocks', {'anon_code': code}); m.showSnackBar(const SnackBar(content: Text('تم الحظر'))); } catch (e) { m.showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر الحظر'))); }
  }
  Future<void> _cancel(BuildContext c, String id) async {
    final t = TextEditingController();
    final ok = await showDialog<bool>(context: c, builder: (_) => AlertDialog(title: const Text('سبب الإلغاء (إجباري)'), content: TextField(controller: t),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('رجوع')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('تأكيد الإلغاء'))]));
    if (ok != true) return;
    if (t.text.trim().length < 3) { if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('اكتب سبب الإلغاء'))); return; }
    try { await Api.post('/requests/$id/cancel', {'reason': t.text.trim()}); _r(); } catch (_) {}
  }
}

class NotificationsScreen extends StatefulWidget { const NotificationsScreen({super.key}); @override State<NotificationsScreen> createState() => _N(); }
class _N extends State<NotificationsScreen> {
  late Future f = Api.get('/notifications');
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return Center(child: TextButton(onPressed: () => setState(() => f = Api.get('/notifications')), child: const Text('أعد المحاولة')));
    final ns = s.data as List;
    if (ns.isEmpty) return const Center(child: Text('لا توجد إشعارات'));
    return ListView(children: [for (final n in ns) ListTile(leading: Icon(n['read'] ? Icons.notifications_none : Icons.notifications_active), title: Text(n['text']),
      onTap: () async { await Api.post('/notifications/${n['id']}/read'); setState(() => f = Api.get('/notifications')); })]);
  });
}
