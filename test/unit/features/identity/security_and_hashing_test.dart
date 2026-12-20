import 'package:flutter_test/flutter_test.dart';
import 'package:finance_departments/core/errors/app_failure.dart';
import 'package:finance_departments/core/security/encryption/aes_gcm_cipher.dart';
import 'package:finance_departments/core/security/hashing/pin_hasher.dart';

/// اختبارات الأمان: تجزئة رمز PIN (PBKDF2) والتشفير الموثوق (AES-GCM 256).
void main() {
  group('PinHasher - حماية رمز PIN', () {
    test('يتحقق من الرمز الصحيح ويرفض الرمز الخاطئ باستخدام Salt فريد', () async {
      final hasher = PinHasher();
      final salt = hasher.generateSalt();
      final hash = await hasher.hashPin(pin: '4829', saltBase64: salt);

      expect(hash, isNot('4829'));
      expect(
        await hasher.verifyPin(
          pin: '4829',
          saltBase64: salt,
          expectedHashBase64: hash,
        ),
        isTrue,
      );
      expect(
        await hasher.verifyPin(
          pin: '1111',
          saltBase64: salt,
          expectedHashBase64: hash,
        ),
        isFalse,
      );
    });
  });

  group('AesGcmCipher - تشفير النسخ الاحتياطي وحزم QR', () {
    test('يشفر ويفك تشفير البيانات بكلمة المرور الصحيحة ويرفض كلمة المرور الخاطئة',
        () async {
      final cipher = AesGcmCipher();
      const plain = '{"association":"جمعيتنا","amount":50000}';
      final encrypted = await cipher.encryptWithPassphrase(
        plainText: plain,
        passphrase: 'StrongBackupPassword!2027',
      );

      expect(encrypted, isNot(contains('جمعيتنا')));

      final decrypted = await cipher.decryptWithPassphrase(
        encryptedEnvelopeJson: encrypted,
        passphrase: 'StrongBackupPassword!2027',
      );
      expect(decrypted, plain);

      expect(
        () => cipher.decryptWithPassphrase(
          encryptedEnvelopeJson: encrypted,
          passphrase: 'WrongPassword',
        ),
        throwsA(isA<SecurityOrSyncFailure>()),
      );
    });
  });
}
