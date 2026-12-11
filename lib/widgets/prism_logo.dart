import 'package:material_ui/material_ui.dart';

class PrismLogo extends StatelessWidget {
  final double size;

  const PrismLogo({
    super.key,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PrismLogoPainter(),
      ),
    );
  }
}

class _PrismLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.52;

    // Background badge
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * 0.24),
    );
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF141B2B), Color(0xFF0B0E14)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(bgRect, bgPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.025).clamp(1.0, 2.5)
      ..color = const Color(0xFF334155);
    canvas.drawRRect(bgRect, borderPaint);

    // Subtle spectral glow
    final glowPaint = Paint()
      ..color = const Color(0xFF22D3EE).withValues(alpha: 0.16)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.14);
    canvas.drawCircle(Offset(cx, cy), w * 0.24, glowPaint);

    // Prism vertices
    final top = Offset(cx, cy - h * 0.28);
    final left = Offset(cx - w * 0.28, cy + h * 0.22);
    final right = Offset(cx + w * 0.28, cy + h * 0.22);
    final centerLow = Offset(cx, cy + h * 0.08);

    // Left facet
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(centerLow.dx, centerLow.dy)
        ..close(),
      Paint()..color = const Color(0xFF6366F1).withValues(alpha: 0.88),
    );

    // Right facet
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(centerLow.dx, centerLow.dy)
        ..close(),
      Paint()..color = const Color(0xFF22D3EE).withValues(alpha: 0.88),
    );

    // Bottom facet
    canvas.drawPath(
      Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(centerLow.dx, centerLow.dy)
        ..close(),
      Paint()..color = const Color(0xFF28355E),
    );

    // Incoming beam
    final beamStroke = (w * 0.032).clamp(1.2, 3.0);
    canvas.drawLine(
      Offset(w * 0.09, cy + h * 0.04),
      Offset(cx - w * 0.12, cy - h * 0.02),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = beamStroke
        ..strokeCap = StrokeCap.round,
    );

    // Refracted rays
    final rayColors = [
      const Color(0xFF22D3EE),
      const Color(0xFF818CF8),
      const Color(0xFFF472B6),
    ];
    final rayOffsets = [-0.10, 0.0, 0.10];
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(cx + w * 0.12, cy - h * 0.01),
        Offset(w * 0.91, cy + h * rayOffsets[i]),
        Paint()
          ..color = rayColors[i].withValues(alpha: 0.9)
          ..strokeWidth = beamStroke * 0.9
          ..strokeCap = StrokeCap.round,
      );
    }

    // Crisp outer edges
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.024).clamp(1.0, 2.2)
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.88);
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(left.dx, left.dy)
        ..close(),
      edgePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
