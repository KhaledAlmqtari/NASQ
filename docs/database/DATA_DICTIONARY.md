# قاموس البيانات (Data Dictionary) والقيود والترحيل

جميع المعرفات الرئيسية (`id`) من نوع `TEXT` بصيغة **UUID v4**، وجميع المبالغ المالية من نوع `INTEGER` (وحدات نقدية صغرى، لا يُستخدم `REAL`/`FLOAT` إطلاقاً)، وجميع التواريخ والأوقات من نوع `INTEGER` (Unix Epoch Milliseconds UTC) أو `TEXT` ISO-8601 موحد. نعتمد `INTEGER` (Unix Epoch Milliseconds) لسرعة الفهرسة والمقارنة الدقيقة دون مشاكل المناطق الزمنية.

---

## 1. جدول `Users` (الوحدة: `identity`)

| العمود | النوع | Null | القيمة الافتراضية | المفتاح / القيد | الوصف |
|---|---|---|---|---|---|
| `id` | `TEXT` | NO | — | `PRIMARY KEY` | معرف المستخدم الفريد UUID |
| `full_name` | `TEXT` | NO | — | — | الاسم الكامل للمستخدم |
| `username` | `TEXT` | NO | — | `UNIQUE` | اسم المستخدم الفريد محلياً |
| `pin_hash` | `TEXT` | NO | — | — | تجزئة رمز PIN (4 أرقام) مع Salt عبر PBKDF2/SHA-256 |
| `pin_salt` | `TEXT` | NO | — | — | Salt فريد لكل مستخدم |
| `failed_attempts` | `INTEGER` | NO | `0` | `CHECK(failed_attempts >= 0)` | عدد محاولات الدخول الفاشلة المتتالية |
| `locked_until` | `INTEGER` | YES | `NULL` | — | وقت انتهاء قفل الحماية المؤقت |
| `biometric_enabled` | `INTEGER` | NO | `0` | `CHECK(biometric_enabled IN (0,1))` | تفعيل البصمة اختيارياً |
| `phone` | `TEXT` | YES | `NULL` | — | رقم الهاتف |
| `created_at` | `INTEGER` | NO | — | — | تاريخ الإنشاء |
| `updated_at` | `INTEGER` | NO | — | — | تاريخ آخر تحديث |
| `status` | `TEXT` | NO | `'Active'` | `CHECK(status IN ('Active','Locked','Disabled'))` | حالة الحساب |

## 2. جدول `Associations` (الوحدة: `associations`)

| العمود | النوع | Null | القيمة الافتراضية | المفتاح / القيد | الوصف |
|---|---|---|---|---|---|
| `id` | `TEXT` | NO | — | `PRIMARY KEY` | معرف الجمعية UUID |
| `name` | `TEXT` | NO | — | — | اسم الجمعية |
| `manager_user_id` | `TEXT` | NO | — | `FOREIGN KEY -> Users(id)` | مدير الجمعية الوحيد |
| `currency_code` | `TEXT` | NO | `'YER'` | — | رمز العملة (الافتراضي الريال اليمني) |
| `association_code` | `TEXT` | NO | — | `UNIQUE` | رمز الجمعية التعريفي |
| `status` | `TEXT` | NO | `'Draft'` | `CHECK(status IN ('Draft','Setup','DrawPending','DrawApproved','Running','SettlementPending','Completed','Archived'))` | حالة الجمعية |
| `created_at` | `INTEGER` | NO | — | — | تاريخ الإنشاء |

## 3. جدول `AssociationCycles` (الوحدة: `cycles`)

| العمود | النوع | Null | القيمة الافتراضية | المفتاح / القيد | الوصف |
|---|---|---|---|---|---|
| `id` | `TEXT` | NO | — | `PRIMARY KEY` | معرف الدورة UUID |
| `association_id` | `TEXT` | NO | — | `FOREIGN KEY -> Associations(id)` | الجمعية المالكة |
| `cycle_number` | `INTEGER` | NO | — | `UNIQUE(association_id, cycle_number)` | رقم الدورة التسلسلي |
| `start_date` | `INTEGER` | NO | — | — | تاريخ بداية الدورة |
| `contribution_per_share` | `INTEGER` | NO | — | `CHECK(contribution_per_share > 0)` | المساهمة الدورية للسهم الواحد (وحدات صغرى) |
| `interval_days` | `INTEGER` | NO | — | `CHECK(interval_days > 0)` | الفاصل الزمني بالأيام |
| `max_allowed_delays` | `INTEGER` | NO | `2` | `CHECK(max_allowed_delays >= 0)` | الحد المسموح به للتأخيرات |
| `opening_balance_minor` | `INTEGER` | NO | `0` | `CHECK(opening_balance_minor >= 0)` | الرصيد الافتتاحي الاختياري |
| `status` | `TEXT` | NO | `'Setup'` | `CHECK(...)` | حالة الدورة |
| `created_at` | `INTEGER` | NO | — | — | تاريخ الإنشاء |
| `completed_at` | `INTEGER` | YES | `NULL` | — | تاريخ الاكتمال |

## 4. جدول `Memberships` (الوحدة: `membership`)

| العمود | النوع | Null | القيمة الافتراضية | المفتاح / القيد | الوصف |
|---|---|---|---|---|---|
| `id` | `TEXT` | NO | — | `PRIMARY KEY` | معرف العضوية UUID |
| `association_id` | `TEXT` | NO | — | `FOREIGN KEY -> Associations(id)` | معرف الجمعية |
| `cycle_id` | `TEXT` | NO | — | `FOREIGN KEY -> AssociationCycles(id)` | معرف الدورة |
| `user_id` | `TEXT` | YES | `NULL` | `FOREIGN KEY -> Users(id)` | معرف المستخدم (إن وجد حساب محلي) |
| `display_name` | `TEXT` | NO | — | — | اسم العرض للعضو |
| `phone` | `TEXT` | YES | `NULL` | — | رقم الهاتف |
| `joined_at` | `INTEGER` | NO | — | — | تاريخ الانضمام |
| `status` | `TEXT` | NO | `'Active'` | `CHECK(status IN ('Pending','Active','Withdrawn','Excluded','DeletedBeforePayment','Settled'))` | حالة العضوية |
| `role` | `TEXT` | NO | `'Member'` | `CHECK(role IN ('Manager','Member'))` | الدور داخل الجمعية |
| `join_source` | `TEXT` | NO | `'Direct'` | `CHECK(join_source IN ('Direct','Invitation'))` | مصدر الانضمام |

*قيد فريد جزئي:* `CREATE UNIQUE INDEX idx_unique_active_membership ON Memberships(cycle_id, user_id) WHERE user_id IS NOT NULL AND status IN ('Pending','Active');`

## 5. جدول `Shares` (الوحدة: `shares`)

| العمود | النوع | Null | القيمة الافتراضية | المفتاح / القيد | الوصف |
|---|---|---|---|---|---|
| `id` | `TEXT` | NO | — | `PRIMARY KEY` | معرف السهم UUID (لا يُعرض للمستخدم) |
| `membership_id` | `TEXT` | NO | — | `FOREIGN KEY -> Memberships(id)` | العضو المالك |
| `association_id` | `TEXT` | NO | — | `FOREIGN KEY -> Associations(id)` | الجمعية |
| `cycle_id` | `TEXT` | NO | — | `FOREIGN KEY -> AssociationCycles(id)` | الدورة |
| `created_at` | `INTEGER` | NO | — | — | تاريخ الإضافة |
| `status` | `TEXT` | NO | `'Active'` | `CHECK(status IN ('Active','Cancelled','RemovedByExclusion'))` | حالة السهم |
| `creation_batch_id` | `TEXT` | NO | — | — | معرف دفعة الإضافة |
| `initial_group_id` | `TEXT` | YES | `NULL` | — | معرف المجموعة المتتالية الأولية إن وجد |

## 6. جدول `Draws` و`DrawResults` (الوحدة: `draw`)

- **`Draws`**: `id (PK)`, `association_id (FK)`, `cycle_id (FK)`, `version (INTEGER)`, `randomization_method (TEXT)`, `created_at (INTEGER)`, `approved_at (INTEGER NULL)`, `approved_by (TEXT NULL)`, `status (Draft/Approved/Superseded)`.
- **`DrawResults`**: `id (PK)`, `draw_id (FK)`, `share_id (FK)`, `position (INTEGER)`, `scheduled_date (INTEGER)`, `status (Scheduled/Due/Paid/Cancelled)`, `amount_minor (INTEGER CHECK >= 0)`.
- *قيود:* `UNIQUE(draw_id, share_id)` و`UNIQUE(draw_id, position)`.

## 7. جدول `Contributions`, `Payments`, `PaymentReversals`, `Delays`

- **`Contributions`** (`contributions`): `id (PK)`, `membership_id (FK)`, `cycle_id (FK)`, `period_number (INTEGER)`, `due_date (INTEGER)`, `expected_amount_minor (INTEGER CHECK > 0)`, `status (Due/Paid/PaidLate/Cancelled/Reversed)`.
  - قيد: `UNIQUE(membership_id, cycle_id, period_number)`.
- **`Payments`** (`payments`): `id (PK)`, `membership_id (FK)`, `cycle_id (FK)`, `contribution_id (FK)`, `amount_minor (INTEGER CHECK > 0)`, `paid_at (INTEGER)`, `recorded_at (INTEGER)`, `received_by (TEXT)`, `payment_method (Cash/BankTransfer)`, `status (Confirmed/Cancelled/Reversed)`, `receipt_number (TEXT UNIQUE)`, `notes (TEXT NULL)`.
- **`PaymentReversals`** (`payments`): `id (PK)`, `payment_id (FK)`, `amount_minor (INTEGER CHECK > 0)`, `reversal_type (ErroneousEntry/Refund)`, `reason (TEXT NOT NULL)`, `reversed_at (INTEGER)`, `reversed_by (TEXT)`.
- **`Delays`** (`delays`): `id (PK)`, `membership_id (FK)`, `contribution_id (FK UNIQUE)`, `due_date (INTEGER)`, `recorded_at (INTEGER)`, `status (Open/PaidLate/Waived)`, `paid_late_at (INTEGER NULL)`.

## 8. جدول `Payouts`, `PayoutTransactions`, `Settlements`, `FundTransactions`

- **`Payouts`** (`payouts`): `id (PK)`, `draw_result_id (FK UNIQUE)`, `membership_id (FK)`, `cycle_id (FK)`, `due_date (INTEGER)`, `expected_amount_minor (INTEGER CHECK >= 0)`, `status (Scheduled/Due/Paid/Reversed/Cancelled)`.
- **`PayoutTransactions`** (`payouts`): `id (PK)`, `payout_id (FK)`, `amount_minor (INTEGER CHECK > 0)`, `paid_at (INTEGER)`, `recorded_at (INTEGER)`, `confirmed_by (TEXT)`, `member_note (TEXT NULL)`, `status (Confirmed/Reversed)`.
- **`Settlements`** (`settlements`): `id (PK)`, `membership_id (FK)`, `cycle_id (FK)`, `settlement_type (Exclusion/Withdrawal/PrePaymentDeletion)`, `scheduled_date (INTEGER)`, `amount_due_minor (INTEGER CHECK >= 0)`, `amount_paid_minor (INTEGER CHECK >= 0)`, `amount_returned_minor (INTEGER CHECK >= 0)`, `status (Pending/AwaitingReturn/Completed)`, `reason (TEXT)`.
- **`FundTransactions`** (`fund`): `id (PK)`, `association_id (FK)`, `cycle_id (FK)`, `transaction_type (OpeningBalance/ContributionPayment/PaymentReversal/PayoutDisbursement/PayoutReversal/SettlementRefund/SettlementReturn)`, `direction (In/Out)`, `amount_minor (INTEGER CHECK > 0)`, `source_type (TEXT)`, `source_id (TEXT)`, `transaction_date (INTEGER)`, `created_by (TEXT)`, `reversal_of_id (TEXT NULL FK -> FundTransactions(id))`, `reason (TEXT NULL)`.

## 9. جداول الدعوات والتدقيق والمزامنة والنسخ الاحتياطي والإعدادات

- **`Invitations`** (`membership`): `id (PK)`, `association_id (FK)`, `invitation_code (TEXT UNIQUE)`, `created_by (TEXT)`, `expires_at (INTEGER)`, `status (Active/Expired/Revoked)`.
- **`JoinRequests`** (`membership`): `id (PK)`, `invitation_id (FK)`, `requester_user_id (TEXT)`, `association_id (FK)`, `requested_shares (INTEGER CHECK > 0)`, `status (Pending/Approved/Rejected/Cancelled/Expired)`, `reviewed_by (TEXT NULL)`, `reviewed_at (INTEGER NULL)`, `rejection_reason (TEXT NULL)`.
- **`AuditLogs`** (`audit`): `id (PK)`, `association_id (FK NULL)`, `cycle_id (FK NULL)`, `actor_user_id (TEXT)`, `entity_type (TEXT)`, `entity_id (TEXT)`, `action (TEXT)`, `before_json (TEXT NULL)`, `after_json (TEXT NULL)`, `reason (TEXT NULL)`, `created_at (INTEGER)`.
- **`Notifications`** (`notifications`): `id (PK)`, `user_id (TEXT)`, `association_id (TEXT NULL)`, `notification_type (TEXT)`, `title (TEXT)`, `body (TEXT)`, `created_at (INTEGER)`, `read_at (INTEGER NULL)`.
- **`UpdatePackages`** (`sync_qr`): `id (PK)`, `association_id (FK)`, `cycle_id (FK)`, `version (INTEGER)`, `snapshot_hash (TEXT)`, `package_location (TEXT)`, `expires_at (INTEGER)`, `revoked_at (INTEGER NULL)`, `created_at (INTEGER)`, `created_by (TEXT)`.
- **`LocalPreferences`** (`identity`): `id (PK)`, `user_id (TEXT UNIQUE)`, `device_id (TEXT)`, `language (TEXT DEFAULT 'ar')`, `theme (TEXT DEFAULT 'system')`, `auto_lock_minutes (INTEGER DEFAULT 5)`, `notification_settings (TEXT)`, `onboarding_completed (INTEGER DEFAULT 0)`.
- **`BackupRecords`** (`backup_restore`): `id (PK)`, `backup_version (INTEGER)`, `created_at (INTEGER)`, `file_hash (TEXT)`, `file_size (INTEGER)`, `backup_type (Manual/Scheduled)`.

## 10. سياسة الترحيل (Migrations)

1. تخزين رقم الإصدار في `PRAGMA user_version`.
2. كل ترقية (`v1 -> v2`, إلخ) تُكتب كدالة هجرة حتمية (`MigrationStep`) تُنفذ داخل `Transaction` واحد مع `PRAGMA foreign_keys = ON`.
3. تُختبر كل Migration آلياً عبر إنشاء قاعدة قديمة وترقيتها والتحقق من سلامة البيانات والقيود.
