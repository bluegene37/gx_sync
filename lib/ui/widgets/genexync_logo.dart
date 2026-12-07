import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Geometric genexync logo mark matching the brand icon tile.
class GenexyncLogo extends StatelessWidget {
  const GenexyncLogo({
    super.key,
    this.size = 40,
    this.borderRadius,
  });

  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GenexyncLogoPainter(
          borderRadius: borderRadius ?? size * 0.22,
        ),
      ),
    );
  }
}

class _GenexyncLogoPainter extends CustomPainter {
  const _GenexyncLogoPainter({required this.borderRadius});

  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF2563EB),
          Color(0xFF1E40AF),
        ],
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)),
      bgPaint,
    );

    final s = math.min(size.width, size.height) / 1024.0;
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final radius = 256.0 * s;

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 92.0 * s
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0.0,
      285.0 * math.pi / 180.0,
      false,
      strokePaint,
    );
    canvas.drawLine(
      center,
      Offset(center.dx + radius, center.dy),
      strokePaint,
    );

    final dotPaint = Paint()
      ..color = const Color(0xFF34D399)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(
        center.dx + (715.10 - 512.0) * s,
        center.dy + (356.16 - 512.0) * s,
      ),
      54.0 * s,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GenexyncLogoPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}
