import 'dart:math';

/// مولد معرفات UUID v4 آمن باستخدام [Random.secure] دون الحاجة لحزمة خارجية.
abstract final class IdGenerator {
  static final Random _random = Random.secure();

  /// إنشاء معرف UUID v4 قياسي
  static String newUuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    // ضبط بتات الإصدار (4) والمتغير (RFC 4122)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }

  /// إنشاء رمز وصول أو رقم إيصال فريد مختصر وقابل للقراءة
  static String newShortCode({String prefix = '', int length = 8}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code = List.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
    return prefix.isEmpty ? code : '$prefix-$code';
  }
}
