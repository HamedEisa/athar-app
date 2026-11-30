import 'package:flutter/material.dart';

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});
  static const sections = [
    ['ما نجمعه', 'الاسم، البريد الإلكتروني، رقم الموبايل، المنطقة، الأغراض والصور والرسائل داخل التطبيق.'],
    ['كيف نستخدمه', 'لتشغيل التطبيق فقط. لا نبيع بياناتك ولا نعرض إعلانات.'],
    ['الخصوصية', 'اسمك لا يظهر للطرف الآخر إلا بعد موافقة الطرفين على بدء التسليم. رقم الموبايل والبريد لا يظهران تلقائياً. العنوان التفصيلي لا يُنشر أبداً.'],
    ['الاحتفاظ والحذف', 'تقدر تحذف حسابك من شاشة حسابي. بنمسح بياناتك الشخصية ونحذف إعلاناتك المتاحة، ونحتفظ بسجل تسليم مجهول الهوية.'],
    ['الشروط', 'كل شيء في أثر مجاني. ممنوع البيع أو طلب أي مقابل. المحتوى المخالف بيتحذف والحسابات المسيئة بتتوقف. التسليم باتفاق الطرفين وعلى مسؤوليتهما، فاختاروا مكاناً عاماً وآمناً.'],
    ['ملاحظة', 'هذه نسخة تجريبية لقرية كنيسة دمشيت وتحتاج مراجعة قانونية قبل التوسع.'],
  ];
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الخصوصية وشروط الاستخدام')), body: ListView(padding: const EdgeInsets.all(16), children: [
    for (final s in sections) ...[
      Text(s[0], style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4), Text(s[1]), const SizedBox(height: 16),
    ],
  ]));
}
