// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/catalog/catalog_setup_screen.dart';
import 'package:genexync/ui/features/overview/overview_screen.dart';
// Gene - Dec, 20, 2026: wire Phase 3 Hybrid POS screen into shell navigation
import 'package:genexync/ui/features/pos/pos_terminal_screen.dart';
import 'package:genexync/ui/features/receiving/receive_adjust_screen.dart';
import 'package:genexync/ui/features/settings/settings_sync_screen.dart';
import 'package:genexync/ui/features/transfers/transfers_screen.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/features/catalog/catalog_setup_screen.dart';
// import 'package:gx_sync/ui/features/overview/overview_screen.dart';
// import 'package:gx_sync/ui/features/receiving/receive_adjust_screen.dart';
// import 'package:gx_sync/ui/features/settings/settings_sync_screen.dart';
// import 'package:gx_sync/ui/features/transfers/transfers_screen.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AdaptiveWorkspaceShell extends StatefulWidget {
  const AdaptiveWorkspaceShell({
    super.key,
    required this.workspace,
    required this.sessionStore,
  });

  final ActiveWorkspace workspace;
  final WorkspaceSessionStore sessionStore;

  @override
  State<AdaptiveWorkspaceShell> createState() => _AdaptiveWorkspaceShellState();
}

class _AdaptiveWorkspaceShellState extends State<AdaptiveWorkspaceShell> {
  int _index = 0;

  // Gene - Dec, 20, 2026: add POS destination at index 1
  static const _items = [
    _NavItem(
      label: 'Overview',
      icon: Icons.account_tree_outlined,
      selectedIcon: Icons.account_tree,
    ),
    _NavItem(
      label: 'POS',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale,
    ),
    _NavItem(
      label: 'Receive & Adjust',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2,
    ),
    _NavItem(
      label: 'Transfers',
      icon: Icons.local_shipping_outlined,
      selectedIcon: Icons.local_shipping,
    ),
    _NavItem(
      label: 'Catalog & Setup',
      icon: Icons.category_outlined,
      selectedIcon: Icons.category,
    ),
    _NavItem(
      label: 'Settings',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune,
    ),
  ];

  Widget _buildBody() => switch (_index) {
    0 => OverviewScreen(workspace: widget.workspace),
    1 => PosTerminalScreen(workspace: widget.workspace),
    2 => ReceiveAdjustScreen(workspace: widget.workspace),
    3 => TransfersScreen(workspace: widget.workspace),
    4 => CatalogSetupScreen(workspace: widget.workspace),
    _ => SettingsSyncScreen(
      workspace: widget.workspace,
      sessionStore: widget.sessionStore,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isWide = width >= 900;
        final isMedium = width >= 600 && width < 900;

        final statusPill = SignalBuilder(
          builder: (context) {
            final online = ws.syncStatusStore.isOnline.value;
            final pending = ws.syncStatusStore.pendingCount.value;
            final offlineMode = ws.settingsStore.offlineModeEnabled.value;
            // Gene - Dec, 23, 2026: mark sync status as live region and use full 48dp sync button target
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    child: GenexyncStatusBadge(
                      label: offlineMode
                          ? (pending > 0 ? 'Offline ($pending)' : 'Offline ON')
                          : (online ? 'Online-Only' : 'No Network'),
                      color: !online
                          ? statusColors.critical
                          : (offlineMode
                                ? statusColors.warning
                                : statusColors.synced),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Sync now',
                  icon: const Icon(Icons.sync_rounded, size: 20),
                  onPressed: ws.syncStatusStore.syncNow,
                ),
              ],
            );
            // return Row(
            //   mainAxisSize: MainAxisSize.min,
            //   children: [
            //     Flexible(
            //       child: GenexyncStatusBadge(...),
            //     ),
            //     const SizedBox(width: 4),
            //     IconButton(
            //       tooltip: 'Sync now',
            //       visualDensity: VisualDensity.compact,
            //       padding: const EdgeInsets.all(6),
            //       constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            //       icon: const Icon(Icons.sync_rounded, size: 18),
            //       onPressed: ws.syncStatusStore.syncNow,
            //     ),
            //   ],
            // );
            // return Row(
            //   mainAxisSize: MainAxisSize.min,
            //   children: [
            //     GxStatusBadge(
            //       label: offlineMode
            //           ? (pending > 0 ? 'Offline ($pending)' : 'Offline ON')
            //           : (online ? 'Online-Only' : 'No Network'),
            //       color: !online
            //           ? statusColors.critical
            //           : (offlineMode ? statusColors.warning : statusColors.synced),
            //     ),
            //     const SizedBox(width: 8),
            //     IconButton(
            //       tooltip: 'Sync now',
            //       icon: const Icon(Icons.sync_rounded, size: 20),
            //       onPressed: ws.syncStatusStore.syncNow,
            //     ),
            //   ],
            // );
          },
        );

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                // Gene - Dec, 23, 2026: group sidebar and main workspace for predictable keyboard traversal
                FocusTraversalGroup(
                  child: SizedBox(
                    // Gene - Dec, 25, 2026: widen sidebar so Transfers + count badge fit on one line
                    width: 272,
                    // width: 248,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: NeumorphicSurface(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Gene - Dec, 8, 2026: pair genexync logo with org and mode header in wide sidebar
                            Row(
                              children: [
                                const GenexyncLogo(size: 32),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ws.org.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        ws.isDemoMode
                                            ? 'genexync · Local Demo (${ws.org.role})'
                                            : 'genexync · Cloud (${ws.org.role})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Expanded(
                              child: SignalBuilder(
                                builder: (context) {
                                  final inTransit =
                                      ws.transferStore.inTransitCount.value;
                                  final pending =
                                      ws.syncStatusStore.pendingCount.value;
                                  return ListView.builder(
                                    itemCount: _items.length,
                                    itemBuilder: (context, i) {
                                      final item = _items[i];
                                      final selected = i == _index;
                                      final badgeCount = i == 3
                                          ? inTransit
                                          : (i == 5 ? pending : 0);

                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: NeumorphicSurface(
                                          recessed: selected,
                                          borderRadius: AppTheme.controlRadius,
                                          borderColor: selected
                                              ? scheme.primary
                                              : null,
                                          padding: EdgeInsets.zero,
                                          child: ListTile(
                                            dense: true,
                                            // Gene - Dec, 23, 2026: expose selected state and descriptive badge label
                                            selected: selected,
                                            selectedColor: scheme.primary,
                                            leading: Icon(
                                              selected
                                                  ? item.selectedIcon
                                                  : item.icon,
                                              size: 19,
                                              color: selected
                                                  ? scheme.primary
                                                  : scheme.onSurfaceVariant,
                                            ),
                                            title: Text(
                                              item.label,
                                              // Gene - Dec, 25, 2026: keep nav labels single-line so Transfers never wraps to Transfer/s
                                              maxLines: 1,
                                              softWrap: false,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: selected
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                  ),
                                            ),
                                            trailing: badgeCount > 0
                                                ? Semantics(
                                                    label: i == 3
                                                        ? '$badgeCount in-transit transfers'
                                                        : '$badgeCount pending sync events',
                                                    excludeSemantics: true,
                                                    child: GenexyncStatusBadge(
                                                      label: '$badgeCount',
                                                      color:
                                                          statusColors.warning,
                                                    ),
                                                  )
                                                : null,
                                            onTap: () =>
                                                setState(() => _index = i),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            const Divider(height: 16),
                            statusPill,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: FocusTraversalGroup(
                    child: Column(
                      children: [
                        AppBar(
                          title: Text(_items[_index].label),
                          automaticallyImplyLeading: false,
                        ),
                        Expanded(child: _buildBody()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (isMedium) {
          return Scaffold(
            appBar: AppBar(
              // Gene - Dec, 8, 2026: show genexync logo in medium app bar without horizontal overflow
              title: Row(
                children: [
                  const GenexyncLogo(size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${ws.org.name} · ${_items[_index].label}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              // title: Text('${ws.org.name} · ${_items[_index].label}'),
              actions: [statusPill],
            ),
            body: Row(
              children: [
                // Gene - Dec, 25, 2026: show transfer and pending-sync counts on medium NavigationRail
                SignalBuilder(
                  builder: (context) {
                    final inTransit = ws.transferStore.inTransitCount.value;
                    final pending = ws.syncStatusStore.pendingCount.value;
                    return NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (var i = 0; i < _items.length; i++)
                          () {
                            final item = _items[i];
                            final badgeCount = i == 3
                                ? inTransit
                                : (i == 5 ? pending : 0);
                            Widget buildIcon(IconData data) => Badge.count(
                              count: badgeCount,
                              isLabelVisible: badgeCount > 0,
                              child: Icon(data),
                            );
                            return NavigationRailDestination(
                              icon: buildIcon(item.icon),
                              selectedIcon: buildIcon(item.selectedIcon),
                              label: Text(item.label),
                            );
                          }(),
                      ],
                    );
                  },
                ),
                // NavigationRail(
                //   selectedIndex: _index,
                //   onDestinationSelected: (i) => setState(() => _index = i),
                //   labelType: NavigationRailLabelType.all,
                //   destinations: [
                //     for (final item in _items)
                //       NavigationRailDestination(
                //         icon: Icon(item.icon),
                //         selectedIcon: Icon(item.selectedIcon),
                //         label: Text(item.label),
                //       ),
                //   ],
                // ),
                const VerticalDivider(width: 1),
                Expanded(child: _buildBody()),
              ],
            ),
          );
        }

        // Compact (< 600dp): bottom NavigationBar
        return Scaffold(
          appBar: AppBar(
            // Gene - Dec, 8, 2026: show genexync logo in compact app bar without horizontal overflow
            title: Row(
              children: [
                const GenexyncLogo(size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _items[_index].label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            // title: Text(
            //   _items[_index].label,
            //   overflow: TextOverflow.ellipsis,
            // ),
            actions: [statusPill],
          ),
          body: _buildBody(),
          // Gene - Dec, 25, 2026: add full label tooltips and count badges on compact bottom nav
          bottomNavigationBar: SignalBuilder(
            builder: (context) {
              final inTransit = ws.transferStore.inTransitCount.value;
              final pending = ws.syncStatusStore.pendingCount.value;
              return NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  for (var i = 0; i < _items.length; i++)
                    () {
                      final item = _items[i];
                      final badgeCount = i == 3
                          ? inTransit
                          : (i == 5 ? pending : 0);
                      Widget buildIcon(IconData data) => Badge.count(
                        count: badgeCount,
                        isLabelVisible: badgeCount > 0,
                        child: Icon(data),
                      );
                      return NavigationDestination(
                        icon: buildIcon(item.icon),
                        selectedIcon: buildIcon(item.selectedIcon),
                        label: item.label.split(' ').first,
                        tooltip: item.label,
                      );
                    }(),
                ],
              );
            },
          ),
          // bottomNavigationBar: NavigationBar(
          //   selectedIndex: _index,
          //   onDestinationSelected: (i) => setState(() => _index = i),
          //   destinations: [
          //     for (final item in _items)
          //       NavigationDestination(
          //         icon: Icon(item.icon),
          //         selectedIcon: Icon(item.selectedIcon),
          //         label: item.label.split(' ').first,
          //       ),
          //   ],
          // ),
        );
      },
    );
  }
}
