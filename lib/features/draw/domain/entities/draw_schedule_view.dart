/// عنصر عرض لنتيجة القرعة وجدول الاستلام (لا يعرض معرف السهم الداخلي للمستخدم).
class DrawScheduleViewItem {
  const DrawScheduleViewItem({
    required this.drawResultId,
    required this.shareId,
    required this.membershipId,
    required this.memberName,
    required this.position,
    required this.scheduledDateMs,
    required this.amountMinor,
    required this.status,
  });

  final String drawResultId;
  final String shareId;
  final String membershipId;
  final String memberName;
  final int position;
  final int scheduledDateMs;
  final int amountMinor;
  final String status;
}

/// ملخص حالة القرعة الحالية للدورة.
class CycleDrawState {
  const CycleDrawState({
    required this.drawId,
    required this.status,
    required this.items,
  });

  final String? drawId;
  final String status; // None, Draft, Approved
  final List<DrawScheduleViewItem> items;

  bool get isApproved => status == 'Approved';
  bool get isDraft => status == 'Draft';
}
