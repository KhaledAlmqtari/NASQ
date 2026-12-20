import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';

/// شاشة ماسح رمز التحديث QR الفعلية (المرتبطة بعملية التنزيل والتحقق والاستيراد الذري).
///
/// تتيح للمشترك مسح رمز QR بالكاميرا أو لصق بيانات الحزمة، كما تتيح للمدير
/// توليد رمز تحديث QR مشفر ومؤقت الصلاحية مباشرة.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleRawCode(String raw) async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _statusMessage = 'جاري التحقق من الحزمة وفك التشفير...';
      _isSuccess = false;
    });

    final ws = Get.find<AssociationWorkspaceController>();
    final ok = await ws.importQrPayload(raw);

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _isSuccess = ok;
      _statusMessage = ok
          ? 'تم استيراد التحديث بنجاح دون تكرار أو مساس بالإعدادات الشخصية.'
          : 'تعذر تطبيق التحديث؛ لم تتأثر البيانات المحلية السابقة.';
    });
  }

  void _showManualInputDialog() {
    final ctrl = TextEditingController();
    Get.dialog<void>(
      AlertDialog(
        title: Text('qr_scan'.tr),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'ألصق نص حزمة QR هنا للتحقق والاستيراد',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () {
              final text = ctrl.text.trim();
              Get.back<void>();
              if (text.isNotEmpty) _handleRawCode(text);
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
    );
  }

  Future<void> _showManagerQrGenerator() async {
    final ws = Get.find<AssociationWorkspaceController>();
    final pkg = await ws.generateQrUpdate(validHours: 48);
    if (pkg == null || !mounted) return;

    Get.dialog<void>(
      AlertDialog(
        title: Text('qr_generate'.tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: QrImageView(
                data: pkg.qrPayloadJson,
                size: 200,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'الإصدار #${pkg.version} • صالح لمدة 48 ساعة',
              style: context.textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back<void>(), child: Text('close'.tr)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = Get.find<AssociationWorkspaceController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('qr_scan'.tr),
        actions: [
          IconButton(
            tooltip: 'إدخال يدوي',
            onPressed: _showManualInputDialog,
            icon: const Icon(Icons.paste_rounded),
          ),
          Obx(() {
            final assoc = ws.selectedAssociation.value;
            if (assoc == null || !assoc.isCurrentUserManager) {
              return const SizedBox.shrink();
            }
            return IconButton(
              tooltip: 'qr_generate'.tr,
              onPressed: _showManagerQrGenerator,
              icon: const Icon(Icons.qr_code_2_rounded),
            );
          }),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              child: MobileScanner(
                controller: _scannerController,
                onDetect: (capture) {
                  final barcode = capture.barcodes.firstOrNull;
                  final raw = barcode?.rawValue;
                  if (raw != null && raw.isNotEmpty) {
                    _handleRawCode(raw);
                  }
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_statusMessage != null)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: (_isSuccess
                              ? context.semanticColors.success
                              : context.colorScheme.primary)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_statusMessage!, textAlign: TextAlign.center),
                  ),
                Text(
                  'وجّه الكاميرا نحو رمز التحديث QR الذي أنشأه مدير الجمعية.',
                  style: context.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
