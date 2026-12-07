// Gene - Dec, 8, 2026: update package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/features/auth/workspace_entry_screen.dart';
import 'package:genexync/ui/features/shell/adaptive_workspace_shell.dart';
import 'package:genexync/ui/theme/app_theme.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/features/auth/workspace_entry_screen.dart';
// import 'package:gx_sync/ui/features/shell/adaptive_workspace_shell.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Environment configuration injected via --dart-define (never hardcoded).
// Gene - Dec, 8, 2026: rename env config and app root to genexync
class GenexyncEnv {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabasePublishableKey =>
      _publishableKey.isNotEmpty ? _publishableKey : _anonKey;

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}

Future<void> initializeGenexyncBackend() async {
  if (GenexyncEnv.isSupabaseConfigured) {
    await Supabase.initialize(
      url: GenexyncEnv.supabaseUrl,
      publishableKey: GenexyncEnv.supabasePublishableKey,
    );
  }
}

// class GxSyncEnv {
//   static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
//   static const _publishableKey =
//       String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
//   static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
//
//   static String get supabasePublishableKey =>
//       _publishableKey.isNotEmpty ? _publishableKey : _anonKey;
//
//   static bool get isSupabaseConfigured =>
//       supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
// }
//
// Future<void> initializeGxSyncBackend() async {
//   if (GxSyncEnv.isSupabaseConfigured) {
//     await Supabase.initialize(
//       url: GxSyncEnv.supabaseUrl,
//       publishableKey: GxSyncEnv.supabasePublishableKey,
//     );
//   }
// }

// class GxSyncEnv {
//   static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
//   static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
//
//   static bool get isSupabaseConfigured =>
//       supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
// }
//
// Future<void> initializeGxSyncBackend() async {
//   if (GxSyncEnv.isSupabaseConfigured) {
//     await Supabase.initialize(
//       url: GxSyncEnv.supabaseUrl,
//       anonKey: GxSyncEnv.supabaseAnonKey,
//     );
//   }
// }

// Gene - Dec, 6, 2026: wire WorkspaceSessionStore so GxSyncApp routes cleanly between Auth/Demo entry and the Phase 2 Neumorphic management shell
class GenexyncApp extends StatefulWidget {
  const GenexyncApp({
    super.key,
    this.database,
    this.sessionStore,
  });

  final AppDatabase? database;
  final WorkspaceSessionStore? sessionStore;

  @override
  State<GenexyncApp> createState() => _GenexyncAppState();
}

class _GenexyncAppState extends State<GenexyncApp> {
  late final AppDatabase _db;
  late final bool _ownsDb;
  late final SettingsStore _settingsStore;
  late final WorkspaceSessionStore _sessionStore;
  late final bool _ownsSession;

  @override
  void initState() {
    super.initState();
    _ownsDb = widget.database == null;
    _db = widget.database ?? AppDatabase();
    _settingsStore = SettingsStore(db: _db);
    _ownsSession = widget.sessionStore == null;
    _sessionStore = widget.sessionStore ??
        WorkspaceSessionStore(
          db: _db,
          isSupabaseConfigured: GenexyncEnv.isSupabaseConfigured,
        );
    _sessionStore.restoreSupabaseSessionIfPresent();
  }

  @override
  void dispose() {
    _settingsStore.dispose();
    if (_ownsSession) {
      _sessionStore.dispose();
    }
    if (_ownsDb) {
      _db.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (context) {
        final mode = _settingsStore.themeMode.value;
        final workspace = _sessionStore.activeWorkspace.value;

        return MaterialApp(
          title: 'genexync',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: workspace == null
              ? WorkspaceEntryScreen(
                  sessionStore: _sessionStore,
                  settingsStore: _settingsStore,
                )
              : AdaptiveWorkspaceShell(
                  workspace: workspace,
                  sessionStore: _sessionStore,
                ),
        );
      },
    );
  }
}

// class GxSyncApp extends StatefulWidget {
//   const GxSyncApp({
//     super.key,
//     this.database,
//     this.sessionStore,
//   });
//
//   final AppDatabase? database;
//   final WorkspaceSessionStore? sessionStore;
//
//   @override
//   State<GxSyncApp> createState() => _GxSyncAppState();
// }
//
// class _GxSyncAppState extends State<GxSyncApp> {
//   late final AppDatabase _db;
//   late final bool _ownsDb;
//   late final SettingsStore _settingsStore;
//   late final WorkspaceSessionStore _sessionStore;
//   late final bool _ownsSession;
//
//   @override
//   void initState() {
//     super.initState();
//     _ownsDb = widget.database == null;
//     _db = widget.database ?? AppDatabase();
//     _settingsStore = SettingsStore(db: _db);
//     _ownsSession = widget.sessionStore == null;
//     _sessionStore = widget.sessionStore ??
//         WorkspaceSessionStore(
//           db: _db,
//           isSupabaseConfigured: GxSyncEnv.isSupabaseConfigured,
//         );
//     _sessionStore.restoreSupabaseSessionIfPresent();
//   }
//
//   @override
//   void dispose() {
//     _settingsStore.dispose();
//     if (_ownsSession) {
//       _sessionStore.dispose();
//     }
//     if (_ownsDb) {
//       _db.close();
//     }
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return SignalBuilder(
//       builder: (context) {
//         final mode = _settingsStore.themeMode.value;
//         final workspace = _sessionStore.activeWorkspace.value;
//
//         return MaterialApp(
//           title: 'gx_sync',
//           debugShowCheckedModeBanner: false,
//           theme: AppTheme.lightTheme,
//           darkTheme: AppTheme.darkTheme,
//           themeMode: mode,
//           home: workspace == null
//               ? WorkspaceEntryScreen(
//                   sessionStore: _sessionStore,
//                   settingsStore: _settingsStore,
//                 )
//               : AdaptiveWorkspaceShell(
//                   workspace: workspace,
//                   sessionStore: _sessionStore,
//                 ),
//         );
//       },
//     );
//   }
// }

// /// Phase 1 diagnostic shell confirming Drift + Signals + Supabase wiring.
// class GxSyncApp extends StatefulWidget {
//   const GxSyncApp({super.key, this.database});
//   final AppDatabase? database;
//   @override
//   State<GxSyncApp> createState() => _GxSyncAppState();
// }
