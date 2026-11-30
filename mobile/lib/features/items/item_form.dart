import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/strings.dart';

/// لا يوجد حقل سعر. كل الأغراض مجانية.
class ItemForm extends StatefulWidget { const ItemForm({super.key}); @override State<ItemForm> createState() => _F(); }
class _F extends State<ItemForm> {
  final title = TextEditingController(), desc = TextEditingController(), area = TextEditingController();
  String cond = 'good'; String pick = 'pickup'; String? cat; List cats = []; bool busy = false;
  @override void initState() { super.initState(); Api.get('/categories').then((c) => setState(() { cats = c; cat = c.isNotEmpty ? c[0]['id'] : null; })); }
  Future<void> save() async {
    setState(() => busy = true);
    try {
      await Api.post('/items', {'title': title.text.trim(), 'category_id': cat, 'description': desc.text, 'condition': cond, 'area': area.text.trim(), 'pickup_pref': pick});
      if (mounted) Navigator.pop(context);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر الحفظ'))); }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('غرض جديد')), body: ListView(padding: const EdgeInsets.all(16), children: [
    TextField(controller: title, decoration: const InputDecoration(labelText: 'اسم الغرض')),
    DropdownButtonFormField<String>(value: cat, items: [for (final c in cats) DropdownMenuItem(value: c['id'] as String, child: Text(c['name_ar']))], onChanged: (v) => cat = v, decoration: const InputDecoration(labelText: 'التصنيف')),
    DropdownButtonFormField<String>(value: cond, items: [for (final e in conditions.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => cond = v!, decoration: const InputDecoration(labelText: 'الحالة')),
    TextField(controller: desc, maxLines: 4, decoration: const InputDecoration(labelText: 'الوصف')),
    TextField(controller: area, decoration: const InputDecoration(labelText: 'المنطقة العامة (بدون عنوان تفصيلي)')),
    DropdownButtonFormField<String>(value: pick, items: [for (final e in pickup.entries) DropdownMenuItem(value: e.key, child: Text(e.value))], onChanged: (v) => pick = v!, decoration: const InputDecoration(labelText: 'التسليم')),
    const SizedBox(height: 8), const Text(freeLabel),
    const Text('رفع الصور: مرحلة 3 (يحتاج ضبط Supabase Storage، راجع docs/SETUP_AR.md)'),
    const SizedBox(height: 16), FilledButton(onPressed: busy ? null : save, child: const Text('نشر')),
  ]));
}
