import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/security/encryption/aes_gcm_cipher.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/sync_qr/domain/entities/snapshot_package_info.dart';

/// خدمة مزامنة حزم التحديث عبر رمز QR (الجزء الخامس عشر من المواصفات).
///
/// - المدير ينشئ حزمة Snapshot مشفرة وموقعة ببصمة SHA-256 ورمز وصول عشوائي وصلاحية زمنية.
/// - المشترك يمسح QR، يتحقق النظام من الصلاحية والإبطال والبصمة وفك التشفير،
///   ثم يستبدل بيانات الجمعية ذرياً دون المساس بـ [LocalPreferences] أو تكرار أي حركة مالية.
class SnapshotSyncService {
  SnapshotSyncService({
    required AppDatabase database,
    AesGcmCipher? cipher,
  })  : _db = database,
        _cipher = cipher ?? AesGcmCipher();

  final AppDatabase _db;
  final AesGcmCipher _cipher;

  static const List<String> _associationTables = [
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
  ];

  /// إنشاء حزمة تحديث مشفرة ورمز QR من حساب المدير
  Future<SnapshotPackageInfo> createUpdatePackage({
    required String associationId,
    required String cycleId,
    required String managerUserId,
    int validHours = 48,
    String? customDirectoryPath,
  }) async {
    final assocRows = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
      limit: 1,
    );
    if (assocRows.isEmpty) throw const ValidationFailure('الجمعية غير موجودة');
    if (assocRows.first['manager_user_id'] != managerUserId) {
      throw const PermissionFailure('إنشاء تحديث QR متاح لمدير الجمعية فقط');
    }

    final maxVerRow = await _db.raw.rawQuery(
      'SELECT COALESCE(MAX(version), 0) AS max_v FROM UpdatePackages WHERE association_id = ?',
      [associationId],
    );
    final nextVersion = ((maxVerRow.first['max_v'] as int?) ?? 0) + 1;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final expiresAtMs = nowMs + Duration(hours: validHours).inMilliseconds;
    final snapshotId = IdGenerator.newUuid();
    final accessSecret = IdGenerator.newShortCode(length: 16);

    // تجميع بيانات الجمعية الرسمية فقط (دون Users أو LocalPreferences)
    final payloadMap = <String, dynamic>{
      'snapshot_id': snapshotId,
      'association_id': associationId,
      'cycle_id': cycleId,
      'version': nextVersion,
      'created_at': nowMs,
      'expires_at': expiresAtMs,
      'tables': await _collectAssociationTables(associationId),
    };

    final plainJson = jsonEncode(payloadMap);
    final snapshotHash = await _cipher.sha256Hex(utf8.encode(plainJson));
    final encryptedEnvelope = await _cipher.encryptWithPassphrase(
      plainText: plainJson,
      passphrase: accessSecret,
    );

    final dirPath = customDirectoryPath ?? (await getApplicationDocumentsDirectory()).path;
    final packageFile = File('$dirPath/snapshot_$snapshotId.jamsnap');
    await packageFile.writeAsString(encryptedEnvelope, flush: true);

    await _db.raw.insert('UpdatePackages', {
      'id': snapshotId,
      'association_id': associationId,
      'cycle_id': cycleId,
      'version': nextVersion,
      'snapshot_hash': snapshotHash,
      'package_location': packageFile.path,
      'expires_at': expiresAtMs,
      'revoked_at': null,
      'created_at': nowMs,
      'created_by': managerUserId,
    });

    final qrPayload = jsonEncode({
      'sid': snapshotId,
      'aid': associationId,
      'cid': cycleId,
      'ver': nextVersion,
      'exp': expiresAtMs,
      'hash': snapshotHash,
      'key': accessSecret,
      'loc': packageFile.path,
    });

    return SnapshotPackageInfo(
      snapshotId: snapshotId,
      associationId: associationId,
      cycleId: cycleId,
      version: nextVersion,
      snapshotHash: snapshotHash,
      expiresAtMs: expiresAtMs,
      createdAtMs: nowMs,
      qrPayloadJson: qrPayload,
    );
  }

  /// إبطال حزمة تحديث سابقة قبل انتهاء صلاحيتها
  Future<void> revokePackage({
    required String snapshotId,
    required String managerUserId,
  }) async {
    final rows = await _db.raw.query(
      'UpdatePackages',
      where: 'id = ?',
      whereArgs: [snapshotId],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await _db.raw.update(
      'UpdatePackages',
      {'revoked_at': nowMs},
      where: 'id = ?',
      whereArgs: [snapshotId],
    );
  }

  /// جلب سجل إصدارات التحديث للجمعية
  Future<List<SnapshotPackageInfo>> getUpdateHistory(String associationId) async {
    final rows = await _db.raw.query(
      'UpdatePackages',
      where: 'association_id = ?',
      whereArgs: [associationId],
      orderBy: 'version DESC',
    );
    return rows
        .map(
          (r) => SnapshotPackageInfo(
            snapshotId: r['id'] as String,
            associationId: r['association_id'] as String,
            cycleId: r['cycle_id'] as String,
            version: r['version'] as int,
            snapshotHash: r['snapshot_hash'] as String,
            expiresAtMs: r['expires_at'] as int,
            createdAtMs: r['created_at'] as int,
            qrPayloadJson: r['package_location'] as String,
            isRevoked: r['revoked_at'] != null,
          ),
        )
        .toList();
  }

  /// التحقق من رمز QR وتنزيل/فك تشفير الحزمة واستيرادها ذرياً دون تكرار
  Future<int> verifyAndImportQrPayload(String qrRawJson) async {
    late final Map<String, dynamic> qr;
    try {
      qr = jsonDecode(qrRawJson) as Map<String, dynamic>;
    } catch (_) {
      throw const SecurityOrSyncFailure('صيغة رمز QR غير صالحة');
    }

    final snapshotId = qr['sid'] as String?;
    final associationId = qr['aid'] as String?;
    final expiresAtMs = qr['exp'] as int?;
    final expectedHash = qr['hash'] as String?;
    final key = qr['key'] as String?;
    final loc = qr['loc'] as String?;
    final version = qr['ver'] as int?;

    if (snapshotId == null ||
        associationId == null ||
        expiresAtMs == null ||
        expectedHash == null ||
        key == null ||
        loc == null ||
        version == null) {
      throw const SecurityOrSyncFailure('بيانات رمز التحديث غير مكتملة');
    }

    if (DateTime.now().millisecondsSinceEpoch > expiresAtMs) {
      throw const SecurityOrSyncFailure('انتهت صلاحية رمز التحديث QR');
    }

    // التحقق من عدم إبطال الرمز محلياً إذا كان السجل معروفاً
    final pkgRows = await _db.raw.query(
      'UpdatePackages',
      where: 'id = ?',
      whereArgs: [snapshotId],
      limit: 1,
    );
    if (pkgRows.isNotEmpty && pkgRows.first['revoked_at'] != null) {
      throw const SecurityOrSyncFailure('تم إبطال رمز التحديث من قِبل المدير');
    }

    final file = File(loc);
    if (!await file.exists()) {
      throw const SecurityOrSyncFailure(
        'تعذر الوصول إلى ملف الحزمة؛ تأكد من الاتصال أو من مسار الحزمة المؤقتة',
      );
    }

    final encryptedContent = await file.readAsString();
    final plainJson = await _cipher.decryptWithPassphrase(
      encryptedEnvelopeJson: encryptedContent,
      passphrase: key,
    );

    final actualHash = await _cipher.sha256Hex(utf8.encode(plainJson));
    if (actualHash != expectedHash) {
      throw const SecurityOrSyncFailure('فشل التحقق من بصمة سلامة الحزمة (SHA-256)');
    }

    final decoded = jsonDecode(plainJson) as Map<String, dynamic>;
    final tables = decoded['tables'] as Map<String, dynamic>;

    // الاستيراد الذري داخل معاملة واحدة مع استخدام ConflictAlgorithm.replace
    // لمنع تكرار أي عملية مالية عند إعادة تنزيل نفس Snapshot
    await _db.runInTransaction((txn) async {
      await txn.execute('PRAGMA foreign_keys = OFF');
      try {
        for (final table in _associationTables) {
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

    return version;
  }

  Future<Map<String, List<Map<String, Object?>>>> _collectAssociationTables(
    String associationId,
  ) async {
    final map = <String, List<Map<String, Object?>>>{};
    map['Associations'] = await _db.raw.query(
      'Associations',
      where: 'id = ?',
      whereArgs: [associationId],
    );
    map['AssociationCycles'] = await _db.raw.query(
      'AssociationCycles',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['Memberships'] = await _db.raw.query(
      'Memberships',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['Shares'] = await _db.raw.query(
      'Shares',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['Draws'] = await _db.raw.query(
      'Draws',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['DrawResults'] = await _db.raw.rawQuery(
      'SELECT * FROM DrawResults WHERE draw_id IN (SELECT id FROM Draws WHERE association_id = ?)',
      [associationId],
    );
    map['Contributions'] = await _db.raw.rawQuery(
      'SELECT * FROM Contributions WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?)',
      [associationId],
    );
    map['Payments'] = await _db.raw.rawQuery(
      'SELECT * FROM Payments WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?)',
      [associationId],
    );
    map['PaymentReversals'] = await _db.raw.rawQuery(
      'SELECT * FROM PaymentReversals WHERE payment_id IN (SELECT id FROM Payments WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?))',
      [associationId],
    );
    map['Payouts'] = await _db.raw.rawQuery(
      'SELECT * FROM Payouts WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?)',
      [associationId],
    );
    map['PayoutTransactions'] = await _db.raw.rawQuery(
      'SELECT * FROM PayoutTransactions WHERE payout_id IN (SELECT id FROM Payouts WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?))',
      [associationId],
    );
    map['Settlements'] = await _db.raw.rawQuery(
      'SELECT * FROM Settlements WHERE cycle_id IN (SELECT id FROM AssociationCycles WHERE association_id = ?)',
      [associationId],
    );
    map['Delays'] = await _db.raw.rawQuery(
      'SELECT * FROM Delays WHERE membership_id IN (SELECT id FROM Memberships WHERE association_id = ?)',
      [associationId],
    );
    map['Invitations'] = await _db.raw.query(
      'Invitations',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['JoinRequests'] = await _db.raw.query(
      'JoinRequests',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['FundTransactions'] = await _db.raw.query(
      'FundTransactions',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    map['AuditLogs'] = await _db.raw.query(
      'AuditLogs',
      where: 'association_id = ?',
      whereArgs: [associationId],
    );
    return map;
  }
}
