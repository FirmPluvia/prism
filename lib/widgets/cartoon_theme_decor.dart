import 'package:material_ui/material_ui.dart';

import '../core/constants/app_theme.dart';
import '../core/storage/vault_storage.dart';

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
    final (primary, secondary) = switch (preset) {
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
        // Floppy cloud ears
        canvas.save();
        canvas.translate(cx - w * 0.25, cy - h * 0.04);
        canvas.rotate(0.45);
        final leftEar = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w * 0.20, height: h * 0.34),
          Radius.circular(w * 0.10),
        );
        canvas.drawRRect(leftEar, earPaint);
        canvas.drawRRect(leftEar, strokePaint);
        canvas.restore();

        canvas.save();
        canvas.translate(cx + w * 0.25, cy - h * 0.04);
        canvas.rotate(-0.45);
        final rightEar = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w * 0.20, height: h * 0.34),
          Radius.circular(w * 0.10),
        );
        canvas.drawRRect(rightEar, earPaint);
        canvas.drawRRect(rightEar, strokePaint);
        canvas.restore();
        break;

      case ThemePresetPreference.strawberrySouffle:
        // Upright soft bunny ears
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
        // Pointed cheeky ears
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
        // Floppy puppy ears + caramel beret on top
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

    // Main round face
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

    // Caramel beret for pudding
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
    }

    // Eyes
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

    // Cheeks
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

    // Tiny smile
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
    final (primary, secondary) = switch (preset) {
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
    final alpha = isDark ? 0.08 : 0.12;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary.withValues(alpha: alpha),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: -45,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secondary.withValues(alpha: alpha),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
