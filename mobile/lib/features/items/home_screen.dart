import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/strings.dart';
import '../../core/widgets.dart';
import '../requests/requests_screen.dart';
import 'item_form.dart';
import 'my_items.dart';
import '../auth/profile_screen.dart';

/// التبويبات الخمسة: الرئيسية، استكشف، إضافة، نشاطي، حسابي
class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState() => _H(); }
class _H extends State<HomeScreen> {
  int tab = 0;
  void go(int i) => setState(() => tab = i);
  Future<void> _add() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const ItemForm()));
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[HomeTab(goTab: go, onAdd: _add), const Browse(), const SizedBox(), const ActivityScreen(), const ProfileScreen()];
    return Scaffold(
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) { if (i == 2) { _add(); } else { go(i); } }, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.search), label: 'استكشف'),
        NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'إضافة'),
        NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'نشاطي'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]));
  }
}

const _catIcons = [Icons.chair_outlined, Icons.devices_other, Icons.checkroom, Icons.menu_book_outlined, Icons.toys_outlined, Icons.home_repair_service_outlined, Icons.kitchen_outlined, Icons.sports_soccer_outlined, Icons.shopping_basket_outlined, Icons.category_outlined];

class HomeTab extends StatefulWidget { final void Function(int) goTab; final Future<void> Function() onAdd; const HomeTab({super.key, required this.goTab, required this.onAdd}); @override State<HomeTab> createState() => _HT(); }
class _HT extends State<HomeTab> {
  Future<List>? f;
  String name = '';
  final search = TextEditingController();
  @override void initState() { super.initState(); f = _load(); Api.get('/me').then((m) { if (mounted) setState(() => name = '${m['full_name']}'.split(' ').first); }).catchError((_) => null); }
  Future<List> _load() async {
    final r = await Future.wait([Api.get('/categories'), Api.get('/items?limit=20')]);
    return r;
  }
  void _r() => setState(() => f = _load());
  void _explore({String? q, String? cat}) {
    exploreFilter.value = {if (q != null && q.isNotEmpty) 'q': q, if (cat != null) 'cat': cat};
    widget.goTab(1);
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(onRefresh: () async => _r(), child: ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [
      const AtharLogo(size: 44), const SizedBox(width: 10),
      Expanded(child: Text(appName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF2E7D5B)))),
      IconButton(icon: const Icon(Icons.notifications_outlined), tooltip: 'الإشعارات', onPressed: () { activityTab.value = 1; widget.goTab(3); }),
    ]),
    const SizedBox(height: 12),
    Text(name.isEmpty ? 'أهلاً بيك في أثر' : 'أهلاً يا $name', style: Theme.of(context).textTheme.titleLarge),
    const Text(tagline),
    const SizedBox(height: 12),
    TextField(controller: search, textInputAction: TextInputAction.search, decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'ابحث عن غرض', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24))),
      onSubmitted: (v) => _explore(q: v.trim())),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: FilledButton.icon(onPressed: widget.onAdd, icon: const Icon(Icons.add), label: const Text('أضف غرضاً'))),
      const SizedBox(width: 8),
      Expanded(child: OutlinedButton.icon(onPressed: () { activityTab.value = 0; widget.goTab(3); }, icon: const Icon(Icons.swap_horiz), label: const Text('طلباتي'))),
    ]),
    const SizedBox(height: 16),
    FutureBuilder<List>(future: f, builder: (c, s) {
      if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
      if (s.hasError) return Center(child: Column(children: [Text(s.error is ApiError ? (s.error as ApiError).arabic : 'تأكد من الاتصال بالإنترنت'), TextButton(onPressed: _r, child: const Text('أعد المحاولة'))]));
      final cats = s.data![0] as List; final items = s.data![1] as List;
      final featured = items.where((e) => ((e['photos'] as List?) ?? []).isNotEmpty).take(6).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('التصنيفات', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (var i = 0; i < cats.length; i++)
          ActionChip(avatar: Icon(_catIcons[i % _catIcons.length], size: 18), label: Text('${cats[i]['name_ar']}'), onPressed: () => _explore(cat: cats[i]['id'] as String))]),
        if (featured.isNotEmpty) ...[
          const SizedBox(height: 20), Text('أغراض مميزة', style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 8),
          for (final it in featured) ItemCard(item: it as Map),
        ],
        const SizedBox(height: 20), Text('أضيف حديثاً', style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 8),
        if (items.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('لا توجد أغراض متاحة الآن. كن أول من يعطي!'))),
        for (final it in items.take(10)) ItemCard(item: it as Map),
      ]);
    }),
  ]));
}

class Browse extends StatefulWidget { const Browse({super.key}); @override State<Browse> createState() => _B(); }
class _B extends State<Browse> {
  String q = ''; String? cond; String? cat; List cats = [];
  final qc = TextEditingController();
  Future? f;
  @override void initState() {
    super.initState();
    final pre = exploreFilter.value;
    q = pre['q'] ?? ''; cat = pre['cat']; qc.text = q; exploreFilter.value = {};
    f = _load();
    Api.get('/categories').then((c) { if (mounted) setState(() => cats = c); }).catchError((_) => null);
  }
  Future _load() { final p = <String, String>{if (q.isNotEmpty) 'q': q, if (cond != null) 'condition': cond!, if (cat != null) 'category_id': cat!};
    return Api.get('/items?${Uri(queryParameters: p).query}'); }
  void _r() => setState(() => f = _load());
  @override
  Widget build(BuildContext context) => Column(children: [
    Padding(padding: const EdgeInsets.all(8), child: TextField(controller: qc, textInputAction: TextInputAction.search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث عن غرض'), onSubmitted: (v) { q = v.trim(); _r(); })),
    SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: [
      for (final e in conditions.entries) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text(e.value), selected: cond == e.key, onSelected: (s) { cond = s ? e.key : null; _r(); })),
      for (final c in cats) Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: FilterChip(label: Text('${c['name_ar']}'), selected: cat == c['id'], onSelected: (s) { cat = s ? c['id'] as String : null; _r(); })),
    ])),
    Expanded(child: FutureBuilder(future: f, builder: (c, s) {
      if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if (s.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('${s.error is ApiError ? (s.error as ApiError).arabic : 'تأكد من الاتصال بالإنترنت'}'), TextButton(onPressed: _r, child: const Text('أعد المحاولة'))]));
      final items = s.data as List;
      if (items.isEmpty) return const Center(child: Text('مفيش أغراض بالشكل ده دلوقتي'));
      return RefreshIndicator(onRefresh: () async => _r(), child: ListView.builder(padding: const EdgeInsets.all(8), itemCount: items.length, itemBuilder: (c, i) => ItemCard(item: items[i] as Map)));
    })),
  ]);
}

/// نشاطي: طلباتي، الإشعارات، إعلاناتي
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(length: 3, initialIndex: activityTab.value.clamp(0, 2), child: Column(children: [
    const TabBar(tabs: [Tab(text: 'طلباتي'), Tab(text: 'الإشعارات'), Tab(text: 'إعلاناتي')]),
    const Expanded(child: TabBarView(children: [RequestsScreen(), NotificationsScreen(), MyItems()])),
  ]));
}
