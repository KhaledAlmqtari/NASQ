import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:finance_departments/app/router/routes/app_routes.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/features/backup_restore/presentation/widgets/backup_restore_dialog.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';

/// شاشة تسجيل الدخول وإنشاء الحساب المحلي لتطبيق «جمعيتنا».
///
/// تلتزم بالمتطلب الإلزامي في الملحق التنفيذي للواجهات (§6):
/// - اسم المستخدم + رمز PIN مكوّن من 4 أرقام (مخفي).
/// - دعم البصمة اختيارياً عند توفرها.
/// - خيار استعادة الوصول من النسخة الاحتياطية المشفرة.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.initialRegisterMode = false});

  final bool initialRegisterMode;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmPinController = TextEditingController();

  late bool _isRegisterMode;
  bool _obscurePin = true;

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegisterMode;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final controller = Get.find<IdentityController>();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = _isRegisterMode
        ? await controller.register(
            fullName: _fullNameController.text,
            username: _usernameController.text,
            pin: _pinController.text,
            confirmPin: _confirmPinController.text,
            phone: _phoneController.text,
          )
        : await controller.login(
            username: _usernameController.text,
            pin: _pinController.text,
          );

    if (success && mounted) {
      Get.offAllNamed(AppRoutes.shell);
    }
  }

  void _showRecoverAccessDialog() {
    Get.dialog<void>(
      AlertDialog(
        title: Text('restore_access_title'.tr),
        content: Text('restore_access_desc'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back<void>(),
            child: Text('close'.tr),
          ),
          FilledButton(
            onPressed: () {
              Get.back<void>();
              BackupRestoreDialog.show(
                onRestored: () {
                  Get.find<IdentityController>().initializeSession();
                  setState(() => _isRegisterMode = false);
                },
              );
            },
            child: Text('restore_backup'.tr),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<IdentityController>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // شريط علوي هادئ لتبديل اللغة والمظهر
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'language'.tr,
                      onPressed: controller.toggleLanguage,
                      icon: const Icon(Icons.translate_rounded),
                    ),
                    Obx(() {
                      final isDark = controller.themeMode.value == ThemeMode.dark ||
                          (controller.themeMode.value == ThemeMode.system &&
                              Theme.of(context).brightness == Brightness.dark);
                      return IconButton(
                        tooltip: 'theme_mode'.tr,
                        onPressed: () => controller.setThemeMode(
                          isDark ? ThemeMode.light : ThemeMode.dark,
                        ),
                        icon: Icon(
                          isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                        ),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 12),

                // الشعار والترحيب
                Center(
                  child: Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: semantic.border),
                    ),
                    child: Image.asset(
                      'assets/images/nasq_logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.layers_rounded,
                        size: 36,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'app_name'.tr,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _isRegisterMode ? 'create_account_title'.tr : 'welcome_back'.tr,
                  style: context.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _isRegisterMode ? 'app_tagline'.tr : 'login_subtitle'.tr,
                  style: context.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),

                // بطاقة حقول الإدخال
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        if (_isRegisterMode) ...[
                          TextFormField(
                            controller: _fullNameController,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'full_name'.tr,
                              prefixIcon: const Icon(Icons.badge_outlined),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'full_name_required'.tr : null,
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'username'.tr,
                            prefixIcon: const Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'username_required'.tr : null,
                        ),
                        if (_isRegisterMode) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'phone'.tr,
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _pinController,
                          obscureText: _obscurePin,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          textInputAction:
                              _isRegisterMode ? TextInputAction.next : TextInputAction.done,
                          onFieldSubmitted: (_) {
                            if (!_isRegisterMode) _submit();
                          },
                          decoration: InputDecoration(
                            labelText: 'pin_label'.tr,
                            counterText: '',
                            prefixIcon: const Icon(Icons.pin_outlined),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _obscurePin = !_obscurePin),
                              icon: Icon(
                                _obscurePin
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) => (v == null || !RegExp(r'^\d{4}$').hasMatch(v))
                              ? 'pin_invalid_length'.tr
                              : null,
                        ),
                        if (_isRegisterMode) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPinController,
                            obscureText: _obscurePin,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'confirm_pin'.tr,
                              counterText: '',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                            ),
                            validator: (v) =>
                                (v != _pinController.text) ? 'pin_mismatch'.tr : null,
                          ),
                        ],

                        // رسالة الخطأ عند الفشل
                        Obx(() {
                          final err = controller.errorMessage.value;
                          if (err == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: colorScheme.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                err,
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.error,
                                ),
                              ),
                            ),
                          );
                        }),

                        const SizedBox(height: 20),
                        Obx(
                          () => FilledButton(
                            onPressed: controller.isLoading.value ? null : _submit,
                            child: controller.isLoading.value
                                ? SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : Text(_isRegisterMode ? 'register_btn'.tr : 'login_btn'.tr),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // البصمة الاختيارية عند تسجيل الدخول
                if (!_isRegisterMode)
                  Obx(() {
                    if (!controller.isBiometricAvailable.value) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await controller.authenticateWithBiometrics(
                            _usernameController.text,
                          );
                          if (!ok && mounted) {
                            Get.snackbar('app_name'.tr, 'auth_failed'.tr);
                          }
                        },
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: Text('biometric_login'.tr),
                      ),
                    );
                  }),

                // التبديل بين الدخول وإنشاء حساب جديد
                TextButton(
                  onPressed: () {
                    controller.errorMessage.value = null;
                    setState(() => _isRegisterMode = !_isRegisterMode);
                  },
                  child: Text(
                    _isRegisterMode ? 'have_account_login'.tr : 'no_account_create'.tr,
                  ),
                ),

                if (!_isRegisterMode)
                  TextButton(
                    onPressed: _showRecoverAccessDialog,
                    child: Text(
                      'forgot_pin'.tr,
                      style: TextStyle(color: semantic.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
