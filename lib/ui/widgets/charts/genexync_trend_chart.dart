// Gene - Dec, 25, 2026: pure-Flutter CustomPainter revenue & gross profit trend chart for Neumorphic Analytics
import 'dart:math' as math;

import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:material_ui/material_ui.dart';

class GenexyncTrendChart extends StatelessWidget {
  const GenexyncTrendChart({
    super.key,
    required this.points,
    required this.currencySymbol,
    this.height = 200,
  });

  final List<DailySalesPoint> points;
  final String currencySymbol;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No sales data recorded in this period yet.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final maxVal = points.fold<int>(
      1,
      (m, p) => math.max(m, math.max(p.revenueMinor, p.grossProfitMinor)),
    );

    return Semantics(
      label:
          'Revenue and gross profit trend across ${points.length} day(s). Peak daily revenue ${GxFormatters.formatMinor(maxVal, symbol: currencySymbol)}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _legendDot(context, scheme.primary, 'Revenue'),
              _legendDot(context, statusColors.synced, 'Gross Profit'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: height,
            child: CustomPaint(
              painter: _TrendPainter(
                points: points,
                maxVal: maxVal,
                revenueColor: scheme.primary,
                profitColor: statusColors.synced,
                gridColor: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                points.first.day.substring(5),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (points.length > 2)
                Text(
                  points[points.length ~/ 2].day.substring(5),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              Text(
                points.last.day.substring(5),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.maxVal,
    required this.revenueColor,
    required this.profitColor,
    required this.gridColor,
  });

  final List<DailySalesPoint> points;
  final int maxVal;
  final Color revenueColor;
  final Color profitColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || points.isEmpty) return;

    const topPad = 10.0;
    const bottomPad = 10.0;
    final chartH = math.max(1.0, size.height - topPad - bottomPad);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartH * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    Offset pointAt(int idx, int val) {
      final x = points.length == 1
          ? size.width / 2
          : (idx / (points.length - 1)) * size.width;
      final norm = (val / maxVal).clamp(0.0, 1.0);
      final y = topPad + chartH * (1.0 - norm);
      return Offset(x, y);
    }

    final revOffsets = [
      for (var i = 0; i < points.length; i++)
        pointAt(i, points[i].revenueMinor),
    ];
    final profitOffsets = [
      for (var i = 0; i < points.length; i++)
        pointAt(i, math.max(0, points[i].grossProfitMinor)),
    ];

    void drawSeries(List<Offset> pts, Color color, {bool fillArea = false}) {
      if (pts.isEmpty) return;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      if (fillArea && pts.length > 1) {
        final area = Path.from(path)
          ..lineTo(pts.last.dx, topPad + chartH)
          ..lineTo(pts.first.dx, topPad + chartH)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.24),
                color.withValues(alpha: 0.02),
              ],
            ).createShader(Rect.fromLTWH(0, topPad, size.width, chartH)),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      final dotPaint = Paint()..color = color;
      for (final o in pts) {
        canvas.drawCircle(o, 3.5, dotPaint);
      }
    }

    drawSeries(revOffsets, revenueColor, fillArea: true);
    drawSeries(profitOffsets, profitColor);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.maxVal != maxVal ||
        oldDelegate.revenueColor != revenueColor;
  }
}
