import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/widgets.dart';
import '../../core/strings.dart';

/// شاشة البداية ثم التعريف (مرة واحدة فقط)
class Intro extends StatefulWidget { final Widget child; const Intro({super.key, required this.child}); @override State<Intro> createState() => _I(); }
class _I extends State<Intro> {
  int stage = 0; // 0 شاشة البداية، 1 التعريف، 2 التطبيق
  @override void initState() { super.initState(); _go(); }
  Future<void> _go() async {
    final p = await SharedPreferences.getInstance();
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() => stage = (p.getBool('onboarded') ?? false) ? 2 : 1);
  }
  Future<void> _done() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('onboarded', true);
    if (mounted) setState(() => stage = 2);
  }
  @override
  Widget build(BuildContext context) {
    if (stage == 2) return widget.child;
    if (stage == 1) return Onboarding(onDone: _done);
    return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const AtharLogo(size: 110), const SizedBox(height: 20),
      Text(appName, style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF2E7D5B))),
      const SizedBox(height: 8), const Text(tagline),
    ])));
  }
}

class Onboarding extends StatefulWidget { final VoidCallback onDone; const Onboarding({super.key, required this.onDone}); @override State<Onboarding> createState() => _O(); }
class _O extends State<Onboarding> {
  final c = PageController(); int i = 0;
  static const pages = [
    [Icons.volunteer_activism, 'العطاء مجاني. دائماً.', 'أثر مكان لأهل القرية يعطوا فيه الحاجات اللي مش محتاجينها لمن يحتاجها. من غير فلوس ومن غير بيع.'],
    [Icons.lock_outline, 'خصوصيتك محمية', 'اسمك ورقمك مخفيين تماماً. مش بيظهروا غير لما أنت والطرف التاني توافقوا على بدء التسليم.'],
    [Icons.handshake_outlined, 'ازاي بيشتغل؟', 'انشر غرضك، أو اطلب اللي محتاجه. صاحب الغرض بيختار، وتتفقوا في المحادثة، وتأكدوا التسليم.'],
  ];
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Column(children: [
    Expanded(child: PageView(controller: c, onPageChanged: (v) => setState(() => i = v), children: [
      for (final p in pages) Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(p[0] as IconData, size: 96, color: const Color(0xFF2E7D5B)), const SizedBox(height: 28),
        Text(p[1] as String, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 14), Text(p[2] as String, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
      ])),
    ])),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var k = 0; k < pages.length; k++) Container(margin: const EdgeInsets.all(4), width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: k == i ? const Color(0xFF2E7D5B) : Colors.grey.shade300))]),
    Padding(padding: const EdgeInsets.all(20), child: SizedBox(width: double.infinity, child: FilledButton(
      onPressed: () { if (i < pages.length - 1) { c.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut); } else { widget.onDone(); } },
      child: Text(i < pages.length - 1 ? 'التالي' : 'ابدأ')))),
  ])));
}
