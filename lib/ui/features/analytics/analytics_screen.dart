// Gene - Dec, 25, 2026: Milestone 6 Executive Analytics & Valuation dashboard with custom Neumorphic charts and PDF/CSV exports
import 'package:flutter/services.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/services/report_export_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 30, 2026: import Milestone 11 InventoryIntelligenceCard
import 'package:genexync/ui/features/analytics/widgets/inventory_intelligence_card.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/charts/genexync_bar_chart.dart';
import 'package:genexync/ui/widgets/charts/genexync_donut_chart.dart';
import 'package:genexync/ui/widgets/charts/genexync_trend_chart.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/kpi_card.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: wire go_router drill-down from analytics top SKUs
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:signals_flutter/signals_flutter.dart';

class AnalyticsScreen extends StatefulWidget {
  // Gene - Dec, 30, 2026: support parameterized days, tab, and nodeId deep-link hydration
  const AnalyticsScreen({
    super.key,
    required this.workspace,
    this.initialDays,
    this.initialTab,
    this.initialNodeId,
  });

  final ActiveWorkspace workspace;
  final int? initialDays;
  final String? initialTab;
  final String? initialNodeId;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String? _nodeFilterId;
  bool _highlightIntelligence = false;
  final GlobalKey _intelligenceKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _applyRouteParams(isInit: true);
  }

  @override
  void didUpdateWidget(covariant AnalyticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDays != widget.initialDays ||
        oldWidget.initialTab != widget.initialTab ||
        oldWidget.initialNodeId != widget.initialNodeId) {
      _applyRouteParams(isInit: false);
    }
  }

  void _applyRouteParams({required bool isInit}) {
    final days = widget.initialDays;
    final tab = widget.initialTab?.trim().toLowerCase();
    final nodeId = widget.initialNodeId?.trim();
    final store = widget.workspace.analyticsStore;

    if (days != null && const {7, 14, 30, 90}.contains(days)) {
      store.periodDays.value = days;
    }

    final nextNode = (nodeId != null && nodeId.isNotEmpty) ? nodeId : null;
    final nextIntel = tab == 'intelligence';

    if (isInit) {
      _nodeFilterId = nextNode;
      _highlightIntelligence = nextIntel;
    } else {
      setState(() {
        _nodeFilterId = nextNode;
        _highlightIntelligence = nextIntel;
      });
    }

    store.refresh(nodeId: nextNode);

    if (nextIntel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _intelligenceKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 220),
          );
        }
      });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Color _parseHexColor(String hex, Color fallback) {
    final clean = hex.replaceAll('#', '').trim();
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return fallback;
    if (clean.length == 6) return Color(0xFF000000 | value);
    if (clean.length == 8) return Color(value);
    return fallback;
  }

  Future<void> _exportExecutivePdf() async {
    final ws = widget.workspace;
    final store = ws.analyticsStore;
    final val = store.valuation.value;
    final sales = store.salesReport.value;
    final shrink = store.shrinkage.value;
    if (val == null || sales == null || shrink == null) {
      _showSnack('Analytics data is still loading.');
      return;
    }
    final bytes = await ReportExportService.buildExecutiveReportPdf(
      orgName: ws.org.name,
      currencySymbol: ws.settingsStore.currencySymbol.value,
      periodDays: store.periodDays.value,
      valuation: val,
      sales: sales,
      topProducts: store.topProducts.value,
      shrinkage: shrink,
    );
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  Future<void> _copyValuationCsv() async {
    final ws = widget.workspace;
    final val = ws.analyticsStore.valuation.value;
    if (val == null) return;
    final csv = ReportExportService.exportValuationCsv(
      val,
      currencySymbol: ws.settingsStore.currencySymbol.value,
    );
    await Clipboard.setData(ClipboardData(text: csv));
    _showSnack('Valuation CSV copied to clipboard.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final ws = widget.workspace;
    final store = ws.analyticsStore;

    return SignalBuilder(
      builder: (context) {
        final period = store.periodDays.value;
        final loading = store.isLoading.value;
        final error = store.errorMessage.value;
        final val = store.valuation.value;
        final sales = store.salesReport.value;
        final topProducts = store.topProducts.value;
        final shrink = store.shrinkage.value;
        final sym = ws.settingsStore.currencySymbol.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NeumorphicSurface(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Analytics & Stock Valuation',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        Text(
                          'Moving weighted-average valuation, COGS gross margin, node revenue, and shrinkage.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Gene - Dec, 30, 2026: indicate when analytics data is computed from local Drift tables
                        if (store.isOfflineSnapshot.value)
                          GenexyncStatusBadge(
                            label: 'Local Snapshot (Offline)',
                            color: statusColors.warning,
                          ),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 7, label: Text('7d')),
                            ButtonSegment(value: 14, label: Text('14d')),
                            ButtonSegment(value: 30, label: Text('30d')),
                            ButtonSegment(value: 90, label: Text('90d')),
                          ],
                          selected: {period},
                          onSelectionChanged: (sel) {
                            store.periodDays.value = sel.first;
                            store.refresh(nodeId: _nodeFilterId);
                          },
                        ),
                        if (_nodeFilterId != null)
                          InputChip(
                            label: Text(
                              'Node: ${ws.nodeTreeStore.physicalNodes.value.where((n) => n.id == _nodeFilterId).firstOrNull?.name ?? _nodeFilterId}',
                            ),
                            onDeleted: () {
                              setState(() => _nodeFilterId = null);
                              store.refresh();
                            },
                          ),
                        OutlinedButton.icon(
                          key: const ValueKey('analytics-copy-csv'),
                          onPressed: val == null ? null : _copyValuationCsv,
                          icon: const Icon(
                            Icons.table_chart_outlined,
                            size: 16,
                          ),
                          label: const Text('CSV'),
                        ),
                        FilledButton.icon(
                          key: const ValueKey('analytics-export-pdf'),
                          onPressed: (val == null || sales == null)
                              ? null
                              : _exportExecutivePdf,
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 16,
                          ),
                          label: const Text('Executive PDF'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Analytics load failed: $error',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: statusColors.critical,
                    ),
                  ),
                ),
              if (loading && val == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                // Executive KPI Row
                LayoutBuilder(
                  builder: (context, constraints) {
                    final kpis = [
                      KpiCard(
                        label: 'Stock Value (Cost)',
                        value: GxFormatters.formatMinor(
                          val?.totalCostValueMinor ?? 0,
                          symbol: sym,
                        ),
                        subtitle: '${val?.totalUnitsBase ?? 0} base units',
                        icon: Icons.account_balance_wallet_outlined,
                        accentColor: scheme.primary,
                      ),
                      KpiCard(
                        label: 'Revenue (${period}d)',
                        value: GxFormatters.formatMinor(
                          sales?.revenueMinor ?? 0,
                          symbol: sym,
                        ),
                        subtitle: '${sales?.orderCount ?? 0} orders',
                        icon: Icons.trending_up_rounded,
                        accentColor: statusColors.synced,
                      ),
                      KpiCard(
                        label: 'Gross Profit',
                        value: GxFormatters.formatMinor(
                          sales?.grossProfitMinor ?? 0,
                          symbol: sym,
                        ),
                        subtitle:
                            '${((sales?.grossMarginBps ?? 0) / 100).toStringAsFixed(1)}% margin',
                        icon: Icons.percent_rounded,
                        accentColor: statusColors.synced,
                      ),
                      KpiCard(
                        label: 'Shrinkage (${period}d)',
                        value: GxFormatters.formatMinor(
                          shrink?.lostCostMinor ?? 0,
                          symbol: sym,
                        ),
                        subtitle:
                            '${shrink?.lostUnitsBase ?? 0} lost base units',
                        icon: Icons.warning_amber_rounded,
                        accentColor: (shrink?.lostUnitsBase ?? 0) > 0
                            ? statusColors.critical
                            : statusColors.synced,
                      ),
                    ];

                    if (constraints.maxWidth >= 820) {
                      return Row(
                        children: [
                          for (var i = 0; i < kpis.length; i++) ...[
                            Expanded(child: kpis[i]),
                            if (i != kpis.length - 1) const SizedBox(width: 12),
                          ],
                        ],
                      );
                    }
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final k in kpis)
                          SizedBox(
                            width: constraints.maxWidth >= 520
                                ? (constraints.maxWidth - 12) / 2
                                : constraints.maxWidth,
                            child: k,
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                // Revenue & Gross Profit Trend Chart
                NeumorphicSurface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Revenue & Gross Profit Trend',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GenexyncTrendChart(
                        points: sales?.daily ?? const [],
                        currencySymbol: sym,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Donut (Category Valuation) + Bars (Node Sales & Tender Mix)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final donutCard = NeumorphicSurface(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Inventory Value by Category',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GenexyncDonutChart(
                            centerTitle: 'Cost Value',
                            centerValue: GxFormatters.formatMinor(
                              val?.totalCostValueMinor ?? 0,
                              symbol: sym,
                            ),
                            slices: [
                              for (final c in val?.byCategory ?? const [])
                                DonutSliceDatum(
                                  label: c.categoryName,
                                  value: c.totalValueMinor,
                                  valueText: GxFormatters.formatMinor(
                                    c.totalValueMinor,
                                    symbol: sym,
                                  ),
                                  color: _parseHexColor(
                                    c.colorHex,
                                    scheme.primary,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );

                    final tenderCard = NeumorphicSurface(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Sales by Location & Tender Mix',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 12),
                          GenexyncBarChart(
                            emptyMessage: 'No branch sales yet.',
                            items: [
                              for (final n in sales?.byNode ?? const [])
                                BarChartDatum(
                                  label: n.nodeName,
                                  subtitle: '${n.orderCount} orders',
                                  value: n.revenueMinor,
                                  valueText: GxFormatters.formatMinor(
                                    n.revenueMinor,
                                    symbol: sym,
                                  ),
                                ),
                            ],
                          ),
                          if ((sales?.byPaymentMethod.isNotEmpty ?? false)) ...[
                            const Divider(height: 18),
                            GenexyncBarChart(
                              items: [
                                for (final e in sales!.byPaymentMethod.entries)
                                  BarChartDatum(
                                    label: PosPaymentMethod.fromWire(e.key)
                                        .label,
                                    value: e.value,
                                    valueText: GxFormatters.formatMinor(
                                      e.value,
                                      symbol: sym,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );

                    if (constraints.maxWidth >= 860) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: donutCard),
                          const SizedBox(width: 16),
                          Expanded(child: tenderCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        donutCard,
                        const SizedBox(height: 16),
                        tenderCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                // Top Performing SKUs Leaderboard
                NeumorphicSurface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Top SKUs by Gross Margin & Revenue',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (topProducts.isEmpty)
                        Text(
                          'No completed SKU sales in this period.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        for (final p in topProducts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: NeumorphicSurface(
                              recessed: true,
                              borderRadius: AppTheme.controlRadius,
                              padding: EdgeInsets.zero,
                              child: InkWell(
                                key: ValueKey('analytics-top-sku-${p.sku}'),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.controlRadius,
                                ),
                                onTap: () => GoRouter.maybeOf(context)?.go(
                                  '/catalog?tab=products&sku=${Uri.encodeComponent(p.sku)}',
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 10,
                                    runSpacing: 6,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${p.productName} (${p.sku})',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            '${p.unitsSoldBase} base units sold · COGS ${GxFormatters.formatMinor(p.cogsMinor, symbol: sym)}',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Wrap(
                                        spacing: 8,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            GxFormatters.formatMinor(
                                              p.revenueMinor,
                                              symbol: sym,
                                            ),
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                          GenexyncStatusBadge(
                                            label:
                                                '${(p.marginBps / 100).toStringAsFixed(1)}% GM',
                                            color: p.marginBps >= 3000
                                                ? statusColors.synced
                                                : statusColors.warning,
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
                ),
                const SizedBox(height: 16),
                // Gene - Dec, 30, 2026: Milestone 11 ABC Pareto & Stockout Forecast card
                KeyedSubtree(
                  key: _intelligenceKey,
                  child: InventoryIntelligenceCard(
                    metrics: store.intelligenceMetrics.value,
                    currencySymbol: sym,
                    isHighlighted: _highlightIntelligence,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
