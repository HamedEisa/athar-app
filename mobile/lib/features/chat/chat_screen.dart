import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/api.dart';

class ChatScreen extends StatefulWidget { final String requestId; const ChatScreen({super.key, required this.requestId}); @override State<ChatScreen> createState() => _C(); }
class _C extends State<ChatScreen> {
  List msgs = []; bool blocked = false; final t = TextEditingController(); Timer? timer;
  @override void initState() { super.initState(); _load(); timer = Timer.periodic(const Duration(seconds: 5), (_) => _load()); }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  Future<void> _load() async {
    try {
      final m = await Api.get('/requests/${widget.requestId}/messages');
      if (mounted) setState(() { msgs = m['messages'] as List; blocked = m['blocked'] == true; });
    } catch (_) {}
  }
  void _err(Object e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e is ApiError ? e.arabic : 'تعذر الإرسال'))); }
  Future<void> _send() async {
    if (t.text.trim().isEmpty) return;
    final b = t.text.trim(); t.clear();
    try { await Api.post('/requests/${widget.requestId}/messages', {'body': b}); _load(); } catch (e) { _err(e); }
  }
  Future<void> _sendImage() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
      if (x == null) return;
      final ct = x.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      final path = await Api.uploadImage(await File(x.path).readAsBytes(), ct);
      await Api.post('/requests/${widget.requestId}/messages', {'image_path': path});
      _load();
    } catch (e) { _err(e); }
  }
  String _time(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal(); if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}  ${d.day}/${d.month}';
  }
  Future<void> _report() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(title: const Text('إبلاغ عن مشكلة'), content: TextField(controller: c, decoration: const InputDecoration(hintText: 'اكتب السبب')),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إرسال'))]));
    if (ok != true || c.text.trim().length < 3) return;
    try { await Api.post('/requests/${widget.requestId}/dispute', {'reason': c.text.trim()}); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وصل البلاغ للإدارة'))); } catch (e) { _err(e); }
  }
  Widget _bubble(BuildContext context, Map m) {
    final mine = m['mine'] == true;
    return Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Card(color: mine ? Theme.of(context).colorScheme.primaryContainer : null, child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (m['image'] != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Image.network(Api.photoUrl(m['image'] as String), width: 200, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image))),
        if ((m['body'] as String).isNotEmpty) Text(m['body'] as String),
        Text('${_time(m['created_at'] as String)}${mine ? (m['read'] == true ? '  ✓✓' : '  ✓') : ''}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]))));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('المحادثة'), actions: [IconButton(icon: const Icon(Icons.flag_outlined), tooltip: 'إبلاغ', onPressed: _report)]),
    body: Column(children: [
      Expanded(child: msgs.isEmpty ? const Center(child: Text('ابدأ المحادثة')) : ListView(children: [for (final m in msgs) _bubble(context, m as Map)])),
      if (blocked) const Padding(padding: EdgeInsets.all(12), child: Text('المحادثة متوقفة بسبب الحظر'))
      else Padding(padding: const EdgeInsets.all(8), child: Row(children: [
        IconButton(icon: const Icon(Icons.image), onPressed: _sendImage),
        Expanded(child: TextField(controller: t, decoration: const InputDecoration(hintText: 'اكتب رسالة'))),
        IconButton(icon: const Icon(Icons.send), onPressed: _send)])),
    ]));
}
