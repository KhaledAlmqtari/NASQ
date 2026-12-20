import 'package:flutter/material.dart';
import 'package:finance_departments/core/design_system/colors/app_colors.dart';

/// نوع الحالة التفاعلية للشاشة.
enum AppViewStateType {
  loading,
  empty,
  error,
  offline,
  permissionDenied,
  noSearchResults,
  archivedReadOnly,
}

/// مكون موحد لعرض الحالات التفاعلية الأساسية في جميع الشاشات
/// (التحميل، الفراغ، الخطأ، انقطاع الاتصال، نقص الصلاحية، الأرشفة للقراءة فقط).
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.type,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final AppViewStateType type;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (type == AppViewStateType.loading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }

    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;

    final (IconData icon, Color tint) = switch (type) {
      AppViewStateType.empty => (Icons.inbox_outlined, colorScheme.primary),
      AppViewStateType.error => (Icons.error_outline_rounded, colorScheme.error),
      AppViewStateType.offline => (Icons.cloud_off_rounded, semantic.warning),
      AppViewStateType.permissionDenied => (Icons.lock_outline_rounded, colorScheme.error),
      AppViewStateType.noSearchResults => (Icons.search_off_rounded, semantic.textSecondary),
      AppViewStateType.archivedReadOnly => (Icons.archive_outlined, semantic.textSecondary),
      AppViewStateType.loading => (Icons.hourglass_empty_rounded, colorScheme.primary),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: tint),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
