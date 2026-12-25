// Gene - Dec, 25, 2026: extracted Stock Ledger audit card with search and pagination from OverviewScreen
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:genexync/ui/widgets/paginated_table_controls.dart';
import 'package:material_ui/material_ui.dart';

class OverviewLedgerCard extends StatefulWidget {
  const OverviewLedgerCard({
    super.key,
    required this.nodes,
    required this.nodeById,
    required this.productById,
    required this.entries,
    required this.loading,
    required this.error,
    required this.nodeFilter,
    required this.reasonFilter,
    required this.onNodeFilterChanged,
    required this.onReasonFilterChanged,
    required this.onRefresh,
  });

  final List<StockNode> nodes;
  final Map<String, StockNode> nodeById;
  final Map<String, Product> productById;
  final List<StockLedgerEntry> entries;
  final bool loading;
  final String? error;
  final String? nodeFilter;
  final String? reasonFilter;
  final ValueChanged<String?> onNodeFilterChanged;
  final ValueChanged<String?> onReasonFilterChanged;
  final VoidCallback onRefresh;

  @override
  State<OverviewLedgerCard> createState() => _OverviewLedgerCardState();
}

class _OverviewLedgerCardState extends State<OverviewLedgerCard> {
  String _search = '';
  int _pageIndex = 0;
  int _pageSize = 25;

  String _nodeLabel(String nodeId) {
    final node = widget.nodeById[nodeId];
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final q = _search.trim().toLowerCase();

    final slice = filterSortAndPaginate<StockLedgerEntry>(
      source: widget.entries,
      pageIndex: _pageIndex,
      pageSize: _pageSize,
      filter: q.isEmpty
          ? null
          : (e) {
              final prod = widget.productById[e.productId];
              final hay =
                  '${prod?.name ?? e.productId} ${prod?.sku ?? ''} '
                          '${_nodeLabel(e.nodeId)} ${_nodeLabel(e.counterpartyNodeId)} '
                          '${e.reason} ${e.note ?? ''} ${e.deviceId ?? ''}'
                      .toLowerCase();
              return hay.contains(q);
            },
    );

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
                onPressed: widget.loading ? null : widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(widget.loading ? 'Loading...' : 'Refresh'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
                child: TextFormField(
                  initialValue: _search,
                  onChanged: (v) => setState(() {
                    _search = v;
                    _pageIndex = 0;
                  }),
                  decoration: const InputDecoration(
                    hintText: 'Filter by SKU, node, note...',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String?>(
                  initialValue: widget.nodeFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Node Filter'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Nodes'),
                    ),
                    for (final n in widget.nodes)
                      DropdownMenuItem<String?>(
                        value: n.id,
                        child: Text(n.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() => _pageIndex = 0);
                    widget.onNodeFilterChanged(v);
                  },
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  initialValue: widget.reasonFilter,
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
                    setState(() => _pageIndex = 0);
                    widget.onReasonFilterChanged(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.error != null)
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                'Failed to load ledger: ${GxFormatters.friendlyError(widget.error!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColors.critical,
                ),
              ),
            )
          else if (widget.loading && widget.entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading stock ledger',
                ),
              ),
            )
          else if (slice.items.isEmpty)
            Text(
              'No stock movements match these filters.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else ...[
            for (final entry in slice.items)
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
                            '${entry.deltaBase > 0 ? '+' : ''}${entry.deltaBase} ${widget.productById[entry.productId]?.baseUom ?? 'pcs'}',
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
                        '${widget.productById[entry.productId]?.name ?? entry.productId} · ${_nodeLabel(entry.nodeId)} (vs ${_nodeLabel(entry.counterpartyNodeId)})',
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
            PaginationFooter(
              slice: slice,
              onPageChanged: (p) => setState(() => _pageIndex = p),
              onPageSizeChanged: (s) => setState(() {
                _pageSize = s;
                _pageIndex = 0;
              }),
            ),
          ],
        ],
      ),
    );
  }
}
