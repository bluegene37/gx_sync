// Gene - Dec, 30, 2026: Milestone 11 Inventory Intelligence card with ABC Pareto filters, velocity, stockout horizon, and CSV export
import 'package:flutter/services.dart';
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/services/report_export_service.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: wire go_router drill-down from intelligence SKU rows
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class InventoryIntelligenceCard extends StatefulWidget {
  const InventoryIntelligenceCard({
    super.key,
    required this.metrics,
    required this.currencySymbol,
    this.isHighlighted = false,
  });

  final List<SkuIntelligenceMetric> metrics;
  final String currencySymbol;
  final bool isHighlighted;

  @override
  State<InventoryIntelligenceCard> createState() =>
      _InventoryIntelligenceCardState();
}

class _InventoryIntelligenceCardState extends State<InventoryIntelligenceCard> {
  String _filter = 'ALL'; // ALL, A, B, C, DEAD

  Future<void> _copyCsv(List<SkuIntelligenceMetric> filtered) async {
    final csv = ReportExportService.exportIntelligenceCsv(
      filtered,
      currencySymbol: widget.currencySymbol,
    );
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Intelligence CSV copied to clipboard.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final all = widget.metrics;

    final countA = all.where((m) => m.abcClass == AbcClass.a).length;
    final countB = all.where((m) => m.abcClass == AbcClass.b).length;
    final countC = all.where((m) => m.abcClass == AbcClass.c).length;
    final countDead = all.where((m) => m.isDeadStock).length;

    final filtered = all.where((m) {
      return switch (_filter) {
        'A' => m.abcClass == AbcClass.a,
        'B' => m.abcClass == AbcClass.b,
        'C' => m.abcClass == AbcClass.c,
        'DEAD' => m.isDeadStock,
        _ => true,
      };
    }).toList();

    return NeumorphicSurface(
      key: const ValueKey('inventory-intelligence-card'),
      borderColor: widget.isHighlighted ? scheme.primary : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Inventory Intelligence · ABC Pareto & Stockout Forecast',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    'Gross-profit Pareto classification (A <= 80%, B <= 95%, C tail), daily velocity, and days of supply.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                key: const ValueKey('intelligence-copy-csv-btn'),
                onPressed: filtered.isEmpty ? null : () => _copyCsv(filtered),
                icon: const Icon(Icons.table_chart_outlined, size: 16),
                label: const Text('Intelligence CSV'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                key: const ValueKey('abc-filter-ALL'),
                label: Text('All (${all.length})'),
                selected: _filter == 'ALL',
                onSelected: (_) => setState(() => _filter = 'ALL'),
              ),
              FilterChip(
                key: const ValueKey('abc-filter-A'),
                label: Text('Class A ($countA)'),
                selected: _filter == 'A',
                onSelected: (_) => setState(() => _filter = 'A'),
              ),
              FilterChip(
                key: const ValueKey('abc-filter-B'),
                label: Text('Class B ($countB)'),
                selected: _filter == 'B',
                onSelected: (_) => setState(() => _filter = 'B'),
              ),
              FilterChip(
                key: const ValueKey('abc-filter-C'),
                label: Text('Class C ($countC)'),
                selected: _filter == 'C',
                onSelected: (_) => setState(() => _filter = 'C'),
              ),
              FilterChip(
                key: const ValueKey('abc-filter-DEAD'),
                label: Text('Dead Stock ($countDead)'),
                selected: _filter == 'DEAD',
                onSelected: (_) => setState(() => _filter = 'DEAD'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            Text(
              'No SKUs match the selected intelligence filter.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (final m in filtered.take(25))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NeumorphicSurface(
                  recessed: true,
                  borderRadius: AppTheme.controlRadius,
                  padding: EdgeInsets.zero,
                  child: InkWell(
                    key: ValueKey('intelligence-sku-${m.sku}'),
                    borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                    onTap: () => GoRouter.maybeOf(context)?.go(
                      '/catalog?tab=products&sku=${Uri.encodeComponent(m.sku)}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m.productName} (${m.sku})',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'On hand: ${m.onHandBase} ${m.baseUom} · Sold: ${m.soldBase} · Velocity: ${(m.dailyVelocityMilli / 1000).toStringAsFixed(2)}/day · Cum GP: ${(m.cumulativeProfitBps / 100).toStringAsFixed(1)}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                GxFormatters.formatMinor(
                                  m.grossProfitMinor,
                                  symbol: widget.currencySymbol,
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              GenexyncStatusBadge(
                                label: 'Class ${m.abcClass.wire}',
                                color: m.abcClass == AbcClass.a
                                    ? statusColors.synced
                                    : (m.abcClass == AbcClass.b
                                          ? scheme.primary
                                          : statusColors.warning),
                              ),
                              if (m.isDeadStock)
                                GenexyncStatusBadge(
                                  label: 'Dead Stock',
                                  color: statusColors.critical,
                                )
                              else
                                GenexyncStatusBadge(
                                  label: m.daysOfSupply == null
                                      ? '--'
                                      : '${m.daysOfSupply}d cover',
                                  color: (m.daysOfSupply ?? 999) <= 7
                                      ? statusColors.critical
                                      : statusColors.synced,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
