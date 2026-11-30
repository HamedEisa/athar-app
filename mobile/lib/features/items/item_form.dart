import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/api.dart';
import '../../core/strings.dart';

/// لا يوجد حقل سعر. كل الأغراض مجانية.
class ItemForm extends StatefulWidget { final Map? existing; const ItemForm({super.key, this.existing}); @override State<ItemForm> createState() => _F(); }
class _F extends State<ItemForm> {
  final title = TextEditingController(), desc = TextEditingController(), area = TextEditingController();
  List<XFile> picked = [];
  String cond = 'good'; String pick = 'pickup'; String? cat; List cats = []; bool busy = false;
  @override void initState() { super.initState();
    final e = (widget as ItemForm).existing;
    if (e != null) { title.text = e['title']; desc.text = e['description'] ?? ''; area.text = e['area'] ?? ''; cond = e['condition']; pick = e['pickup_pref']; cat = e['category_id']; } Api.get('/categories').then((c) => setState(() { cats = c; cat = c.isNotEmpty ? c[0]['id'] : null; })); }
  Future<void> save() async {
    setState(() => busy = true);
    try {
      final uid = Supabase.instance.client.auth.currentUser!.id;
      final paths = <String>[];
      for (final f in picked) {
        final ext = f.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
        final ct = ext == 'png' ? 'image/png' : 'image/jpeg';
        final bytes = await File(f.path).readAsBytes();
        await Api.post('/uploads/check', {'content_type': ct, 'size': bytes.length});
        final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$ext';
        await Supabase.instance.client.storage.from('item-photos').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: ct));
        paths.add(path);
      }
      final ex = (widget as ItemForm).existing;
      final body = {'title': title.text.trim(), 'description': desc.text, 'condition': cond, 'area': area.text.trim(), 'pickup_pref': pick, if (paths.isNotEmpty) 'photos': paths};
      if (ex != null) { await Api.patch('/items/${ex['id']}', body); }
      else { await Api.post('/items', {...body, 'category_id': cat}); }
      if (mounted) Navigator.pop(context);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر الحفظ'))); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text((widget as ItemForm).existing == null ? 'غرض جديد' : 'تعديل الغرض')), body: ListView(padding: const EdgeInsets.all(16), children: [
    TextField(controller: title, decoration: const InputDecoration(labelText: 'اسم الغرض')),
    DropdownButtonFormField<String>(value: cat, items: [for (final c in cats) DropdownMenuItem(value: c['id'] as String, child: Text(c['name_ar']))], onChanged: (v) => cat = v, decoration: const InputDecoration(labelText: 'التصنيف')),
    DropdownButtonFormField<String>(value: cond, items: [for (final e in conditions.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => cond = v!, decoration: const InputDecoration(labelText: 'الحالة')),
    TextField(controller: desc, maxLines: 4, decoration: const InputDecoration(labelText: 'الوصف')),
    TextField(controller: area, decoration: const InputDecoration(labelText: 'المنطقة العامة (بدون عنوان تفصيلي)')),
    DropdownButtonFormField<String>(value: pick, items: [for (final e in pickup.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => pick = v!, decoration: const InputDecoration(labelText: 'التسليم')),
    const SizedBox(height: 8), const Text(freeLabel),
    OutlinedButton.icon(icon: const Icon(Icons.add_a_photo), label: Text('إضافة صور (${picked.length}/6)'),
      onPressed: () async { final r = await ImagePicker().pickMultiImage(limit: 6, imageQuality: 80, maxWidth: 1600); if (r.isNotEmpty) setState(() => picked = r.take(6).toList()); }),
    const SizedBox(height: 16), FilledButton(onPressed: busy ? null : save, child: const Text('نشر')),
  ]));
}
