import 'dart:math';

enum PasswordStrength {
  weak('较弱', 0.25),
  fair('一般', 0.50),
  strong('较强', 0.78),
  veryStrong('极强', 1.0);

  final String label;
  final double progress;

  const PasswordStrength(this.label, this.progress);
}

class PasswordAnalysis {
  final PasswordStrength strength;
  final double entropyBits;
  final String hint;

  const PasswordAnalysis({
    required this.strength,
    required this.entropyBits,
    required this.hint,
  });
}

class PasswordGenerator {
  static const String _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _upperNoAmb = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const String _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const String _lowerNoAmb = 'abcdefghijkmnpqrstuvwxyz';
  static const String _digits = '0123456789';
  static const String _digitsNoAmb = '23456789';
  static const String _symbols = '!@#\$%^&*()-_=+[]{};:,.?';

  static String generate({
    int length = 16,
    bool uppercase = true,
    bool lowercase = true,
    bool digits = true,
    bool symbols = true,
    bool excludeAmbiguous = true,
  }) {
    final sets = <String>[];
    if (uppercase) {
      sets.add(excludeAmbiguous ? _upperNoAmb : _upper);
    }
    if (lowercase) {
      sets.add(excludeAmbiguous ? _lowerNoAmb : _lower);
    }
    if (digits) {
      sets.add(excludeAmbiguous ? _digitsNoAmb : _digits);
    }
    if (symbols) {
      sets.add(_symbols);
    }
    if (sets.isEmpty) {
      sets.add(_lower);
    }

    final safeLength = length.clamp(4, 128);
    final rng = Random.secure();
    final chars = <String>[];

    // Guarantee at least one character from each enabled set when length permits.
    for (final set in sets) {
      if (chars.length < safeLength) {
        chars.add(set[rng.nextInt(set.length)]);
      }
    }

    final combined = sets.join();
    while (chars.length < safeLength) {
      chars.add(combined[rng.nextInt(combined.length)]);
    }

    // Fisher-Yates shuffle with cryptographically secure RNG.
    for (var i = chars.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }

    return chars.join();
  }

  static PasswordAnalysis analyzeStrength(String password) {
    if (password.isEmpty) {
      return const PasswordAnalysis(
        strength: PasswordStrength.weak,
        entropyBits: 0,
        hint: '请输入密码',
      );
    }

    var pool = 0;
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasSymbol = RegExp(r'[^a-zA-Z0-9]').hasMatch(password);

    if (hasLower) pool += 26;
    if (hasUpper) pool += 26;
    if (hasDigit) pool += 10;
    if (hasSymbol) pool += 32;
    if (pool == 0) pool = 26;

    var entropy = password.length * (log(pool) / ln2);

    // Penalize obvious repeats or purely numeric PIN-like strings.
    final uniqueChars = password.split('').toSet().length;
    if (uniqueChars <= 3 && password.length >= 4) {
      entropy *= 0.45;
    } else if (RegExp(r'^(.)\1+$').hasMatch(password)) {
      entropy = 4;
    }

    final missing = <String>[];
    if (password.length < 12) missing.add('长度至少 12 位');
    if (!hasUpper) missing.add('加入大写字母');
    if (!hasDigit) missing.add('加入数字');
    if (!hasSymbol) missing.add('加入特殊符号');

    final PasswordStrength strength;
    if (entropy < 36 || password.length < 8) {
      strength = PasswordStrength.weak;
    } else if (entropy < 56) {
      strength = PasswordStrength.fair;
    } else if (entropy < 80) {
      strength = PasswordStrength.strong;
    } else {
      strength = PasswordStrength.veryStrong;
    }

    final hint = missing.isEmpty
        ? '复杂度良好（约 ${entropy.round()} bits 熵）'
        : '建议：${missing.take(2).join('、')}';

    return PasswordAnalysis(
      strength: strength,
      entropyBits: entropy,
      hint: hint,
    );
  }
}
