// Gene - Dec, 25, 2026: pure-Flutter horizontal bar chart for node sales and tender mix breakdowns
import 'dart:math' as math;

import 'package:genexync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class BarChartDatum {
  const BarChartDatum({
    required this.label,
    required this.value,
    required this.valueText,
    this.subtitle,
    this.color,
  });

  final String label;
  final int value;
  final String valueText;
  final String? subtitle;
  final Color? color;
}

class GenexyncBarChart extends StatelessWidget {
  const GenexyncBarChart({
    super.key,
    required this.items,
    this.emptyMessage = 'No data available.',
  });

  final List<BarChartDatum> items;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          emptyMessage,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final maxVal = items.fold<int>(1, (m, i) => math.max(m, i.value));
    final palette = [
      scheme.primary,
      statusColors.synced,
      statusColors.warning,
      scheme.tertiary,
      scheme.secondary,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var idx = 0; idx < items.length; idx++)
          Builder(
            builder: (context) {
              final item = items[idx];
              final ratio = (item.value / maxVal).clamp(0.0, 1.0);
              final barColor = item.color ?? palette[idx % palette.length];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.subtitle == null
                                ? item.label
                                : '${item.label} · ${item.subtitle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.valueText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        height: 8,
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: 0.65,
                        ),
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: ratio,
                          child: Container(
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
