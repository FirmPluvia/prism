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
  final List<String> findings;

  const PasswordAnalysis({
    required this.strength,
    required this.entropyBits,
    required this.hint,
    this.findings = const [],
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

  static const List<String> _commonWeakWords = [
    'password',
    'passwd',
    'passcode',
    'passphrase',
    'admin',
    'administrator',
    'root',
    'toor',
    'qwerty',
    'qwert',
    'asdfgh',
    'zxcvbn',
    'letmein',
    'welcome',
    'iloveyou',
    'sunshine',
    'princess',
    'dragon',
    'monkey',
    'master',
    'secret',
    'login',
    'guest',
    'test',
    'demo',
    'user',
    'default',
    'changeme',
    'prism',
    'google',
    'apple',
    'github',
    'icloud',
    'wechat',
    'alipay',
    'taobao',
    'tencent',
    'baidu',
    '123456',
    '654321',
    '12345678',
    '87654321',
    '123456789',
    '111111',
    '000000',
    '666666',
    '888888',
    '999999',
    '5201314',
    'abc123',
    '1qaz2wsx',
    'qazwsx',
    'zaq12wsx',
    '1q2w3e4r',
    'superman',
    'football',
    'baseball',
    'shadow',
    'trustno1',
    'freedom',
    'whatever',
    'starwars',
    'pokemon',
    'asdf1234',
    'pass1234',
    'admin123',
    'root123',
  ];

  static const List<String> _keyboardRows = [
    'qwertyuiop',
    'asdfghjkl',
    'zxcvbnm',
    '1234567890',
    '1qaz2wsx3edc4rfv5tgb',
    'qazwsxedcrfvtgb',
    '0okm9ijn8uhb7ygv',
  ];

  static const Set<String> _genericContextStopwords = {
    'http',
    'https',
    'www',
    'com',
    'org',
    'net',
    'edu',
    'gov',
    'app',
    'mail',
    'email',
    'gmail',
    'outlook',
    'hotmail',
    'icloud',
    'qq',
    '163',
    'account',
    'login',
    'auth',
    'user',
    'pass',
    'prod',
    'production',
    'dev',
    'test',
  };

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

    for (final set in sets) {
      if (chars.length < safeLength) {
        chars.add(set[rng.nextInt(set.length)]);
      }
    }

    final combined = sets.join();
    while (chars.length < safeLength) {
      chars.add(combined[rng.nextInt(combined.length)]);
    }

    for (var i = chars.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }

    return chars.join();
  }

  static String _normalizeLeet(String input, {String oneAs = 'i'}) {
    final buf = StringBuffer();
    for (final code in input.toLowerCase().codeUnits) {
      final ch = String.fromCharCode(code);
      switch (ch) {
        case '@':
        case '4':
          buf.write('a');
        case '0':
          buf.write('o');
        case '1':
          buf.write(oneAs);
        case '!':
          buf.write('i');
        case '3':
          buf.write('e');
        case r'$':
        case '5':
          buf.write('s');
        case '7':
          buf.write('t');
        case '8':
          buf.write('b');
        case '9':
          buf.write('g');
        default:
          buf.write(ch);
      }
    }
    return buf.toString();
  }

  static bool _hasKeyboardWalk(String lower) {
    if (lower.length < 4) return false;
    for (final row in _keyboardRows) {
      final reversed = row.split('').reversed.join();
      for (final seq in [row, reversed]) {
        for (var i = 0; i <= seq.length - 4; i++) {
          final sub = seq.substring(i, i + 4);
          if (lower.contains(sub)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static bool _hasSequentialRun(String lower) {
    if (lower.length < 4) return false;
    final units = lower.codeUnits;
    var incRun = 1;
    var decRun = 1;
    for (var i = 1; i < units.length; i++) {
      final prev = units[i - 1];
      final cur = units[i];
      final bothDigits =
          (prev >= 48 && prev <= 57) && (cur >= 48 && cur <= 57);
      final bothLetters =
          (prev >= 97 && prev <= 122) && (cur >= 97 && cur <= 122);
      if (bothDigits || bothLetters) {
        if (cur - prev == 1) {
          incRun++;
          decRun = 1;
        } else if (prev - cur == 1) {
          decRun++;
          incRun = 1;
        } else {
          incRun = 1;
          decRun = 1;
        }
        if (incRun >= 4 || decRun >= 4) {
          return true;
        }
      } else {
        incRun = 1;
        decRun = 1;
      }
    }
    return false;
  }

  static Set<String> _extractContextWords(List<String> contextTokens) {
    final result = <String>{};
    for (final raw in contextTokens) {
      final parts = raw.toLowerCase().split(RegExp(r'[^a-z0-9\u4e00-\u9fff]+'));
      for (final p in parts) {
        if (p.length >= 3 && !_genericContextStopwords.contains(p)) {
          result.add(p);
        }
      }
    }
    return result;
  }

  static PasswordAnalysis analyzeStrength(
    String password, {
    List<String> contextTokens = const [],
  }) {
    if (password.isEmpty) {
      return const PasswordAnalysis(
        strength: PasswordStrength.weak,
        entropyBits: 0,
        hint: '请输入密码',
        findings: ['密码为空'],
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
    final lower = password.toLowerCase();
    final leetI = _normalizeLeet(password, oneAs: 'i');
    final leetL = _normalizeLeet(password, oneAs: 'l');
    final findings = <String>[];
    var hasSeverePattern = false;

    // 1. Dictionary & leetspeak weak words
    var dictHit = false;
    for (final word in _commonWeakWords) {
      if (lower == word || leetI == word || leetL == word) {
        dictHit = true;
        break;
      }
      if (word.length >= 5 &&
          (lower.contains(word) ||
              leetI.contains(word) ||
              leetL.contains(word))) {
        dictHit = true;
        break;
      }
      if (word.length == 4 && lower.contains(word)) {
        dictHit = true;
        break;
      }
    }
    if (dictHit) {
      findings.add('包含常见弱口令或变体');
      hasSeverePattern = true;
      entropy = min(entropy * 0.45, 42);
    }

    // 2. Keyboard walk patterns
    if (_hasKeyboardWalk(lower)) {
      findings.add('包含键盘连续按键序列');
      hasSeverePattern = true;
      entropy = min(entropy * 0.55, 44);
    }

    // 3. Ascending / descending runs
    if (_hasSequentialRun(lower)) {
      findings.add('包含连续递增或递减字符');
      entropy = min(entropy * 0.60, 46);
    }

    // 4. Repeated characters or segments
    final uniqueChars = password.split('').toSet().length;
    if (RegExp(r'^(.)\1+$').hasMatch(password)) {
      findings.add('存在明显重复字符或片段');
      hasSeverePattern = true;
      entropy = 4;
    } else if ((uniqueChars <= 3 && password.length >= 4) ||
        RegExp(r'(.)\1{2,}').hasMatch(password) ||
        RegExp(r'(.{2,})\1+').hasMatch(lower)) {
      findings.add('存在明显重复字符或片段');
      entropy *= (uniqueChars <= 3 && password.length >= 4) ? 0.45 : 0.65;
    }

    // 5. Year / date formats
    final hasFullDate = RegExp(
      r'(19\d{2}|20[0-3]\d)(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])',
    ).hasMatch(password);
    final hasYear =
        RegExp(r'(19\d{2}|20[0-3]\d)').hasMatch(password) && password.length < 16;
    if (hasFullDate || hasYear) {
      findings.add('包含常见年份或日期格式');
      entropy *= 0.78;
    }

    // 6. Context-aware check against title / username / email / website
    final contextWords = _extractContextWords(contextTokens);
    for (final token in contextWords) {
      if (lower.contains(token) ||
          leetI.contains(token) ||
          leetL.contains(token)) {
        findings.add('包含当前账号/标题/邮箱等关联信息');
        hasSeverePattern = true;
        entropy = min(entropy * 0.45, 38);
        break;
      }
    }

    final missing = <String>[];
    if (password.length < 12) missing.add('长度至少 12 位');
    if (!hasUpper) missing.add('加入大写字母');
    if (!hasDigit) missing.add('加入数字');
    if (!hasSymbol) missing.add('加入特殊符号');

    final PasswordStrength strength;
    if (password.length < 8 || entropy < 36) {
      strength = PasswordStrength.weak;
    } else if (entropy < 56 || hasSeverePattern) {
      strength = PasswordStrength.fair;
    } else if (entropy < 80) {
      strength = PasswordStrength.strong;
    } else {
      strength = PasswordStrength.veryStrong;
    }

    final String hint;
    if (findings.isNotEmpty) {
      hint = '风险：${findings.take(2).join('、')}';
    } else if (missing.isNotEmpty) {
      hint = '建议：${missing.take(2).join('、')}';
    } else {
      hint = '复杂度良好（约 ${entropy.round()} bits 熵）';
    }

    return PasswordAnalysis(
      strength: strength,
      entropyBits: entropy,
      hint: hint,
      findings: List<String>.unmodifiable(findings),
    );
  }
}
