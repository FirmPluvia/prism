import 'package:material_ui/material_ui.dart';

import '../models/vault_item.dart';

enum BankCardMotif {
  none,
  cmbClassic,
  cmbSunflower,
  cmb2233,
  cmbKitty,
  bocomPacific,
  bocomPop,
  psbcGreen,
  psbcStar,
  ccbDragon,
  ccbDunhuang,
  abcWheat,
  abcLandscape,
  icbcPeony,
  icbcGalaxy,
  bocGreatWall,
  bocStarry,
}

class BankCardStylePreset {
  final String key;
  final String bankGroup;
  final String label;
  final String badge;
  final List<Color> colors;
  final Color accentColor;
  final Color textColor;
  final BankCardMotif motif;

  const BankCardStylePreset({
    required this.key,
    required this.bankGroup,
    required this.label,
    required this.badge,
    required this.colors,
    required this.accentColor,
    this.textColor = Colors.white,
    this.motif = BankCardMotif.none,
  });
}

class BankCardStyles {
  static const BankCardStylePreset defaultDark = BankCardStylePreset(
    key: 'default',
    bankGroup: '默认',
    label: '默认深曜石',
    badge: '',
    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
    accentColor: Color(0xFF38BDF8),
  );

  static const List<String> bankGroups = [
    '全部',
    '招商',
    '交通',
    '邮储',
    '建设',
    '农业',
    '工商',
    '中国银行',
  ];

  static const List<BankCardStylePreset> presets = [
    BankCardStylePreset(
      key: 'cmb_2233',
      bankGroup: '招商',
      label: '招行 × 2233 联名卡',
      badge: 'CMB × 2233',
      colors: [Color(0xFF38BDF8), Color(0xFFFB7185)],
      accentColor: Color(0xFFFFF1F2),
      motif: BankCardMotif.cmb2233,
    ),
    BankCardStylePreset(
      key: 'cmb_classic',
      bankGroup: '招商',
      label: '招商银行 · 一卡通',
      badge: 'CMB 银联',
      colors: [Color(0xFFC81E2B), Color(0xFF7A0E18)],
      accentColor: Color(0xFFFDE68A),
      motif: BankCardMotif.cmbClassic,
    ),
    BankCardStylePreset(
      key: 'cmb_sunflower',
      bankGroup: '招商',
      label: '招商银行 · 金葵花',
      badge: '金葵花 VIP',
      colors: [Color(0xFFD4A243), Color(0xFF6B4812)],
      accentColor: Color(0xFFFEF3C7),
      motif: BankCardMotif.cmbSunflower,
    ),
    BankCardStylePreset(
      key: 'cmb_kitty',
      bankGroup: '招商',
      label: '招行 · Hello Kitty 珍珠白',
      badge: 'CMB 联名',
      colors: [Color(0xFFFFF5F7), Color(0xFFFCE7F3)],
      accentColor: Color(0xFFF43F5E),
      textColor: Color(0xFF881337),
      motif: BankCardMotif.cmbKitty,
    ),
    BankCardStylePreset(
      key: 'bocom_pacific',
      bankGroup: '交通',
      label: '交通银行 · 太平洋卡',
      badge: 'BoCom 银联',
      colors: [Color(0xFF0E4D92), Color(0xFF091E4A)],
      accentColor: Color(0xFFBAE6FD),
      motif: BankCardMotif.bocomPacific,
    ),
    BankCardStylePreset(
      key: 'bocom_pop',
      bankGroup: '交通',
      label: '交行 · 潮玩联名卡',
      badge: 'BoCom 联名',
      colors: [Color(0xFF312E81), Color(0xFFEC4899)],
      accentColor: Color(0xFFFDE047),
      motif: BankCardMotif.bocomPop,
    ),
    BankCardStylePreset(
      key: 'psbc_green',
      bankGroup: '邮储',
      label: '邮储银行 · 绿卡通',
      badge: 'PSBC 银联',
      colors: [Color(0xFF059669), Color(0xFF064E3B)],
      accentColor: Color(0xFFA7F3D0),
      motif: BankCardMotif.psbcGreen,
    ),
    BankCardStylePreset(
      key: 'psbc_star',
      bankGroup: '邮储',
      label: '邮储 · 星途主题卡',
      badge: 'PSBC 星途',
      colors: [Color(0xFF0F766E), Color(0xFF1D4ED8)],
      accentColor: Color(0xFFFDE68A),
      motif: BankCardMotif.psbcStar,
    ),
    BankCardStylePreset(
      key: 'ccb_dragon',
      bankGroup: '建设',
      label: '建设银行 · 龙卡',
      badge: 'CCB 银联',
      colors: [Color(0xFF1D4ED8), Color(0xFF0F296B)],
      accentColor: Color(0xFFBFDBFE),
      motif: BankCardMotif.ccbDragon,
    ),
    BankCardStylePreset(
      key: 'ccb_dunhuang',
      bankGroup: '建设',
      label: '建行 · 飞天撒花卡',
      badge: 'CCB 飞天',
      colors: [Color(0xFF0F4C5C), Color(0xFF9A6B2F)],
      accentColor: Color(0xFFFEF3C7),
      motif: BankCardMotif.ccbDunhuang,
    ),
    BankCardStylePreset(
      key: 'abc_golden',
      bankGroup: '农业',
      label: '农业银行 · 金穗卡',
      badge: 'ABC 银联',
      colors: [Color(0xFF0D9488), Color(0xFF134E4A)],
      accentColor: Color(0xFFFDE68A),
      motif: BankCardMotif.abcWheat,
    ),
    BankCardStylePreset(
      key: 'abc_landscape',
      bankGroup: '农业',
      label: '农行 · 山水贵宾卡',
      badge: 'ABC 山水',
      colors: [Color(0xFF1E3A5F), Color(0xFF0F766E)],
      accentColor: Color(0xFFE2E8F0),
      motif: BankCardMotif.abcLandscape,
    ),
    BankCardStylePreset(
      key: 'icbc_peony',
      bankGroup: '工商',
      label: '工商银行 · 牡丹卡',
      badge: 'ICBC 银联',
      colors: [Color(0xFFB91C1C), Color(0xFF450A0A)],
      accentColor: Color(0xFFFCA5A5),
      motif: BankCardMotif.icbcPeony,
    ),
    BankCardStylePreset(
      key: 'icbc_galaxy',
      bankGroup: '工商',
      label: '工行 · 宇宙星座卡',
      badge: 'ICBC 星座',
      colors: [Color(0xFF0F172A), Color(0xFF4C1D95)],
      accentColor: Color(0xFFC4B5FD),
      motif: BankCardMotif.icbcGalaxy,
    ),
    BankCardStylePreset(
      key: 'boc_greatwall',
      bankGroup: '中国银行',
      label: '中国银行 · 长城卡',
      badge: 'BOC 银联',
      colors: [Color(0xFF9F1239), Color(0xFF3B0718)],
      accentColor: Color(0xFFFBCFE8),
      motif: BankCardMotif.bocGreatWall,
    ),
    BankCardStylePreset(
      key: 'boc_starry',
      bankGroup: '中国银行',
      label: '中行 · 青春星空卡',
      badge: 'BOC 星空',
      colors: [Color(0xFF1E1B4B), Color(0xFF0284C7)],
      accentColor: Color(0xFFBAE6FD),
      motif: BankCardMotif.bocStarry,
    ),
  ];

  static const List<int> customColorChoices = [
    0xFF2563EB,
    0xFFB91C1C,
    0xFF047857,
    0xFF0E4D92,
    0xFFC89B3C,
    0xFF7C3AED,
    0xFFDB2777,
    0xFF0F172A,
    0xFF38BDF8,
    0xFFFB7185,
  ];

  static BankCardStylePreset? byKey(String key) {
    if (key.isEmpty) return null;
    for (final p in presets) {
      if (p.key == key) return p;
    }
    return null;
  }

  static BankCardStylePreset resolve(BankCardDetails card) {
    if (card.cardStyleKey == 'custom_color' &&
        card.customCardColorValue != null) {
      final primary = Color(card.customCardColorValue!);
      final secondary = card.customCardSecondaryColorValue != null
          ? Color(card.customCardSecondaryColorValue!)
          : Color.lerp(primary, Colors.black, 0.42)!;
      return BankCardStylePreset(
        key: 'custom_color',
        bankGroup: '自定义',
        label: '自定义配色',
        badge: card.network.isEmpty ? 'CUSTOM' : card.network,
        colors: [primary, secondary],
        accentColor: Colors.white,
      );
    }

    final explicit = byKey(card.cardStyleKey);
    if (explicit != null) return explicit;

    final bank = card.bankName.toLowerCase();
    if (bank.contains('2233') || bank.contains('bilibili') || bank.contains('b站')) {
      return byKey('cmb_2233')!;
    }
    if (bank.contains('kitty') || bank.contains('凯蒂')) {
      return byKey('cmb_kitty')!;
    }
    if (bank.contains('金葵花')) return byKey('cmb_sunflower')!;
    if (bank.contains('招商') || bank.contains('招行') || bank.contains('cmb')) {
      return byKey('cmb_classic')!;
    }
    if (bank.contains('交通') || bank.contains('交行') || bank.contains('太平洋')) {
      return byKey('bocom_pacific')!;
    }
    if (bank.contains('星途')) return byKey('psbc_star')!;
    if (bank.contains('邮政') || bank.contains('邮储') || bank.contains('绿卡')) {
      return byKey('psbc_green')!;
    }
    if (bank.contains('飞天')) return byKey('ccb_dunhuang')!;
    if (bank.contains('建设') || bank.contains('建行') || bank.contains('龙卡')) {
      return byKey('ccb_dragon')!;
    }
    if (bank.contains('山水')) return byKey('abc_landscape')!;
    if (bank.contains('农业') || bank.contains('农行') || bank.contains('金穗')) {
      return byKey('abc_golden')!;
    }
    if (bank.contains('星座') || bank.contains('宇宙')) {
      return byKey('icbc_galaxy')!;
    }
    if (bank.contains('工商') || bank.contains('工行') || bank.contains('牡丹')) {
      return byKey('icbc_peony')!;
    }
    if (bank.contains('星空') || bank.contains('青春')) {
      return byKey('boc_starry')!;
    }
    if (bank.contains('中国银行') || bank.contains('中行') || bank.contains('长城')) {
      return byKey('boc_greatwall')!;
    }
    return defaultDark;
  }
}

/// CustomPaint vector artwork matching signature motifs of physical bank cards.
class BankCardArtworkPainter extends CustomPainter {
  final BankCardMotif motif;
  final Color accentColor;

  const BankCardArtworkPainter({
    required this.motif,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final soft = Paint()..color = accentColor.withValues(alpha: 0.16);
    final softer = Paint()..color = accentColor.withValues(alpha: 0.09);
    final stroke = Paint()
      ..color = accentColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (motif) {
      case BankCardMotif.none:
        canvas.drawCircle(Offset(w * 0.90, h * 0.15), h * 0.42, softer);
        break;

      case BankCardMotif.cmb2233:
        // Bilibili 2233 cute TV antenna + lightning + ribbons + sparkles
        final tvRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(w * 0.78, h * 0.56),
            width: w * 0.22,
            height: h * 0.28,
          ),
          const Radius.circular(12),
        );
        canvas.drawRRect(tvRect, soft);
        canvas.drawRRect(tvRect, stroke);
        // TV antennas
        canvas.drawLine(
          Offset(w * 0.74, h * 0.42),
          Offset(w * 0.70, h * 0.30),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.82, h * 0.42),
          Offset(w * 0.86, h * 0.30),
          stroke,
        );
        // Cute 2233 ribbon bow on top-left of TV
        canvas.drawCircle(Offset(w * 0.68, h * 0.22), 7, soft);
        canvas.drawCircle(Offset(w * 0.73, h * 0.22), 7, soft);
        // Lightning bolt & sparkles
        final bolt = Path()
          ..moveTo(w * 0.56, h * 0.18)
          ..lineTo(w * 0.52, h * 0.32)
          ..lineTo(w * 0.57, h * 0.32)
          ..lineTo(w * 0.54, h * 0.45);
        canvas.drawPath(bolt, stroke);
        _drawStar(canvas, Offset(w * 0.90, h * 0.22), 9, soft);
        _drawStar(canvas, Offset(w * 0.45, h * 0.78), 7, softer);
        break;

      case BankCardMotif.cmbClassic:
        // Sleek red-gold flowing ribbon arcs
        final arc = Path()
          ..moveTo(w * 0.35, h * 1.05)
          ..quadraticBezierTo(w * 0.62, h * 0.35, w * 1.05, h * 0.22);
        canvas.drawPath(arc, stroke);
        canvas.drawCircle(Offset(w * 0.86, h * 0.24), h * 0.36, softer);
        break;

      case BankCardMotif.cmbSunflower:
        // Radiating golden sunflower petals
        final center = Offset(w * 0.78, h * 0.52);
        for (var i = 0; i < 12; i++) {
          canvas.save();
          canvas.translate(center.dx, center.dy);
          canvas.rotate(i * 3.1415926 / 6);
          canvas.drawOval(
            Rect.fromCenter(center: Offset(0, -h * 0.22), width: 14, height: 34),
            softer,
          );
          canvas.restore();
        }
        canvas.drawCircle(center, 16, soft);
        break;

      case BankCardMotif.cmbKitty:
        // Pearl white polka dots + signature bow
        for (final pos in [
          Offset(w * 0.68, h * 0.25),
          Offset(w * 0.84, h * 0.30),
          Offset(w * 0.74, h * 0.72),
          Offset(w * 0.90, h * 0.68),
        ]) {
          canvas.drawCircle(pos, 6, soft);
        }
        final bc = Offset(w * 0.78, h * 0.48);
        canvas.drawOval(
          Rect.fromCenter(center: bc.translate(-12, 0), width: 18, height: 14),
          soft,
        );
        canvas.drawOval(
          Rect.fromCenter(center: bc.translate(12, 0), width: 18, height: 14),
          soft,
        );
        canvas.drawCircle(bc, 6, stroke);
        break;

      case BankCardMotif.bocomPacific:
        // Layered Pacific Ocean waves
        for (var i = 0; i < 3; i++) {
          final y = h * (0.58 + i * 0.14);
          final wave = Path()
            ..moveTo(0, y)
            ..cubicTo(w * 0.30, y - 22, w * 0.65, y + 22, w, y - 10);
          canvas.drawPath(wave, stroke);
        }
        break;

      case BankCardMotif.bocomPop:
        // Pop-art geometric badges & stars
        canvas.drawCircle(Offset(w * 0.82, h * 0.36), 36, softer);
        _drawStar(canvas, Offset(w * 0.72, h * 0.56), 14, soft);
        _drawStar(canvas, Offset(w * 0.88, h * 0.24), 9, soft);
        break;

      case BankCardMotif.psbcGreen:
        // Postal swallow / envelope wing curve
        final wing1 = Path()
          ..moveTo(w * 0.48, h * 0.76)
          ..quadraticBezierTo(w * 0.74, h * 0.22, w * 0.98, h * 0.16);
        final wing2 = Path()
          ..moveTo(w * 0.58, h * 0.86)
          ..quadraticBezierTo(w * 0.80, h * 0.42, w * 1.02, h * 0.36);
        canvas.drawPath(wing1, stroke);
        canvas.drawPath(wing2, stroke);
        break;

      case BankCardMotif.psbcStar:
      case BankCardMotif.bocStarry:
      case BankCardMotif.icbcGalaxy:
        // Starry constellation arcs
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.80, h * 0.50),
            width: w * 0.48,
            height: h * 0.75,
          ),
          -0.8,
          2.1,
          false,
          stroke,
        );
        _drawStar(canvas, Offset(w * 0.72, h * 0.28), 8, soft);
        _drawStar(canvas, Offset(w * 0.86, h * 0.48), 11, soft);
        _drawStar(canvas, Offset(w * 0.66, h * 0.68), 6, softer);
        break;

      case BankCardMotif.ccbDragon:
        // Dynamic sweeping dragon curve + subtle grid
        final sweep = Path()
          ..moveTo(w * 0.40, h * 0.95)
          ..cubicTo(w * 0.55, h * 0.35, w * 0.82, h * 0.65, w * 0.98, h * 0.14);
        canvas.drawPath(sweep, stroke);
        canvas.drawCircle(Offset(w * 0.84, h * 0.30), 28, softer);
        break;

      case BankCardMotif.ccbDunhuang:
        // Flowing Dunhuang ribbon + flower petals
        final ribbon = Path()
          ..moveTo(w * 0.35, h * 0.85)
          ..cubicTo(w * 0.55, h * 0.15, w * 0.75, h * 0.85, w * 0.98, h * 0.25);
        canvas.drawPath(ribbon, stroke);
        _drawStar(canvas, Offset(w * 0.78, h * 0.36), 10, soft);
        _drawStar(canvas, Offset(w * 0.88, h * 0.62), 7, softer);
        break;

      case BankCardMotif.abcWheat:
        // Golden wheat ear motifs
        for (var i = 0; i < 4; i++) {
          final cx = w * (0.72 + i * 0.045);
          final cy = h * (0.72 - i * 0.11);
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, cy), width: 12, height: 6),
            soft,
          );
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx + 12, cy - 4), width: 12, height: 6),
            softer,
          );
        }
        break;

      case BankCardMotif.abcLandscape:
        // Layered ink-wash mountains
        final m1 = Path()
          ..moveTo(w * 0.36, h)
          ..lineTo(w * 0.58, h * 0.52)
          ..lineTo(w * 0.80, h)
          ..close();
        final m2 = Path()
          ..moveTo(w * 0.58, h)
          ..lineTo(w * 0.82, h * 0.42)
          ..lineTo(w * 1.04, h)
          ..close();
        canvas.drawPath(m1, softer);
        canvas.drawPath(m2, soft);
        break;

      case BankCardMotif.icbcPeony:
        // Layered peony petals
        final pc = Offset(w * 0.80, h * 0.52);
        for (var i = 0; i < 6; i++) {
          canvas.save();
          canvas.translate(pc.dx, pc.dy);
          canvas.rotate(i * 3.1415926 / 3);
          canvas.drawOval(
            Rect.fromCenter(center: const Offset(0, -18), width: 22, height: 28),
            softer,
          );
          canvas.restore();
        }
        canvas.drawCircle(pc, 10, soft);
        break;

      case BankCardMotif.bocGreatWall:
        // Stylized Great Wall battlements silhouette
        final wall = Path()..moveTo(w * 0.44, h);
        for (var i = 0; i < 5; i++) {
          final x = w * (0.44 + i * 0.12);
          final y = h * (0.78 - i * 0.06);
          wall
            ..lineTo(x, y)
            ..lineTo(x + 12, y)
            ..lineTo(x + 12, y + 8)
            ..lineTo(x + 22, y + 8);
        }
        wall.lineTo(w, h);
        wall.close();
        canvas.drawPath(wall, softer);
        break;
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.3, c.dy - r * 0.3)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.3, c.dy - r * 0.3)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant BankCardArtworkPainter oldDelegate) =>
      oldDelegate.motif != motif || oldDelegate.accentColor != accentColor;
}
