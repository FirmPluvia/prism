import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/crypto/vault_crypto.dart';

void main() {
  group('VaultCrypto', () {
    const crypto = VaultCrypto(iterations: 2000);

    test('encrypt and decrypt roundtrip preserves plaintext and metadata',
        () async {
      final now = DateTime.utc(2026, 12, 11, 10, 30);
      const plaintext = '{"hello":"棱镜 Prism","items":[1,2,3]}';

      final encrypted = await crypto.encryptVault(
        plaintext,
        'SuperSecret!2026',
        revision: 7,
        deviceId: 'dev-123',
        updatedAt: now,
      );

      final decrypted =
          await crypto.decryptVault(encrypted, 'SuperSecret!2026');
      expect(decrypted.plaintextJson, plaintext);
      expect(decrypted.revision, 7);
      expect(decrypted.deviceId, 'dev-123');
      expect(decrypted.updatedAt, now);
    });

    test('wrong password throws VaultDecryptionException', () async {
      final encrypted = await crypto.encryptVault(
        '{"secret":"data"}',
        'CorrectPass#1',
        revision: 1,
        deviceId: 'dev-1',
        updatedAt: DateTime.now().toUtc(),
      );

      await expectLater(
        () => crypto.decryptVault(encrypted, 'WrongPass#1'),
        throwsA(isA<VaultDecryptionException>()),
      );
    });

    test('tampered ciphertext or MAC fails authentication', () async {
      final encrypted = await crypto.encryptVault(
        '{"secret":"data"}',
        'MasterPass#2026',
        revision: 1,
        deviceId: 'dev-1',
        updatedAt: DateTime.now().toUtc(),
      );

      final map = jsonDecode(encrypted) as Map<String, dynamic>;
      final cipher = Map<String, dynamic>.from(map['cipher'] as Map);
      final rawBytes = base64Decode(cipher['ciphertext'] as String);
      rawBytes[0] = rawBytes[0] ^ 0xff;
      cipher['ciphertext'] = base64Encode(rawBytes);
      map['cipher'] = cipher;

      await expectLater(
        () => crypto.decryptVault(jsonEncode(map), 'MasterPass#2026'),
        throwsA(isA<VaultDecryptionException>()),
      );
    });

    test('fresh salt and nonce generated per encryption', () async {
      final now = DateTime.now().toUtc();
      final enc1 = await crypto.encryptVault(
        'same-data',
        'Pass123!',
        revision: 1,
        deviceId: 'dev-1',
        updatedAt: now,
      );
      final enc2 = await crypto.encryptVault(
        'same-data',
        'Pass123!',
        revision: 1,
        deviceId: 'dev-1',
        updatedAt: now,
      );

      final m1 = jsonDecode(enc1) as Map<String, dynamic>;
      final m2 = jsonDecode(enc2) as Map<String, dynamic>;

      expect(m1['kdf']['salt'], isNot(m2['kdf']['salt']));
      expect(m1['cipher']['nonce'], isNot(m2['cipher']['nonce']));
      expect(m1['cipher']['ciphertext'], isNot(m2['cipher']['ciphertext']));
    });
  });
}
