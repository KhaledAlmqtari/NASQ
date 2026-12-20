// ignore_for_file: prefer_initializing_formals
import 'dart:io';
import 'package:get/get.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/features/associations/domain/entities/association_summary.dart';
import 'package:finance_departments/features/associations/domain/repositories/association_repository.dart';
import 'package:finance_departments/features/backup_restore/data/services/encrypted_backup_service.dart';
import 'package:finance_departments/features/draw/domain/entities/draw_schedule_view.dart';
import 'package:finance_departments/features/draw/domain/repositories/draw_repository.dart';
import 'package:finance_departments/features/fund/domain/rules/fund_balance_calculator.dart';
import 'package:finance_departments/features/identity/presentation/controllers/identity_controller.dart';
import 'package:finance_departments/features/membership/domain/entities/member_overview.dart';
import 'package:finance_departments/features/membership/domain/repositories/membership_repository.dart';
import 'package:finance_departments/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:finance_departments/features/payments/domain/entities/financial_records.dart';
import 'package:finance_departments/features/payments/domain/repositories/financial_operations_repository.dart';
import 'package:finance_departments/features/reports/data/services/report_export_service.dart';
import 'package:finance_departments/features/sync_qr/data/services/snapshot_sync_service.dart';
import 'package:finance_departments/features/sync_qr/domain/entities/snapshot_package_info.dart';

/// المتحكم الرئيسي لبيانات الجمعية النشطة والعمليات المالية في طبقة Presentation (GetX).
///
/// يربط جميع الشاشات الأساسية والتفصيلية بمستودعات Domain وData دون كتابة
/// أي استعلام SQL أو معادلة مالية داخل طبقة العرض.
class AssociationWorkspaceController extends GetxController {
  AssociationWorkspaceController({
    required AssociationRepository associationRepo,
    required MembershipRepository membershipRepo,
    required DrawRepository drawRepo,
    required FinancialOperationsRepository financialRepo,
    required SnapshotSyncService syncService,
    required EncryptedBackupService backupService,
    required ReportExportService reportService,
    required NotificationsRepository notificationsRepo,
  })  : _associationRepo = associationRepo,
        _membershipRepo = membershipRepo,
        _drawRepo = drawRepo,
        _financialRepo = financialRepo,
        _syncService = syncService,
        _backupService = backupService,
        _reportService = reportService,
        _notificationsRepo = notificationsRepo;

  final AssociationRepository _associationRepo;
  final MembershipRepository _membershipRepo;
  final DrawRepository _drawRepo;
  final FinancialOperationsRepository _financialRepo;
  final SnapshotSyncService _syncService;
  final EncryptedBackupService _backupService;
  final ReportExportService _reportService;
  final NotificationsRepository _notificationsRepo;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  final RxList<AssociationSummary> associations = <AssociationSummary>[].obs;
  final Rxn<AssociationSummary> selectedAssociation = Rxn<AssociationSummary>();

  final RxList<MemberOverview> members = <MemberOverview>[].obs;
  final RxList<JoinRequestEntity> pendingJoinRequests = <JoinRequestEntity>[].obs;
  final Rxn<CycleDrawState> drawState = Rxn<CycleDrawState>();
  final RxList<ContributionItem> contributions = <ContributionItem>[].obs;
  final RxList<PaymentRecordItem> payments = <PaymentRecordItem>[].obs;
  final RxList<PayoutItem> payouts = <PayoutItem>[].obs;
  final RxList<SettlementItem> settlements = <SettlementItem>[].obs;
  final Rxn<FundSummary> fundSummary = Rxn<FundSummary>();
  final RxList<FundTransactionItem> fundTransactions = <FundTransactionItem>[].obs;
  final RxList<AuditLogItem> auditLogs = <AuditLogItem>[].obs;
  final RxList<SnapshotPackageInfo> updateHistory = <SnapshotPackageInfo>[].obs;
  final RxList<AppNotificationItem> notifications = <AppNotificationItem>[].obs;

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  String get _currentUserId =>
      Get.find<IdentityController>().currentUser.value?.id ?? '';

  String get _currentUserName =>
      Get.find<IdentityController>().currentUser.value?.fullName ?? '';

  /// تحميل جمعيات المستخدم وتحديث تفاصيل الجمعية المختارة
  Future<void> loadWorkspace() async {
    if (_currentUserId.isEmpty) return;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final list = await _associationRepo.getAssociationsForUser(_currentUserId);
      associations.assignAll(list);
      if (list.isEmpty) {
        selectedAssociation.value = null;
        return;
      }
      final currentId = selectedAssociation.value?.associationId;
      final match = list.firstWhereOrNull((e) => e.associationId == currentId);
      selectedAssociation.value = match ?? list.first;
      await loadSelectedAssociationDetails();
    } on AppFailure catch (e) {
      errorMessage.value = e.message;
    } finally {
      isLoading.value = false;
    }
  }

  /// اختيار جمعية محددة وتحميل جميع بياناتها
  Future<void> selectAssociation(AssociationSummary summary) async {
    selectedAssociation.value = summary;
    await loadSelectedAssociationDetails();
  }

  /// تحميل بيانات الأعضاء والقرعة والعمليات والصندوق للجمعية المختارة
  Future<void> loadSelectedAssociationDetails() async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return;

    final refreshed = await _associationRepo.getAssociationSummary(
      associationId: assoc.associationId,
      userId: _currentUserId,
    );
    if (refreshed != null) {
      selectedAssociation.value = refreshed;
    }

    final cycleId = assoc.activeCycleId;
    members.assignAll(await _membershipRepo.getMembersForCycle(cycleId));
    pendingJoinRequests.assignAll(
      await _membershipRepo.getPendingJoinRequests(assoc.associationId),
    );
    drawState.value = await _drawRepo.getCycleDraw(cycleId);
    contributions.assignAll(await _financialRepo.getContributionsForCycle(cycleId));
    payments.assignAll(await _financialRepo.getPaymentsForCycle(cycleId));
    payouts.assignAll(await _financialRepo.getPayoutsForCycle(cycleId));
    settlements.assignAll(await _financialRepo.getSettlementsForCycle(cycleId));
    fundSummary.value = await _financialRepo.getFundSummary(cycleId);
    fundTransactions.assignAll(await _financialRepo.getFundTransactions(cycleId));
    auditLogs.assignAll(await _financialRepo.getAuditLogs(assoc.associationId));
    updateHistory.assignAll(await _syncService.getUpdateHistory(assoc.associationId));
    notifications.assignAll(
      await _notificationsRepo.getNotificationsForUser(_currentUserId),
    );
  }

  /// تنفيذ عملية آمنة مع عرض تنبيه واضح عند الخطأ أو النجاح
  Future<bool> _runAction(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    try {
      await action();
      await loadWorkspace();
      if (successMessage != null) {
        Get.snackbar(
          'app_name'.tr,
          successMessage,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return true;
    } on AppFailure catch (e) {
      Get.snackbar(
        'app_name'.tr,
        e.message,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  Future<bool> createAssociation({
    required String name,
    required int startDateMs,
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
    required int managerSharesCount,
  }) {
    return _runAction(() async {
      final created = await _associationRepo.createAssociation(
        name: name,
        managerUserId: _currentUserId,
        managerDisplayName: _currentUserName,
        startDateMs: startDateMs,
        contributionPerShareMinor: contributionPerShareMinor,
        intervalDays: intervalDays,
        maxAllowedDelays: maxAllowedDelays,
        openingBalanceMinor: openingBalanceMinor,
        managerSharesCount: managerSharesCount,
      );
      selectedAssociation.value = created;
    }, successMessage: 'تم إنشاء الجمعية بنجاح');
  }

  Future<bool> addMember({
    required String displayName,
    required int sharesCount,
    String? phone,
    int elapsedPeriods = 0,
  }) {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _membershipRepo.addMemberDirectly(
        associationId: assoc.associationId,
        cycleId: assoc.activeCycleId,
        actorUserId: _currentUserId,
        displayName: displayName,
        sharesCount: sharesCount,
        phone: phone,
        elapsedPeriods: elapsedPeriods,
      ),
      successMessage: 'تمت إضافة العضو بنجاح',
    );
  }

  Future<bool> adjustMemberShares({
    required String membershipId,
    required int newSharesCount,
  }) {
    return _runAction(
      () => _membershipRepo.adjustSharesBeforeFirstPayout(
        membershipId: membershipId,
        actorUserId: _currentUserId,
        newSharesCount: newSharesCount,
      ),
      successMessage: 'تم تحديث عدد الأسهم',
    );
  }

  Future<bool> excludeOrWithdrawMember({
    required String membershipId,
    required bool isWithdrawal,
    required String reason,
  }) {
    return _runAction(
      () => _membershipRepo.excludeOrWithdrawMember(
        membershipId: membershipId,
        actorUserId: _currentUserId,
        isWithdrawal: isWithdrawal,
        reason: reason,
      ),
      successMessage: 'تم تنفيذ الإجراء واحتساب التسوية وإعادة جدولة المستقبل',
    );
  }

  Future<bool> runRandomDraw() {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _drawRepo.runRandomDraw(
        associationId: assoc.associationId,
        cycleId: assoc.activeCycleId,
        actorUserId: _currentUserId,
      ),
      successMessage: 'تم إجراء القرعة العشوائية (مسودة قابلة للتعديل)',
    );
  }

  Future<bool> swapDrawPositions(int posA, int posB) {
    final drawId = drawState.value?.drawId;
    if (drawId == null) return Future.value(false);
    return _runAction(
      () => _drawRepo.swapPositionsBeforeApproval(
        drawId: drawId,
        actorUserId: _currentUserId,
        firstPosition: posA,
        secondPosition: posB,
      ),
      successMessage: 'تم تعديل الترتيب قبل الاعتماد',
    );
  }

  Future<bool> approveDraw() {
    final drawId = drawState.value?.drawId;
    if (drawId == null) return Future.value(false);
    return _runAction(
      () => _drawRepo.approveDraw(drawId: drawId, actorUserId: _currentUserId),
      successMessage: 'تم اعتماد القرعة وإقفال الترتيب',
    );
  }

  Future<bool> recordPayment({
    required String contributionId,
    required int enteredAmountMinor,
    required String paymentMethod,
    String? notes,
  }) {
    return _runAction(
      () => _financialRepo.recordFullPayment(
        contributionId: contributionId,
        actorUserId: _currentUserId,
        enteredAmountMinor: enteredAmountMinor,
        paymentMethod: paymentMethod,
        notes: notes,
      ),
      successMessage: 'تم تسجيل الدفعة وإصدار الإيصال بنجاح',
    );
  }

  Future<bool> reversePayment({
    required String paymentId,
    required String reversalType,
    required String reason,
  }) {
    return _runAction(
      () => _financialRepo.reversePayment(
        paymentId: paymentId,
        actorUserId: _currentUserId,
        reversalType: reversalType,
        reason: reason,
      ),
      successMessage: 'تم تسجيل العملية العكسية مع حفظ السجل الأصلي',
    );
  }

  Future<bool> generateNextPeriod() {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _financialRepo.generateNextPeriodContributions(
        associationId: assoc.associationId,
        cycleId: assoc.activeCycleId,
        actorUserId: _currentUserId,
      ),
      successMessage: 'تم توليد التزامات الفترة التالية',
    );
  }

  Future<bool> confirmPayout({
    required String payoutId,
    String? memberNote,
  }) {
    return _runAction(
      () => _financialRepo.confirmPayout(
        payoutId: payoutId,
        actorUserId: _currentUserId,
        memberNote: memberNote,
      ),
      successMessage: 'تم اعتماد التسليم الفعلي وتحديث الصندوق',
    );
  }

  Future<bool> disburseSettlement(String settlementId) {
    return _runAction(
      () => _financialRepo.disburseSettlementRefund(
        settlementId: settlementId,
        actorUserId: _currentUserId,
      ),
      successMessage: 'تم صرف التسوية بنجاح',
    );
  }

  Future<SnapshotPackageInfo?> generateQrUpdate({int validHours = 48}) async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return null;
    try {
      final info = await _syncService.createUpdatePackage(
        associationId: assoc.associationId,
        cycleId: assoc.activeCycleId,
        managerUserId: _currentUserId,
        validHours: validHours,
      );
      await loadSelectedAssociationDetails();
      return info;
    } on AppFailure catch (e) {
      Get.snackbar('app_name'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
      return null;
    }
  }

  Future<bool> importQrPayload(String payload) {
    return _runAction(
      () => _syncService.verifyAndImportQrPayload(payload),
      successMessage: 'تم التحقق من حزمة التحديث واستيرادها بأمان دون تكرار',
    );
  }

  Future<File?> createEncryptedBackup(String passphrase) async {
    try {
      return await _backupService.createEncryptedBackup(passphrase: passphrase);
    } on AppFailure catch (e) {
      Get.snackbar('app_name'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
      return null;
    }
  }

  Future<void> sharePdfReport() async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return;
    await _reportService.sharePdfReport(
      summary: assoc,
      payments: payments,
      payouts: payouts,
    );
  }

  Future<File?> exportExcelReport() async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return null;
    return _reportService.exportExcelReport(
      summary: assoc,
      payments: payments,
      payouts: payouts,
    );
  }

  Future<void> shareMemberStatementPdf(MemberOverview member) async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return;
    final memPayments =
        payments.where((p) => p.membershipId == member.membershipId).toList();
    final memPayouts =
        payouts.where((p) => p.membershipId == member.membershipId).toList();
    await _reportService.shareMemberStatementPdf(
      summary: assoc,
      member: member,
      memberPayments: memPayments,
      memberPayouts: memPayouts,
    );
  }

  Future<bool> createNextCycle({
    required int contributionPerShareMinor,
    required int intervalDays,
    required int maxAllowedDelays,
    required int openingBalanceMinor,
  }) {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _associationRepo.createNextCycle(
        associationId: assoc.associationId,
        actorUserId: _currentUserId,
        startDateMs: DateTime.now().millisecondsSinceEpoch,
        contributionPerShareMinor: contributionPerShareMinor,
        intervalDays: intervalDays,
        maxAllowedDelays: maxAllowedDelays,
        openingBalanceMinor: openingBalanceMinor,
      ),
      successMessage: 'تم إنشاء الدورة الجديدة بنجاح مع حفظ الدورة السابقة',
    );
  }

  Future<bool> archiveAssociation() {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _associationRepo.archiveAssociation(
        associationId: assoc.associationId,
        actorUserId: _currentUserId,
      ),
      successMessage: 'تمت أرشفة الجمعية (للقراءة فقط)',
    );
  }

  Future<String?> createInvitationCode({int expiresInDays = 7}) async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return null;
    try {
      return await _membershipRepo.createInvitationCode(
        associationId: assoc.associationId,
        actorUserId: _currentUserId,
        expiresInDays: expiresInDays,
      );
    } on AppFailure catch (e) {
      Get.snackbar('app_name'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
      return null;
    }
  }

  Future<bool> submitJoinRequest({
    required String invitationCode,
    required int requestedShares,
  }) {
    return _runAction(
      () => _membershipRepo.submitJoinRequest(
        invitationCode: invitationCode,
        requesterUserId: _currentUserId,
        requestedShares: requestedShares,
      ),
      successMessage: 'تم إرسال طلب الانضمام بنجاح',
    );
  }

  Future<bool> reviewJoinRequest({
    required String requestId,
    required bool approve,
    String? rejectionReason,
  }) {
    return _runAction(
      () => _membershipRepo.reviewJoinRequest(
        requestId: requestId,
        actorUserId: _currentUserId,
        approve: approve,
        rejectionReason: rejectionReason,
      ),
      successMessage: approve ? 'تم قبول طلب الانضمام' : 'تم رفض طلب الانضمام',
    );
  }

  Future<bool> deleteMemberBeforePayment({
    required String membershipId,
    required String reason,
  }) {
    return _runAction(
      () => _membershipRepo.deleteMemberBeforePayment(
        membershipId: membershipId,
        actorUserId: _currentUserId,
        reason: reason,
      ),
      successMessage: 'تم حذف العضو قبل السداد',
    );
  }

  Future<bool> transferManagement(String targetMembershipId) {
    final assoc = selectedAssociation.value!;
    return _runAction(
      () => _membershipRepo.transferManagement(
        associationId: assoc.associationId,
        currentManagerUserId: _currentUserId,
        targetMembershipId: targetMembershipId,
      ),
      successMessage: 'تم نقل إدارة الجمعية بنجاح',
    );
  }

  Future<bool> exceptionalSwapAfterApproval({
    required int firstPosition,
    required int secondPosition,
    required String reason,
  }) {
    final drawId = drawState.value?.drawId;
    if (drawId == null) return Future.value(false);
    return _runAction(
      () => _drawRepo.exceptionalSwapAfterApproval(
        drawId: drawId,
        actorUserId: _currentUserId,
        firstPosition: firstPosition,
        secondPosition: secondPosition,
        reason: reason,
      ),
      successMessage: 'تم تسجيل التصحيح الاستثنائي في سجل التدقيق',
    );
  }

  Future<void> evaluateDelays() async {
    final assoc = selectedAssociation.value;
    if (assoc == null) return;
    final count = await _financialRepo.evaluateAndRecordDelays(assoc.activeCycleId);
    await loadWorkspace();
    Get.snackbar(
      'delays_title'.tr,
      count > 0 ? 'تم رصد $count حالة تأخير جديدة' : 'لا توجد تأخيرات جديدة',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<bool> reversePayout({
    required String payoutId,
    required String reason,
  }) {
    return _runAction(
      () => _financialRepo.reversePayout(
        payoutId: payoutId,
        actorUserId: _currentUserId,
        reason: reason,
      ),
      successMessage: 'تم عكس التسليم وحفظ السجل الأصلي',
    );
  }

  Future<bool> recordSettlementReturn({
    required String settlementId,
    required int returnedAmountMinor,
  }) {
    return _runAction(
      () => _financialRepo.recordSettlementReturn(
        settlementId: settlementId,
        actorUserId: _currentUserId,
        returnedAmountMinor: returnedAmountMinor,
      ),
      successMessage: 'تم تسجيل إعادة المبلغ المستلم للصندوق',
    );
  }

  Future<bool> revokeQrPackage(String snapshotId) {
    return _runAction(
      () => _syncService.revokePackage(
        snapshotId: snapshotId,
        managerUserId: _currentUserId,
      ),
      successMessage: 'تم إبطال رمز التحديث بنجاح',
    );
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _notificationsRepo.markAsRead(notificationId);
    notifications.assignAll(
      await _notificationsRepo.getNotificationsForUser(_currentUserId),
    );
  }

  Future<void> markAllNotificationsRead() async {
    if (_currentUserId.isEmpty) return;
    await _notificationsRepo.markAllAsRead(_currentUserId);
    notifications.assignAll(
      await _notificationsRepo.getNotificationsForUser(_currentUserId),
    );
  }
}
