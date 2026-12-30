import 'package:collection/collection.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 20, 2026: import StockLedgerEntry for Overview audit history tab
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 25, 2026: import Milestone 5 par-level low-stock and FEFO expiry alert cards
import 'package:genexync/ui/features/overview/widgets/expiry_watchlist_card.dart';
import 'package:genexync/ui/features/overview/widgets/low_stock_alerts_card.dart';
import 'package:genexync/ui/features/overview/widgets/overview_ledger_card.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/kpi_card.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:genexync/ui/widgets/paginated_table_controls.dart';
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
  // Gene - Dec, 30, 2026: support parameterized nodeId deep-link hydration
  const OverviewScreen({
    super.key,
    required this.workspace,
    this.initialNodeId,
  });

  final ActiveWorkspace workspace;
  final String? initialNodeId;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  bool _includeSubtreeRollup = true;
  // Gene - Dec, 20, 2026: add tree collapse state, resolved discrepancies toggle, and audit ledger tab
  int _viewMode = 0; // 0 = Balances & Alerts, 1 = Stock Ledger
  bool _showResolvedDiscrepancies = false;
  final Set<String> _collapsedNodeIds = {};
  final GlobalKey _discrepancyCardKey = GlobalKey();
  // Gene - Dec, 23, 2026: focus discrepancy section when jumping from KPI card
  final FocusNode _discrepancyFocusNode = FocusNode();
  List<StockLedgerEntry> _ledgerEntries = const [];
  bool _loadingLedger = false;
  String? _ledgerError;
  String? _ledgerNodeFilter;
  String? _ledgerReasonFilter;
  // Gene - Dec, 25, 2026: search, sort, and pagination state for Overview balance list
  String _balanceSearch = '';
  String _balanceSort = 'name_asc';
  int _balancePage = 0;
  int _balancePageSize = 25;

  @override
  void initState() {
    super.initState();
    _applyInitialNode(widget.initialNodeId);
  }

  @override
  void didUpdateWidget(covariant OverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialNodeId != widget.initialNodeId) {
      _applyInitialNode(widget.initialNodeId);
    }
  }

  void _applyInitialNode(String? nodeId) {
    if (nodeId == null || nodeId.isEmpty) return;
    if (!widget.workspace.canAccessNode(nodeId)) return;
    widget.workspace.nodeTreeStore.selectNode(nodeId);
  }

  @override
  void dispose() {
    _discrepancyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadLedger() async {
    setState(() {
      _loadingLedger = true;
      _ledgerError = null;
    });
    try {
      final rows = await widget.workspace.adminService.listLedgerEntries(
        orgId: widget.workspace.org.id,
        nodeId: _ledgerNodeFilter,
        reason: _ledgerReasonFilter,
        limit: 100,
      );
      if (!mounted) return;
      setState(() => _ledgerEntries = rows);
    } catch (err) {
      if (!mounted) return;
      setState(() => _ledgerError = err.toString());
    } finally {
      if (mounted) setState(() => _loadingLedger = false);
    }
  }

  void _scrollToDiscrepancies() {
    if (_viewMode != 0) {
      setState(() => _viewMode = 0);
    }
    setState(() => _showResolvedDiscrepancies = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _discrepancyCardKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
        _discrepancyFocusNode.requestFocus();
      }
    });
  }

  /* Gene - Dec, 25, 2026: moved node label helper into OverviewLedgerCard
  String _nodeLabel(String nodeId, Map<String, StockNode> nodeById) {
    final node = nodeById[nodeId];
    if (node != null) return node.name;
    return switch (nodeId) {
      'SYS_SUPPLIER' => 'External Suppliers',
      'SYS_CUSTOMER' => 'Customers',
      'SYS_IN_TRANSIT' => 'In Transit',
      'SYS_QUARANTINE' => 'Quarantine',
      'SYS_ADJUSTMENT' => 'Adjustments',
      _ => nodeId.length > 8 ? nodeId.substring(0, 8) : nodeId,
    };
  }
  */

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
        SnackBar(
          content: Text(
            'Failed to resolve: ${GxFormatters.friendlyError(err)}',
          ),
        ),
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
      final isSelected = activeTerminalId == null && selectedNodeId == node.id;
      final attachedPos = terminals
          .where((t) => t.locationNodeId == node.id)
          .toList();
      final children = childrenMap[node.id] ?? const <StockNode>[];
      final hasChildren = children.isNotEmpty || attachedPos.isNotEmpty;
      final isCollapsed = _collapsedNodeIds.contains(node.id);
      // Gene - Dec, 23, 2026: cap indentation so deep trees fit narrow screens at large text scale
      final nodeIndent = (depth * 12.0).clamp(0.0, 36.0);
      final posIndent = ((depth + 1) * 12.0).clamp(0.0, 48.0);

      widgets.add(
        Padding(
          padding: EdgeInsets.only(left: nodeIndent, bottom: 6),
          child: NeumorphicSurface(
            recessed: isSelected,
            borderRadius: AppTheme.controlRadius,
            borderColor: isSelected ? scheme.primary : null,
            padding: EdgeInsets.zero,
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              // Gene - Dec, 23, 2026: expose selected state and expanded state for screen readers
              selected: isSelected,
              selectedColor: scheme.primary,
              leading: Icon(
                _iconForNodeType(node.nodeType),
                size: 18,
                color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              title: Text(
                node.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              subtitle: Text(
                '${GxFormatters.nodeTypeLabel(node.nodeType)} · ${node.code}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              trailing: hasChildren
                  ? Semantics(
                      expanded: !isCollapsed,
                      child: IconButton(
                        tooltip: isCollapsed
                            ? 'Expand ${node.name}'
                            : 'Collapse ${node.name}',
                        icon: Icon(
                          isCollapsed
                              ? Icons.chevron_right_rounded
                              : Icons.expand_more_rounded,
                          size: 20,
                        ),
                        onPressed: () => setState(() {
                          if (isCollapsed) {
                            _collapsedNodeIds.remove(node.id);
                          } else {
                            _collapsedNodeIds.add(node.id);
                          }
                        }),
                      ),
                    )
                  : null,
              onTap: () => widget.workspace.nodeTreeStore.selectNode(node.id),
            ),
          ),
        ),
      );

      if (!isCollapsed) {
        for (final pos in attachedPos) {
          final posSelected = activeTerminalId == pos.id;
          widgets.add(
            Padding(
              padding: EdgeInsets.only(left: posIndent, bottom: 6),
              child: NeumorphicSurface(
                recessed: posSelected,
                borderRadius: AppTheme.controlRadius,
                borderColor: posSelected ? scheme.primary : null,
                padding: EdgeInsets.zero,
                // Gene - Dec, 23, 2026: use InkWell + Wrap so POS badge wraps instead of overflowing ListTile trailing slot
                child: Semantics(
                  button: true,
                  selected: posSelected,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.controlRadius),
                    onTap: () =>
                        widget.workspace.nodeTreeStore.selectTerminal(pos.id),
                    // Gene - Dec, 25, 2026: enforce 48dp minimum touch height on POS tree rows
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.point_of_sale_outlined,
                              size: 17,
                              color: posSelected
                                  ? scheme.primary
                                  : statusColors.synced,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    '${pos.code} · ${pos.name}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: posSelected
                                          ? scheme.primary
                                          : scheme.onSurface,
                                      fontWeight: posSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                    ),
                                  ),
                                  GenexyncStatusBadge(
                                    label: pos.usesSharedPool
                                        ? 'Shared'
                                        : 'Dedicated',
                                    color: pos.usesSharedPool
                                        ? scheme.primary
                                        : statusColors.warning,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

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
        final uomsByProduct = ws.catalogStore.uomsByProductId.value;
        final nodeBalances = ws.inventoryStore.balancesForActiveNode.value;
        final rollupMap = ws.inventoryStore.subtreeTotalsByProduct.value;
        final rollupPendingMap =
            ws.inventoryStore.subtreePendingDeltasByProduct.value;
        final discrepancies = ws.inventoryStore.openDiscrepancies.value;
        final allDiscrepancies = ws.inventoryStore.allDiscrepancies.value;
        final visibleDiscrepancies = _showResolvedDiscrepancies
            ? allDiscrepancies.where((d) => !d.isOpen).toList()
            : discrepancies;
        final inTransit = ws.transferStore.inTransitCount.value;

        final productById = {for (final p in products) p.id: p};
        final nodeById = {for (final n in physicalNodes) n.id: n};
        final activeNode = activeStockNodeId != null
            ? nodeById[activeStockNodeId]
            : null;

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
                  // Gene - Dec, 25, 2026: wire onTap inside KpiCard so focus border and ink ripple paint above surface
                  child: Tooltip(
                    message: 'Jump to open discrepancies',
                    child: Semantics(
                      hint: 'Activate to jump to discrepancies section',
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
                        onTap: _scrollToDiscrepancies,
                      ),
                    ),
                  ),
                  // // Gene - Dec, 23, 2026: add button semantics and tooltip on clickable discrepancy KPI
                  // child: Tooltip(
                  //   message: 'Jump to open discrepancies',
                  //   child: Semantics(
                  //     button: true,
                  //     label: 'Open Discrepancies: ${discrepancies.length}',
                  //     hint: 'Activate to jump to discrepancies section',
                  //     child: InkWell(
                  //       borderRadius: BorderRadius.circular(
                  //         AppTheme.cardRadius,
                  //       ),
                  //       onTap: _scrollToDiscrepancies,
                  //       child: ExcludeSemantics(
                  //         child: KpiCard(
                  //           label: 'Open Discrepancies',
                  //           value: '${discrepancies.length}',
                  //           subtitle: discrepancies.isEmpty
                  //               ? 'All stock counts reconciled'
                  //               : 'Needs manager review',
                  //           icon: Icons.warning_amber_rounded,
                  //           accentColor: discrepancies.isEmpty
                  //               ? statusColors.synced
                  //               : statusColors.critical,
                  //         ),
                  //       ),
                  //     ),
                  //   ),
                  // ),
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
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Warehouse & Location Tree',
                        style: theme.textTheme.titleMedium,
                      ),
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
          rollupPendingMap: rollupPendingMap,
          productById: productById,
          uomsByProduct: uomsByProduct,
        );

        // Gene - Dec, 25, 2026: skip programmatic anchor in Tab order and stretch discrepancy rows full width
        final discrepancyCard = Focus(
          focusNode: _discrepancyFocusNode,
          skipTraversal: true,
          child: NeumorphicSurface(
            key: _discrepancyCardKey,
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
                    Semantics(
                      header: true,
                      child: Text(
                        _showResolvedDiscrepancies
                            ? 'Resolved Discrepancies'
                            : 'Open Stock Discrepancies',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GenexyncStatusBadge(
                          label: '${discrepancies.length} open',
                          color: discrepancies.isEmpty
                              ? statusColors.synced
                              : statusColors.critical,
                        ),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Open')),
                            ButtonSegment(value: true, label: Text('Resolved')),
                          ],
                          selected: {_showResolvedDiscrepancies},
                          onSelectionChanged: (sel) => setState(
                            () => _showResolvedDiscrepancies = sel.first,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (visibleDiscrepancies.isEmpty)
                  Text(
                    _showResolvedDiscrepancies
                        ? 'No resolved discrepancies yet.'
                        : 'No open negative-stock, shortage, or damage alerts.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final d in visibleDiscrepancies)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        // Gene - Dec, 23, 2026: wrap discrepancy details and Resolve CTA for large text scales
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              MergeSemantics(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 180,
                                    maxWidth: 460,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        d.isOpen
                                            ? Icons.report_problem_outlined
                                            : Icons.check_circle_outline,
                                        size: 20,
                                        color: d.isOpen
                                            ? statusColors.critical
                                            : statusColors.synced,
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${GxFormatters.discrepancyTypeLabel(d.discrepancyType)} · ${productById[d.productId]?.name ?? d.productId}',
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            Text(
                                              '${nodeById[d.nodeId]?.name ?? d.nodeId} · Variance: ${d.varianceBase} base units',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                            if (!d.isOpen &&
                                                d.resolutionNote != null &&
                                                d.resolutionNote!.isNotEmpty)
                                              Text(
                                                'Resolution: ${d.resolutionNote}',
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          statusColors.synced,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (d.isOpen)
                                FilledButton(
                                  // Gene - Dec, 25, 2026: require node scope access before enabling Resolve
                                  onPressed:
                                      (ws.canManageInventory &&
                                          ws.canAccessNode(d.nodeId))
                                      ? () => _showResolveDialog(
                                          d,
                                          nodeById[d.nodeId]?.name ?? d.nodeId,
                                          productById[d.productId]?.name ??
                                              d.productId,
                                        )
                                      : null,
                                  child: Semantics(
                                    label:
                                        'Resolve ${productById[d.productId]?.name ?? d.productId} discrepancy at ${nodeById[d.nodeId]?.name ?? d.nodeId}',
                                    excludeSemantics: true,
                                    child: const Text('Resolve'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
        // final discrepancyCard = Focus(
        //   focusNode: _discrepancyFocusNode,
        //   child: NeumorphicSurface(
        //     key: _discrepancyCardKey,
        //     padding: const EdgeInsets.all(16),
        //     child: Column(
        //       crossAxisAlignment: CrossAxisAlignment.start,
        // ...
        //     ),
        //   ),
        // );

        // Gene - Dec, 25, 2026: delegate Stock Ledger view to extracted OverviewLedgerCard module
        final ledgerCard = OverviewLedgerCard(
          nodes: physicalNodes,
          nodeById: nodeById,
          productById: productById,
          entries: _ledgerEntries,
          loading: _loadingLedger,
          error: _ledgerError,
          nodeFilter: _ledgerNodeFilter,
          reasonFilter: _ledgerReasonFilter,
          onNodeFilterChanged: (v) {
            setState(() => _ledgerNodeFilter = v);
            _loadLedger();
          },
          onReasonFilterChanged: (v) {
            setState(() => _ledgerReasonFilter = v);
            _loadLedger();
          },
          onRefresh: _loadLedger,
        );
        // final ledgerCard = _buildLedgerCard(
        //   context: context,
        //   nodes: physicalNodes,
        //   nodeById: nodeById,
        //   productById: productById,
        // );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  kpiStrip,
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(
                            value: 0,
                            label: Text('Balances & Alerts'),
                            icon: Icon(Icons.inventory_2_outlined, size: 16),
                          ),
                          ButtonSegment(
                            value: 1,
                            label: Text('Stock Ledger'),
                            icon: Icon(Icons.receipt_long_outlined, size: 16),
                          ),
                        ],
                        selected: {_viewMode},
                        onSelectionChanged: (sel) {
                          final next = sel.first;
                          setState(() => _viewMode = next);
                          if (next == 1) _loadLedger();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_viewMode == 1)
                    ledgerCard
                  else if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Gene - Dec, 23, 2026: group tree and inventory panes for keyboard traversal
                        FocusTraversalGroup(
                          child: SizedBox(width: 340, child: treeCard),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: FocusTraversalGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                inventoryCard,
                                // Gene - Dec, 25, 2026: surface low-stock par alerts and FEFO expiry watchlist in Overview
                                if (ws
                                    .warehouseOpsStore
                                    .lowStockAlerts
                                    .value
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  LowStockAlertsCard(workspace: ws),
                                ],
                                if (ws
                                    .warehouseOpsStore
                                    .expiryWatchlist
                                    .value
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  ExpiryWatchlistCard(workspace: ws),
                                ],
                                const SizedBox(height: 18),
                                discrepancyCard,
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    treeCard,
                    const SizedBox(height: 16),
                    inventoryCard,
                    if (ws
                        .warehouseOpsStore
                        .lowStockAlerts
                        .value
                        .isNotEmpty) ...[
                      const SizedBox(height: 16),
                      LowStockAlertsCard(workspace: ws),
                    ],
                    if (ws
                        .warehouseOpsStore
                        .expiryWatchlist
                        .value
                        .isNotEmpty) ...[
                      const SizedBox(height: 16),
                      ExpiryWatchlistCard(workspace: ws),
                    ],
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

  /* Gene - Dec, 25, 2026: extracted ledger card into lib/ui/features/overview/widgets/overview_ledger_card.dart
  Widget _buildLedgerCard({
    required BuildContext context,
    required List<StockNode> nodes,
    required Map<String, StockNode> nodeById,
    required Map<String, Product> productById,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    return NeumorphicSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Stock Movement Ledger',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _loadingLedger ? null : _loadLedger,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(_loadingLedger ? 'Loading...' : 'Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String?>(
                  initialValue: _ledgerNodeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Node Filter'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Nodes'),
                    ),
                    for (final n in nodes)
                      DropdownMenuItem<String?>(
                        value: n.id,
                        child: Text(n.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() => _ledgerNodeFilter = v);
                    _loadLedger();
                  },
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: _ledgerReasonFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Reason Filter'),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Reasons'),
                    ),
                    DropdownMenuItem(
                      value: 'receive',
                      child: Text('Inbound Receive'),
                    ),
                    DropdownMenuItem(
                      value: 'transfer_dispatch',
                      child: Text('Transfer Dispatch'),
                    ),
                    DropdownMenuItem(
                      value: 'transfer_receive',
                      child: Text('Transfer Receive'),
                    ),
                    DropdownMenuItem(
                      value: 'direct_transfer',
                      child: Text('Direct Move'),
                    ),
                    DropdownMenuItem(
                      value: 'pos_sale',
                      child: Text('POS Sale'),
                    ),
                    DropdownMenuItem(
                      value: 'pos_return',
                      child: Text('POS Return'),
                    ),
                    DropdownMenuItem(
                      value: 'adjustment',
                      child: Text('Stocktake Adj'),
                    ),
                    DropdownMenuItem(
                      value: 'opening_balance',
                      child: Text('Opening Balance'),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _ledgerReasonFilter = v);
                    _loadLedger();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_ledgerError != null)
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                'Failed to load ledger: ${GxFormatters.friendlyError(_ledgerError!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColors.critical,
                ),
              ),
            )
          else if (_loadingLedger && _ledgerEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading stock ledger',
                ),
              ),
            )
          else if (_ledgerEntries.isEmpty)
            Text(
              'No stock movements match these filters.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            for (final entry in _ledgerEntries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NeumorphicSurface(
                  recessed: true,
                  borderRadius: AppTheme.controlRadius,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          GenexyncStatusBadge(
                            label: GxFormatters.ledgerReasonLabel(entry.reason),
                            color: entry.deltaBase > 0
                                ? statusColors.synced
                                : statusColors.warning,
                          ),
                          Text(
                            '${entry.deltaBase > 0 ? '+' : ''}${entry.deltaBase} ${productById[entry.productId]?.baseUom ?? 'pcs'}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: entry.deltaBase > 0
                                  ? statusColors.synced
                                  : statusColors.critical,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${productById[entry.productId]?.name ?? entry.productId} · ${_nodeLabel(entry.nodeId, nodeById)} (vs ${_nodeLabel(entry.counterpartyNodeId, nodeById)})',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${entry.recordedAt.toLocal().toIso8601String().substring(0, 19).replaceFirst('T', ' ')}'
                        '${entry.deviceId != null ? ' · ${entry.deviceId}' : ''}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (entry.note != null && entry.note!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Note: ${entry.note}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
  */

  Widget _buildInventoryCard({
    required BuildContext context,
    required StockNode? activeNode,
    required PosTerminal? activeTerminal,
    required List<EffectiveBalance> nodeBalances,
    required Map<String, int> rollupMap,
    required Map<String, int> rollupPendingMap,
    required Map<String, Product> productById,
    required Map<String, List<ProductUom>> uomsByProduct,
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
        // Gene - Dec, 20, 2026: sum pending deltas across whole subtree instead of root node alone
        rows.add(
          _StockDisplayRow(
            productId: entry.key,
            sku: prod?.sku ?? entry.key,
            name: prod?.name ?? entry.key,
            baseUom: prod?.baseUom ?? 'pcs',
            effectiveQty: entry.value,
            pendingDelta: rollupPendingMap[entry.key] ?? 0,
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
    final q = _balanceSearch.trim().toLowerCase();
    final sortOptions = <SortOption<_StockDisplayRow>>[
      SortOption(
        id: 'name_asc',
        label: 'Name (A-Z)',
        comparator: (a, b) => a.name.compareTo(b.name),
      ),
      SortOption(
        id: 'qty_desc',
        label: 'Stock (High-Low)',
        comparator: (a, b) => b.effectiveQty.compareTo(a.effectiveQty),
      ),
      SortOption(
        id: 'qty_asc',
        label: 'Stock (Low-High)',
        comparator: (a, b) => a.effectiveQty.compareTo(b.effectiveQty),
      ),
      SortOption(
        id: 'sku_asc',
        label: 'SKU (A-Z)',
        comparator: (a, b) => a.sku.compareTo(b.sku),
      ),
    ];
    final activeSort =
        sortOptions.firstWhereOrNull((s) => s.id == _balanceSort) ??
        sortOptions.first;
    final slice = filterSortAndPaginate<_StockDisplayRow>(
      source: rows,
      pageIndex: _balancePage,
      pageSize: _balancePageSize,
      filter: q.isEmpty
          ? null
          : (r) =>
                r.name.toLowerCase().contains(q) ||
                r.sku.toLowerCase().contains(q),
      comparator: activeSort.comparator,
    );
    // rows.sort((a, b) => a.name.compareTo(b.name));

    final title = activeTerminal != null
        ? '${activeTerminal.name} (${activeTerminal.usesSharedPool ? 'Shared Pool' : 'Dedicated Stock'})'
        : (activeNode?.name ?? 'Inventory Balances');

    return NeumorphicSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        // Gene - Dec, 25, 2026: stretch inventory rows full width inside the card
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // crossAxisAlignment: CrossAxisAlignment.start,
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
                  Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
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
          if (rows.length > 3 || _balanceSearch.isNotEmpty) ...[
            ListSearchSortBar<_StockDisplayRow>(
              searchHint: 'Filter balances by product or SKU...',
              searchQuery: _balanceSearch,
              onSearchChanged: (v) => setState(() {
                _balanceSearch = v;
                _balancePage = 0;
              }),
              sortOptions: sortOptions,
              selectedSortId: _balanceSort,
              onSortChanged: (v) => setState(() {
                _balanceSort = v;
                _balancePage = 0;
              }),
            ),
            const SizedBox(height: 12),
          ],
          if (slice.items.isEmpty)
            NeumorphicSurface(
              recessed: true,
              borderRadius: AppTheme.controlRadius,
              padding: const EdgeInsets.all(16),
              child: Text(
                rows.isEmpty
                    ? 'No inventory recorded for this node yet. Receive stock or transfer inventory into it.'
                    : 'No products match "$_balanceSearch".',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            for (final row in slice.items)
              Builder(
                builder: (context) {
                  final uoms = uomsByProduct[row.productId] ?? const [];
                  final packUom =
                      uoms.firstWhereOrNull(
                        (u) => u.isDefaultReceive && u.multiplierToBase > 1,
                      ) ??
                      uoms.lastWhereOrNull((u) => u.multiplierToBase > 1);
                  final packText = packUom == null
                      ? null
                      : GxFormatters.formatBaseWithPack(
                          row.effectiveQty,
                          baseUom: row.baseUom,
                          packUom: packUom,
                        );
                  final showPackHint =
                      packText != null &&
                      packText != '${row.effectiveQty} ${row.baseUom}';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MergeSemantics(
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 6,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 160,
                                  maxWidth: 420,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      row.name,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      row.sku,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontFamily: 'monospace',
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  if (row.pendingDelta != 0)
                                    GenexyncStatusBadge(
                                      label:
                                          '${row.pendingDelta > 0 ? '+' : ''}${row.pendingDelta} pending',
                                      color: statusColors.warning,
                                    ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${row.effectiveQty} ${row.baseUom}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: row.effectiveQty < 0
                                                  ? statusColors.critical
                                                  : scheme.onSurface,
                                            ),
                                      ),
                                      if (showPackHint)
                                        Text(
                                          packText.replaceFirst(
                                            '${row.effectiveQty} ${row.baseUom} ',
                                            '',
                                          ),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            PaginationFooter(
              slice: slice,
              onPageChanged: (p) => setState(() => _balancePage = p),
              onPageSizeChanged: (s) => setState(() {
                _balancePageSize = s;
                _balancePage = 0;
              }),
            ),
          ],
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
