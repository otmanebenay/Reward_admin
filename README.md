# Reward Admin — Android

تطبيق Android مستقل لإدارة منصة Reward، وليس موقع ويب ولا جزءاً من تطبيق Reward المخصص للمستخدمين.

## التقنية
- Flutter / Dart
- Android APK
- Supabase Auth لتسجيل الدخول
- التحقق من دور المشرف من الخادم عبر RPC باسم `admin_get_my_role`

## البناء
ينشئ GitHub Actions ملفات منصة Android ثم ينفذ:
```bash
flutter pub get
flutter analyze
flutter build apk --release
```
ينتج ملف APK باسم `app-release.apk` ضمن artifacts في تشغيل GitHub Actions.

## إعداد Supabase
مرّر القيم وقت البناء، ولا تضع مفاتيح الخادم:
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```
لا تستخدم `service_role` داخل التطبيق مطلقاً.

## شرط الأمان قبل تفعيل الدخول
بعد نجاح تسجيل الدخول، يستدعي التطبيق RPC باسم `admin_get_my_role`. يجب إنشاء هذه الدالة ومراجعة صلاحياتها في Supabase قبل اعتماد التطبيق. إذا لم تكن الدالة موجودة أو لم تُرجع دوراً مسموحاً، فلن يفتح التطبيق لوحة الإدارة وسيُنهي جلسة الدخول.

الأدوار التي يتعرف عليها التطبيق حالياً: `owner`, `admin`, `finance`, `support`, `viewer`.

## الفصل عن Reward
- لا يحتوي هذا المستودع على كود تطبيق Reward للمستخدمين.
- لا تُضاف واجهات الإدارة إلى تطبيق Reward.
- يمكن مشاركة مشروع Supabase فقط مع فرض صلاحيات خادمية مستقلة ومحددة.
- لا تُمنح صلاحية `owner` تلقائياً لأي حساب. إضافة المالك الأول تتطلب خطوة إدارية منفصلة وموافقة صريحة.

## الحالة
أُضيف الهيكل الأولي لتطبيق Flutter وواجهة الدخول وتجهيز بناء APK. لم يتم بعد اختبار البناء أو ربط إعدادات Supabase أو إنشاء RPC الإدارية.
