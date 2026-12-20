/// مخطط جداول قاعدة البيانات المحلية (SQLite / SQLCipher) لتطبيق «جمعيتنا».
///
/// يغطي جميع الجداول الـ 22 المحددة في الجزء السابع عشر من وثيقة المواصفات،
/// مع فرض قيود المفاتيح الأجنبية (`PRAGMA foreign_keys = ON`)، ومنع التكرار،
/// وتخزين جميع المبالغ المالية كأعداد صحيحة (`INTEGER`) بالوحدات النقدية الصغرى.
abstract final class DbSchema {
  /// رقم الإصدار الحالي لقاعدة البيانات لأغراض الترحيل (Migrations)
  static const int currentVersion = 1;

  /// قائمة أوامر إنشاء الجداول والفهارس بالترتيب الصحيح للاعتماديات
  static const List<String> createStatements = [
    // 1. المستخدمون (identity)
    '''
    CREATE TABLE Users (
      id TEXT PRIMARY KEY,
      full_name TEXT NOT NULL,
      username TEXT NOT NULL UNIQUE,
      pin_hash TEXT NOT NULL,
      pin_salt TEXT NOT NULL,
      failed_attempts INTEGER NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
      locked_until INTEGER,
      biometric_enabled INTEGER NOT NULL DEFAULT 0 CHECK (biometric_enabled IN (0, 1)),
      phone TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Locked', 'Disabled'))
    )
    ''',

    // 2. الجمعيات (associations)
    '''
    CREATE TABLE Associations (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      manager_user_id TEXT NOT NULL,
      currency_code TEXT NOT NULL DEFAULT 'YER',
      association_code TEXT NOT NULL UNIQUE,
      status TEXT NOT NULL DEFAULT 'Draft' CHECK (
        status IN ('Draft', 'Setup', 'DrawPending', 'DrawApproved', 'Running', 'SettlementPending', 'Completed', 'Archived')
      ),
      created_at INTEGER NOT NULL,
      FOREIGN KEY (manager_user_id) REFERENCES Users(id)
    )
    ''',

    // 3. الدورات (cycles)
    '''
    CREATE TABLE AssociationCycles (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      cycle_number INTEGER NOT NULL,
      start_date INTEGER NOT NULL,
      contribution_per_share INTEGER NOT NULL CHECK (contribution_per_share > 0),
      interval_days INTEGER NOT NULL CHECK (interval_days > 0),
      max_allowed_delays INTEGER NOT NULL DEFAULT 2 CHECK (max_allowed_delays >= 0),
      opening_balance_minor INTEGER NOT NULL DEFAULT 0 CHECK (opening_balance_minor >= 0),
      status TEXT NOT NULL DEFAULT 'Setup' CHECK (
        status IN ('Draft', 'Setup', 'DrawPending', 'DrawApproved', 'Running', 'SettlementPending', 'Completed', 'Archived')
      ),
      created_at INTEGER NOT NULL,
      completed_at INTEGER,
      UNIQUE (association_id, cycle_number),
      FOREIGN KEY (association_id) REFERENCES Associations(id)
    )
    ''',

    // 4. العضويات (membership)
    '''
    CREATE TABLE Memberships (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      user_id TEXT,
      display_name TEXT NOT NULL,
      phone TEXT,
      joined_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Active' CHECK (
        status IN ('Pending', 'Active', 'Withdrawn', 'Excluded', 'DeletedBeforePayment', 'Settled')
      ),
      role TEXT NOT NULL DEFAULT 'Member' CHECK (role IN ('Manager', 'Member')),
      join_source TEXT NOT NULL DEFAULT 'Direct' CHECK (join_source IN ('Direct', 'Invitation')),
      FOREIGN KEY (association_id) REFERENCES Associations(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id),
      FOREIGN KEY (user_id) REFERENCES Users(id)
    )
    ''',
    '''
    CREATE UNIQUE INDEX idx_unique_active_membership
    ON Memberships (cycle_id, user_id)
    WHERE user_id IS NOT NULL AND status IN ('Pending', 'Active')
    ''',

    // 5. الأسهم (shares)
    '''
    CREATE TABLE Shares (
      id TEXT PRIMARY KEY,
      membership_id TEXT NOT NULL,
      association_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Cancelled', 'RemovedByExclusion')),
      creation_batch_id TEXT NOT NULL,
      initial_group_id TEXT,
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (association_id) REFERENCES Associations(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 6. القرعة (draw)
    '''
    CREATE TABLE Draws (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      version INTEGER NOT NULL,
      randomization_method TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      approved_at INTEGER,
      approved_by TEXT,
      status TEXT NOT NULL DEFAULT 'Draft' CHECK (status IN ('Draft', 'Approved', 'Superseded')),
      FOREIGN KEY (association_id) REFERENCES Associations(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 7. نتائج القرعة (draw)
    '''
    CREATE TABLE DrawResults (
      id TEXT PRIMARY KEY,
      draw_id TEXT NOT NULL,
      share_id TEXT NOT NULL,
      position INTEGER NOT NULL CHECK (position > 0),
      scheduled_date INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Scheduled' CHECK (status IN ('Scheduled', 'Due', 'Paid', 'Cancelled')),
      amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
      UNIQUE (draw_id, share_id),
      UNIQUE (draw_id, position),
      FOREIGN KEY (draw_id) REFERENCES Draws(id),
      FOREIGN KEY (share_id) REFERENCES Shares(id)
    )
    ''',

    // 8. الالتزامات الدورية / المساهمات (contributions)
    '''
    CREATE TABLE Contributions (
      id TEXT PRIMARY KEY,
      membership_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      period_number INTEGER NOT NULL CHECK (period_number > 0),
      due_date INTEGER NOT NULL,
      expected_amount_minor INTEGER NOT NULL CHECK (expected_amount_minor > 0),
      status TEXT NOT NULL DEFAULT 'Due' CHECK (status IN ('Due', 'Paid', 'PaidLate', 'Cancelled', 'Reversed')),
      UNIQUE (membership_id, cycle_id, period_number),
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 9. المدفوعات (payments) — لا يُسمح بالدفع الجزئي
    '''
    CREATE TABLE Payments (
      id TEXT PRIMARY KEY,
      membership_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      contribution_id TEXT NOT NULL,
      amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
      paid_at INTEGER NOT NULL,
      recorded_at INTEGER NOT NULL,
      received_by TEXT NOT NULL,
      payment_method TEXT NOT NULL CHECK (payment_method IN ('Cash', 'BankTransfer')),
      status TEXT NOT NULL DEFAULT 'Confirmed' CHECK (status IN ('Confirmed', 'Cancelled', 'Reversed')),
      receipt_number TEXT NOT NULL UNIQUE,
      notes TEXT,
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id),
      FOREIGN KEY (contribution_id) REFERENCES Contributions(id)
    )
    ''',

    // 10. عكس وتعديل المدفوعات (payments)
    '''
    CREATE TABLE PaymentReversals (
      id TEXT PRIMARY KEY,
      payment_id TEXT NOT NULL,
      amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
      reversal_type TEXT NOT NULL CHECK (reversal_type IN ('ErroneousEntry', 'Refund')),
      reason TEXT NOT NULL,
      reversed_at INTEGER NOT NULL,
      reversed_by TEXT NOT NULL,
      FOREIGN KEY (payment_id) REFERENCES Payments(id)
    )
    ''',

    // 11. استحقاقات التسليم (payouts)
    '''
    CREATE TABLE Payouts (
      id TEXT PRIMARY KEY,
      draw_result_id TEXT NOT NULL UNIQUE,
      membership_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      due_date INTEGER NOT NULL,
      expected_amount_minor INTEGER NOT NULL CHECK (expected_amount_minor >= 0),
      status TEXT NOT NULL DEFAULT 'Scheduled' CHECK (status IN ('Scheduled', 'Due', 'Paid', 'Reversed', 'Cancelled')),
      FOREIGN KEY (draw_result_id) REFERENCES DrawResults(id),
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 12. معاملات التسليم الفعلية (payouts)
    '''
    CREATE TABLE PayoutTransactions (
      id TEXT PRIMARY KEY,
      payout_id TEXT NOT NULL,
      amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
      paid_at INTEGER NOT NULL,
      recorded_at INTEGER NOT NULL,
      confirmed_by TEXT NOT NULL,
      member_note TEXT,
      status TEXT NOT NULL DEFAULT 'Confirmed' CHECK (status IN ('Confirmed', 'Reversed')),
      FOREIGN KEY (payout_id) REFERENCES Payouts(id)
    )
    ''',

    // 13. التسويات (settlements)
    '''
    CREATE TABLE Settlements (
      id TEXT PRIMARY KEY,
      membership_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      settlement_type TEXT NOT NULL CHECK (settlement_type IN ('Exclusion', 'Withdrawal', 'PrePaymentDeletion')),
      scheduled_date INTEGER NOT NULL,
      amount_due_minor INTEGER NOT NULL CHECK (amount_due_minor >= 0),
      amount_paid_minor INTEGER NOT NULL DEFAULT 0 CHECK (amount_paid_minor >= 0),
      amount_returned_minor INTEGER NOT NULL DEFAULT 0 CHECK (amount_returned_minor >= 0),
      status TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'AwaitingReturn', 'Completed')),
      reason TEXT NOT NULL,
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 14. التأخيرات (delays)
    '''
    CREATE TABLE Delays (
      id TEXT PRIMARY KEY,
      membership_id TEXT NOT NULL,
      contribution_id TEXT NOT NULL UNIQUE,
      due_date INTEGER NOT NULL,
      recorded_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Open' CHECK (status IN ('Open', 'PaidLate', 'Waived')),
      paid_late_at INTEGER,
      FOREIGN KEY (membership_id) REFERENCES Memberships(id),
      FOREIGN KEY (contribution_id) REFERENCES Contributions(id)
    )
    ''',

    // 15. الدعوات (membership)
    '''
    CREATE TABLE Invitations (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      invitation_code TEXT NOT NULL UNIQUE,
      created_by TEXT NOT NULL,
      expires_at INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Expired', 'Revoked')),
      FOREIGN KEY (association_id) REFERENCES Associations(id)
    )
    ''',

    // 16. طلبات الانضمام (membership)
    '''
    CREATE TABLE JoinRequests (
      id TEXT PRIMARY KEY,
      invitation_id TEXT NOT NULL,
      requester_user_id TEXT NOT NULL,
      association_id TEXT NOT NULL,
      requested_shares INTEGER NOT NULL CHECK (requested_shares > 0),
      status TEXT NOT NULL DEFAULT 'Pending' CHECK (
        status IN ('Pending', 'Approved', 'Rejected', 'Cancelled', 'Expired')
      ),
      reviewed_by TEXT,
      reviewed_at INTEGER,
      rejection_reason TEXT,
      FOREIGN KEY (invitation_id) REFERENCES Invitations(id),
      FOREIGN KEY (association_id) REFERENCES Associations(id)
    )
    ''',

    // 17. حركات الصندوق (fund)
    '''
    CREATE TABLE FundTransactions (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      transaction_type TEXT NOT NULL CHECK (
        transaction_type IN (
          'OpeningBalance',
          'ContributionPayment',
          'PaymentReversal',
          'PayoutDisbursement',
          'PayoutReversal',
          'SettlementRefund',
          'SettlementReturn'
        )
      ),
      direction TEXT NOT NULL CHECK (direction IN ('In', 'Out')),
      amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
      source_type TEXT NOT NULL,
      source_id TEXT NOT NULL,
      transaction_date INTEGER NOT NULL,
      created_by TEXT NOT NULL,
      reversal_of_id TEXT,
      reason TEXT,
      FOREIGN KEY (association_id) REFERENCES Associations(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id),
      FOREIGN KEY (reversal_of_id) REFERENCES FundTransactions(id)
    )
    ''',

    // 18. سجل التدقيق (audit) — غير قابل للتعديل أو الحذف
    '''
    CREATE TABLE AuditLogs (
      id TEXT PRIMARY KEY,
      association_id TEXT,
      cycle_id TEXT,
      actor_user_id TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      action TEXT NOT NULL,
      before_json TEXT,
      after_json TEXT,
      reason TEXT,
      created_at INTEGER NOT NULL
    )
    ''',

    // 19. الإشعارات (notifications)
    '''
    CREATE TABLE Notifications (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      association_id TEXT,
      notification_type TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      read_at INTEGER
    )
    ''',

    // 20. حزم التحديث عبر QR (sync_qr)
    '''
    CREATE TABLE UpdatePackages (
      id TEXT PRIMARY KEY,
      association_id TEXT NOT NULL,
      cycle_id TEXT NOT NULL,
      version INTEGER NOT NULL,
      snapshot_hash TEXT NOT NULL,
      package_location TEXT NOT NULL,
      expires_at INTEGER NOT NULL,
      revoked_at INTEGER,
      created_at INTEGER NOT NULL,
      created_by TEXT NOT NULL,
      FOREIGN KEY (association_id) REFERENCES Associations(id),
      FOREIGN KEY (cycle_id) REFERENCES AssociationCycles(id)
    )
    ''',

    // 21. تفضيلات الجهاز المحلية (identity) — لا تُستبدل عند استيراد QR
    '''
    CREATE TABLE LocalPreferences (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL UNIQUE,
      device_id TEXT NOT NULL,
      language TEXT NOT NULL DEFAULT 'ar' CHECK (language IN ('ar', 'en')),
      theme TEXT NOT NULL DEFAULT 'system' CHECK (theme IN ('light', 'dark', 'system')),
      auto_lock_minutes INTEGER NOT NULL DEFAULT 5 CHECK (auto_lock_minutes >= 1),
      notification_settings TEXT NOT NULL DEFAULT '{}',
      onboarding_completed INTEGER NOT NULL DEFAULT 0 CHECK (onboarding_completed IN (0, 1))
    )
    ''',

    // 22. سجل النسخ الاحتياطية (backup_restore)
    '''
    CREATE TABLE BackupRecords (
      id TEXT PRIMARY KEY,
      backup_version INTEGER NOT NULL,
      created_at INTEGER NOT NULL,
      file_hash TEXT NOT NULL,
      file_size INTEGER NOT NULL CHECK (file_size >= 0),
      backup_type TEXT NOT NULL CHECK (backup_type IN ('Manual', 'Scheduled'))
    )
    ''',

    // فهارس مساعدة لتسريع الاستعلامات المالية
    'CREATE INDEX idx_memberships_cycle ON Memberships(cycle_id, status)',
    'CREATE INDEX idx_shares_membership ON Shares(membership_id, status)',
    'CREATE INDEX idx_contributions_cycle ON Contributions(cycle_id, status)',
    'CREATE INDEX idx_payments_cycle ON Payments(cycle_id, status)',
    'CREATE INDEX idx_fund_cycle ON FundTransactions(cycle_id, transaction_date)',
    'CREATE INDEX idx_audit_assoc ON AuditLogs(association_id, created_at)',
  ];
}
