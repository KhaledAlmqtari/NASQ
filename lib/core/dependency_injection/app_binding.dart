import 'package:get/get.dart';
import 'package:finance_departments/core/database/connection/app_database.dart';
import 'package:finance_departments/features/associations/data/repositories/sqlite_association_repository.dart';
import 'package:finance_departments/features/associations/domain/repositories/association_repository.dart';
import 'package:finance_departments/features/associations/presentation/controllers/association_workspace_controller.dart';
import 'package:finance_departments/features/backup_restore/data/services/encrypted_backup_service.dart';
import 'package:finance_departments/features/draw/data/repositories/sqlite_draw_repository.dart';
import 'package:finance_departments/features/draw/domain/repositories/draw_repository.dart';
import 'package:finance_departments/features/identity/data/repositories/sqlite_identity_repository.dart';
import 'package:finance_departments/features/identity/domain/repositories/identity_repository.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';
import 'package:finance_departments/features/membership/data/repositories/sqlite_membership_repository.dart';
import 'package:finance_departments/features/membership/domain/repositories/membership_repository.dart';
import 'package:finance_departments/features/notifications/data/repositories/sqlite_notifications_repository.dart';
import 'package:finance_departments/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:finance_departments/features/payments/data/repositories/sqlite_financial_operations_repository.dart';
import 'package:finance_departments/features/payments/domain/repositories/financial_operations_repository.dart';
import 'package:finance_departments/features/reports/data/services/report_export_service.dart';
import 'package:finance_departments/features/sync_qr/data/services/snapshot_sync_service.dart';

/// حقن الاعتماديات المركزي للتطبيق باستخدام GetX.
///
/// يربط قاعدة البيانات المشفرة بالمستودعات والخدمات ومتحكمات العرض.
class AppBinding extends Bindings {
  AppBinding({required this.database});

  final AppDatabase database;

  @override
  void dependencies() {
    Get.put<AppDatabase>(database, permanent: true);

    // المستودعات (Repositories)
    Get.lazyPut<IdentityRepository>(
      () => SqliteIdentityRepository(database: database),
      fenix: true,
    );
    Get.lazyPut<AssociationRepository>(
      () => SqliteAssociationRepository(database: database),
      fenix: true,
    );
    Get.lazyPut<MembershipRepository>(
      () => SqliteMembershipRepository(database: database),
      fenix: true,
    );
    Get.lazyPut<DrawRepository>(
      () => SqliteDrawRepository(database: database),
      fenix: true,
    );
    Get.lazyPut<FinancialOperationsRepository>(
      () => SqliteFinancialOperationsRepository(database: database),
      fenix: true,
    );
    Get.lazyPut<NotificationsRepository>(
      () => SqliteNotificationsRepository(database: database),
      fenix: true,
    );

    // الخدمات (Services)
    Get.lazyPut(() => SnapshotSyncService(database: database), fenix: true);
    Get.lazyPut(() => EncryptedBackupService(database: database), fenix: true);
    Get.lazyPut(() => ReportExportService(), fenix: true);

    // المتحكمات (Controllers)
    Get.put<IdentityController>(
      IdentityController(repository: Get.find<IdentityRepository>()),
      permanent: true,
    );
    Get.put<AssociationWorkspaceController>(
      AssociationWorkspaceController(
        associationRepo: Get.find<AssociationRepository>(),
        membershipRepo: Get.find<MembershipRepository>(),
        drawRepo: Get.find<DrawRepository>(),
        financialRepo: Get.find<FinancialOperationsRepository>(),
        syncService: Get.find<SnapshotSyncService>(),
        backupService: Get.find<EncryptedBackupService>(),
        reportService: Get.find<ReportExportService>(),
        notificationsRepo: Get.find<NotificationsRepository>(),
      ),
      permanent: true,
    );
  }
}
