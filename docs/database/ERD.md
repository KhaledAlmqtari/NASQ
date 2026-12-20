# مخطط علاقات الكيانات (Database ERD)

هذا المخطط يوثّق البنية الكاملة لقاعدة البيانات المحلية (SQLite / SQLCipher) لتطبيق **جمعيتنا**، مع توضيح ملكية كل جدول ضمن الوحدات الثماني عشرة، والعلاقات، والقيود، وسياسة الاحتفاظ بالسجلات التاريخية.

## 1. المخطط المرئي (Mermaid ERD)

```mermaid
erDiagram
    Users ||--o{ Associations : "يدير (manager_user_id)"
    Users ||--o{ Memberships : "يشترك عبر"
    Users ||--o{ Notifications : "يستلم"
    Users ||--o{ LocalPreferences : "يمتلك إعدادات محلية"
    Users ||--o{ AuditLogs : "ينفذ (actor_user_id)"

    Associations ||--o{ AssociationCycles : "يحتوي دورات"
    Associations ||--o{ Invitations : "ينشئ دعوات"
    Associations ||--o{ JoinRequests : "يستقبل طلبات"
    Associations ||--o{ UpdatePackages : "ينشئ حزم تحديث"

    AssociationCycles ||--o{ Memberships : "يضم عضويات"
    AssociationCycles ||--o{ Shares : "يضم أسهم"
    AssociationCycles ||--o{ Draws : "تُجرى فيه قرعة"
    AssociationCycles ||--o{ Contributions : "تُحسب فيه مساهمات"
    AssociationCycles ||--o{ Payments : "تُسجل فيه دفعات"
    AssociationCycles ||--o{ Payouts : "تُستحق فيه تسليمات"
    AssociationCycles ||--o{ Settlements : "تُنفذ فيه تسويات"
    AssociationCycles ||--o{ FundTransactions : "حركات الصندوق"
    AssociationCycles ||--o{ AuditLogs : "سجل التدقيق"

    Memberships ||--o{ Shares : "يمتلك أسهم"
    Memberships ||--o{ Contributions : "عليه التزامات"
    Memberships ||--o{ Payments : "يدفع"
    Memberships ||--o{ Delays : "يتأخر"
    Memberships ||--o{ Payouts : "يستلم"
    Memberships ||--o{ Settlements : "تتم تسويته"

    Shares ||--o{ DrawResults : "يظهر في نتيجة القرعة"
    Draws ||--o{ DrawResults : "يحتوي ترتيب"
    DrawResults ||--o| Payouts : "ينشئ استحقاق تسليم"

    Contributions ||--o{ Payments : "يُسدد عبر"
    Contributions ||--o{ Delays : "يسجل تأخيراً"
    Payments ||--o{ PaymentReversals : "يُعكس عبر"
    Payouts ||--o{ PayoutTransactions : "يُسلّم عبر"
    Invitations ||--o{ JoinRequests : "ينتج عنه"
    FundTransactions ||--o| FundTransactions : "عكس حركة (reversal_of_id)"
```

## 2. ملكية الجداول حسب الوحدات (Module Ownership)

| الوحدة | الجداول المملوكة | ملاحظات |
|---|---|---|
| `identity` | `Users`, `LocalPreferences` | `LocalPreferences` بيانات محلية للجهاز لا تُستبدل عند استيراد QR |
| `associations` | `Associations` | لكل جمعية مدير واحد فقط (`manager_user_id`) |
| `cycles` | `AssociationCycles` | تحفظ الدورات القديمة دون تعديل |
| `membership` | `Memberships`, `Invitations`, `JoinRequests` | لا تُحذف العضوية نهائياً عند الإقصاء أو الانسحاب |
| `shares` | `Shares` | كل سهم سجل مستقل بمعرف UUID |
| `draw` | `Draws`, `DrawResults` | ترتيب `position` فريد داخل القرعة المعتمدة |
| `contributions` | `Contributions` | التزامات دورية محسوبة بالوحدات النقدية الصغرى |
| `payments` | `Payments`, `PaymentReversals` | لا يوجد حذف مادي؛ الإلغاء عبر `PaymentReversals` |
| `delays` | `Delays` | سجل تأخير مستقل لكل عضو ولكل دورة |
| `payouts` | `Payouts`, `PayoutTransactions` | التمييز بين الاستحقاق (`Payouts`) والتسليم الفعلي (`PayoutTransactions`) |
| `settlements` | `Settlements` | تسويات الإقصاء والانسحاب (مسترد / معاد) |
| `fund` | `FundTransactions` | سجل حركات الصندوق (مصدر الحقيقة للرصيد الفعلي) |
| `audit` | `AuditLogs` | غير قابل للتعديل أو الحذف من الواجهة |
| `notifications` | `Notifications` | إشعارات محلية وتنبيهات النظام |
| `sync_qr` | `UpdatePackages` | حزم التحديث المشفرة وصلاحيتها وإبطالها |
| `backup_restore` | `BackupRecords` | سجل النسخ الاحتياطية المشفرة |

## 3. سياسة الاحتفاظ بالبيانات التاريخية ومنع الحذف المادي

1. **ممنوع الحذف المادي (`DELETE`)** لأي سجل مالي (`Payments`, `PaymentReversals`, `Payouts`, `PayoutTransactions`, `Settlements`, `FundTransactions`, `AuditLogs`, `Delays`).
2. أي خطأ في دفعة أو تسليم يُعالج عبر سجل عكس أو تصحيح مرتبط بالسجل الأصلي، مع تسجيل السبب والمنفذ والوقت في `AuditLogs`.
3. العضوية المنسحبة أو المقصاة تبقى محفوظة بحالة `Withdrawn` أو `Excluded` أو `Settled`.
4. جميع العمليات المركبة (مثل تسجيل دفعة + تحديث الالتزام + إنشاء حركة صندوق + إصدار إيصال + تدقيق) تُنفذ داخل **SQLite Atomic Transaction** واحد.
