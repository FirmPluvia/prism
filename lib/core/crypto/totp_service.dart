import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class TotpSnapshot {
  final String code;
  final int remainingSeconds;
  final int period;

  const TotpSnapshot({
    required this.code,
    required this.remainingSeconds,
    required this.period,
  });

  double get progress => period > 0 ? remainingSeconds / period : 0.0;

  String get formattedCode {
    if (code.length == 6) {
      return '${code.substring(0, 3)} ${code.substring(3)}';
    }
    if (code.length == 8) {
      return '${code.substring(0, 4)} ${code.substring(4)}';
    }
    return code;
  }
}

class ParsedTotpUri {
  final String secret;
  final int period;
  final int digits;
  final String algorithm;
  final String? issuer;
  final String? label;

  const ParsedTotpUri({
    required this.secret,
    this.period = 30,
    this.digits = 6,
    this.algorithm = 'SHA1',
    this.issuer,
    this.label,
  });
}

class TotpService {
  static const String _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  static ParsedTotpUri? parseSecretOrUri(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toLowerCase().startsWith('otpauth://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;
      final secret = uri.queryParameters['secret']?.trim() ?? '';
      if (secret.isEmpty) return null;
      final period = int.tryParse(uri.queryParameters['period'] ?? '') ?? 30;
      final digits = int.tryParse(uri.queryParameters['digits'] ?? '') ?? 6;
      final algorithm =
          (uri.queryParameters['algorithm'] ?? 'SHA1').toUpperCase();
      final issuer = uri.queryParameters['issuer'];
      final label = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : null;
      return ParsedTotpUri(
        secret: secret,
        period: period > 0 ? period : 30,
        digits: (digits >= 6 && digits <= 8) ? digits : 6,
        algorithm: algorithm,
        issuer: issuer,
        label: label,
      );
    }

    return ParsedTotpUri(secret: trimmed);
  }

  static Uint8List? decodeBase32(String input) {
    final cleaned = input
        .toUpperCase()
        .replaceAll(RegExp(r'[\s\-=]'), '');
    if (cleaned.isEmpty) return null;

    var buffer = 0;
    var bitsLeft = 0;
    final out = <int>[];

    for (var i = 0; i < cleaned.length; i++) {
      final idx = _base32Alphabet.indexOf(cleaned[i]);
      if (idx < 0) {
        return null;
      }
      buffer = (buffer << 5) | idx;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        out.add((buffer >> bitsLeft) & 0xff);
      }
    }

    return out.isEmpty ? null : Uint8List.fromList(out);
  }

  static Future<TotpSnapshot?> generateCode(
    String secretOrUri, {
    DateTime? now,
  }) async {
    final parsed = parseSecretOrUri(secretOrUri);
    if (parsed == null) return null;

    final keyBytes = decodeBase32(parsed.secret);
    if (keyBytes == null) return null;

    final timestampSec = (now ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000;
    final period = parsed.period;
    final counter = timestampSec ~/ period;
    final remaining = period - (timestampSec % period);

    final counterBytes = Uint8List(8);
    var c = counter;
    for (var i = 7; i >= 0; i--) {
      counterBytes[i] = c & 0xff;
      c = c >> 8;
    }

    final MacAlgorithm macAlgorithm;
    switch (parsed.algorithm) {
      case 'SHA256':
        macAlgorithm = Hmac.sha256();
      case 'SHA512':
        macAlgorithm = Hmac.sha512();
      default:
        macAlgorithm = Hmac.sha1();
    }

    final mac = await macAlgorithm.calculateMac(
      counterBytes,
      secretKey: SecretKey(keyBytes),
    );
    final hash = mac.bytes;
    final offset = hash.last & 0x0f;
    final binary = ((hash[offset] & 0x7f) << 24) |
        ((hash[offset + 1] & 0xff) << 16) |
        ((hash[offset + 2] & 0xff) << 8) |
        (hash[offset + 3] & 0xff);

    var mod = 1;
    for (var i = 0; i < parsed.digits; i++) {
      mod *= 10;
    }
    final otp = (binary % mod).toString().padLeft(parsed.digits, '0');

    return TotpSnapshot(
      code: otp,
      remainingSeconds: remaining,
      period: period,
    );
  }
}
