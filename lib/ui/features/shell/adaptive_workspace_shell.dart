// Gene - Dec, 25, 2026: support go_router StatefulNavigationShell and Cmd+K command palette
import 'package:flutter/services.dart';
import 'package:genexync/app/app_router.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 25, 2026: wire Milestone 6 Analytics screen into adaptive shell
import 'package:genexync/ui/features/analytics/analytics_screen.dart';
import 'package:genexync/ui/features/catalog/catalog_setup_screen.dart';
import 'package:genexync/ui/features/overview/overview_screen.dart';
// Gene - Dec, 20, 2026: wire Phase 3 Hybrid POS screen into shell navigation
import 'package:genexync/ui/features/pos/pos_terminal_screen.dart';
// Gene - Dec, 25, 2026: wire Milestone 5 Stocktakes and Procurement screens into adaptive shell
import 'package:genexync/ui/features/procurement/procurement_screen.dart';
import 'package:genexync/ui/features/receiving/receive_adjust_screen.dart';
import 'package:genexync/ui/features/settings/settings_sync_screen.dart';
import 'package:genexync/ui/features/stocktakes/stocktakes_screen.dart';
import 'package:genexync/ui/features/transfers/transfers_screen.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/command_palette_dialog.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:go_router/go_router.dart';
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
  // Gene - Dec, 25, 2026: accept optional StatefulNavigationShell for go_router integration
  const AdaptiveWorkspaceShell({
    super.key,
    required this.workspace,
    required this.sessionStore,
    this.navigationShell,
  });

  final ActiveWorkspace workspace;
  final WorkspaceSessionStore sessionStore;
  final StatefulNavigationShell? navigationShell;

  @override
  State<AdaptiveWorkspaceShell> createState() => _AdaptiveWorkspaceShellState();
}

class _AdaptiveWorkspaceShellState extends State<AdaptiveWorkspaceShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Gene - Dec, 30, 2026: attach global HID wedge scanner while workspace shell is mounted
    widget.workspace.hidScanner.attach();
  }

  @override
  void didUpdateWidget(covariant AdaptiveWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspace != widget.workspace) {
      oldWidget.workspace.hidScanner.detach();
      widget.workspace.hidScanner.attach();
    }
  }

  @override
  void dispose() {
    widget.workspace.hidScanner.detach();
    super.dispose();
  }

  int get _currentIndex => widget.navigationShell?.currentIndex ?? _index;

  void _selectIndex(int i) {
    final shell = widget.navigationShell;
    if (shell != null) {
      shell.goBranch(i, initialLocation: i == shell.currentIndex);
    } else {
      setState(() => _index = i);
    }
  }

  // Gene - Dec, 30, 2026: support parameterized deep links when mounted under GoRouter or standalone shell
  void _navigateToRoute(String route) {
    final idx = AppRoutes.shellPaths.indexOf(route);
    if (idx >= 0) {
      _selectIndex(idx);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(route);
      return;
    }
    final pathIdx = AppRoutes.shellPaths.indexOf(Uri.parse(route).path);
    if (pathIdx >= 0) {
      _selectIndex(pathIdx);
    }
  }
  // void _navigateToRoute(String route) {
  //   final idx = AppRoutes.shellPaths.indexOf(route);
  //   if (idx >= 0) {
  //     _selectIndex(idx);
  //     return;
  //   }
  //   final router = GoRouter.maybeOf(context);
  //   router?.go(route);
  // }

  Future<void> _openCommandPalette() {
    return CommandPaletteDialog.show(
      context: context,
      workspace: widget.workspace,
      onNavigateRoute: _navigateToRoute,
    );
  }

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
    // Gene - Dec, 25, 2026: add Stocktakes and Procurement destinations (wide sidebar, medium rail, compact drawer)
    _NavItem(
      label: 'Stocktakes',
      icon: Icons.fact_check_outlined,
      selectedIcon: Icons.fact_check,
    ),
    _NavItem(
      label: 'Procurement',
      icon: Icons.shopping_bag_outlined,
      selectedIcon: Icons.shopping_bag,
    ),
    _NavItem(
      label: 'Analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights,
    ),
  ];

  Widget _buildBody() {
    // Gene - Dec, 25, 2026: render StatefulNavigationShell when mounted inside go_router
    final shell = widget.navigationShell;
    if (shell != null) return shell;
    return switch (_currentIndex) {
      0 => OverviewScreen(workspace: widget.workspace),
      1 => PosTerminalScreen(workspace: widget.workspace),
      2 => ReceiveAdjustScreen(workspace: widget.workspace),
      3 => TransfersScreen(workspace: widget.workspace),
      4 => CatalogSetupScreen(workspace: widget.workspace),
      5 => SettingsSyncScreen(
        workspace: widget.workspace,
        sessionStore: widget.sessionStore,
      ),
      6 => StocktakesScreen(workspace: widget.workspace),
      7 => ProcurementScreen(workspace: widget.workspace),
      _ => AnalyticsScreen(workspace: widget.workspace),
    };
  }
  // Widget _buildBody() => switch (_index) {
  //   0 => OverviewScreen(workspace: widget.workspace),
  //   1 => PosTerminalScreen(workspace: widget.workspace),
  //   2 => ReceiveAdjustScreen(workspace: widget.workspace),
  //   3 => TransfersScreen(workspace: widget.workspace),
  //   4 => CatalogSetupScreen(workspace: widget.workspace),
  //   _ => SettingsSyncScreen(
  //     workspace: widget.workspace,
  //     sessionStore: widget.sessionStore,
  //   ),
  // };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);
    final ws = widget.workspace;

    // Gene - Dec, 25, 2026: bind Cmd+K / Ctrl+K globally across all shell viewports
    final activeIndex = _currentIndex.clamp(0, _items.length - 1);
    final commandButton = IconButton(
      key: const ValueKey('open-command-palette'),
      tooltip: 'Command palette (Cmd+K)',
      icon: const Icon(Icons.search_rounded, size: 20),
      onPressed: _openCommandPalette,
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _openCommandPalette,
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _openCommandPalette,
      },
      child: LayoutBuilder(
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
                            ? (pending > 0
                                  ? 'Offline ($pending)'
                                  : 'Offline ON')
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
                                    final openPos = ws
                                        .warehouseOpsStore
                                        .openPurchaseOrdersCount
                                        .value;
                                    return ListView.builder(
                                      itemCount: _items.length,
                                      itemBuilder: (context, i) {
                                        final item = _items[i];
                                        final selected = i == activeIndex;
                                        final badgeCount = i == 3
                                            ? inTransit
                                            : (i == 5
                                                  ? pending
                                                  : (i == 7 ? openPos : 0));

                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: NeumorphicSurface(
                                            recessed: selected,
                                            borderRadius:
                                                AppTheme.controlRadius,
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
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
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
                                                      child:
                                                          GenexyncStatusBadge(
                                                            label:
                                                                '$badgeCount',
                                                            color: statusColors
                                                                .warning,
                                                          ),
                                                    )
                                                  : null,
                                              onTap: () => _selectIndex(i),
                                              // onTap: () =>
                                              //     setState(() => _index = i),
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
                            title: Text(_items[activeIndex].label),
                            automaticallyImplyLeading: false,
                            actions: [
                              OutlinedButton.icon(
                                key: const ValueKey('open-command-palette'),
                                onPressed: _openCommandPalette,
                                icon: const Icon(
                                  Icons.search_rounded,
                                  size: 16,
                                ),
                                label: const Text('Quick Jump (Cmd+K)'),
                              ),
                              const SizedBox(width: 12),
                            ],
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
                        '${ws.org.name} · ${_items[activeIndex].label}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                // title: Text('${ws.org.name} · ${_items[_index].label}'),
                actions: [if (width >= 460) commandButton, statusPill],
              ),
              body: Row(
                children: [
                  // Gene - Dec, 25, 2026: show transfer and pending-sync counts on medium NavigationRail
                  SignalBuilder(
                    builder: (context) {
                      final inTransit = ws.transferStore.inTransitCount.value;
                      final pending = ws.syncStatusStore.pendingCount.value;
                      final openPos =
                          ws.warehouseOpsStore.openPurchaseOrdersCount.value;
                      // Gene - Dec, 25, 2026: allow medium NavigationRail to scroll vertically when 8+ modules exist
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 56,
                          ),
                          child: IntrinsicHeight(
                            child: NavigationRail(
                              selectedIndex: activeIndex,
                              onDestinationSelected: _selectIndex,
                              labelType: NavigationRailLabelType.all,
                              destinations: [
                                for (var i = 0; i < _items.length; i++)
                                  () {
                                    final item = _items[i];
                                    final badgeCount = i == 3
                                        ? inTransit
                                        : (i == 5
                                              ? pending
                                              : (i == 7 ? openPos : 0));
                                    Widget buildIcon(IconData data) =>
                                        Badge.count(
                                          count: badgeCount,
                                          isLabelVisible: badgeCount > 0,
                                          child: Icon(data),
                                        );
                                    return NavigationRailDestination(
                                      icon: buildIcon(item.icon),
                                      selectedIcon: buildIcon(
                                        item.selectedIcon,
                                      ),
                                      label: Text(item.label),
                                    );
                                  }(),
                              ],
                            ),
                          ),
                        ),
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

          // Compact (< 600dp): keep 6 core tabs in bottom NavigationBar and expose extra modules in Drawer
          final compactBottomCount = 6;
          return Scaffold(
            drawer: Drawer(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    ListTile(
                      leading: const GenexyncLogo(size: 28),
                      title: Text(ws.org.name),
                      subtitle: Text(ws.org.role),
                    ),
                    const Divider(),
                    for (var i = 0; i < _items.length; i++)
                      ListTile(
                        leading: Icon(
                          i == activeIndex
                              ? _items[i].selectedIcon
                              : _items[i].icon,
                        ),
                        title: Text(_items[i].label),
                        selected: i == activeIndex,
                        onTap: () {
                          Navigator.of(context).pop();
                          _selectIndex(i);
                        },
                      ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.search_rounded),
                      title: const Text('Quick Jump (Cmd+K)'),
                      onTap: () {
                        Navigator.of(context).pop();
                        _openCommandPalette();
                      },
                    ),
                  ],
                ),
              ),
            ),
            appBar: AppBar(
              // Gene - Dec, 8, 2026: show genexync logo in compact app bar without horizontal overflow
              title: Row(
                children: [
                  const GenexyncLogo(size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _items[activeIndex].label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [if (width >= 460) commandButton, statusPill],
            ),
            body: _buildBody(),
            // Gene - Dec, 25, 2026: add full label tooltips and count badges on compact bottom nav
            bottomNavigationBar: SignalBuilder(
              builder: (context) {
                final inTransit = ws.transferStore.inTransitCount.value;
                final pending = ws.syncStatusStore.pendingCount.value;
                return NavigationBar(
                  selectedIndex: activeIndex < compactBottomCount
                      ? activeIndex
                      : 0,
                  onDestinationSelected: _selectIndex,
                  destinations: [
                    for (var i = 0; i < compactBottomCount; i++)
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
          );
        },
      ),
    );
  }
}
