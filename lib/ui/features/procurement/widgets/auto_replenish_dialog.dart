// Gene - Dec, 30, 2026: Milestone 11 1-Click Auto-Replenishment batch planner dialog
import 'package:genexync/core/services/auto_replenishment_planner.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

class AutoReplenishDialog extends StatefulWidget {
  const AutoReplenishDialog({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  static Future<void> show(
    BuildContext context,
    ActiveWorkspace workspace,
  ) async {
    if (workspace.analyticsStore.intelligenceMetrics.value.isEmpty) {
      await workspace.analyticsStore.refresh();
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => AutoReplenishDialog(workspace: workspace),
    );
  }

  @override
  State<AutoReplenishDialog> createState() => _AutoReplenishDialogState();
}

class _AutoReplenishDialogState extends State<AutoReplenishDialog> {
  String? _fallbackSupplierId;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final activeSuppliers =
        widget.workspace.warehouseOpsStore.activeSuppliers.value;
    _fallbackSupplierId = activeSuppliers.firstOrNull?.id;
  }

  Future<void> _execute(ReplenishmentPlan plan) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await AutoReplenishmentPlanner.execute(
        workspace: widget.workspace,
        plan: plan,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Created ${result.createdPos.length} draft POs and ${result.createdTransfers.length} transfer requests.',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = GxFormatters.friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ws = widget.workspace;
    final activeSuppliers = ws.warehouseOpsStore.activeSuppliers.value;

    final plan = AutoReplenishmentPlanner.plan(
      nodes: ws.accessiblePhysicalNodes,
      products: ws.catalogStore.products.value,
      balances: ws.inventoryStore.allBalances.value,
      reorderPolicies: ws.warehouseOpsStore.reorderPolicies.value,
      suppliers: activeSuppliers,
      intelligenceMetrics: ws.analyticsStore.intelligenceMetrics.value,
      fallbackSupplierId: _fallbackSupplierId,
    );

    return AlertDialog(
      title: const Text('1-Click Auto-Replenishment Batch'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Scans below-par nodes, adds supplier lead-time demand, groups root warehouses into Draft POs, and routes branches via parent Transfer Requests.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (activeSuppliers.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _fallbackSupplierId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Fallback Supplier (for SKUs without preferred supplier)',
                  ),
                  items: [
                    for (final s in activeSuppliers)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.name} (${s.leadTimeDays}d lead time)'),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _fallbackSupplierId = v),
                ),
              ],
              const SizedBox(height: 12),
              if (plan.isEmpty)
                Text(
                  plan.skippedNoSupplierCount > 0
                      ? 'Add an active supplier to generate Draft POs for ${plan.skippedNoSupplierCount} low-stock root items.'
                      : 'All stocked nodes are currently above par.',
                  style: theme.textTheme.bodySmall,
                )
              else ...[
                if (plan.poBatches.isNotEmpty) ...[
                  Text(
                    'Draft Purchase Orders (${plan.poBatches.length})',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  for (final b in plan.poBatches)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${b.supplierName} -> ${b.targetNodeName} (${b.leadTimeDays}d lead)',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            for (final l in b.lines)
                              Text(
                                '· ${l.sku}: ${l.orderQtyBase} ${l.baseUom} (base ${l.baseReorderQty} + lead-time ${l.leadTimeDemandBase}, on hand ${l.onHandBase}/${l.minStockBase})',
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
                if (plan.transferBatches.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Internal Transfer Requests (${plan.transferBatches.length})',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  for (final t in plan.transferBatches)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: NeumorphicSurface(
                        recessed: true,
                        borderRadius: AppTheme.controlRadius,
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${t.fromNodeName} -> ${t.toNodeName}',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            for (final l in t.lines)
                              Text(
                                '· ${l.sku}: ${l.requestQtyBase} ${l.baseUom} (on hand ${l.onHandBase}/${l.minStockBase})',
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          key: const ValueKey('auto-replenish-execute-btn'),
          onPressed: (_busy || plan.isEmpty) ? null : () => _execute(plan),
          icon: _busy
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.bolt_rounded, size: 18),
          label: const Text('Execute Batch'),
        ),
      ],
    );
  }
}
