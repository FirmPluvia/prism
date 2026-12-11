import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/crypto/password_generator.dart';
import 'package:prism/core/crypto/totp_service.dart';
import 'package:prism/core/utils/card_utils.dart';
import 'package:prism/core/utils/esim_utils.dart';

void main() {
  group('TotpService RFC 6238', () {
    // RFC 6238 SHA-1 secret "12345678901234567890" -> Base32
    const rfcSecret = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';

    test('matches RFC 6238 SHA-1 test vectors', () async {
      final snap59 = await TotpService.generateCode(
        'otpauth://totp/RFC?secret=$rfcSecret&digits=8&period=30',
        now: DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true),
      );
      expect(snap59, isNotNull);
      expect(snap59!.code, '94287082');

      final snap1111111109 = await TotpService.generateCode(
        'otpauth://totp/RFC?secret=$rfcSecret&digits=8&period=30',
        now: DateTime.fromMillisecondsSinceEpoch(1111111109 * 1000, isUtc: true),
      );
      expect(snap1111111109!.code, '07081804');
    });

    test('parses raw Base32 secret ignoring spaces and lowercase', () async {
      final snap = await TotpService.generateCode(
        'jbsw y3dp ehpk 3pxp',
        now: DateTime.utc(2026, 12, 11, 10, 0, 10),
      );
      expect(snap, isNotNull);
      expect(snap!.code.length, 6);
      expect(snap.remainingSeconds, 20);
    });
  });

  group('CardUtils', () {
    test('validates Luhn and detects card networks', () {
      expect(CardUtils.isValidLuhn('4532 0151 1283 4242'), isFalse);
      expect(CardUtils.isValidLuhn('4242 4242 4242 4242'), isTrue);
      expect(CardUtils.detectNetwork('4242424242424242'), 'Visa');
      expect(CardUtils.detectNetwork('5412751234123456'), 'Mastercard');
      expect(CardUtils.detectNetwork('6225880100008819'), 'UnionPay 银联');
      expect(CardUtils.maskCardNumber('4242424242424242'),
          '•••• •••• •••• 4242');
    });
  });

  group('EsimUtils', () {
    test('builds and parses LPA strings roundtrip', () {
      final lpa = EsimUtils.buildLpaString(
        smdpAddress: 'rsp.giffgaff.com',
        activationCode: 'ACT-1234-5678',
        confirmationCode: '9988',
      );
      expect(lpa, 'LPA:1\$rsp.giffgaff.com\$ACT-1234-5678\$9988');

      final parsed = EsimUtils.parseLpaString(lpa);
      expect(parsed, isNotNull);
      expect(parsed!.smdpAddress, 'rsp.giffgaff.com');
      expect(parsed.activationCode, 'ACT-1234-5678');
      expect(parsed.confirmationCode, '9988');
    });

    test('rolls forward keep-alive date and evaluates status', () {
      final checkIn = DateTime(2026, 12, 11);
      final rolled = EsimUtils.rollForwardKeepAlive(
        cycleDays: 180,
        checkInDate: checkIn,
      );
      expect(rolled.lastKeepAliveDate, '2026-12-11');
      expect(rolled.nextExpiryDate, '2027-06-09');
      expect(
        EsimUtils.evaluateKeepAliveStatus(rolled.nextExpiryDate, now: checkIn),
        KeepAliveStatus.healthy,
      );
      expect(
        EsimUtils.evaluateKeepAliveStatus('2026-12-01', now: checkIn),
        KeepAliveStatus.expired,
      );
      expect(
        EsimUtils.evaluateKeepAliveStatus('2026-12-20', now: checkIn),
        KeepAliveStatus.urgent,
      );
    });
  });

  group('PasswordGenerator', () {
    test('generates password of requested length and analyzes strength', () {
      final pwd = PasswordGenerator.generate(
        length: 20,
        uppercase: true,
        lowercase: true,
        digits: true,
        symbols: true,
      );
      expect(pwd.length, 20);
      final analysis = PasswordGenerator.analyzeStrength(pwd);
      expect(analysis.strength, PasswordStrength.veryStrong);

      const cleanStrong = 'K9#vQ2!mX8@pR5\$tL7&w';
      final cleanAnalysis = PasswordGenerator.analyzeStrength(cleanStrong);
      expect(cleanAnalysis.strength, PasswordStrength.veryStrong);
      expect(cleanAnalysis.findings, isEmpty);

      final weak = PasswordGenerator.analyzeStrength('123456');
      expect(weak.strength, PasswordStrength.weak);
    });

    test('detects leetspeak dictionary, keyboard walks, sequences, repeats, dates, and context',
        () {
      final leetDict = PasswordGenerator.analyzeStrength('P@ssw0rd!2026');
      expect(leetDict.strength, isNot(PasswordStrength.strong));
      expect(leetDict.strength, isNot(PasswordStrength.veryStrong));
      expect(leetDict.findings, contains('包含常见弱口令或变体'));
      expect(leetDict.findings, contains('包含常见年份或日期格式'));

      final keyboard = PasswordGenerator.analyzeStrength('Qwerty1234!');
      expect(keyboard.findings, contains('包含键盘连续按键序列'));
      expect(keyboard.strength, isNot(PasswordStrength.strong));
      expect(keyboard.strength, isNot(PasswordStrength.veryStrong));

      final seq = PasswordGenerator.analyzeStrength('Abcd1234!@');
      expect(seq.findings, contains('包含连续递增或递减字符'));

      final repeat = PasswordGenerator.analyzeStrength('ababab12!@');
      expect(repeat.findings, contains('存在明显重复字符或片段'));

      final dated = PasswordGenerator.analyzeStrength('Summer2026!');
      expect(dated.findings, contains('包含常见年份或日期格式'));

      final contextHit = PasswordGenerator.analyzeStrength(
        'AlexOrbit#99',
        contextTokens: ['alex.orbit.demo@gmail.com', 'Google 主力邮箱'],
      );
      expect(contextHit.findings, contains('包含当前账号/标题/邮箱等关联信息'));
      expect(contextHit.strength, isNot(PasswordStrength.strong));
      expect(contextHit.strength, isNot(PasswordStrength.veryStrong));
    });
  });
}
