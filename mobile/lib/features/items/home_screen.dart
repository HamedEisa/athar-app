import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api.dart';
import '../../core/strings.dart';
import '../requests/requests_screen.dart';
import '../admin/admin_screen.dart';
import 'item_form.dart';
import '../auth/profile_screen.dart';
import 'item_detail.dart';

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState() => _H(); }
class _H extends State<HomeScreen> {
  int tab = 0; bool isAdmin = false;
  @override void initState() { super.initState(); _init(); }
  Future<void> _init() async {
    try { final m = await Api.get('/me'); if (mounted) setState(() => isAdmin = m['role'] == 'admin'); }
    catch (e) { if (e is ApiError && e.code == 403) { /* لا يوجد ملف شخصي بعد */ } }
  }
  @override
  Widget build(BuildContext context) {
    final pages = [const Browse(), const RequestsScreen(), const NotificationsScreen(), const ProfileScreen(), if (isAdmin) const AdminScreen()];
    return Scaffold(
      appBar: AppBar(title: const Text(appName), actions: [IconButton(icon: const Icon(Icons.logout), tooltip: 'خروج', onPressed: () => Supabase.instance.client.auth.signOut())]),
      body: pages[tab.clamp(0, pages.length - 1)],
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ItemForm())),
        icon: const Icon(Icons.add), label: const Text('أضف غرضاً للتبرع')) : null,
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: [
        const NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
        const NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'طلباتي'),
        const NavigationDestination(icon: Icon(Icons.notifications), label: 'الإشعارات'),
        const NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        if (isAdmin) const NavigationDestination(icon: Icon(Icons.admin_panel_settings), label: 'الإدارة'),
      ]));
  }
}

class Browse extends StatefulWidget { const Browse({super.key}); @override State<Browse> createState() => _B(); }
class _B extends State<Browse> {
  String q = ''; String? cond; String? cat; List cats = [];
  Future? f;
  @override void initState() { super.initState(); f = _load(); Api.get('/categories').then((c) => setState(() => cats = c)).catchError((_) => null); }
  Future _load() { final p = <String, String>{if (q.isNotEmpty) 'q': q, if (cond != null) 'condition': cond!, if (cat != null) 'category_id': cat!};
    return Api.get('/items?${Uri(queryParameters: p).query}'); }
  void _r() => setState(() => f = _load());
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(8), child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث عن غرض'), onSubmitted: (v) { q = v; _r(); })),
    SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: [
      for (final e in conditions.entries) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text(e.value), selected: cond == e.key, onSelected: (s) { cond = s ? e.key : null; _r(); })),
      for (final c in cats) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text(c['name_ar']), selected: cat == c['id'], onSelected: (s) { cat = s ? c['id'] : null; _r(); })),
    ])),
    Expanded(child: FutureBuilder(future: f, builder: (c, s) {
      if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${s.error is ApiError ? (s.error as ApiError).arabic : 'تأكد من الاتصال بالإنترنت'}'), TextButton(onPressed: _r, child: const Text('إعادة المحاولة'))]));
      final items = s.data as List;
      if (items.isEmpty) return const Center(child: Text('لا توجد أغراض متاحة الآن. كن أول من يعطي!'));
      return RefreshIndicator(onRefresh: () async => _r(), child: ListView.builder(itemCount: items.length, itemBuilder: (c, i) {
        final it = items[i];
        return Card(child: ListTile(title: Text(it['title']), subtitle: Text('${conditions[it['condition']]} • ${it['area']}\n$freeLabel'), isThreeLine: true,
          onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ItemDetail(item: it)))));
      }));
    })),
  ]);
}
