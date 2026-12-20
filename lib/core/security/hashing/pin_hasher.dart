import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';

/// خدمة تجزئة والتحقق من رمز PIN (4 أرقام) باستخدام PBKDF2-HMAC-SHA256.
///
/// تمنع حفظ رمز PIN كنص صريح وتستخدم ملحاً عشوائياً فريداً (`salt`)
/// لكل مستخدم مع مقارنة ثابتة الزمن للحماية من هجمات التوقيت.
class PinHasher {
  PinHasher({Pbkdf2? pbkdf2})
      : _pbkdf2 = pbkdf2 ??
            Pbkdf2(
              macAlgorithm: Hmac.sha256(),
              iterations: 15000,
              bits: 256,
            );

  final Pbkdf2 _pbkdf2;

  /// توليد Salt عشوائي آمن مشفر بـ Base64
  String generateSalt({int length = 16}) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  /// تجزئة رمز PIN مع الـ Salt وإرجاع الناتج بصيغة Base64
  Future<String> hashPin({
    required String pin,
    required String saltBase64,
  }) async {
    final saltBytes = base64Decode(saltBase64);
    final secretKey = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: saltBytes,
    );
    final hashBytes = await secretKey.extractBytes();
    return base64Encode(hashBytes);
  }

  /// التحقق من تطابق رمز PIN المدخل مع التجزئة المخزنة بمقارنة ثابتة الزمن
  Future<bool> verifyPin({
    required String pin,
    required String saltBase64,
    required String expectedHashBase64,
  }) async {
    final computed = await hashPin(pin: pin, saltBase64: saltBase64);
    final a = base64Decode(computed);
    final b = base64Decode(expectedHashBase64);
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
