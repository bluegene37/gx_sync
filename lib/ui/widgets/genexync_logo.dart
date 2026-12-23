import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Geometric genexync logo mark matching the brand icon tile.
class GenexyncLogo extends StatelessWidget {
  // Gene - Dec, 23, 2026: hide decorative logo from screen readers unless a label is supplied
  const GenexyncLogo({
    super.key,
    this.size = 40,
    this.borderRadius,
    this.semanticLabel,
  });

  final double size;
  final double? borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GenexyncLogoPainter(
          borderRadius: borderRadius ?? size * 0.22,
        ),
      ),
    );
    if (semanticLabel == null) {
      return ExcludeSemantics(child: mark);
    }
    return Semantics(image: true, label: semanticLabel, child: mark);
  }
}

// Gene - Dec, 20, 2026: draw isometric cube, G-sync arc, chevron, and pulse node to match the updated SVG mark
class _GenexyncLogoPainter extends CustomPainter {
  const _GenexyncLogoPainter({required this.borderRadius});

  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(borderRadius));
    final s = math.min(size.width, size.height) / 1024.0;
    final center = Offset(size.width / 2.0, size.height / 2.0);
    Offset pt(double x, double y) =>
        Offset(center.dx + (x - 512.0) * s, center.dy + (y - 512.0) * s);

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: [0.0, 0.55, 1.0],
        colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    // Subtle top-left sheen matching the SVG radial glow.
    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF60A5FA).withValues(alpha: 0.22),
              const Color(0xFF60A5FA).withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: pt(240.0, 200.0), radius: 580.0 * s),
          );
    canvas.drawRRect(rrect, glowPaint);

    // Inner rim highlight inset half a stroke from the tile edge.
    final rimStroke = 10.0 * s;
    final rimInset = 5.0 * s;
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimStroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(rimInset),
        Radius.circular(math.max(0.0, borderRadius - rimInset)),
      ),
      rimPaint,
    );

    // Faceted isometric inventory cube; stroke each face in its own color to round corners cleanly.
    void drawFace(List<Offset> corners, Color color) {
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12.0 * s
          ..strokeJoin = StrokeJoin.round,
      );
    }

    drawFace([
      pt(512.00, 341.00),
      pt(647.10, 419.00),
      pt(512.00, 497.00),
      pt(376.90, 419.00),
    ], const Color(0xFFFFFFFF));
    drawFace([
      pt(499.01, 519.50),
      pt(363.91, 441.50),
      pt(363.91, 597.50),
      pt(499.01, 675.50),
    ], const Color(0xFFDBEAFE));
    drawFace([
      pt(524.99, 519.50),
      pt(660.09, 441.50),
      pt(660.09, 597.50),
      pt(524.99, 675.50),
    ], const Color(0xFF93C5FD));

    // G-shaped sync arc with inward crossbar.
    final arcPath = Path()
      ..moveTo(pt(752.0, 512.0).dx, pt(752.0, 512.0).dy)
      ..lineTo(pt(832.0, 512.0).dx, pt(832.0, 512.0).dy)
      ..arcTo(
        Rect.fromCircle(center: center, radius: 320.0 * s),
        0.0,
        288.0 * math.pi / 180.0,
        false,
      );
    canvas.drawPath(
      arcPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 72.0 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Directional chevron at the 288 deg arc tip.
    final chevronPath = Path()
      ..moveTo(pt(589.53, 143.94).dx, pt(589.53, 143.94).dy)
      ..lineTo(pt(633.71, 215.08).dx, pt(633.71, 215.08).dy)
      ..lineTo(pt(556.15, 246.66).dx, pt(556.15, 246.66).dy);
    canvas.drawPath(
      chevronPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 56.0 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Live-sync emerald pulse node and outer halo.
    final nodeCenter = pt(783.38, 342.43);
    canvas.drawCircle(
      nodeCenter,
      76.0 * s,
      Paint()
        ..color = const Color(0xFF34D399).withValues(alpha: 0.24)
        ..style = PaintingStyle.fill,
    );
    final nodeRect = Rect.fromCircle(center: nodeCenter, radius: 48.0 * s);
    canvas.drawCircle(
      nodeCenter,
      48.0 * s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.5, 1.0],
          colors: [Color(0xFF6EE7B7), Color(0xFF34D399), Color(0xFF10B981)],
        ).createShader(nodeRect)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _GenexyncLogoPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}

// class _GenexyncLogoPainter extends CustomPainter {
//   const _GenexyncLogoPainter({required this.borderRadius});
//
//   final double borderRadius;
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     final rect = Offset.zero & size;
//     final bgPaint = Paint()
//       ..shader = const LinearGradient(
//         begin: Alignment.topLeft,
//         end: Alignment.bottomRight,
//         colors: [
//           Color(0xFF2563EB),
//           Color(0xFF1E40AF),
//         ],
//       ).createShader(rect);
//
//     canvas.drawRRect(
//       RRect.fromRectAndRadius(rect, Radius.circular(borderRadius)),
//       bgPaint,
//     );
//
//     final s = math.min(size.width, size.height) / 1024.0;
//     final center = Offset(size.width / 2.0, size.height / 2.0);
//     final radius = 256.0 * s;
//
//     final strokePaint = Paint()
//       ..color = Colors.white
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = 92.0 * s
//       ..strokeCap = StrokeCap.round;
//
//     canvas.drawArc(
//       Rect.fromCircle(center: center, radius: radius),
//       0.0,
//       285.0 * math.pi / 180.0,
//       false,
//       strokePaint,
//     );
//     canvas.drawLine(
//       center,
//       Offset(center.dx + radius, center.dy),
//       strokePaint,
//     );
//
//     final dotPaint = Paint()
//       ..color = const Color(0xFF34D399)
//       ..style = PaintingStyle.fill;
//     canvas.drawCircle(
//       Offset(
//         center.dx + (715.10 - 512.0) * s,
//         center.dy + (356.16 - 512.0) * s,
//       ),
//       54.0 * s,
//       dotPaint,
//     );
//   }
//
//   @override
//   bool shouldRepaint(covariant _GenexyncLogoPainter oldDelegate) =>
//       oldDelegate.borderRadius != borderRadius;
// }
