import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'run_task.dart';

class VaultDecryptionException implements Exception {
  final String message;

  const VaultDecryptionException(this.message);

  @override
  String toString() => message;
}

class DecryptedVaultPayload {
  final String plaintextJson;
  final int revision;
  final String deviceId;
  final DateTime updatedAt;
  final List<int> salt;
  final int iterations;

  const DecryptedVaultPayload({
    required this.plaintextJson,
    required this.revision,
    required this.deviceId,
    required this.updatedAt,
    required this.salt,
    required this.iterations,
  });
}

class VaultCrypto {
  static const int defaultIterations = 120000;
  static const String envelopeFormat = 'prism-vault';
  static const int envelopeVersion = 1;
  static const String _aadString = 'prism-vault-v1';
  static const String _configAadString = 'prism-config-v1';

  final int iterations;
  final bool useIsolate;

  const VaultCrypto({
    this.iterations = defaultIterations,
    this.useIsolate = true,
  });

  Future<T> _run<T>(Future<T> Function() task) {
    return useIsolate ? runOffThread(task) : task();
  }

  static List<int> randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  static Future<SecretKey> deriveKey({
    required String masterPassword,
    required List<int> salt,
    int iterations = defaultIterations,
    bool useIsolate = true,
  }) async {
    Future<SecretKey> compute() async {
      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      return pbkdf2.deriveKeyFromPassword(
        password: masterPassword,
        nonce: salt,
      );
    }

    return useIsolate ? runOffThread(compute) : compute();
  }

  Future<String> encryptVault(
    String plaintextJson,
    String masterPassword, {
    required int revision,
    required String deviceId,
    required DateTime updatedAt,
  }) async {
    final salt = randomBytes(32);
    final nonce = randomBytes(12);
    final iter = iterations;

    return _run(() async {
      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iter,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: masterPassword,
        nonce: salt,
      );

      final aesGcm = AesGcm.with256bits();
      final aad = utf8.encode(_aadString);
      final secretBox = await aesGcm.encrypt(
        utf8.encode(plaintextJson),
        secretKey: secretKey,
        nonce: nonce,
        aad: aad,
      );

      final envelope = <String, dynamic>{
        'format': envelopeFormat,
        'version': envelopeVersion,
        'kdf': <String, dynamic>{
          'algorithm': 'PBKDF2-HMAC-SHA256',
          'iterations': iter,
          'salt': base64Encode(salt),
        },
        'cipher': <String, dynamic>{
          'algorithm': 'AES-256-GCM',
          'nonce': base64Encode(secretBox.nonce),
          'mac': base64Encode(secretBox.mac.bytes),
          'ciphertext': base64Encode(secretBox.cipherText),
        },
        'meta': <String, dynamic>{
          'revision': revision,
          'deviceId': deviceId,
          'updatedAt': updatedAt.toUtc().toIso8601String(),
        },
      };
      return const JsonEncoder.withIndent('  ').convert(envelope);
    });
  }

  Future<DecryptedVaultPayload> decryptVault(
    String encryptedEnvelopeJson,
    String masterPassword,
  ) async {
    return _run(() async {
      final dynamic decoded;
      try {
        decoded = jsonDecode(encryptedEnvelopeJson);
      } catch (_) {
        throw const VaultDecryptionException('保险库文件格式无效，无法解析 JSON。');
      }

      if (decoded is! Map<String, dynamic>) {
        throw const VaultDecryptionException('保险库文件结构异常。');
      }

      if (decoded['format'] != envelopeFormat) {
        throw const VaultDecryptionException('不是有效的棱镜 (.prism) 保险库文件。');
      }

      final version = decoded['version'];
      if (version != envelopeVersion) {
        throw VaultDecryptionException('不支持的保险库版本：$version');
      }

      final kdfMap = decoded['kdf'];
      final cipherMap = decoded['cipher'];
      if (kdfMap is! Map<String, dynamic> || cipherMap is! Map<String, dynamic>) {
        throw const VaultDecryptionException('保险库加密元数据损坏。');
      }

      final int iter;
      final List<int> salt;
      final List<int> nonce;
      final List<int> macBytes;
      final List<int> cipherBytes;
      try {
        iter = (kdfMap['iterations'] as num).toInt();
        if (iter < 1000 || iter > 2000000) {
          throw const FormatException('invalid iterations');
        }
        salt = base64Decode(kdfMap['salt'] as String);
        nonce = base64Decode(cipherMap['nonce'] as String);
        macBytes = base64Decode(cipherMap['mac'] as String);
        cipherBytes = base64Decode(cipherMap['ciphertext'] as String);
      } catch (_) {
        throw const VaultDecryptionException('保险库密钥或密文字段已损坏。');
      }

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iter,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: masterPassword,
        nonce: salt,
      );

      final aesGcm = AesGcm.with256bits();
      final secretBox = SecretBox(
        cipherBytes,
        nonce: nonce,
        mac: Mac(macBytes),
      );

      final List<int> plainBytes;
      try {
        plainBytes = await aesGcm.decrypt(
          secretBox,
          secretKey: secretKey,
          aad: utf8.encode(_aadString),
        );
      } on SecretBoxAuthenticationError {
        throw const VaultDecryptionException('主密码错误，或数据已被篡改。');
      } catch (_) {
        throw const VaultDecryptionException('解密失败，请检查主密码或文件完整性。');
      }

      final metaMap = decoded['meta'] as Map<String, dynamic>? ?? const {};
      final revision = (metaMap['revision'] as num?)?.toInt() ?? 1;
      final deviceId = metaMap['deviceId'] as String? ?? '';
      final updatedAtRaw = metaMap['updatedAt'] as String?;
      final updatedAt = updatedAtRaw != null
          ? (DateTime.tryParse(updatedAtRaw)?.toUtc() ?? DateTime.now().toUtc())
          : DateTime.now().toUtc();

      return DecryptedVaultPayload(
        plaintextJson: utf8.decode(plainBytes),
        revision: revision,
        deviceId: deviceId,
        updatedAt: updatedAt,
        salt: salt,
        iterations: iter,
      );
    });
  }

  /// Encrypts a small configuration string (e.g. WebDAV config JSON) using a
  /// caller-provided 256-bit key so credentials are never saved in plaintext.
  static Future<String> encryptConfigString(
    String plaintext,
    SecretKey key,
  ) async {
    final nonce = randomBytes(12);
    final aesGcm = AesGcm.with256bits();
    final box = await aesGcm.encrypt(
      utf8.encode(plaintext),
      secretKey: key,
      nonce: nonce,
      aad: utf8.encode(_configAadString),
    );
    return jsonEncode(<String, String>{
      'n': base64Encode(box.nonce),
      'm': base64Encode(box.mac.bytes),
      'c': base64Encode(box.cipherText),
    });
  }

  static Future<String> decryptConfigString(
    String encryptedJson,
    SecretKey key,
  ) async {
    final decoded = jsonDecode(encryptedJson) as Map<String, dynamic>;
    final box = SecretBox(
      base64Decode(decoded['c'] as String),
      nonce: base64Decode(decoded['n'] as String),
      mac: Mac(base64Decode(decoded['m'] as String)),
    );
    final aesGcm = AesGcm.with256bits();
    final bytes = await aesGcm.decrypt(
      box,
      secretKey: key,
      aad: utf8.encode(_configAadString),
    );
    return utf8.decode(bytes);
  }
}
