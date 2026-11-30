# الإعداد (كله مجاني)
## 1. Supabase (مجاني)
1. أنشئ مشروعا على supabase.com (الخطة المجانية). مشاريع الخطة المجانية بتتوقف لو مفيش نشاط 7 أيام، وفيها حدود للمساحة والمستخدمين النشطين شهريا. راجع صفحة الأسعار قبل الإطلاق.
2. من SQL Editor شغّل بالترتيب: `supabase/migrations/0001_schema.sql` ثم `0002_security.sql`.
3. من Project Settings > API خذ: Project URL و anon key (للتطبيق) و JWT Secret (للباك إند فقط).
4. من Project Settings > Database خذ رابط الاتصال (للباك إند فقط).
5. Authentication > Providers > Email: فعّل. يُفضّل تفعيل تأكيد البريد.
6. أول أدمن: سجّل من التطبيق ثم من SQL Editor: `update profiles set role='admin' where email='بريدك';`

## 2. الباك إند (Render مجاني)
- ارفع المشروع على GitHub، وأنشئ Web Service على Render (Free)، Root Directory: `backend`.
- Build: `pip install -r requirements.txt` | Start: `uvicorn app.main:app --host 0.0.0.0 --port $PORT`
- المتغيرات من `.env.example`. ملاحظة: الخدمة المجانية بتنام بعد 15 دقيقة بدون زيارات، وأول طلب بعدها يأخذ حوالي دقيقة.
- ملاحظة: `create_all` في الكود للتجربة فقط. في الإنتاج الجداول من migrations.

## 3. التطبيق (APK)
1. ثبّت Flutter. داخل `mobile/`: `flutter create . --platforms=android,ios` (لتوليد مجلدات المنصات) ثم `flutter pub get`.
2. أنشئ `env.json` بالقيم الثلاث (API_URL, SUPABASE_URL, SUPABASE_ANON_KEY).
3. `flutter build apk --release --dart-define-from-file=env.json` والناتج في `build/app/outputs/flutter-apk/`.
4. الإشعارات الفورية FCM اختيارية وتحتاج ملف google-services.json من حسابك على Firebase (مجاني). بدونها يشتغل مركز الإشعارات داخل التطبيق.

## 4. الاختبار
`cd backend && python -m pytest -q` (5 اختبارات: دورة الطلب كاملة، الإلغاء، صلاحيات الأدمن، الإيقاف والحذف، رفع الصور).
