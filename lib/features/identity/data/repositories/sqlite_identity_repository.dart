import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/security/hashing/pin_hasher.dart';
import 'package:finance_departments/core/utils/id_generator.dart';
import 'package:finance_departments/features/identity/domain/entities/user_account.dart';
import 'package:finance_departments/features/identity/domain/repositories/identity_repository.dart';

/// التنفيذ المحلي لمستودع الهوية باستخدام SQLite المشفر و[PinHasher].
///
/// يحمي رمز PIN بتجزئة PBKDF2-HMAC-SHA256 مع Salt فريد، ويفرض قفلاً مؤقتاً
/// لمدة 60 ثانية بعد 5 محاولات دخول فاشلة متتالية.
class SqliteIdentityRepository implements IdentityRepository {
  SqliteIdentityRepository({
    required AppDatabase database,
    PinHasher? pinHasher,
  })  : _db = database,
        _pinHasher = pinHasher ?? PinHasher();

  final AppDatabase _db;
  final PinHasher _pinHasher;

  static const int _maxFailedAttempts = 5;
  static const int _lockDurationMs = 60 * 1000;

  @override
  Future<bool> hasAnyLocalAccount() async {
    final rows = await _db.raw.query('Users', columns: ['id'], limit: 1);
    return rows.isNotEmpty;
  }

  @override
  Future<UserAccount> registerAccount({
    required String fullName,
    required String username,
    required String pin,
    String? phone,
  }) async {
    final cleanName = fullName.trim();
    final cleanUsername = username.trim().toLowerCase();

    if (cleanName.isEmpty) {
      throw const ValidationFailure('الاسم الكامل مطلوب');
    }
    if (cleanUsername.isEmpty) {
      throw const ValidationFailure('اسم المستخدم مطلوب');
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const ValidationFailure('يجب أن يتكون رمز PIN من 4 أرقام');
    }

    final existing = await _db.raw.query(
      'Users',
      columns: ['id'],
      where: 'LOWER(username) = ?',
      whereArgs: [cleanUsername],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const ValidationFailure('اسم المستخدم مسجل مسبقاً على هذا الجهاز');
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final userId = IdGenerator.newUuid();
    final salt = _pinHasher.generateSalt();
    final pinHash = await _pinHasher.hashPin(pin: pin, saltBase64: salt);

    await _db.runInTransaction((txn) async {
      await txn.insert('Users', {
        'id': userId,
        'full_name': cleanName,
        'username': cleanUsername,
        'pin_hash': pinHash,
        'pin_salt': salt,
        'failed_attempts': 0,
        'locked_until': null,
        'biometric_enabled': 0,
        'phone': phone?.trim(),
        'created_at': nowMs,
        'updated_at': nowMs,
        'status': 'Active',
      });

      await txn.insert('LocalPreferences', {
        'id': IdGenerator.newUuid(),
        'user_id': userId,
        'device_id': IdGenerator.newUuid(),
        'language': 'ar',
        'theme': 'system',
        'auto_lock_minutes': 5,
        'notification_settings': '{}',
        'onboarding_completed': 0,
      });
    });

    return UserAccount(
      id: userId,
      fullName: cleanName,
      username: cleanUsername,
      biometricEnabled: false,
      status: 'Active',
      createdAtMs: nowMs,
      phone: phone?.trim(),
    );
  }

  @override
  Future<UserAccount> loginWithPin({
    required String username,
    required String pin,
  }) async {
    final cleanUsername = username.trim().toLowerCase();
    if (cleanUsername.isEmpty || !RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const AuthenticationFailure('اسم المستخدم أو رمز PIN غير صحيح');
    }

    final rows = await _db.raw.query(
      'Users',
      where: 'LOWER(username) = ?',
      whereArgs: [cleanUsername],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthenticationFailure('اسم المستخدم أو رمز PIN غير صحيح');
    }

    final row = rows.first;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lockedUntil = row['locked_until'] as int?;
    if (lockedUntil != null && lockedUntil > nowMs) {
      throw AuthenticationFailure(
        'تم قفل الدخول مؤقتاً بسبب محاولات متكررة',
        code: 'AUTH_LOCKED',
        lockedUntilMs: lockedUntil,
      );
    }

    final isValid = await _pinHasher.verifyPin(
      pin: pin,
      saltBase64: row['pin_salt'] as String,
      expectedHashBase64: row['pin_hash'] as String,
    );

    if (!isValid) {
      final attempts = (row['failed_attempts'] as int) + 1;
      final newLockUntil =
          attempts >= _maxFailedAttempts ? nowMs + _lockDurationMs : null;

      await _db.raw.update(
        'Users',
        {
          'failed_attempts': attempts,
          'locked_until': newLockUntil,
          'updated_at': nowMs,
        },
        where: 'id = ?',
        whereArgs: [row['id']],
      );

      if (newLockUntil != null) {
        throw AuthenticationFailure(
          'تم قفل الدخول مؤقتاً بسبب تجاوز المحاولات المسموحة',
          code: 'AUTH_LOCKED',
          lockedUntilMs: newLockUntil,
        );
      }
      throw const AuthenticationFailure('اسم المستخدم أو رمز PIN غير صحيح');
    }

    // إعادة ضبط عداد المحاولات عند النجاح
    await _db.raw.update(
      'Users',
      {
        'failed_attempts': 0,
        'locked_until': null,
        'updated_at': nowMs,
      },
      where: 'id = ?',
      whereArgs: [row['id']],
    );

    return _mapUser(row);
  }

  @override
  Future<UserAccount?> getUserById(String userId) async {
    final rows = await _db.raw.query(
      'Users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapUser(rows.first);
  }

  @override
  Future<LocalPreferencesEntity> getOrCreatePreferences(String userId) async {
    final rows = await _db.raw.query(
      'LocalPreferences',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isNotEmpty) {
      return _mapPreferences(rows.first);
    }

    final id = IdGenerator.newUuid();
    final deviceId = IdGenerator.newUuid();
    await _db.raw.insert('LocalPreferences', {
      'id': id,
      'user_id': userId,
      'device_id': deviceId,
      'language': 'ar',
      'theme': 'system',
      'auto_lock_minutes': 5,
      'notification_settings': '{}',
      'onboarding_completed': 0,
    });
    return LocalPreferencesEntity(
      id: id,
      userId: userId,
      deviceId: deviceId,
      language: 'ar',
      themeMode: 'system',
      autoLockMinutes: 5,
      onboardingCompleted: false,
    );
  }

  @override
  Future<void> updatePreferences({
    required String userId,
    String? language,
    String? themeMode,
    bool? biometricEnabled,
    bool? onboardingCompleted,
  }) async {
    await _db.runInTransaction((txn) async {
      final prefUpdates = <String, Object?>{};
      if (language != null) prefUpdates['language'] = language;
      if (themeMode != null) prefUpdates['theme'] = themeMode;
      if (onboardingCompleted != null) {
        prefUpdates['onboarding_completed'] = onboardingCompleted ? 1 : 0;
      }
      if (prefUpdates.isNotEmpty) {
        await txn.update(
          'LocalPreferences',
          prefUpdates,
          where: 'user_id = ?',
          whereArgs: [userId],
        );
      }
      if (biometricEnabled != null) {
        await txn.update(
          'Users',
          {
            'biometric_enabled': biometricEnabled ? 1 : 0,
            'updated_at': DateTime.now().millisecondsSinceEpoch,
          },
          where: 'id = ?',
          whereArgs: [userId],
        );
      }
    });
  }

  UserAccount _mapUser(Map<String, Object?> row) {
    return UserAccount(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      username: row['username'] as String,
      biometricEnabled: (row['biometric_enabled'] as int) == 1,
      status: row['status'] as String,
      createdAtMs: row['created_at'] as int,
      phone: row['phone'] as String?,
    );
  }

  LocalPreferencesEntity _mapPreferences(Map<String, Object?> row) {
    return LocalPreferencesEntity(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      deviceId: row['device_id'] as String,
      language: row['language'] as String,
      themeMode: row['theme'] as String,
      autoLockMinutes: row['auto_lock_minutes'] as int,
      onboardingCompleted: (row['onboarding_completed'] as int) == 1,
    );
  }
}
