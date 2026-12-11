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
    final cy = h * 0.53;

    // Crisp minimalist white-pearl squircle
    final bgRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * 0.24),
    );
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(bgRect, bgPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.02).clamp(1.0, 2.0)
      ..color = const Color(0xFFE2E8F0);
    canvas.drawRRect(bgRect, borderPaint);

    // Clean geometric faceted prism mark (no messy neon clutter)
    final top = Offset(cx, cy - h * 0.29);
    final left = Offset(cx - w * 0.27, cy + h * 0.22);
    final right = Offset(cx + w * 0.27, cy + h * 0.22);
    final inner = Offset(cx, cy + h * 0.06);

    // Left facet — modern cobalt blue
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(left.dx, left.dy)
        ..lineTo(inner.dx, inner.dy)
        ..close(),
      Paint()..color = const Color(0xFF2563EB),
    );

    // Right facet — crisp sky cyan
    canvas.drawPath(
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(inner.dx, inner.dy)
        ..close(),
      Paint()..color = const Color(0xFF06B6D4),
    );

    // Bottom facet — soft slate indigo
    canvas.drawPath(
      Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..lineTo(inner.dx, inner.dy)
        ..close(),
      Paint()..color = const Color(0xFF1E3A8A),
    );

    // Subtle crisp inner highlight line
    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.018).clamp(1.0, 2.0)
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.72);
    canvas.drawLine(top, inner, highlight);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
