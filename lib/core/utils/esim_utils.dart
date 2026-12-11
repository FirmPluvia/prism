enum KeepAliveStatus {
  none('未设置期限'),
  healthy('状态良好'),
  upcoming('近期需保号'),
  urgent('即将过期'),
  expired('已过期');

  final String label;
  const KeepAliveStatus(this.label);
}

class ParsedLpa {
  final String smdpAddress;
  final String activationCode;
  final String confirmationCode;

  const ParsedLpa({
    required this.smdpAddress,
    required this.activationCode,
    this.confirmationCode = '',
  });
}

class EsimUtils {
  static String buildLpaString({
    required String smdpAddress,
    required String activationCode,
    String confirmationCode = '',
  }) {
    final smdp = smdpAddress.trim();
    final act = activationCode.trim();
    final conf = confirmationCode.trim();
    if (smdp.isEmpty && act.isEmpty) return '';
    final base = 'LPA:1\$$smdp\$$act';
    return conf.isEmpty ? base : '$base\$$conf';
  }

  static ParsedLpa? parseLpaString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!trimmed.toUpperCase().startsWith('LPA:')) return null;
    final parts = trimmed.split('\$');
    if (parts.length < 3) return null;
    return ParsedLpa(
      smdpAddress: parts[1].trim(),
      activationCode: parts[2].trim(),
      confirmationCode: parts.length >= 4 ? parts[3].trim() : '',
    );
  }

  static DateTime? parseDate(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return null;
    final match = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(clean);
    if (match != null) {
      final y = int.tryParse(match.group(1)!);
      final m = int.tryParse(match.group(2)!);
      final d = int.tryParse(match.group(3)!);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    return DateTime.tryParse(clean);
  }

  static String formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static int? daysRemaining(String expiryDateRaw, {DateTime? now}) {
    final expiry = parseDate(expiryDateRaw);
    if (expiry == null) return null;
    final todayBase = now ?? DateTime.now();
    final today = DateTime(todayBase.year, todayBase.month, todayBase.day);
    final target = DateTime(expiry.year, expiry.month, expiry.day);
    return target.difference(today).inDays;
  }

  static KeepAliveStatus evaluateKeepAliveStatus(
    String expiryDateRaw, {
    DateTime? now,
  }) {
    final days = daysRemaining(expiryDateRaw, now: now);
    if (days == null) return KeepAliveStatus.none;
    if (days < 0) return KeepAliveStatus.expired;
    if (days <= 14) return KeepAliveStatus.urgent;
    if (days <= 30) return KeepAliveStatus.upcoming;
    return KeepAliveStatus.healthy;
  }

  static ({String lastKeepAliveDate, String nextExpiryDate}) rollForwardKeepAlive({
    required int cycleDays,
    DateTime? checkInDate,
  }) {
    final base = checkInDate ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final safeCycle = cycleDays > 0 ? cycleDays : 180;
    final nextExpiry = today.add(Duration(days: safeCycle));
    return (
      lastKeepAliveDate: formatDate(today),
      nextExpiryDate: formatDate(nextExpiry),
    );
  }
}
