# برومبت: ديالوق تحديث التطبيق عبر Firebase Remote Config

برومبت عام لإضافة الميزة إلى أي مشروع Flutter جديد (أندرويد + iOS). طُبّق في رفيج: `lib/managment/app_update/app_update.dart` و`lib/view/shared/app_update_dialog.dart`.

انسخ النص التالي إلى Claude Code داخل المشروع الجديد، بعد أن تملأ الأقواس `<...>` في القسم الأول:

```
أريد إضافة ميزة "ديالوق تحديث التطبيق" إلى هذا المشروع (Flutter، أندرويد + iOS)، يتحكم بها Firebase Remote Config بالكامل، وبقيم مستقلة لكل منصة لأن رقم الإصدار يختلف بين أندرويد وiOS.

## بيانات المشروع (املأها)
- مشروع Firebase: <PROJECT_ID>
- معرّف التطبيق (package / bundle id): <com.company.app>
- اللغات: <ar, en>

## قبل أن تبدأ
1. اقرأ CLAUDE.md (إن وُجد) وبنية المشروع، والتزم بأسلوبه:
   - مكان ملفات المنطق والواجهة، وإدارة الحالة.
   - الترجمة: easy_localization أو غيرها.
   - التخزين المحلي، والألوان والخطوط، وأزرار التصميم.
   - دالة عرض الديالوقات والأنيميشن إن وُجدت، و navigatorKey العام.
2. تأكد أن Firebase مهيأ في المشروع (firebase_core + firebase_options.dart):
   - إن لم يكن مهيأ فتوقف وأخبرني بالأمر المطلوب: flutterfire configure --project=<PROJECT_ID>.
   - لا تنشئ إعداداً من عندك.
3. أضف الحزم بـ flutter pub add (لا تكتب الأرقام يدوياً):
   - firebase_remote_config
   - package_info_plus
   - url_launcher إن لم تكن موجودة
   ضعها في pubspec.yaml تحت تعليق يشرح سببها.

## مصدر الإعداد: مفتاح JSON لكل منصة
- المفتاحان: app_update_android و app_update_ios. اختر المفتاح حسب Platform.isIOS.
- الشكل:
  {
    "enabled": true,
    "latestVersion": "2.0.0",
    "minVersion": "1.0.0",
    "storeUrl": "",
    "titleAr": "", "titleEn": "",
    "messageAr": "", "messageEn": "",
    "remindAfterHours": 24
  }

## قواعد السلوك
1. الإصدار المثبت يُقرأ من PackageInfo.version (قيمة version في pubspec بدون +build).
2. المثبت < minVersion → تحديث إجباري:
   - لا زر "لاحقاً"، ولا يُغلق بالرجوع (PopScope canPop: false) ولا بالضغط خارج الديالوق.
   - عند الرجوع من المتجر بدون تحديث يبقى ظاهراً.
3. المثبت < latestVersion فقط → تحديث اختياري مع زر "لاحقاً".
4. إن غاب latestVersion والتحديث إجباري، اعرض minVersion كإصدار جديد.
5. مقارنة الإصدارات رقمية جزءاً بجزء:
   - 1.10.0 > 1.9.3.
   - تجاهل +build وأي حرف غير رقمي.
   - الجزء الناقص = 0.
6. enabled: false، أو مفتاح فارغ، أو JSON غير صالح، أو لا إنترنت، أو فشل Firebase → لا شيء يظهر، والتطبيق لا يتعطل أبداً. كل شيء داخل try/catch مع debugPrint فقط.
7. storeUrl:
   - اختياري في أندرويد، والافتراضي: https://play.google.com/store/apps/details?id=<packageName من PackageInfo>.
   - إجباري في iOS لأن رابط App Store يحتاج Apple ID. بدونه لا يظهر الديالوق في iOS (مع debugPrint).
   - يُفتح بـ launchUrl(mode: LaunchMode.externalApplication).
8. النصوص:
   - titleXx / messageXx حسب لغة التطبيق الحالية.
   - إن كانت فارغة فاستخدم نصوص التطبيق: عنوان ورسالة مختلفان للاختياري والإجباري.
   - سطر صغير: "إصدارك X ← الإصدار الجديد Y".
   - زر "تحديث الآن"، و"لاحقاً" للاختياري فقط.
   - أضف المفاتيح لكل ملفات اللغات.
9. remindAfterHours:
   - بعد "لاحقاً" احفظ محلياً {version, hours, at}.
   - لا يعود الديالوق لنفس الإصدار قبل مرور الساعات (0 = عند كل فتح، الافتراضي 24).
   - إن تغيّر latestVersion لإصدار أحدث فلا يُعتبر مؤجلاً.
   - لا ينطبق على الإجباري.

## التوقيت والتحديث المباشر
- init() يُستدعى في main بعد تهيئة Firebase، ولا يُنتظر (unawaited): لا يؤخر تشغيل التطبيق.
- إعداد Remote Config:
  - fetchTimeout = 15 ثانية.
  - minimumFetchInterval = صفر في debug و30 دقيقة في release.
- ترتيب البدء:
  1. قيّم القيم المفعّلة سابقاً فوراً (يعمل بدون إنترنت).
  2. ثم fetchAndActivate، ثم قيّم مرة أخرى.
- Real-time: استمع لـ onConfigUpdated. إن كان updatedKeys يحتوي مفتاح المنصة فنفّذ activate() ثم أعد التقييم.
- عند الرجوع من الخلفية (AppLifecycleListener onResume): fetch ثم تقييم.
- الديالوق يظهر فوق أي شاشة (بما فيها الدخول) عبر navigatorKey.currentContext. إن كان null (أول تشغيل) فأعد المحاولة في addPostFrameCallback.
- أعطِ الميزة قيمة حية واحدة: ValueNotifier<UpdateInfo?>. الديالوق يبني محتواه بـ ValueListenableBuilder منها، فيتحدث وحده عند تغيّر الإعداد من اللوحة:
  - يتغير نصه، أو يتحول من اختياري إلى إجباري.
  - إذا صارت null يغلق نفسه.

## أخطاء يجب تجنبها (حصلت سابقاً)
- لا تعرض ديالوقين معاً: علَم _showing.
- عند إغلاق الديالوق (whenComplete) أعد التقييم. هذا يغطي:
  - التحول لإجباري أثناء الإغلاق.
  - إزالة الديالوق بتنقّل مثل pushAndRemoveUntil، فيعود الإجباري.
- عند إغلاق الديالوق ذاتياً (القيمة null) أغلقه فقط إذا ModalRoute.of(context)?.isCurrent == true. وإلا قد يُغلق الصفحة التي تحته (مثلاً بعد "لاحقاً" والديالوق في أنيميشن الخروج).
- زر "لاحقاً" يحفظ التأجيل ثم pop فقط، ولا يجعل القيمة null بنفسه (تجنباً لـ pop مزدوج).
- لا تشغّل الميزة على الويب أو سطح المكتب.

## التسليم
1. ملف منطق + ملف ديالوق بأسلوب المشروع، وسطر الاستدعاء في main.
2. dart format ثم flutter analyze حتى "No issues found".
3. أضف فقرة قصيرة في CLAUDE.md تشرح الميزة والمفاتيح والحقول.
4. ذكّرني بعد الانتهاء:
   - إعادة بناء كاملة (plugins أصلية)، و pod install على الماك.
5. أعطني برومت جاهزاً لـ Claude in Chrome لإعداد المفتاحين في Firebase Console بالقيم:
   - latestVersion = minVersion = الإصدار الحالي في pubspec، حتى لا يظهر شيء للمستخدمين حتى الإصدار القادم.
   - storeUrl لأندرويد = رابط Play، ولـ iOS = https://apps.apple.com/app/id<Apple ID من App Store Connect ← App Information>.
   - بدون Conditions.
   - يتوقف ويعرض ملخصاً قبل Publish، ولا يلمس أي مفتاح أو إعداد آخر.
6. اشرح لي باختصار:
   - طريقة الاختبار: ضع latestVersion أعلى من الإصدار الحالي ثم minVersion.
   - ماذا أفعل عند كل رفع للمتجر: أرفع version في pubspec، وبعد أن يصبح الإصدار متاحاً في المتجر أحدّث مفتاح تلك المنصة فقط.
```

## معنى الحقول في Firebase

| الحقل | ماذا يفعل |
|---|---|
| `enabled` | `false` يوقف الديالوق تماماً على هذه المنصة |
| `latestVersion` | إصدار المستخدم أقل منه: تحديث **اختياري** مع زر "لاحقاً" |
| `minVersion` | إصدار المستخدم أقل منه: تحديث **إجباري** لا يُغلق |
| `storeUrl` | رابط المتجر: اختياري في أندرويد، **إجباري في iOS** |
| `titleAr/En`, `messageAr/En` | نص مخصص، والفارغ يعني نص التطبيق |
| `remindAfterHours` | بعد "لاحقاً" لا يعود الديالوق لنفس الإصدار قبل هذه الساعات (`0` = عند كل فتح، الافتراضي `24`)، ولا يؤثر على الإجباري |

## عند كل رفع للمتجر

1. ارفع `version` في `pubspec.yaml` (مثل `2.0.0+3`).
2. بعد أن يصبح الإصدار متاحاً في المتجر، عدّل مفتاح تلك المنصة فقط في Remote Config:
   - `latestVersion` للتنبيه.
   - و`minVersion` أيضاً إن أردته إجبارياً.
