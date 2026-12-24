# Reward Admin — Android

تطبيق Android مستقل لإدارة منصة Reward، وليس موقع ويب ولا جزءاً من تطبيق Reward المخصص للمستخدمين.

## التقنية
- Flutter / Dart
- Android APK
- Supabase Auth لتسجيل الدخول
- التحقق من دور المشرف من الخادم عبر RPC باسم `admin_get_my_role`

## بناء APK عبر GitHub Actions
1. افتح إعدادات مستودع `Reward_admin` ثم **Secrets and variables → Actions**.
2. أضف Repository secrets التالية:
   - `SUPABASE_URL`: رابط مشروع Supabase.
   - `SUPABASE_PUBLISHABLE_KEY`: مفتاح Supabase Publishable فقط.
3. شغّل GitHub Actions يدوياً من **Actions → Build Reward Admin Android APK → Run workflow**، أو ادفع تحديثاً إلى فرع `android-app`.
4. بعد نجاح البناء، افتح تشغيل workflow ونزّل artifact باسم `reward-admin-android-apk`.

ينتج البناء ملف `app-release.apk`. إذا لم تُضف القيم أعلاه، قد ينجح بناء APK لكن التطبيق سيعرض أن اتصال Supabase غير مُعد ولن يسمح بتسجيل الدخول.

## البناء محلياً
مرّر القيم وقت البناء:
```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

**مهم:** لا تستخدم مفتاح `service_role` أو أي مفتاح سري داخل التطبيق. مفتاح Publishable مخصص للاستخدام في العملاء، وتبقى الصلاحيات محكومة بالخادم.

## شرط الأمان قبل تفعيل الدخول
بعد نجاح تسجيل الدخول، يستدعي التطبيق RPC باسم `admin_get_my_role`. يجب إنشاء هذه الدالة بصلاحية تنفيذ للمستخدمين المسجلين فقط، وأن تُرجع دور المستخدم الحالي وحده اعتماداً على `auth.uid()`. لم تُنشأ هذه الدالة بعد؛ لذلك لن يفتح التطبيق لوحة الإدارة حتى تجهز الخدمة وتُختبر.

الأدوار التي يتعرف عليها التطبيق حالياً: `owner`, `admin`, `finance`, `support`, `viewer`.

## الفصل عن Reward
- لا يحتوي هذا المستودع على كود تطبيق Reward للمستخدمين.
- لا تُضاف واجهات الإدارة إلى تطبيق Reward.
- يمكن مشاركة مشروع Supabase فقط مع فرض صلاحيات خادمية مستقلة ومحددة.
- صلاحية المالك الأول أُضيفت بشكل منفصل بعد موافقة صريحة.

## الحالة الحالية
المشروع يحتوي على واجهة دخول ولوحة إدارة أولية وأقسام متصلة بعدد من RPCs الخادمية. توجد وظائف متقدمة ما زالت بحاجة إلى مراجعة تكامل واختبارات تشغيلية؛ وجود القسم أو الدالة لا يعني اكتمال جميع سيناريوهات العمل. راجع حالة GitHub Actions وآخر إصدار APK قبل توزيعه.
