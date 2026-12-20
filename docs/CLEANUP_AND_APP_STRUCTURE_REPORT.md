# تقرير تنظيم البنية وتفعيل مجلد `app` وإزالة المجلدات الفارغة

## 1. ملخص ما تم تنفيذه
تمت مراجعة كامل مجلد `lib/` للتأكد من عدم بقاء أي مجلدات فارغة أو ملفات `.gitkeep` غير مستخدمة، مع تفعيل مجلد `lib/app/` بالكامل ليكون المتحكم المركزي في الإقلاع، الإعدادات، التنقل، حراسة المسارات، دورة الحياة والقفل التلقائي، وسير عمل اكتمال الدورة.

---

## 2. الملفات التي أُضيفت داخل `lib/app/` (ولماذا)

| الملف | المسؤولية والسبب |
|---|---|
| `lib/app/config/app_config.dart` | تجميع ثوابت التطبيق المركزية (الاسم، العملة الافتراضية `YER`، طول PIN = 4، مدة القفل التلقائي = 5 دقائق، صلاحية QR = 48 ساعة، اللغات `ar`/`en`). |
| `lib/app/bootstrap/app_bootstrap.dart` | مُقلع التطبيق المركزي: تهيئة Flutter، فتح قاعدة البيانات المشفرة، تشغيل مراقب دورة الحياة، وإطلاق `JamiyatunaApp` بمسارات `AppRoutes`. |
| `lib/app/router/routes/app_routes.dart` | خريطة المسارات المركزية (`GetPage`) لجميع شاشات التطبيق (`/splash`, `/login`, `/shell`, `/draw-schedule`, `/qr-scanner`, `/notifications`). |
| `lib/app/router/guards/auth_guard.dart` | حارس المسارات (`GetMiddleware`) الذي يمنع الدخول للشاشات الداخلية عند عدم تسجيل الدخول أو بعد قفل التطبيق. |
| `lib/app/lifecycle/app_lifecycle_observer.dart` | مراقب دورة حياة التطبيق لتنفيذ القفل التلقائي الأمني عند ذهاب التطبيق للخلفية لمدة تتجاوز `autoLockMinutes`. |
| `lib/app/workflows/cycle_completion_workflow.dart` | منسق التحقق من شروط اكتمال الدورة (القسم 5.3): التأكد من عدم وجود التزامات مستحقة أو تسليمات معلقة أو تسويات غير مكتملة أو عجز في الصندوق قبل التحويل إلى `Completed`. |
| `lib/main.dart` (تحديث) | تفويض التشغيل مباشرة إلى `AppBootstrap.run()`. |

---

## 3. ما تم الإبقاء عليه داخل `lib/core/` و`lib/features/` (61 ملفاً فعلياً)
- **`lib/core/` (16 ملفاً):** قاعدة البيانات المشفرة، التشفير `AES-GCM` و`PBKDF2`، حقن الاعتماديات `AppBinding`، نظام التصميم (الألوان، الخطوط، الثيم الفاتح والداكن، شريط التنقل بـ 5 عناصر، `AppMoneyText`، `AppStateView`، `AppStatusBadge`، `AppShowcaseWrapper`)، الأخطاء، الترجمة، ومولد المعرفات.
- **`lib/features/` (37 ملفاً عبر 12 وحدة نشطة):** `associations`, `backup_restore`, `contributions`, `draw`, `fund`, `identity`, `membership`, `notifications`, `payments`, `reports`, `settlements`, `sync_qr`.

---

## 4. ما تم إزالته (ولماذا)
تمت إزالة **426 ملف `.gitkeep`** و**348 مجلداً فارغاً** من داخل `lib/` كانت قد أُنشئت آلياً في الهيكل الأولي دون كود فعلي، وذلك للأسباب التالية:

1. **مجلدات `providers/` في جميع الوحدات:** أُزيلت لأنها تخص `Riverpod` بينما الإدارة المعتمدة في المشروع هي `GetX` (`controllers/`).
2. **مجلدات `view_models/`, `states/`, `dtos/`, `mappers/`, `models/`, `use_cases/` الفارغة:** أُزيلت التزاماً بقاعدة الملحق 3 (منع إنشاء مجلدات أو طبقات شكلية فارغة دون حاجة فعلية).
3. **مجلدات الوحدات المدمجة (`audit`, `cycles`, `delays`, `payouts`, `schedule`, `shares`) الفارغة:** أُزيلت مجلداتها الفارغة من `lib/features/` لأن منطقها وبياناتها مُنفذة فعلياً ضمن الوحدات المالكة للمعاملات الذرية (`associations`, `membership`, `draw`, `payments`) دون أي حذف للوظائف.
4. **مجلد `lib/shared/` الفارغ ومجلدات `core/` غير المستخدمة (`animations`, `seeders`, `interceptors`, `key_management`, ...):** أُزيلت لعدم وجود ملفات تحتاجها، مع بقاء المكونات المشتركة الفعلية داخل `lib/core/design_system/components/`.
