import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/api.dart';

class ChatScreen extends StatefulWidget { final String requestId; const ChatScreen({super.key, required this.requestId}); @override State<ChatScreen> createState() => _C(); }
class _C extends State<ChatScreen> {
  List msgs = []; final t = TextEditingController(); Timer? timer;
  @override void initState() { super.initState(); _load(); timer = Timer.periodic(const Duration(seconds: 5), (_) => _load()); }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  Future<void> _load() async { try { final m = await Api.get('/requests/${widget.requestId}/messages'); if (mounted) setState(() => msgs = m); } catch (_) {} }
  Future<void> _send() async {
    if (t.text.trim().isEmpty) return;
    final b = t.text.trim(); t.clear();
    try { await Api.post('/requests/${widget.requestId}/messages', {'body': b}); _load(); } catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر الإرسال'))); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('المحادثة')), body: Column(children: [
    Expanded(child: msgs.isEmpty ? const Center(child: Text('ابدأ المحادثة')) : ListView(children: [for (final m in msgs) Align(
      alignment: m['mine'] ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Card(color: m['mine'] ? Theme.of(context).colorScheme.primaryContainer : null, child: Padding(padding: const EdgeInsets.all(10), child: Text(m['body']))))])),
    Padding(padding: const EdgeInsets.all(8), child: Row(children: [Expanded(child: TextField(controller: t, decoration: const InputDecoration(hintText: 'اكتب رسالة'))), IconButton(icon: const Icon(Icons.send), onPressed: _send)])),
  ]));
}
