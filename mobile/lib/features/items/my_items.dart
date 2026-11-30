import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/strings.dart';
import 'item_form.dart';

class MyItems extends StatefulWidget { const MyItems({super.key}); @override State<MyItems> createState() => _M(); }
class _M extends State<MyItems> {
  late Future f = Api.get('/items/mine');
  void _r() => setState(() => f = Api.get('/items/mine'));
  @override
  Widget build(BuildContext context) => FutureBuilder(future: f, builder: (c, s) {
    if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (s.hasError) return Center(child: TextButton(onPressed: _r, child: const Text('تعذر التحميل، أعد المحاولة')));
    final items = s.data as List;
    if (items.isEmpty) return const Center(child: Text('لسه ما نشرتش أي غرض'));
    return RefreshIndicator(onRefresh: () async => _r(), child: ListView(children: [for (final it in items) Card(child: ListTile(title: Text('${it['title']}'), subtitle: Text('${statuses[it['status']] ?? it['status']}'),
      trailing: Wrap(children: [
        if (it['status'] == 'available') IconButton(icon: const Icon(Icons.edit), tooltip: 'تعديل', onPressed: () async { await Navigator.push(c, MaterialPageRoute(builder: (_) => ItemForm(existing: it as Map))); _r(); }),
        if (it['status'] == 'expired') TextButton(onPressed: () async { try { await Api.post('/items/${it['id']}/renew'); } catch (_) {} _r(); }, child: const Text('تجديد')),
        if (it['status'] == 'available') IconButton(icon: const Icon(Icons.delete), tooltip: 'حذف', onPressed: () async { try { await Api.delete('/items/${it['id']}'); } catch (_) {} _r(); }),
      ])))]));
  });
}
