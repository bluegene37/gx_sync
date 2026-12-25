// Gene - Dec, 25, 2026: declarative go_router configuration with stateful workspace shell and auth redirects
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
// Gene - Dec, 25, 2026: register Milestone 6 Analytics screen in router
import 'package:genexync/ui/features/analytics/analytics_screen.dart';
import 'package:genexync/ui/features/auth/workspace_entry_screen.dart';
import 'package:genexync/ui/features/catalog/catalog_setup_screen.dart';
import 'package:genexync/ui/features/overview/overview_screen.dart';
import 'package:genexync/ui/features/pos/pos_terminal_screen.dart';
// Gene - Dec, 25, 2026: register Milestone 5 Stocktakes and Procurement screens in router
import 'package:genexync/ui/features/procurement/procurement_screen.dart';
import 'package:genexync/ui/features/receiving/receive_adjust_screen.dart';
import 'package:genexync/ui/features/settings/settings_sync_screen.dart';
import 'package:genexync/ui/features/shell/adaptive_workspace_shell.dart';
import 'package:genexync/ui/features/stocktakes/stocktakes_screen.dart';
import 'package:genexync/ui/features/transfers/transfers_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppRoutes {
  static const entry = '/entry';
  static const overview = '/overview';
  static const pos = '/pos';
  static const receiving = '/receiving';
  static const transfers = '/transfers';
  static const catalog = '/catalog';
  static const settings = '/settings';
  static const stocktakes = '/stocktakes';
  static const procurement = '/procurement';
  static const analytics = '/analytics';

  static const shellPaths = [
    overview,
    pos,
    receiving,
    transfers,
    catalog,
    settings,
    stocktakes,
    procurement,
    analytics,
  ];
}

class WorkspaceRouteNotifier extends ChangeNotifier {
  WorkspaceRouteNotifier(WorkspaceSessionStore sessionStore) {
    _unsubscribe = sessionStore.activeWorkspace.subscribe((_) {
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  late final void Function() _unsubscribe;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _unsubscribe();
    super.dispose();
  }
}

GoRouter createGenexyncRouter({
  required WorkspaceSessionStore sessionStore,
  required SettingsStore settingsStore,
  required WorkspaceRouteNotifier refreshListenable,
  String initialLocation = AppRoutes.entry,
}) {
  Widget fallbackEntry() => WorkspaceEntryScreen(
    sessionStore: sessionStore,
    settingsStore: settingsStore,
  );

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final hasWorkspace = sessionStore.activeWorkspace.value != null;
      final loc = state.matchedLocation;

      if (!hasWorkspace) {
        return loc == AppRoutes.entry ? null : AppRoutes.entry;
      }
      if (loc == AppRoutes.entry || loc == '/') {
        return AppRoutes.overview;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.entry,
        pageBuilder: (context, state) =>
            NoTransitionPage<void>(key: state.pageKey, child: fallbackEntry()),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          final ws = sessionStore.activeWorkspace.value;
          final child = ws == null
              ? fallbackEntry()
              : AdaptiveWorkspaceShell(
                  workspace: ws,
                  sessionStore: sessionStore,
                  navigationShell: navigationShell,
                );
          return NoTransitionPage<void>(key: state.pageKey, child: child);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.overview,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return OverviewScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pos,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return PosTerminalScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.receiving,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return ReceiveAdjustScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.transfers,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return TransfersScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.catalog,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return CatalogSetupScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return SettingsSyncScreen(
                    workspace: ws,
                    sessionStore: sessionStore,
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stocktakes,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return StocktakesScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.procurement,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return ProcurementScreen(workspace: ws);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) {
                  final ws = sessionStore.activeWorkspace.value;
                  if (ws == null) return fallbackEntry();
                  return AnalyticsScreen(workspace: ws);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => fallbackEntry(),
  );
}
