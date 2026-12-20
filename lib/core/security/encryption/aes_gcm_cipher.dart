import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:finance_departments/core/errors/app_failure.dart';

/// خدمة التشفير الموثوق (AES-GCM 256) واشتقاق المفاتيح (PBKDF2) وبصمة التحقق (SHA-256).
///
/// تُستخدم لتشفير ملفات النسخ الاحتياطي المشفرة وحزم التحديث عبر QR،
/// مع التحقق التلقائي من سلامة المحتوى (Authentication Tag) قبل فك التشفير.
class AesGcmCipher {
  AesGcmCipher({AesGcm? aesGcm, Pbkdf2? pbkdf2})
      : _aesGcm = aesGcm ?? AesGcm.with256bits(),
        _pbkdf2 = pbkdf2 ??
            Pbkdf2(
              macAlgorithm: Hmac.sha256(),
              iterations: 20000,
              bits: 256,
            );

  final AesGcm _aesGcm;
  final Pbkdf2 _pbkdf2;
  final Sha256 _sha256 = Sha256();

  /// حساب بصمة SHA-256 للبيانات بصيغة Hex
  Future<String> sha256Hex(List<int> data) async {
    final hash = await _sha256.hash(data);
    return hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// تشفير نص JSON أو نص عادي باستخدام كلمة مرور ومفتاح مشتق
  Future<String> encryptWithPassphrase({
    required String plainText,
    required String passphrase,
  }) async {
    if (passphrase.isEmpty) {
      throw const SecurityOrSyncFailure('كلمة مرور التشفير مطلوبة');
    }

    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );

    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plainText),
      secretKey: key,
    );

    final envelope = <String, dynamic>{
      'v': 1,
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'cipher': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    };
    return jsonEncode(envelope);
  }

  /// فك التشفير والتحقق من سلامة المحتوى باستخدام كلمة المرور
  Future<String> decryptWithPassphrase({
    required String encryptedEnvelopeJson,
    required String passphrase,
  }) async {
    try {
      final map = jsonDecode(encryptedEnvelopeJson) as Map<String, dynamic>;
      final salt = base64Decode(map['salt'] as String);
      final nonce = base64Decode(map['nonce'] as String);
      final cipherText = base64Decode(map['cipher'] as String);
      final macBytes = base64Decode(map['mac'] as String);

      final key = await _pbkdf2.deriveKey(
        secretKey: SecretKey(utf8.encode(passphrase)),
        nonce: salt,
      );

      final secretBox = SecretBox(
        cipherText,
        nonce: nonce,
        mac: Mac(macBytes),
      );

      final clearBytes = await _aesGcm.decrypt(secretBox, secretKey: key);
      return utf8.decode(clearBytes);
    } on SecretBoxAuthenticationError {
      throw const SecurityOrSyncFailure(
        'كلمة المرور غير صحيحة أو أن الملف تالف وتم العبث به',
      );
    } catch (_) {
      throw const SecurityOrSyncFailure('تعذر قراءة الملف المشفر أو فك تشفيره');
    }
  }
}
