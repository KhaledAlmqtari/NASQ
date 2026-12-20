// ignore_for_file: prefer_initializing_formals
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/features/identity/domain/entities/user_account.dart';
import 'package:finance_departments/features/identity/domain/repositories/identity_repository.dart';

/// متحكم الهوية والمصادقة وإعدادات المظهر واللغة في طبقة Presentation (GetX).
///
/// لا يحتوي على منطق تشفير أو استعلامات SQL مباشرة؛ يعتمد على [IdentityRepository]
/// ويدير حالات التحميل والخطأ والقفل المؤقت وإعادة التوجيه.
class IdentityController extends GetxController {
  IdentityController({
    required IdentityRepository repository,
    LocalAuthentication? localAuth,
  })  : _repository = repository,
        _localAuth = localAuth ?? LocalAuthentication();

  final IdentityRepository _repository;
  final LocalAuthentication _localAuth;

  /// المستخدم المسجل حالياً
  final Rxn<UserAccount> currentUser = Rxn<UserAccount>();

  /// تفضيلات الجهاز المحلية
  final Rxn<LocalPreferencesEntity> preferences = Rxn<LocalPreferencesEntity>();

  /// حالة التحميل والخطأ
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  /// هل يدعم الجهاز البصمة وهل هي مفعلة
  final RxBool isBiometricAvailable = false.obs;

  /// وضع المظهر الحالي واللغة الحالية
  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  final Rx<Locale> currentLocale = const Locale('ar').obs;

  /// هل يوجد حساب مسجل مسبقاً على الجهاز
  final RxBool hasLocalAccount = false.obs;

  @override
  void onInit() {
    super.onInit();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      isBiometricAvailable.value = supported && canCheck;
    } catch (_) {
      isBiometricAvailable.value = false;
    }
  }

  /// فحص وجود حساب محلي عند شاشة البداية
  Future<void> initializeSession() async {
    isLoading.value = true;
    try {
      hasLocalAccount.value = await _repository.hasAnyLocalAccount();
    } finally {
      isLoading.value = false;
    }
  }

  /// تسجيل الدخول باسم المستخدم ورمز PIN المكوّن من 4 أرقام
  Future<bool> login({
    required String username,
    required String pin,
  }) async {
    errorMessage.value = null;
    isLoading.value = true;
    try {
      final user = await _repository.loginWithPin(username: username, pin: pin);
      currentUser.value = user;
      await _loadPreferences(user.id);
      return true;
    } on AppFailure catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// إنشاء حساب محلي جديد
  Future<bool> register({
    required String fullName,
    required String username,
    required String pin,
    required String confirmPin,
    String? phone,
  }) async {
    errorMessage.value = null;
    if (fullName.trim().isEmpty) {
      errorMessage.value = 'full_name_required'.tr;
      return false;
    }
    if (username.trim().isEmpty) {
      errorMessage.value = 'username_required'.tr;
      return false;
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      errorMessage.value = 'pin_invalid_length'.tr;
      return false;
    }
    if (pin != confirmPin) {
      errorMessage.value = 'pin_mismatch'.tr;
      return false;
    }

    isLoading.value = true;
    try {
      final user = await _repository.registerAccount(
        fullName: fullName,
        username: username,
        pin: pin,
        phone: phone,
      );
      currentUser.value = user;
      hasLocalAccount.value = true;
      await _loadPreferences(user.id);
      return true;
    } on AppFailure catch (e) {
      errorMessage.value = e.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// المصادقة بالبصمة اختيارياً عند توفرها وتفعيلها
  Future<bool> authenticateWithBiometrics(String username) async {
    if (!isBiometricAvailable.value) return false;
    try {
      final didAuth = await _localAuth.authenticate(
        localizedReason: 'biometric_login'.tr,
        options: const AuthenticationOptions(biometricOnly: true),
      );
      return didAuth;
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadPreferences(String userId) async {
    final prefs = await _repository.getOrCreatePreferences(userId);
    preferences.value = prefs;
    currentLocale.value = Locale(prefs.language);
    Get.updateLocale(currentLocale.value);
    themeMode.value = _parseThemeMode(prefs.themeMode);
    Get.changeThemeMode(themeMode.value);
  }

  /// تبديل اللغة بين العربية والإنجليزية
  Future<void> toggleLanguage() async {
    final nextLang = currentLocale.value.languageCode == 'ar' ? 'en' : 'ar';
    currentLocale.value = Locale(nextLang);
    Get.updateLocale(currentLocale.value);

    final user = currentUser.value;
    if (user != null) {
      await _repository.updatePreferences(userId: user.id, language: nextLang);
    }
  }

  /// تغيير وضع المظهر (فاتح / داكن / تلقائي)
  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);

    final user = currentUser.value;
    if (user != null) {
      final modeStr = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await _repository.updatePreferences(userId: user.id, themeMode: modeStr);
    }
  }

  /// تسجيل إتمام الجولة التعريفية (Showcase) للمستخدم الجديد
  Future<void> markOnboardingCompleted() async {
    final user = currentUser.value;
    if (user == null) return;
    await _repository.updatePreferences(
      userId: user.id,
      onboardingCompleted: true,
    );
    await _loadPreferences(user.id);
  }

  /// قفل التطبيق وتفريغ الجلسة النشطة في الذاكرة
  void lockApp() {
    currentUser.value = null;
  }

  ThemeMode _parseThemeMode(String value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
