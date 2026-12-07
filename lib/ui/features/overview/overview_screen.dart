import 'package:collection/collection.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/kpi_card.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/formatters.dart';
// import 'package:gx_sync/ui/widgets/kpi_card.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  bool _includeSubtreeRollup = true;

  IconData _iconForNodeType(StockNodeType type) => switch (type) {
        StockNodeType.warehouse => Icons.warehouse_outlined,
        StockNodeType.subWarehouse => Icons.store_mall_directory_outlined,
        StockNodeType.location => Icons.storefront_outlined,
        StockNodeType.department => Icons.grid_view_outlined,
        StockNodeType.posStation => Icons.point_of_sale_outlined,
        _ => Icons.inventory_2_outlined,
      };

  // Gene - Dec, 6, 2026: use TextFormField + onChanged in modal dialog to avoid disposing controller during pop animation
  Future<void> _showResolveDialog(
    StockDiscrepancy discrepancy,
    String nodeName,
    String productName,
  ) async {
    var noteText = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resolve Stock Discrepancy'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${GxFormatters.discrepancyTypeLabel(discrepancy.discrepancyType)} at $nodeName',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '$productName · Variance: ${discrepancy.varianceBase}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextFormField(
                maxLines: 3,
                onChanged: (v) => noteText = v,
                decoration: const InputDecoration(
                  labelText: 'Resolution Note',
                  hintText: 'Recounted shelf and posted stock adjustment',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );

    final note = noteText.trim();
    if (confirmed != true) return;

    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.resolveDiscrepancy(
          orgId: widget.workspace.org.id,
          discrepancyId: discrepancy.id,
          resolutionNote: note.isEmpty ? 'Reviewed and resolved' : note,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Discrepancy marked resolved.')),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to resolve: $err')),
      );
    }
  }

  List<Widget> _buildTreeItems({
    required BuildContext context,
    required List<StockNode> roots,
    required Map<String, List<StockNode>> childrenMap,
    required List<PosTerminal> terminals,
    required String? selectedNodeId,
    required String? activeTerminalId,
    int depth = 0,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final widgets = <Widget>[];

    for (final node in roots) {
      final isSelected =
          activeTerminalId == null && selectedNodeId == node.id;
      final attachedPos =
          terminals.where((t) => t.locationNodeId == node.id).toList();

      widgets.add(
        Padding(
          padding: EdgeInsets.only(left: depth * 16.0, bottom: 6),
          child: NeumorphicSurface(
            recessed: isSelected,
            borderRadius: AppTheme.controlRadius,
            borderColor: isSelected ? scheme.primary : null,
            padding: EdgeInsets.zero,
            child: ListTile(
              dense: true,
              leading: Icon(
                _iconForNodeType(node.nodeType),
                size: 18,
                color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              title: Text(
                node.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              subtitle: Text(
                '${GxFormatters.nodeTypeLabel(node.nodeType)} · ${node.code}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              onTap: () => widget.workspace.nodeTreeStore.selectNode(node.id),
            ),
          ),
        ),
      );

      for (final pos in attachedPos) {
        final posSelected = activeTerminalId == pos.id;
        widgets.add(
          Padding(
            padding: EdgeInsets.only(left: (depth + 1) * 16.0, bottom: 6),
            child: NeumorphicSurface(
              recessed: posSelected,
              borderRadius: AppTheme.controlRadius,
              borderColor: posSelected ? scheme.primary : null,
              padding: EdgeInsets.zero,
              child: ListTile(
                dense: true,
                leading: Icon(
                  Icons.point_of_sale_outlined,
                  size: 17,
                  color: posSelected ? scheme.primary : statusColors.synced,
                ),
                title: Text(
                  '${pos.code} · ${pos.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight:
                        posSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                trailing: GenexyncStatusBadge(
                  label: pos.usesSharedPool ? 'Shared' : 'Dedicated',
                  color: pos.usesSharedPool
                      ? scheme.primary
                      : statusColors.warning,
                ),
                // trailing: GxStatusBadge(
                //   label: pos.usesSharedPool ? 'Shared' : 'Dedicated',
                //   color: pos.usesSharedPool
                //       ? scheme.primary
                //       : statusColors.warning,
                // ),
                onTap: () =>
                    widget.workspace.nodeTreeStore.selectTerminal(pos.id),
              ),
            ),
          ),
        );
      }

      final children = childrenMap[node.id] ?? const <StockNode>[];
      if (children.isNotEmpty) {
        widgets.addAll(
          _buildTreeItems(
            context: context,
            roots: children,
            childrenMap: childrenMap,
            terminals: terminals,
            selectedNodeId: selectedNodeId,
            activeTerminalId: activeTerminalId,
            depth: depth + 1,
          ),
        );
      }
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    return SignalBuilder(
      builder: (context) {
        final physicalNodes = ws.nodeTreeStore.physicalNodes.value;
        final rootNodes = ws.nodeTreeStore.rootNodes.value;
        final childrenMap = ws.nodeTreeStore.childrenByParent.value;
        final terminals = ws.nodeTreeStore.terminals.value;
        final selectedNodeId = ws.nodeTreeStore.selectedNodeId.value;
        final activeTerminal = ws.nodeTreeStore.activeTerminal.value;
        final activeStockNodeId = ws.nodeTreeStore.activeStockNodeId.value;
        final products = ws.catalogStore.products.value;
        final nodeBalances = ws.inventoryStore.balancesForActiveNode.value;
        final rollupMap = ws.inventoryStore.subtreeTotalsByProduct.value;
        final discrepancies = ws.inventoryStore.openDiscrepancies.value;
        final inTransit = ws.transferStore.inTransitCount.value;

        final productById = {for (final p in products) p.id: p};
        final nodeById = {for (final n in physicalNodes) n.id: n};
        final activeNode =
            activeStockNodeId != null ? nodeById[activeStockNodeId] : null;

        final displayTotalUnits = _includeSubtreeRollup
            ? rollupMap.values.fold<int>(0, (sum, v) => sum + v)
            : nodeBalances.fold<int>(
                0,
                (sum, b) => sum + b.effectiveOnHandBase,
              );

        final kpiStrip = LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : (constraints.maxWidth >= 520 ? 2 : 1);
            const gap = 12.0;
            final cardWidth = (constraints.maxWidth - (cols - 1) * gap) / cols;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: KpiCard(
                    label: 'Stock Nodes',
                    value: '${physicalNodes.length}',
                    subtitle: '${terminals.length} POS terminals configured',
                    icon: Icons.account_tree_outlined,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiCard(
                    label: _includeSubtreeRollup
                        ? 'Subtree On-Hand'
                        : 'Node On-Hand',
                    value: '$displayTotalUnits',
                    subtitle: activeNode?.name ?? 'Select a node',
                    icon: Icons.inventory_2_outlined,
                    accentColor: statusColors.synced,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiCard(
                    label: 'In-Transit Transfers',
                    value: '$inTransit',
                    subtitle: 'Awaiting destination verification',
                    icon: Icons.local_shipping_outlined,
                    accentColor: statusColors.warning,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: KpiCard(
                    label: 'Open Discrepancies',
                    value: '${discrepancies.length}',
                    subtitle: discrepancies.isEmpty
                        ? 'All stock counts reconciled'
                        : 'Needs manager review',
                    icon: Icons.warning_amber_rounded,
                    accentColor: discrepancies.isEmpty
                        ? statusColors.synced
                        : statusColors.critical,
                  ),
                ),
              ],
            );
          },
        );

        final treeCard = NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Warehouse & Location Tree',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                  GenexyncStatusBadge(
                    label: '${physicalNodes.length} nodes',
                    color: scheme.primary,
                  ),
                  // GxStatusBadge(
                  //   label: '${physicalNodes.length} nodes',
                  //   color: scheme.primary,
                  // ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tap any Warehouse, Sub-Warehouse, Location, Dept, or POS terminal to inspect stock.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              if (rootNodes.isEmpty)
                const Text('No stock nodes yet. Add one in Catalog & Setup.')
              else
                ..._buildTreeItems(
                  context: context,
                  roots: rootNodes,
                  childrenMap: childrenMap,
                  terminals: terminals,
                  selectedNodeId: selectedNodeId,
                  activeTerminalId: activeTerminal?.id,
                ),
            ],
          ),
        );

        final inventoryCard = _buildInventoryCard(
          context: context,
          activeNode: activeNode,
          activeTerminal: activeTerminal,
          nodeBalances: nodeBalances,
          rollupMap: rollupMap,
          productById: productById,
        );

        final discrepancyCard = NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Open Stock Discrepancies',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                  GenexyncStatusBadge(
                    label: '${discrepancies.length} open',
                    color: discrepancies.isEmpty
                        ? statusColors.synced
                        : statusColors.critical,
                  ),
                  // GxStatusBadge(
                  //   label: '${discrepancies.length} open',
                  //   color: discrepancies.isEmpty
                  //       ? statusColors.synced
                  //       : statusColors.critical,
                  // ),
                ],
              ),
              const SizedBox(height: 10),
              if (discrepancies.isEmpty)
                Text(
                  'No open negative-stock, shortage, or damage alerts.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else
                for (final d in discrepancies)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: NeumorphicSurface(
                      recessed: true,
                      borderRadius: AppTheme.controlRadius,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.report_problem_outlined,
                            size: 20,
                            color: statusColors.critical,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${GxFormatters.discrepancyTypeLabel(d.discrepancyType)} · ${productById[d.productId]?.name ?? d.productId}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${nodeById[d.nodeId]?.name ?? d.nodeId} · Variance: ${d.varianceBase} base units',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => _showResolveDialog(
                              d,
                              nodeById[d.nodeId]?.name ?? d.nodeId,
                              productById[d.productId]?.name ?? d.productId,
                            ),
                            child: const Text('Resolve'),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kpiStrip,
                  const SizedBox(height: 18),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 340, child: treeCard),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              inventoryCard,
                              const SizedBox(height: 18),
                              discrepancyCard,
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    treeCard,
                    const SizedBox(height: 16),
                    inventoryCard,
                    const SizedBox(height: 16),
                    discrepancyCard,
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInventoryCard({
    required BuildContext context,
    required StockNode? activeNode,
    required PosTerminal? activeTerminal,
    required List<EffectiveBalance> nodeBalances,
    required Map<String, int> rollupMap,
    required Map<String, Product> productById,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);

    final rows = <_StockDisplayRow>[];
    if (_includeSubtreeRollup) {
      for (final entry in rollupMap.entries) {
        final prod = productById[entry.key];
        final direct = nodeBalances.firstWhereOrNull(
          (b) => b.productId == entry.key,
        );
        rows.add(
          _StockDisplayRow(
            productId: entry.key,
            sku: prod?.sku ?? entry.key,
            name: prod?.name ?? entry.key,
            baseUom: prod?.baseUom ?? 'pcs',
            effectiveQty: entry.value,
            pendingDelta: direct?.pendingDeltaBase ?? 0,
          ),
        );
      }
    } else {
      for (final bal in nodeBalances) {
        final prod = productById[bal.productId];
        rows.add(
          _StockDisplayRow(
            productId: bal.productId,
            sku: prod?.sku ?? bal.productId,
            name: prod?.name ?? bal.productId,
            baseUom: prod?.baseUom ?? 'pcs',
            effectiveQty: bal.effectiveOnHandBase,
            pendingDelta: bal.pendingDeltaBase,
          ),
        );
      }
    }
    rows.sort((a, b) => a.name.compareTo(b.name));

    final title = activeTerminal != null
        ? '${activeTerminal.name} (${activeTerminal.usesSharedPool ? 'Shared Pool' : 'Dedicated Stock'})'
        : (activeNode?.name ?? 'Inventory Balances');

    return NeumorphicSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  if (activeNode != null)
                    Text(
                      'Stock Node: ${activeNode.name} (${activeNode.code})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('This Node')),
                  ButtonSegment(value: true, label: Text('Subtree Rollup')),
                ],
                selected: {_includeSubtreeRollup},
                onSelectionChanged: (sel) =>
                    setState(() => _includeSubtreeRollup = sel.first),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            NeumorphicSurface(
              recessed: true,
              borderRadius: AppTheme.controlRadius,
              padding: const EdgeInsets.all(16),
              child: Text(
                'No inventory recorded for this node yet. Receive stock or transfer inventory into it.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NeumorphicSurface(
                  recessed: true,
                  borderRadius: AppTheme.controlRadius,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              row.sku,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFamily: 'monospace',
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (row.pendingDelta != 0) ...[
                        // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                        GenexyncStatusBadge(
                          label:
                              '${row.pendingDelta > 0 ? '+' : ''}${row.pendingDelta} pending',
                          color: statusColors.warning,
                        ),
                        // GxStatusBadge(
                        //   label:
                        //       '${row.pendingDelta > 0 ? '+' : ''}${row.pendingDelta} pending',
                        //   color: statusColors.warning,
                        // ),
                        const SizedBox(width: 10),
                      ],
                      Text(
                        '${row.effectiveQty} ${row.baseUom}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: row.effectiveQty < 0
                              ? statusColors.critical
                              : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _StockDisplayRow {
  const _StockDisplayRow({
    required this.productId,
    required this.sku,
    required this.name,
    required this.baseUom,
    required this.effectiveQty,
    required this.pendingDelta,
  });

  final String productId;
  final String sku;
  final String name;
  final String baseUom;
  final int effectiveQty;
  final int pendingDelta;
}
