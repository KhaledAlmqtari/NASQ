import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/security/encryption/aes_gcm_cipher.dart';
import 'package:finance_departments/core/utils/id_generator.dart';

/// ملخص محتويات النسخة الاحتياطية المشفرة قبل تأكيد الاستعادة.
class BackupPreviewSummary {
  const BackupPreviewSummary({
    required this.backupVersion,
    required this.createdAtMs,
    required this.usersCount,
    required this.associationsCount,
    required this.paymentsCount,
    required this.plainJson,
  });

  final int backupVersion;
  final int createdAtMs;
  final int usersCount;
  final int associationsCount;
  final int paymentsCount;
  final String plainJson;
}

/// خدمة النسخ الاحتياطي المشفر والاستعادة الذرية (الجزء السادس عشر من المواصفات).
///
/// تستخدم كلمة مرور منفصلة يحددها المستخدم وتشفير AES-GCM 256 مع PBKDF2،
/// وتتحقق من سلامة الملف وتعرض ملخصاً قبل الاستعادة الذرية.
class EncryptedBackupService {
  EncryptedBackupService({
    required AppDatabase database,
    AesGcmCipher? cipher,
  })  : _db = database,
        _cipher = cipher ?? AesGcmCipher();

  final AppDatabase _db;
  final AesGcmCipher _cipher;

  static const int _backupFormatVersion = 1;
  static const List<String> _allTables = [
    'Users',
    'LocalPreferences',
    'Associations',
    'AssociationCycles',
    'Memberships',
    'Shares',
    'Draws',
    'DrawResults',
    'Contributions',
    'Payments',
    'PaymentReversals',
    'Payouts',
    'PayoutTransactions',
    'Settlements',
    'Delays',
    'Invitations',
    'JoinRequests',
    'FundTransactions',
    'AuditLogs',
    'Notifications',
    'UpdatePackages',
  ];

  /// إنشاء نسخة احتياطية مشفرة وحفظها كملف خارجي
  Future<File> createEncryptedBackup({
    required String passphrase,
    String backupType = 'Manual',
    String? customDirectoryPath,
  }) async {
    if (passphrase.trim().length < 6) {
      throw const ValidationFailure('كلمة مرور النسخة الاحتياطية يجب ألا تقل عن 6 أحرف');
    }

    final tablesData = <String, List<Map<String, Object?>>>{};
    for (final table in _allTables) {
      tablesData[table] = await _db.raw.query(table);
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final payload = jsonEncode({
      'backup_version': _backupFormatVersion,
      'created_at': nowMs,
      'tables': tablesData,
    });

    final encrypted = await _cipher.encryptWithPassphrase(
      plainText: payload,
      passphrase: passphrase,
    );
    final fileHash = await _cipher.sha256Hex(utf8.encode(encrypted));

    final dirPath = customDirectoryPath ?? (await getApplicationDocumentsDirectory()).path;
    final file = File('$dirPath/jamiyatuna_backup_$nowMs.jambak');
    await file.writeAsString(encrypted, flush: true);

    await _db.raw.insert('BackupRecords', {
      'id': IdGenerator.newUuid(),
      'backup_version': _backupFormatVersion,
      'created_at': nowMs,
      'file_hash': fileHash,
      'file_size': await file.length(),
      'backup_type': backupType,
    });

    return file;
  }

  /// فك تشفير ملف النسخة والتحقق منه وعرض ملخص المحتويات قبل الاستعادة
  Future<BackupPreviewSummary> inspectBackupFile({
    required File file,
    required String passphrase,
  }) async {
    if (!await file.exists()) {
      throw const SecurityOrSyncFailure('ملف النسخة الاحتياطية غير موجود');
    }
    final content = await file.readAsString();
    final plainJson = await _cipher.decryptWithPassphrase(
      encryptedEnvelopeJson: content,
      passphrase: passphrase,
    );

    final decoded = jsonDecode(plainJson) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;

    return BackupPreviewSummary(
      backupVersion: decoded['backup_version'] as int,
      createdAtMs: decoded['created_at'] as int,
      usersCount: (tables['Users'] as List<dynamic>? ?? []).length,
      associationsCount: (tables['Associations'] as List<dynamic>? ?? []).length,
      paymentsCount: (tables['Payments'] as List<dynamic>? ?? []).length,
      plainJson: plainJson,
    );
  }

  /// تنفيذ الاستعادة الذرية داخل معاملة آمنة دون تكرار السجلات
  Future<void> restoreFromPreview(BackupPreviewSummary preview) async {
    final decoded = jsonDecode(preview.plainJson) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;

    await _db.runInTransaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      try {
        for (final table in _allTables) {
          final rows = (tables[table] as List<dynamic>? ?? []);
          for (final item in rows) {
            final rowMap = Map<String, Object?>.from(item as Map<String, dynamic>);
            await txn.insert(
              table,
              rowMap,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      } finally {
        await txn.execute('PRAGMA foreign_keys = ON');
      }
    });
  }
}
