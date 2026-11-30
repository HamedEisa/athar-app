import 'package:flutter/material.dart';
import '../../core/api.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 5, child: Scaffold(
    appBar: AppBar(title: const Text('لوحة الإدارة'), bottom: const TabBar(isScrollable: true, tabs: [Tab(text: 'البلاغات'), Tab(text: 'التصنيفات'), Tab(text: 'القرى'), Tab(text: 'المستخدمون'), Tab(text: 'السجل')])),
    body: const TabBarView(children: [_Reports(), _Cats(), _Villages(), _Users(), _Audit()])));
}

Widget _wait(AsyncSnapshot s, Widget Function(List) ok) {
  if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
  if (s.hasError) return const Center(child: Text('غير مسموح أو تعذر التحميل'));
  return ok(s.data as List);
}

class _Reports extends StatefulWidget { const _Reports(); @override State<_Reports> createState() => _RS(); }
class _RS extends State<_Reports> {
  late Future f = Api.get('/admin/reports');
  void _r() => setState(() => f = Api.get('/admin/reports'));
  Future<void> _do(String p) async { try { await Api.post(p); } catch (_) {} _r(); }
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) => _wait(s, (rs) => rs.isEmpty ? const Center(child: Text('لا توجد بلاغات')) : ListView(children: [
    for (final r in rs) Card(child: ListTile(
      title: Text('${r['target_type'] == 'handover' ? 'نزاع تسليم' : r['target_type']}: ${r['reason']}'),
      trailing: Wrap(children: [
        if (r['target_type'] == 'item') IconButton(icon: const Icon(Icons.delete), tooltip: 'حذف الإعلان', onPressed: () => _do('/admin/items/${r['target_id']}/remove')),
        if (r['target_type'] == 'user') IconButton(icon: const Icon(Icons.block), tooltip: 'إيقاف الحساب', onPressed: () => _do('/admin/users/${r['target_id']}/suspend')),
        IconButton(icon: const Icon(Icons.check), tooltip: 'تم الحل', onPressed: () => _do('/admin/reports/${r['id']}/resolve'))])))])));
}

class _Cats extends StatefulWidget { const _Cats(); @override State<_Cats> createState() => _CS(); }
class _CS extends State<_Cats> {
  late Future f = Api.get('/admin/categories'); final ar = TextEditingController(); final en = TextEditingController();
  void _r() => setState(() => f = Api.get('/admin/categories'));
  Future<void> _add() async {
    if (ar.text.trim().isEmpty || en.text.trim().isEmpty) return;
    final slug = en.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    try { await Api.post('/admin/categories?slug=${Uri.encodeQueryComponent(slug)}&name_ar=${Uri.encodeQueryComponent(ar.text.trim())}&name_en=${Uri.encodeQueryComponent(en.text.trim())}'); ar.clear(); en.clear(); } catch (_) {}
    _r();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) => _wait(s, (cs) => ListView(padding: const EdgeInsets.all(8), children: [
    for (final x in cs) SwitchListTile(title: Text('${x['name_ar']}'), value: x['active'] == true, onChanged: (_) async { try { await Api.post('/admin/categories/${x['id']}/toggle'); } catch (_) {} _r(); }),
    const Divider(), TextField(controller: ar, decoration: const InputDecoration(labelText: 'الاسم بالعربي')), TextField(controller: en, decoration: const InputDecoration(labelText: 'الاسم بالإنجليزي')),
    FilledButton(onPressed: _add, child: const Text('إضافة تصنيف'))])));
}

class _Villages extends StatefulWidget { const _Villages(); @override State<_Villages> createState() => _VS(); }
class _VS extends State<_Villages> {
  late Future f = Api.get('/admin/villages'); final ar = TextEditingController(); final en = TextEditingController();
  void _r() => setState(() => f = Api.get('/admin/villages'));
  Future<void> _add() async {
    if (ar.text.trim().isEmpty || en.text.trim().isEmpty) return;
    try { await Api.post('/admin/villages?name_ar=${Uri.encodeQueryComponent(ar.text.trim())}&name_en=${Uri.encodeQueryComponent(en.text.trim())}'); ar.clear(); en.clear(); } catch (_) {}
    _r();
  }
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) => _wait(s, (vs) => ListView(padding: const EdgeInsets.all(8), children: [
    for (final v in vs) ListTile(title: Text('${v['name_ar']}'), subtitle: Text('${v['name_en']}')),
    const Divider(), TextField(controller: ar, decoration: const InputDecoration(labelText: 'اسم القرية بالعربي')), TextField(controller: en, decoration: const InputDecoration(labelText: 'اسم القرية بالإنجليزي')),
    FilledButton(onPressed: _add, child: const Text('إضافة قرية'))])));
}

class _Users extends StatefulWidget { const _Users(); @override State<_Users> createState() => _US(); }
class _US extends State<_Users> {
  late Future f = Api.get('/admin/users');
  void _r() => setState(() => f = Api.get('/admin/users'));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) => _wait(s, (us) => ListView(children: [
    for (final u in us) ListTile(title: Text('${u['name']}'), subtitle: Text('${u['anon_code']} • ${u['role']}${u['suspended'] == true ? ' • موقوف' : ''}'),
      trailing: u['role'] == 'admin' ? null : TextButton(onPressed: () async { try { await Api.post('/admin/users/${u['id']}/suspend?suspended=${u['suspended'] != true}'); } catch (_) {} _r(); }, child: Text(u['suspended'] == true ? 'تفعيل' : 'إيقاف')))])));
}

class _Audit extends StatelessWidget {
  const _Audit();
  @override
  Widget build(BuildContext context) => FutureBuilder(future: Api.get('/admin/audit'), builder: (c, s) => _wait(s, (ls) => ListView(children: [
    for (final l in ls) ListTile(dense: true, title: Text('${l['action']}'), subtitle: Text('${l['at']}'.split('.').first))])));
}
