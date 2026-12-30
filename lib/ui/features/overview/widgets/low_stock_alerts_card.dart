// Gene - Dec, 25, 2026: Overview Low-Stock / Par Level Alerts card with 1-click Draft PO or Transfer Request replenishment
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 30, 2026: import AutoReplenishDialog for 1-click batch replenishment from alerts
import 'package:genexync/ui/features/procurement/widgets/auto_replenish_dialog.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: wire go_router drill-down from low-stock alerts to SKU catalog
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class LowStockAlertsCard extends StatelessWidget {
  const LowStockAlertsCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  Future<void> _quickCreateDraftPo(
    BuildContext context,
    LowStockAlert alert,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final suppliers = workspace.warehouseOpsStore.activeSuppliers.value;
    if (suppliers.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Add a supplier in Procurement first.')),
      );
      return;
    }
    final prod = workspace.catalogStore.products.value
        .where((p) => p.id == alert.productId)
        .firstOrNull;
    try {
      final po = await workspace.runAdminAction(
        (admin) => admin.createPurchaseOrder(
          orgId: workspace.org.id,
          supplierId: suppliers.first.id,
          targetNodeId: alert.nodeId,
          initialStatus: PurchaseOrderStatus.ordered,
          notes: 'Auto-replenish for low stock at ${alert.nodeName}',
          lines: [
            PurchaseOrderLineInput(
              productId: alert.productId,
              orderedBase: alert.suggestedReorderBase,
              unitCostMinor: prod?.costMinor ?? 0,
            ),
          ],
        ),
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Created ${po.poNo} for ${alert.suggestedReorderBase} ${alert.baseUom} of ${alert.productName}.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Replenish PO failed: ${GxFormatters.friendlyError(e)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);

    return SignalBuilder(
      builder: (context) {
        final alerts = workspace.warehouseOpsStore.lowStockAlerts.value;
        if (alerts.isEmpty) return const SizedBox.shrink();

        return NeumorphicSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Low-Stock Par Alerts (${alerts.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      GenexyncStatusBadge(
                        label: 'Reorder Needed',
                        color: statusColors.warning,
                      ),
                      if (workspace.canManageInventory)
                        FilledButton.icon(
                          key: const ValueKey('low-stock-auto-replenish-btn'),
                          onPressed: () =>
                              AutoReplenishDialog.show(context, workspace),
                          icon: const Icon(Icons.bolt_rounded, size: 16),
                          label: const Text('Auto-Replenish Batch'),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final a in alerts.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NeumorphicSurface(
                    recessed: true,
                    borderRadius: AppTheme.controlRadius,
                    padding: EdgeInsets.zero,
                    child: InkWell(
                      key: ValueKey(
                        'low-stock-item-${a.nodeId}-${a.productId}',
                      ),
                      borderRadius: BorderRadius.circular(
                        AppTheme.controlRadius,
                      ),
                      onTap: () => GoRouter.maybeOf(context)?.go(
                        '/catalog?tab=products&sku=${Uri.encodeComponent(a.sku)}',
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
                                  '${a.productName} (${a.sku}) · ${a.nodeName}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'On hand: ${a.onHandBase} ${a.baseUom} / Par min: ${a.minStockBase} · Suggested order: ${a.suggestedReorderBase}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            if (workspace.canManageInventory)
                              OutlinedButton.icon(
                                key: ValueKey(
                                  'low-stock-po-${a.nodeId}-${a.productId}',
                                ),
                                onPressed: () =>
                                    _quickCreateDraftPo(context, a),
                                icon: const Icon(
                                  Icons.add_shopping_cart_outlined,
                                  size: 16,
                                ),
                                label: const Text('Order PO'),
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
      },
    );
  }
}
