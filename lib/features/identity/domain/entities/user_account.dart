/// كيان الحساب المحلي للمستخدم في طبقة Domain (نقي بدون اعتماديات Flutter أو SQLite).
class UserAccount {
  const UserAccount({
    required this.id,
    required this.fullName,
    required this.username,
    required this.biometricEnabled,
    required this.status,
    required this.createdAtMs,
    this.phone,
  });

  final String id;
  final String fullName;
  final String username;
  final bool biometricEnabled;
  final String status;
  final int createdAtMs;
  final String? phone;
}

/// كيان تفضيلات الجهاز المحلية (مفصولة عن بيانات الجمعية الرسمية).
class LocalPreferencesEntity {
  const LocalPreferencesEntity({
    required this.id,
    required this.userId,
    required this.deviceId,
    required this.language,
    required this.themeMode,
    required this.autoLockMinutes,
    required this.onboardingCompleted,
  });

  final String id;
  final String userId;
  final String deviceId;
  final String language;
  final String themeMode;
  final int autoLockMinutes;
  final bool onboardingCompleted;
}
