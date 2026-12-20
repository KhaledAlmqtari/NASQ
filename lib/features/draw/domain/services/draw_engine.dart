import 'dart:math';
import 'package:finance_departments/core/errors/app_failure.dart';

/// مدخل سهم للمشاركة في القرعة (Domain Value Object).
class DrawShareInput {
  const DrawShareInput({
    required this.shareId,
    required this.membershipId,
    this.initialGroupId,
  });

  final String shareId;
  final String membershipId;

  /// معرف المجموعة المتتالية عند إعلان عدة أسهم منذ البداية
  final String? initialGroupId;
}

/// نتيجة ترتيب سهم واحد في القرعة أو إعادة الجدولة.
class DrawTurnScheduleItem {
  const DrawTurnScheduleItem({
    required this.shareId,
    required this.membershipId,
    required this.position,
    required this.scheduledDateMs,
    required this.amountMinor,
    required this.isExecuted,
    required this.isCancelled,
  });

  final String shareId;
  final String membershipId;
  final int position;
  final int scheduledDateMs;
  final int amountMinor;
  final bool isExecuted;
  final bool isCancelled;

  DrawTurnScheduleItem copyWith({
    int? position,
    int? scheduledDateMs,
    int? amountMinor,
    bool? isCancelled,
  }) {
    return DrawTurnScheduleItem(
      shareId: shareId,
      membershipId: membershipId,
      position: position ?? this.position,
      scheduledDateMs: scheduledDateMs ?? this.scheduledDateMs,
      amountMinor: amountMinor ?? this.amountMinor,
      isExecuted: isExecuted,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }
}

/// محرك القرعة العشوائية (Fisher-Yates) وإعادة جدولة الأدوار المستقبلية.
///
/// يلتزم بجميع قواعد الجزء السادس والثامن من المواصفات:
/// - كل سهم يدخل مرة واحدة ويمثل دوراً مستقلاً.
/// - تجميع الأسهم المعلنة منذ البداية (`initialGroupId`) في مواضع متتالية.
/// - مبلغ الدور = إجمالي الأسهم النشطة × مساهمة السهم الواحد.
/// - عند الإقصاء أو تعديل الأسهم: لا يُمس الماضي، ويُعاد حساب المستقبل فقط.
abstract final class DrawEngine {
  static const String algorithmName = 'FisherYates-SecureRandom-v1';

  /// حساب مبلغ دور الاستلام الواحد
  static int calculatePayoutAmountMinor({
    required int totalActiveShares,
    required int contributionPerShareMinor,
  }) {
    if (totalActiveShares < 0 || contributionPerShareMinor <= 0) {
      throw const FinancialInvariantFailure('مدخلات حساب مبلغ الدور غير صالحة');
    }
    return totalActiveShares * contributionPerShareMinor;
  }

  /// تنفيذ القرعة العشوائية بخوارزمية Fisher-Yates مع الحفاظ على المجموعات المتتالية
  static List<DrawTurnScheduleItem> generateInitialDraw({
    required List<DrawShareInput> shares,
    required int startDateMs,
    required int intervalDays,
    required int contributionPerShareMinor,
    Random? random,
  }) {
    if (shares.isEmpty) {
      throw const ValidationFailure('لا توجد أسهم نشطة لإجراء القرعة');
    }
    if (intervalDays <= 0) {
      throw const ValidationFailure('الفاصل الزمني يجب أن يكون أكبر من صفر');
    }

    // تجميع الأسهم ذات initialGroupId المتطابق في وحدة ترتيب واحدة
    final units = <List<DrawShareInput>>[];
    final grouped = <String, List<DrawShareInput>>{};
    final seenShareIds = <String>{};

    for (final share in shares) {
      if (!seenShareIds.add(share.shareId)) {
        throw const FinancialInvariantFailure('تم اكتشاف سهم مكرر في القرعة');
      }
      final groupId = share.initialGroupId;
      if (groupId == null || groupId.isEmpty) {
        units.add([share]);
      } else {
        grouped.putIfAbsent(groupId, () => <DrawShareInput>[]).add(share);
      }
    }
    units.addAll(grouped.values);

    // خوارزمية Fisher-Yates Shuffle
    final rng = random ?? Random.secure();
    for (var i = units.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final temp = units[i];
      units[i] = units[j];
      units[j] = temp;
    }

    final payoutAmount = calculatePayoutAmountMinor(
      totalActiveShares: shares.length,
      contributionPerShareMinor: contributionPerShareMinor,
    );

    final intervalMs = Duration(days: intervalDays).inMilliseconds;
    final results = <DrawTurnScheduleItem>[];
    var position = 1;

    for (final unit in units) {
      for (final share in unit) {
        final scheduledMs = startDateMs + ((position - 1) * intervalMs);
        results.add(
          DrawTurnScheduleItem(
            shareId: share.shareId,
            membershipId: share.membershipId,
            position: position,
            scheduledDateMs: scheduledMs,
            amountMinor: payoutAmount,
            isExecuted: false,
            isCancelled: false,
          ),
        );
        position++;
      }
    }

    return results;
  }

  /// إعادة جدولة الأدوار المستقبلية بعد إقصاء عضو أو انسحابه (الماضي لا يتغير).
  ///
  /// - الأدوار المنفذة (`isExecuted == true`) تبقى كما هي دون تغيير مبلغ أو تاريخ.
  /// - أدوار العضو المقصى غير المنفذة تُلغى (`isCancelled = true`).
  /// - الأدوار المتبقية غير المنفذة تحتفظ بترتيبها النسبي ويُعاد حساب مبلغها
  ///   وتواريخها بدءاً من أول موعد غير منفذ.
  static List<DrawTurnScheduleItem> recalculateFutureAfterExclusion({
    required List<DrawTurnScheduleItem> currentSchedule,
    required String excludedMembershipId,
    required int contributionPerShareMinor,
    required int intervalDays,
  }) {
    final executed = currentSchedule.where((e) => e.isExecuted).toList();
    final future = currentSchedule.where((e) => !e.isExecuted && !e.isCancelled).toList()
      ..sort((a, b) => a.position.compareTo(b.position));

    if (future.isEmpty) {
      return currentSchedule;
    }

    final firstFutureDateMs = future.first.scheduledDateMs;
    final remainingFuture = future.where((e) => e.membershipId != excludedMembershipId).toList();
    final cancelledExcluded = future
        .where((e) => e.membershipId == excludedMembershipId)
        .map((e) => e.copyWith(isCancelled: true))
        .toList();

    // إجمالي الأسهم النشطة المتبقية = الأسهم في الأدوار المنفذة + الأسهم في المستقبل المتبقي
    // (بافتراض كل سهم لم ينسحب صاحبه، مع مراعاة أن المقصى قد استلم سابقاً أم لا)
    final remainingActiveShares = executed
            .where((e) => e.membershipId != excludedMembershipId)
            .length +
        remainingFuture.length;

    final newAmount = calculatePayoutAmountMinor(
      totalActiveShares: remainingActiveShares,
      contributionPerShareMinor: contributionPerShareMinor,
    );

    final intervalMs = Duration(days: intervalDays).inMilliseconds;
    final updatedFuture = <DrawTurnScheduleItem>[];
    for (var i = 0; i < remainingFuture.length; i++) {
      updatedFuture.add(
        remainingFuture[i].copyWith(
          scheduledDateMs: firstFutureDateMs + (i * intervalMs),
          amountMinor: newAmount,
        ),
      );
    }

    return [
      ...executed,
      ...updatedFuture,
      ...cancelledExcluded,
    ];
  }
}
