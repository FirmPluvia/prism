import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_theme.dart';
import '../core/storage/vault_storage.dart';

(Color primary, Color secondary) _cartoonPalette(ThemePresetPreference preset) {
  return switch (preset) {
    ThemePresetPreference.cinnamoroll => (
        PrismColors.cloudSodaSky,
        PrismColors.cloudSodaPink,
      ),
    ThemePresetPreference.strawberrySouffle => (
        PrismColors.strawberryPink,
        PrismColors.strawberryCream,
      ),
    ThemePresetPreference.blackberryKuromi => (
        PrismColors.kuromiPurple,
        PrismColors.kuromiPink,
      ),
    ThemePresetPreference.caramelPudding => (
        PrismColors.puddingGold,
        PrismColors.puddingCaramel,
      ),
    ThemePresetPreference.minimalDefault => (
        PrismColors.indigoAccent,
        PrismColors.cyanAccent,
      ),
  };
}

class CartoonMascotBadge extends StatelessWidget {
  final ThemePresetPreference preset;
  final double size;

  const CartoonMascotBadge({
    super.key,
    required this.preset,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    final (primary, secondary) = _cartoonPalette(preset);

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: primary.withValues(alpha: 0.13),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.32),
          side: BorderSide(
            color: primary.withValues(alpha: 0.30),
            width: 1.4,
          ),
        ),
      ),
      child: CustomPaint(
        painter: _MascotPainter(
          preset: preset,
          primary: primary,
          secondary: secondary,
        ),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final ThemePresetPreference preset;
  final Color primary;
  final Color secondary;

  const _MascotPainter({
    required this.preset,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * 0.56;

    final bodyPaint = Paint()..color = Colors.white;
    final strokePaint = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.036
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final earPaint = Paint()..color = Colors.white;
    final accentPaint = Paint()..color = secondary;
    final eyePaint = Paint()
      ..color = preset == ThemePresetPreference.caramelPudding
          ? secondary
          : const Color(0xFF334155);

    switch (preset) {
      case ThemePresetPreference.cinnamoroll:
        for (final sign in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(cx + sign * w * 0.25, cy - h * 0.04);
          canvas.rotate(sign * -0.45);
          final ear = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w * 0.20, height: h * 0.34),
            Radius.circular(w * 0.10),
          );
          canvas.drawRRect(ear, earPaint);
          canvas.drawRRect(ear, strokePaint);
          canvas.restore();
        }
        break;

      case ThemePresetPreference.strawberrySouffle:
        for (final sign in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(cx + sign * w * 0.14, cy - h * 0.26);
          canvas.rotate(sign * 0.16);
          final ear = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w * 0.15, height: h * 0.28),
            Radius.circular(w * 0.08),
          );
          canvas.drawRRect(ear, earPaint);
          canvas.drawRRect(ear, strokePaint);
          canvas.restore();
        }
        break;

      case ThemePresetPreference.blackberryKuromi:
        for (final sign in [-1.0, 1.0]) {
          final path = Path()
            ..moveTo(cx + sign * w * 0.08, cy - h * 0.14)
            ..lineTo(cx + sign * w * 0.26, cy - h * 0.36)
            ..lineTo(cx + sign * w * 0.28, cy - h * 0.08)
            ..close();
          canvas.drawPath(path, Paint()..color = primary.withValues(alpha: 0.22));
          canvas.drawPath(path, strokePaint);
        }
        break;

      case ThemePresetPreference.caramelPudding:
        for (final sign in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(cx + sign * w * 0.23, cy + h * 0.01);
          canvas.rotate(sign * -0.25);
          final ear = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w * 0.15, height: h * 0.26),
            Radius.circular(w * 0.075),
          );
          canvas.drawRRect(ear, Paint()..color = primary.withValues(alpha: 0.28));
          canvas.drawRRect(ear, strokePaint);
          canvas.restore();
        }
        break;

      case ThemePresetPreference.minimalDefault:
        break;
    }

    final headRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: w * 0.48,
      height: h * 0.38,
    );
    final headRRect = RRect.fromRectAndRadius(
      headRect,
      Radius.circular(w * 0.19),
    );
    canvas.drawRRect(headRRect, bodyPaint);
    canvas.drawRRect(headRRect, strokePaint);

    if (preset == ThemePresetPreference.caramelPudding) {
      final beret = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy - h * 0.19),
          width: w * 0.30,
          height: h * 0.10,
        ),
        Radius.circular(w * 0.05),
      );
      canvas.drawRRect(beret, accentPaint);
    } else if (preset == ThemePresetPreference.strawberrySouffle) {
      // Cute side bow
      final bowCenter = Offset(cx + w * 0.17, cy - h * 0.16);
      canvas.drawCircle(
        bowCenter.translate(-w * 0.035, 0),
        w * 0.035,
        Paint()..color = primary,
      );
      canvas.drawCircle(
        bowCenter.translate(w * 0.035, 0),
        w * 0.035,
        Paint()..color = primary,
      );
      canvas.drawCircle(bowCenter, w * 0.02, accentPaint);
    } else if (preset == ThemePresetPreference.blackberryKuromi) {
      // Tiny diamond mark on forehead
      final dcx = cx;
      final dcy = cy - h * 0.11;
      final r = w * 0.04;
      final diamond = Path()
        ..moveTo(dcx, dcy - r)
        ..lineTo(dcx + r, dcy)
        ..lineTo(dcx, dcy + r)
        ..lineTo(dcx - r, dcy)
        ..close();
      canvas.drawPath(diamond, accentPaint);
    } else if (preset == ThemePresetPreference.cinnamoroll) {
      // Tiny sky-blue sparkle near ear
      final sx = cx - w * 0.20;
      final sy = cy - h * 0.24;
      final sr = w * 0.045;
      final star = Path()
        ..moveTo(sx, sy - sr)
        ..lineTo(sx + sr * 0.3, sy - sr * 0.3)
        ..lineTo(sx + sr, sy)
        ..lineTo(sx + sr * 0.3, sy + sr * 0.3)
        ..lineTo(sx, sy + sr)
        ..lineTo(sx - sr * 0.3, sy + sr * 0.3)
        ..lineTo(sx - sr, sy)
        ..lineTo(sx - sr * 0.3, sy - sr * 0.3)
        ..close();
      canvas.drawPath(star, Paint()..color = primary);
    }

    canvas.drawCircle(
      Offset(cx - w * 0.10, cy - h * 0.01),
      w * 0.028,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(cx + w * 0.10, cy - h * 0.01),
      w * 0.028,
      eyePaint,
    );

    final cheekPaint = Paint()..color = secondary.withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.15, cy + h * 0.055),
        width: w * 0.08,
        height: h * 0.045,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.15, cy + h * 0.055),
        width: w * 0.08,
        height: h * 0.045,
      ),
      cheekPaint,
    );

    final mouthPath = Path()
      ..moveTo(cx - w * 0.035, cy + h * 0.04)
      ..quadraticBezierTo(cx, cy + h * 0.075, cx + w * 0.035, cy + h * 0.04);
    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = eyePaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.024
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.preset != preset ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

class CartoonAmbientBackdrop extends StatelessWidget {
  final ThemePresetPreference preset;
  final bool isDark;

  const CartoonAmbientBackdrop({
    super.key,
    required this.preset,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    return IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(
          painter: _CartoonMotifBackdropPainter(
            preset: preset,
            primary: primary,
            secondary: secondary,
            isDark: isDark,
          ),
        ),
      ),
    );
  }
}

class _CartoonMotifBackdropPainter extends CustomPainter {
  final ThemePresetPreference preset;
  final Color primary;
  final Color secondary;
  final bool isDark;

  const _CartoonMotifBackdropPainter({
    required this.preset,
    required this.primary,
    required this.secondary,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final baseAlpha = isDark ? 0.08 : 0.13;
    final motifAlpha = isDark ? 0.10 : 0.16;

    // Soft pastel corner blobs
    canvas.drawCircle(
      Offset(size.width * 0.94, size.height * 0.26),
      84,
      Paint()..color = primary.withValues(alpha: baseAlpha * 0.85),
    );
    canvas.drawCircle(
      Offset(size.width * 0.06, size.height * 0.84),
      84,
      Paint()..color = secondary.withValues(alpha: baseAlpha),
    );

    final pPaint = Paint()..color = primary.withValues(alpha: motifAlpha);
    final sPaint = Paint()..color = secondary.withValues(alpha: motifAlpha);

    // Floating cartoon motifs (clouds, sparkles, hearts, stars)
    _drawCloud(canvas, Offset(size.width * 0.16, size.height * 0.30), 26, pPaint);
    _drawCloud(canvas, Offset(size.width * 0.82, size.height * 0.70), 30, sPaint);
    _drawSparkle(canvas, Offset(size.width * 0.78, size.height * 0.34), 11, sPaint);
    _drawSparkle(canvas, Offset(size.width * 0.22, size.height * 0.56), 9, pPaint);
    _drawSparkle(canvas, Offset(size.width * 0.65, size.height * 0.88), 10, pPaint);

    if (preset == ThemePresetPreference.strawberrySouffle ||
        preset == ThemePresetPreference.cinnamoroll) {
      _drawHeart(canvas, Offset(size.width * 0.88, size.height * 0.42), 12, sPaint);
      _drawHeart(canvas, Offset(size.width * 0.12, size.height * 0.72), 10, pPaint);
    } else if (preset == ThemePresetPreference.blackberryKuromi) {
      _drawCrescent(canvas, Offset(size.width * 0.86, size.height * 0.40), 14, pPaint);
      _drawSparkle(canvas, Offset(size.width * 0.14, size.height * 0.72), 12, sPaint);
    } else if (preset == ThemePresetPreference.caramelPudding) {
      _drawPaw(canvas, Offset(size.width * 0.85, size.height * 0.42), 12, sPaint);
      _drawPaw(canvas, Offset(size.width * 0.15, size.height * 0.70), 10, pPaint);
    }
  }

  void _drawCloud(Canvas canvas, Offset c, double r, Paint paint) {
    canvas.drawCircle(c, r * 0.55, paint);
    canvas.drawCircle(c.translate(-r * 0.45, r * 0.14), r * 0.40, paint);
    canvas.drawCircle(c.translate(r * 0.45, r * 0.14), r * 0.40, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c.translate(0, r * 0.26), width: r * 1.35, height: r * 0.55),
        Radius.circular(r * 0.28),
      ),
      paint,
    );
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.28, c.dy - r * 0.28)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.28, c.dy + r * 0.28)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.28, c.dy + r * 0.28)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.28, c.dy - r * 0.28)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawHeart(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy + r * 0.7)
      ..cubicTo(
        c.dx - r * 1.2,
        c.dy - r * 0.1,
        c.dx - r * 0.6,
        c.dy - r * 0.9,
        c.dx,
        c.dy - r * 0.25,
      )
      ..cubicTo(
        c.dx + r * 0.6,
        c.dy - r * 0.9,
        c.dx + r * 1.2,
        c.dy - r * 0.1,
        c.dx,
        c.dy + r * 0.7,
      );
    canvas.drawPath(path, paint);
  }

  void _drawCrescent(Canvas canvas, Offset c, double r, Paint paint) {
    final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: c.translate(r * 0.36, -r * 0.18), radius: r * 0.85));
    canvas.drawPath(Path.combine(PathOperation.difference, outer, inner), paint);
  }

  void _drawPaw(Canvas canvas, Offset c, double r, Paint paint) {
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(0, r * 0.2), width: r * 1.0, height: r * 0.8),
      paint,
    );
    for (final angle in [-0.7, -0.25, 0.25, 0.7]) {
      final dx = math.sin(angle) * r * 0.85;
      final dy = -math.cos(angle) * r * 0.75;
      canvas.drawCircle(c.translate(dx, dy), r * 0.22, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CartoonMotifBackdropPainter oldDelegate) =>
      oldDelegate.preset != preset ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.isDark != isDark;
}

class CartoonStickerPill extends StatelessWidget {
  final ThemePresetPreference preset;

  const CartoonStickerPill({super.key, required this.preset});

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final (icon, text) = switch (preset) {
      ThemePresetPreference.cinnamoroll => (Icons.cloud_rounded, '云朵守护中'),
      ThemePresetPreference.strawberrySouffle => (Icons.favorite_rounded, '草莓守护中'),
      ThemePresetPreference.blackberryKuromi => (Icons.auto_awesome_rounded, '黑莓守护中'),
      ThemePresetPreference.caramelPudding => (Icons.pets_rounded, '布丁守护中'),
      ThemePresetPreference.minimalDefault => (Icons.shield_rounded, ''),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: primary.withValues(alpha: 0.13),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: secondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}

class CartoonPasswordDots extends StatelessWidget {
  final int length;
  final ThemePresetPreference preset;

  const CartoonPasswordDots({
    super.key,
    required this.length,
    required this.preset,
  });

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final count = length.clamp(0, 12);
    final icon = switch (preset) {
      ThemePresetPreference.cinnamoroll => Icons.cloud_rounded,
      ThemePresetPreference.strawberrySouffle => Icons.favorite_rounded,
      ThemePresetPreference.blackberryKuromi => Icons.auto_awesome_rounded,
      ThemePresetPreference.caramelPudding => Icons.star_rounded,
      ThemePresetPreference.minimalDefault => Icons.circle,
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(8, (i) {
          final active = i < count;
          return AnimatedScale(
            scale: active ? 1.15 : 0.85,
            duration: const Duration(milliseconds: 160),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                icon,
                size: 14,
                color: active
                    ? (i.isEven ? primary : secondary)
                    : primary.withValues(alpha: 0.22),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Tiny hand-drawn pastel corner sticker for asset cards & detail headers.
class CartoonCornerDoodle extends StatelessWidget {
  final ThemePresetPreference preset;
  final double size;

  const CartoonCornerDoodle({
    super.key,
    required this.preset,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CornerDoodlePainter(
          preset: preset,
          primary: primary,
          secondary: secondary,
        ),
      ),
    );
  }
}

class _CornerDoodlePainter extends CustomPainter {
  final ThemePresetPreference preset;
  final Color primary;
  final Color secondary;

  const _CornerDoodlePainter({
    required this.preset,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fillA = Paint()..color = primary.withValues(alpha: 0.20);
    final fillB = Paint()..color = secondary.withValues(alpha: 0.26);
    final stroke = Paint()
      ..color = primary.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (preset) {
      case ThemePresetPreference.cinnamoroll:
        // Fluffy cloud + tiny sparkle
        final base = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.14, h * 0.48, w * 0.72, h * 0.34),
          Radius.circular(w * 0.18),
        );
        canvas.drawRRect(base, fillA);
        canvas.drawCircle(Offset(w * 0.36, h * 0.48), w * 0.18, fillA);
        canvas.drawCircle(Offset(w * 0.58, h * 0.42), w * 0.22, fillA);
        canvas.drawRRect(base, stroke);
        canvas.drawCircle(Offset(w * 0.80, h * 0.24), w * 0.08, fillB);
      case ThemePresetPreference.strawberrySouffle:
        // Little heart + berry dot
        final cx = w * 0.52;
        final cy = h * 0.54;
        final r = w * 0.24;
        final heart = Path()
          ..moveTo(cx, cy + r * 0.85)
          ..cubicTo(
            cx - r * 1.4,
            cy + r * 0.1,
            cx - r * 0.85,
            cy - r * 0.9,
            cx,
            cy - r * 0.25,
          )
          ..cubicTo(
            cx + r * 0.85,
            cy - r * 0.9,
            cx + r * 1.4,
            cy + r * 0.1,
            cx,
            cy + r * 0.85,
          );
        canvas.drawPath(heart, fillA);
        canvas.drawPath(heart, stroke);
        canvas.drawCircle(Offset(w * 0.22, h * 0.28), w * 0.07, fillB);
      case ThemePresetPreference.blackberryKuromi:
        // Crescent + diamond
        final moonPath = Path()
          ..addOval(Rect.fromCircle(center: Offset(w * 0.46, h * 0.52), radius: w * 0.26));
        final cutPath = Path()
          ..addOval(Rect.fromCircle(center: Offset(w * 0.58, h * 0.44), radius: w * 0.22));
        final crescent = Path.combine(PathOperation.difference, moonPath, cutPath);
        canvas.drawPath(crescent, fillA);
        canvas.drawPath(crescent, stroke);
        final dx = w * 0.78;
        final dy = h * 0.72;
        final dr = w * 0.11;
        final diamond = Path()
          ..moveTo(dx, dy - dr)
          ..lineTo(dx + dr, dy)
          ..lineTo(dx, dy + dr)
          ..lineTo(dx - dr, dy)
          ..close();
        canvas.drawPath(diamond, fillB);
      case ThemePresetPreference.caramelPudding:
        // Caramel pudding cup + star
        final cup = Path()
          ..moveTo(w * 0.24, h * 0.78)
          ..lineTo(w * 0.32, h * 0.40)
          ..lineTo(w * 0.72, h * 0.40)
          ..lineTo(w * 0.80, h * 0.78)
          ..close();
        canvas.drawPath(cup, fillA);
        canvas.drawPath(cup, stroke);
        final cap = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.29, h * 0.32, w * 0.46, h * 0.14),
          Radius.circular(w * 0.07),
        );
        canvas.drawRRect(cap, fillB);
      case ThemePresetPreference.minimalDefault:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _CornerDoodlePainter oldDelegate) =>
      oldDelegate.preset != preset ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

/// Compact greeting banner with mini mascot & themed copy for VaultHomeScreen.
class CartoonGreetingBanner extends StatelessWidget {
  final ThemePresetPreference preset;
  final int itemCount;

  const CartoonGreetingBanner({
    super.key,
    required this.preset,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final scheme = Theme.of(context).colorScheme;

    final (title, subtitle) = switch (preset) {
      ThemePresetPreference.cinnamoroll => (
          '软绵绵云朵守护中',
          '今日也在安心保管 $itemCount 项重要秘密',
        ),
      ThemePresetPreference.strawberrySouffle => (
          '草莓舒芙蕾贴贴',
          '甜度与安全感双满分 · 已加密 $itemCount 项资产',
        ),
      ThemePresetPreference.blackberryKuromi => (
          '黑莓酷洛米巡逻中',
          '酷飒守护你的 $itemCount 份宝藏与关联',
        ),
      ThemePresetPreference.caramelPudding => (
          '焦糖布丁暖心屋',
          '稳稳收纳着 $itemCount 项日常重要记录',
        ),
      ThemePresetPreference.minimalDefault => ('', ''),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withValues(alpha: 0.14),
            secondary.withValues(alpha: 0.12),
          ],
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: primary.withValues(alpha: 0.28)),
        ),
      ),
      child: Row(
        children: [
          CartoonMascotBadge(preset: preset, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          CartoonCornerDoodle(preset: preset, size: 32),
        ],
      ),
    );
  }
}

/// Cute dotted divider with centered cartoon motif.
class CartoonSectionDivider extends StatelessWidget {
  final ThemePresetPreference preset;

  const CartoonSectionDivider({super.key, required this.preset});

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final icon = switch (preset) {
      ThemePresetPreference.cinnamoroll => Icons.cloud_rounded,
      ThemePresetPreference.strawberrySouffle => Icons.favorite_rounded,
      ThemePresetPreference.blackberryKuromi => Icons.auto_awesome_rounded,
      ThemePresetPreference.caramelPudding => Icons.star_rounded,
      ThemePresetPreference.minimalDefault => Icons.circle,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Divider(color: primary.withValues(alpha: 0.22), thickness: 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(icon, size: 15, color: secondary.withValues(alpha: 0.85)),
          ),
          Expanded(
            child: Divider(color: primary.withValues(alpha: 0.22), thickness: 1),
          ),
        ],
      ),
    );
  }
}

/// Speech-bubble style security tip card for ToolsScreen.
class CartoonSecurityTipBanner extends StatelessWidget {
  final ThemePresetPreference preset;

  const CartoonSecurityTipBanner({super.key, required this.preset});

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final scheme = Theme.of(context).colorScheme;

    final tip = switch (preset) {
      ThemePresetPreference.cinnamoroll =>
        '云朵小贴士：重要账号记得开启 2FA 两步验证，安全感像云朵一样满满的～',
      ThemePresetPreference.strawberrySouffle =>
        '草莓小贴士：定期更换弱密码和重复密码，甜美生活从安心防护开始！',
      ThemePresetPreference.blackberryKuromi =>
        '酷洛米提醒：高危密码和快到期的证件/密钥，我帮你盯紧啦！',
      ThemePresetPreference.caramelPudding =>
        '布丁小贴士：别忘了定时导出加密备份，双重保险更踏实哦～',
      ThemePresetPreference.minimalDefault => '',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: ShapeDecoration(
        color: primary.withValues(alpha: 0.11),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: secondary.withValues(alpha: 0.35)),
        ),
      ),
      child: Row(
        children: [
          CartoonMascotBadge(preset: preset, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tip,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact mascot banner for AssetEditorScreen (Add / Edit Asset).
class CartoonEditorBanner extends StatelessWidget {
  final ThemePresetPreference preset;
  final bool isEditing;

  const CartoonEditorBanner({
    super.key,
    required this.preset,
    required this.isEditing,
  });

  @override
  Widget build(BuildContext context) {
    if (!preset.isCartoon) return const SizedBox.shrink();
    final (primary, secondary) = _cartoonPalette(preset);
    final scheme = Theme.of(context).colorScheme;

    final (title, subtitle) = switch (preset) {
      ThemePresetPreference.cinnamoroll => (
          isEditing ? '整理云朵小档案' : '给新宝藏找个软绵绵的窝',
          '选个喜欢的分类和图标，云朵会替你牢牢记住～',
        ),
      ThemePresetPreference.strawberrySouffle => (
          isEditing ? '更新草莓甜心记录' : '添加一份新的草莓小秘密',
          '填好关键信息后，舒芙蕾会帮你加密收好！',
        ),
      ThemePresetPreference.blackberryKuromi => (
          isEditing ? '修改暗夜机密档案' : '录入新的酷洛米机密资产',
          '支持自定义参数与关联图谱，酷飒又安全！',
        ),
      ThemePresetPreference.caramelPudding => (
          isEditing ? '调整布丁收纳盒' : '往布丁收纳盒里添新成员',
          '重要凭证都会在本地端到端加密保存哦～',
        ),
      ThemePresetPreference.minimalDefault => ('', ''),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withValues(alpha: 0.13),
            secondary.withValues(alpha: 0.11),
          ],
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: primary.withValues(alpha: 0.26)),
        ),
      ),
      child: Row(
        children: [
          CartoonMascotBadge(preset: preset, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          CartoonCornerDoodle(preset: preset, size: 28),
        ],
      ),
    );
  }
}


