import 'package:gx_sync/core/db/app_database.dart';
// Gene - Dec, 6, 2026: wire SettingsStore so users can toggle Offline Mode in the UI
import 'package:gx_sync/core/state/settings_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Environment configuration injected via --dart-define (never hardcoded).
// Gene - Dec, 6, 2026: support Supabase publishableKey alongside anonKey fallback
class GxSyncEnv {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabasePublishableKey =>
      _publishableKey.isNotEmpty ? _publishableKey : _anonKey;

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}

Future<void> initializeGxSyncBackend() async {
  if (GxSyncEnv.isSupabaseConfigured) {
    await Supabase.initialize(
      url: GxSyncEnv.supabaseUrl,
      publishableKey: GxSyncEnv.supabasePublishableKey,
    );
  }
}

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

/// Phase 1 diagnostic shell confirming Drift + Signals + Supabase wiring.
/// Phase 2 (Warehouse/Location UI) and Phase 3 (POS UI) mount on top of this core.
class GxSyncApp extends StatefulWidget {
  const GxSyncApp({super.key, this.database});

  final AppDatabase? database;

  @override
  State<GxSyncApp> createState() => _GxSyncAppState();
}

class _GxSyncAppState extends State<GxSyncApp> {
  late final AppDatabase _db;
  late final bool _ownsDb;
  // Gene - Dec, 6, 2026: add reactive device settings store for optional Offline Mode
  late final SettingsStore _settingsStore;
  final _dbReady = signal<bool>(false);
  final _statusText = signal<String>('Initializing local Drift database...');

  @override
  void initState() {
    super.initState();
    _ownsDb = widget.database == null;
    _db = widget.database ?? AppDatabase();
    _settingsStore = SettingsStore(db: _db);
    _verifyLocalDb();
  }

  Future<void> _toggleOfflineMode(bool enabled) async {
    try {
      await _settingsStore.setOfflineModeEnabled(enabled);
    } on PendingSyncEventsException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString())),
      );
    }
  }

  Future<void> _verifyLocalDb() async {
    try {
      await _db.customSelect('SELECT 1').getSingle();
      if (!mounted) return;
      batch(() {
        _dbReady.value = true;
        _statusText.value = GxSyncEnv.isSupabaseConfigured
            ? 'Drift offline DB ready | Supabase configured'
            : 'Drift offline DB ready | Offline-only mode (pass --dart-define SUPABASE_URL & SUPABASE_ANON_KEY to connect)';
      });
    } catch (err) {
      if (!mounted) return;
      _statusText.value = 'Local DB error: $err';
    }
  }

  @override
  void dispose() {
    // Gene - Dec, 6, 2026: cancel settings stream before closing DB
    _settingsStore.dispose();
    if (_ownsDb) {
      _db.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'gx_sync',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('gx_sync Core')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            // Gene - Dec, 6, 2026: show Device Settings Offline Mode switch alongside status
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SignalBuilder(
                builder: (context) {
                  final ready = _dbReady.value;
                  final offlineOn = _settingsStore.offlineModeEnabled.value;
                  final updating = _settingsStore.isUpdatingOfflineMode.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ready ? Icons.check_circle_outline : Icons.sync,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'gx_sync Phase 1 - Inventory & Sync Core',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _statusText.value,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: SwitchListTile(
                          title: const Text('Offline Mode'),
                          subtitle: Text(
                            offlineOn
                                ? 'Enabled: sales and transfers queue locally in Drift and sync on reconnect.'
                                : 'Off (Online-Only): requires internet and writes directly to Supabase.',
                          ),
                          value: offlineOn,
                          onChanged: updating ? null : _toggleOfflineMode,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            // // Gene - Dec, 6, 2026: use SignalBuilder instead of deprecated Watch in signals_flutter 7.1
            // child: SignalBuilder(
            //   builder: (context) {
            //     final ready = _dbReady.value;
            //     return Column(
            //       mainAxisSize: MainAxisSize.min,
            //       children: [
            //         Icon(
            //           ready ? Icons.check_circle_outline : Icons.sync,
            //           size: 48,
            //         ),
            //         const SizedBox(height: 12),
            //         const Text(
            //           'gx_sync Phase 1 - Offline Inventory & Sync Core',
            //           textAlign: TextAlign.center,
            //         ),
            //         const SizedBox(height: 8),
            //         Text(
            //           _statusText.value,
            //           textAlign: TextAlign.center,
            //         ),
            //       ],
            //     );
            //   },
            // ),
            // child: Watch((context) {
            //   final ready = _dbReady.value;
            //   return Column(
            //     mainAxisSize: MainAxisSize.min,
            //     children: [
            //       Icon(
            //         ready ? Icons.check_circle_outline : Icons.sync,
            //         size: 48,
            //       ),
            //       const SizedBox(height: 12),
            //       const Text(
            //         'gx_sync Phase 1 — Offline Inventory & Sync Core',
            //         textAlign: TextAlign.center,
            //       ),
            //       const SizedBox(height: 8),
            //       Text(
            //         _statusText.value,
            //         textAlign: TextAlign.center,
            //       ),
            //     ],
            //   );
            // }),
          ),
        ),
      ),
    );
  }
}
