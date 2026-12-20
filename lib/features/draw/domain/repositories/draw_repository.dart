import 'package:finance_departments/features/draw/domain/entities/draw_schedule_view.dart';

/// عقد مستودع القرعة وجدول الاستلام (Domain Contract).
abstract interface class DrawRepository {
  /// جلب القرعة الحالية للدورة
  Future<CycleDrawState> getCycleDraw(String cycleId);

  /// إجراء قرعة عشوائية جديدة (حالة Draft قابلة للتعديل قبل الاعتماد)
  Future<void> runRandomDraw({
    required String associationId,
    required String cycleId,
    required String actorUserId,
  });

  /// تعديل ترتيب سهمين قبل الاعتماد
  Future<void> swapPositionsBeforeApproval({
    required String drawId,
    required String actorUserId,
    required int firstPosition,
    required int secondPosition,
  });

  /// اعتماد القرعة وإقفال الترتيب وإنشاء استحقاقات التسليم
  Future<void> approveDraw({
    required String drawId,
    required String actorUserId,
  });

  /// تصحيح استثنائي بعد الاعتماد مع تسجيل السبب في سجل التدقيق
  Future<void> exceptionalSwapAfterApproval({
    required String drawId,
    required String actorUserId,
    required int firstPosition,
    required int secondPosition,
    required String reason,
  });
}
