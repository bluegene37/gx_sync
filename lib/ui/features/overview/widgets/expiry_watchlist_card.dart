// Gene - Dec, 25, 2026: Overview FEFO Expiry Watchlist card with 1-click lot quarantine sweep
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
// Gene - Dec, 30, 2026: wire go_router drill-down from expiry watchlist to lots tab
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ExpiryWatchlistCard extends StatelessWidget {
  const ExpiryWatchlistCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  Future<void> _quarantine(BuildContext context, ExpiryWatchItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await workspace.inventoryRepository.quarantineLot(
        orgId: workspace.org.id,
        nodeId: item.balance.nodeId,
        lotId: item.lot.id,
        productId: item.lot.productId,
        qtyBase: item.balance.onHandBase,
        deviceId: workspace.deviceId,
        note: 'Expiry watchlist quarantine (${item.lot.lotCode})',
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Quarantined ${item.balance.onHandBase} ${item.baseUom} from ${item.lot.lotCode}.',
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Quarantine failed: ${GxFormatters.friendlyError(e)}'),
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
        final items = workspace.warehouseOpsStore.expiryWatchlist.value;
        if (items.isEmpty) return const SizedBox.shrink();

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
                      'FEFO Expiry Watchlist (${items.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  GenexyncStatusBadge(
                    label: 'Expiring <= 30d',
                    color: items.any((i) => i.isCritical)
                        ? statusColors.critical
                        : statusColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final item in items.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NeumorphicSurface(
                    recessed: true,
                    borderRadius: AppTheme.controlRadius,
                    padding: EdgeInsets.zero,
                    child: InkWell(
                      key: ValueKey('expiry-item-${item.lot.id}'),
                      borderRadius: BorderRadius.circular(
                        AppTheme.controlRadius,
                      ),
                      onTap: () => GoRouter.maybeOf(context)?.go(
                        '/receiving?tab=lots&productId=${Uri.encodeComponent(item.lot.productId)}',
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
                                  '${item.lot.lotCode} · ${item.productName} (${item.nodeName})',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${item.balance.onHandBase} ${item.baseUom} · ${item.isExpired ? 'EXPIRED' : 'Expires in ${item.daysUntilExpiry} day(s)'}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: item.isCritical
                                        ? statusColors.critical
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            if (workspace.canManageInventory)
                              OutlinedButton.icon(
                                key: ValueKey('quarantine-lot-${item.lot.id}'),
                                onPressed: () => _quarantine(context, item),
                                icon: const Icon(
                                  Icons.health_and_safety_outlined,
                                  size: 16,
                                ),
                                label: const Text('Quarantine'),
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
