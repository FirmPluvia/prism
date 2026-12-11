class CardUtils {
  static String digitsOnly(String input) => input.replaceAll(RegExp(r'\D'), '');

  static String formatCardNumber(String input) {
    final digits = digitsOnly(input);
    if (digits.isEmpty) return '';
    if (digits.length == 15 &&
        (digits.startsWith('34') || digits.startsWith('37'))) {
      // Amex 4-6-5 grouping
      final p1 = digits.substring(0, 4);
      final p2 = digits.substring(4, 10);
      final p3 = digits.substring(10);
      return '$p1 $p2 $p3';
    }
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static String maskCardNumber(String input) {
    final digits = digitsOnly(input);
    if (digits.isEmpty) return '•••• •••• •••• ••••';
    if (digits.length <= 4) return '•••• $digits';
    final last4 = digits.substring(digits.length - 4);
    return '•••• •••• •••• $last4';
  }

  static bool isValidLuhn(String input) {
    final digits = digitsOnly(input);
    if (digits.length < 12) return false;
    var sum = 0;
    var alternate = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var n = int.parse(digits[i]);
      if (alternate) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  static String detectNetwork(String input) {
    final digits = digitsOnly(input);
    if (digits.isEmpty) return '其他';
    if (digits.startsWith('4')) return 'Visa';
    if (digits.startsWith('62')) return 'UnionPay 银联';
    if (digits.startsWith('34') || digits.startsWith('37')) return 'Amex';
    if (digits.startsWith('35')) return 'JCB';
    if (digits.startsWith('6011') || digits.startsWith('65')) return 'Discover';

    if (digits.length >= 2) {
      final prefix2 = int.tryParse(digits.substring(0, 2)) ?? 0;
      if (prefix2 >= 51 && prefix2 <= 55) return 'Mastercard';
    }
    if (digits.length >= 4) {
      final prefix4 = int.tryParse(digits.substring(0, 4)) ?? 0;
      if (prefix4 >= 2221 && prefix4 <= 2720) return 'Mastercard';
    }
    return '其他';
  }

  /// Parses MM/YY or MM/YYYY and returns the last moment of that month (UTC).
  static DateTime? parseExpiryMonth(String input) {
    final clean = input.trim();
    final match = RegExp(r'^(\d{1,2})\s*/\s*(\d{2,4})$').firstMatch(clean);
    if (match == null) return null;
    final month = int.tryParse(match.group(1)!);
    var year = int.tryParse(match.group(2)!);
    if (month == null || year == null || month < 1 || month > 12) {
      return null;
    }
    if (year < 100) {
      year += 2000;
    }
    // Day 0 of next month is the last day of `month`.
    return DateTime.utc(year, month + 1, 0, 23, 59, 59);
  }

  static int? daysUntilExpiry(String expiryInput, {DateTime? now}) {
    final expiry = parseExpiryMonth(expiryInput);
    if (expiry == null) return null;
    final current = (now ?? DateTime.now()).toUtc();
    return expiry.difference(current).inDays;
  }
}
