import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/features/contributions/domain/rules/contribution_calculator.dart';
import 'package:finance_departments/features/draw/domain/services/draw_engine.dart';
import 'package:finance_departments/features/fund/domain/rules/fund_balance_calculator.dart';
import 'package:finance_departments/features/settlements/domain/rules/settlement_calculator.dart';

/// اختبارات القواعد المالية المركزية والقرعة والصندوق والتسويات.
void main() {
  group('ContributionCalculator - قواعد المساهمات والدفع الكامل', () {
    test('يحسب مساهمة العضو كحاصل ضرب الأسهم النشطة في مساهمة السهم', () {
      expect(
        ContributionCalculator.calculateMemberPeriodicContribution(
          activeShares: 3,
          contributionPerShareMinor: 2000,
        ),
        6000,
      );
    });

    test('يحسب التزامات المنضم متأخراً بعد 4 دورات بـ 3 أسهم (6,000 × 4)', () {
      final obligations = ContributionCalculator.calculateLateJoinerPastObligations(
        activeShares: 3,
        contributionPerShareMinor: 2000,
        elapsedPeriods: 4,
      );
      expect(obligations, [6000, 6000, 6000, 6000]);
    });

    test('يقبل الدفع الكامل ويرفض الدفع الجزئي والزيادة غير المبررة', () {
      expect(
        () => ContributionCalculator.validateFullPaymentOnly(
          expectedAmountMinor: 6000,
          enteredAmountMinor: 6000,
        ),
        returnsNormally,
      );

      expect(
        () => ContributionCalculator.validateFullPaymentOnly(
          expectedAmountMinor: 6000,
          enteredAmountMinor: 5000,
        ),
        throwsA(isA<FinancialInvariantFailure>()),
      );

      expect(
        () => ContributionCalculator.validateFullPaymentOnly(
          expectedAmountMinor: 6000,
          enteredAmountMinor: 7000,
        ),
        throwsA(isA<FinancialInvariantFailure>()),
      );
    });
  });

  group('DrawEngine - قواعد القرعة وإعادة الجدولة', () {
    test('يدخل كل سهم مرة واحدة وتجتمع أسهم المجموعة الأولية متتالية', () {
      final shares = [
        const DrawShareInput(shareId: 's1', membershipId: 'm1', initialGroupId: 'g1'),
        const DrawShareInput(shareId: 's2', membershipId: 'm1', initialGroupId: 'g1'),
        const DrawShareInput(shareId: 's3', membershipId: 'm2'),
        const DrawShareInput(shareId: 's4', membershipId: 'm3'),
      ];

      final schedule = DrawEngine.generateInitialDraw(
        shares: shares,
        startDateMs: DateTime.utc(2027, 1, 1).millisecondsSinceEpoch,
        intervalDays: 30,
        contributionPerShareMinor: 5000,
        random: Random(42),
      );

      expect(schedule.length, 4);
      // كل دور يساوي إجمالي الأسهم (4) × 5000 = 20000
      for (final item in schedule) {
        expect(item.amountMinor, 20000);
      }
      // التحقق من تجاور s1 و s2
      final pos1 = schedule.firstWhere((e) => e.shareId == 's1').position;
      final pos2 = schedule.firstWhere((e) => e.shareId == 's2').position;
      expect((pos1 - pos2).abs(), 1);
    });

    test('عند الإقصاء لا يتغير الماضي ويعاد حساب مبالغ وتواريخ المستقبل فقط', () {
      const dayMs = 86400000;
      const start = 1700000000000;
      final initial = [
        const DrawTurnScheduleItem(
          shareId: 's1',
          membershipId: 'm1',
          position: 1,
          scheduledDateMs: start,
          amountMinor: 20000,
          isExecuted: true,
          isCancelled: false,
        ),
        const DrawTurnScheduleItem(
          shareId: 's2',
          membershipId: 'm2',
          position: 2,
          scheduledDateMs: start + (30 * dayMs),
          amountMinor: 20000,
          isExecuted: false,
          isCancelled: false,
        ),
        const DrawTurnScheduleItem(
          shareId: 's3',
          membershipId: 'm3',
          position: 3,
          scheduledDateMs: start + (60 * dayMs),
          amountMinor: 20000,
          isExecuted: false,
          isCancelled: false,
        ),
      ];

      final updated = DrawEngine.recalculateFutureAfterExclusion(
        currentSchedule: initial,
        excludedMembershipId: 'm2',
        contributionPerShareMinor: 5000,
        intervalDays: 30,
      );

      final s1 = updated.firstWhere((e) => e.shareId == 's1');
      final s2 = updated.firstWhere((e) => e.shareId == 's2');
      final s3 = updated.firstWhere((e) => e.shareId == 's3');

      expect(s1.isExecuted, isTrue);
      expect(s1.amountMinor, 20000);
      expect(s2.isCancelled, isTrue);
      expect(s3.isCancelled, isFalse);
      // أصبح عدد الأسهم النشطة المتبقية 2 × 5000 = 10000، وموعده أصبح أول موعد غير منفذ
      expect(s3.amountMinor, 10000);
      expect(s3.scheduledDateMs, start + (30 * dayMs));
    });
  });

  group('FundBalanceCalculator & SettlementCalculator', () {
    test('يحسب الرصيد الفعلي والمتوقع والعجز ويرفض الصرف عند نقص الرصيد', () {
      final summary = FundBalanceCalculator.calculate(
        openingBalanceMinor: 10000,
        totalConfirmedInMinor: 50000,
        totalConfirmedOutMinor: 20000,
        pendingObligationsMinor: 15000,
        pendingPayoutsMinor: 45000,
        pendingSettlementsMinor: 0,
      );

      expect(summary.actualBalanceMinor, 40000);
      expect(summary.deficitMinor, 5000);
      expect(summary.expectedBalanceMinor, 10000);

      expect(
        () => FundBalanceCalculator.assertSufficientCash(
          actualBalanceMinor: 40000,
          requiredDisbursementMinor: 45000,
        ),
        throwsA(isA<FinancialInvariantFailure>()),
      );
    });

    test('يحسب تسوية العضو المقصى الذي استلم سابقاً بشكل مستقل للمعاد والمسترد', () {
      final result = SettlementCalculator.calculate(
        totalConfirmedPaidMinor: 18000,
        totalConfirmedPayoutsReceivedMinor: 40000,
      );

      expect(result.requiresReturnFirst, isTrue);
      expect(result.mustReturnBeforeRefundMinor, 40000);
      expect(result.refundableToMemberMinor, 18000);
    });
  });
}
