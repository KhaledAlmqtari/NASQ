/// معلومات حزمة التحديث الرسمية عبر QR (Domain Entity).
class SnapshotPackageInfo {
  const SnapshotPackageInfo({
    required this.snapshotId,
    required this.associationId,
    required this.cycleId,
    required this.version,
    required this.snapshotHash,
    required this.expiresAtMs,
    required this.createdAtMs,
    required this.qrPayloadJson,
    this.isRevoked = false,
  });

  final String snapshotId;
  final String associationId;
  final String cycleId;
  final int version;
  final String snapshotHash;
  final int expiresAtMs;
  final int createdAtMs;
  final String qrPayloadJson;
  final bool isRevoked;

  bool get isExpired => DateTime.now().millisecondsSinceEpoch > expiresAtMs;
}
