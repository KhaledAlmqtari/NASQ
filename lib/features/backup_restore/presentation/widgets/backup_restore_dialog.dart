import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/features/backup_restore/data/services/encrypted_backup_service.dart';

/// نافذة حوار متكاملة لاستعادة نسخة احتياطية مشفرة (اختيار الملف، كلمة المرور، المعاينة، التأكيد الذري).
class BackupRestoreDialog extends StatefulWidget {
  const BackupRestoreDialog({super.key, this.onRestored});

  final VoidCallback? onRestored;

  static Future<void> show({VoidCallback? onRestored}) {
    return Get.dialog<void>(BackupRestoreDialog(onRestored: onRestored));
  }

  @override
  State<BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<BackupRestoreDialog> {
  final _passCtrl = TextEditingController();
  File? _selectedFile;
  BackupPreviewSummary? _preview;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    final path = result?.files.single.path;
    if (path == null) return;
    setState(() {
      _selectedFile = File(path);
      _preview = null;
      _error = null;
    });
  }

  Future<void> _inspect() async {
    if (_selectedFile == null) {
      setState(() => _error = 'يرجى اختيار ملف النسخة الاحتياطية أولاً');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final service = Get.find<EncryptedBackupService>();
      final summary = await service.inspectBackupFile(
        file: _selectedFile!,
        passphrase: _passCtrl.text,
      );
      setState(() => _preview = summary);
    } on AppFailure catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _confirmRestore() async {
    final preview = _preview;
    if (preview == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Get.find<EncryptedBackupService>().restoreFromPreview(preview);
      if (mounted) {
        Get.back<void>();
        Get.snackbar(
          'backup_title'.tr,
          'تمت استعادة البيانات بنجاح دون تكرار.',
          snackPosition: SnackPosition.BOTTOM,
        );
        widget.onRestored?.call();
      }
    } on AppFailure catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('restore_backup'.tr),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickFile,
              icon: const Icon(Icons.folder_open_rounded),
              label: Text(
                _selectedFile == null
                    ? 'اختيار ملف النسخة (.jambak)'
                    : _selectedFile!.path.split(Platform.pathSeparator).last,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة مرور النسخة الاحتياطية',
              ),
            ),
            if (_preview != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'ملخص النسخة:\n'
                  '• الحسابات: ${_preview!.usersCount}\n'
                  '• الجمعيات: ${_preview!.associationsCount}\n'
                  '• الدفعات: ${_preview!.paymentsCount}',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Get.back<void>(),
          child: Text('cancel'.tr),
        ),
        if (_preview == null)
          FilledButton(
            onPressed: _busy ? null : _inspect,
            child: const Text('فحص ومعاينة'),
          )
        else
          FilledButton(
            onPressed: _busy ? null : _confirmRestore,
            child: Text('confirm'.tr),
          ),
      ],
    );
  }
}
