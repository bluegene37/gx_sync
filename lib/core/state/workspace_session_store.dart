import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/supabase_admin_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/catalog_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/state/transfer_store.dart';
import 'package:genexync/core/sync/sync_engine.dart';
import 'package:signals_flutter/signals_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/repositories/catalog_repository.dart';
// import 'package:gx_sync/core/repositories/inventory_repository.dart';
// import 'package:gx_sync/core/services/connectivity_service.dart';
// import 'package:gx_sync/core/services/local_demo_backend.dart';
// import 'package:gx_sync/core/services/supabase_admin_service.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';
// import 'package:gx_sync/core/services/workspace_admin_service.dart';
// import 'package:gx_sync/core/state/catalog_store.dart';
// import 'package:gx_sync/core/state/inventory_store.dart';
// import 'package:gx_sync/core/state/node_tree_store.dart';
// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/state/sync_status_store.dart';
// import 'package:gx_sync/core/state/transfer_store.dart';
// import 'package:gx_sync/core/sync/sync_engine.dart';

/// Controllable connectivity monitor for Local Demo mode so users can test
/// Online-Only blocking vs Offline Mode queueing directly in the UI.
class DemoConnectivityMonitor implements ConnectivityMonitor {
  DemoConnectivityMonitor({bool initialOnline = true})
      : _online = initialOnline;

  bool _online;
  final _ctrl = StreamController<bool>.broadcast();

  bool get currentOnline => _online;

  void setOnline(bool value) {
    if (_online == value) return;
    _online = value;
    if (!_ctrl.isClosed) {
      _ctrl.add(value);
    }
  }

  @override
  Stream<bool> get onOnlineChanged => _ctrl.stream;

  @override
  Future<bool> isOnline() async => _online;

  // Gene - Dec, 6, 2026: close broadcast connectivity controller without awaiting to prevent FakeAsync teardown hang
  Future<void> dispose() async {
    if (!_ctrl.isClosed) {
      unawaited(_ctrl.close());
    }
  }
  // Future<void> dispose() => _ctrl.close();
}

/// Active org session holding all live repositories, sync engine, and Signals stores.
class ActiveWorkspace {
  ActiveWorkspace({
    required this.org,
    required this.isDemoMode,
    required this.deviceId,
    required this.db,
    required this.adminService,
    required this.catalogRepository,
    required this.inventoryRepository,
    required this.syncEngine,
    required this.syncStatusStore,
    required this.nodeTreeStore,
    required this.inventoryStore,
    required this.catalogStore,
    required this.transferStore,
    required this.settingsStore,
    this.demoConnectivity,
  });

  final OrgSummary org;
  final bool isDemoMode;
  final String deviceId;
  final AppDatabase db;
  final WorkspaceAdminService adminService;
  final CatalogRepository catalogRepository;
  final InventoryRepository inventoryRepository;
  final SyncEngine syncEngine;
  final SyncStatusStore syncStatusStore;
  final NodeTreeStore nodeTreeStore;
  final InventoryStore inventoryStore;
  final CatalogStore catalogStore;
  final TransferStore transferStore;
  final SettingsStore settingsStore;
  final DemoConnectivityMonitor? demoConnectivity;

  /// Runs a master-data admin write and immediately pulls updated rows into Drift.
  Future<T> runAdminAction<T>(
    Future<T> Function(WorkspaceAdminService admin) action,
  ) async {
    final result = await action(adminService);
    await syncEngine.pullNow();
    return result;
  }

  // Gene - Dec, 6, 2026: stop SyncEngine timers synchronously first, cancel subscriber stores, then close stream controllers cleanly
  Future<void> dispose() async {
    syncEngine.stopTimers();
    await syncStatusStore.dispose();
    await settingsStore.dispose();
    await transferStore.dispose();
    await catalogStore.dispose();
    await inventoryStore.dispose();
    await nodeTreeStore.dispose();
    await syncEngine.dispose();
    await demoConnectivity?.dispose();
  }

  // // Gene - Dec, 6, 2026: stop SyncEngine timers first so widget dispose never leaves periodic timers dangling
  // Future<void> dispose() async {
  //   await syncEngine.dispose();
  //   await settingsStore.dispose();
  //   await transferStore.dispose();
  //   await catalogStore.dispose();
  //   await inventoryStore.dispose();
  //   await nodeTreeStore.dispose();
  //   await syncStatusStore.dispose();
  //   await demoConnectivity?.dispose();
  // }

  // Future<void> dispose() async {
  //   await settingsStore.dispose();
  //   await transferStore.dispose();
  //   await catalogStore.dispose();
  //   await inventoryStore.dispose();
  //   await nodeTreeStore.dispose();
  //   await syncStatusStore.dispose();
  //   await syncEngine.dispose();
  //   await demoConnectivity?.dispose();
  // }
}

class WorkspaceSessionStore {
  // Gene - Dec, 6, 2026: use Dart 3.14 private named initializing formal
  WorkspaceSessionStore({
    required this._db,
    required this.isSupabaseConfigured,
    // Gene - Dec, 8, 2026: use genexync default local device id
    this.deviceId = 'genexync-device-local',
    // this.deviceId = 'gx-device-local',
    this._supabaseClientProvider,
  }) {
  // WorkspaceSessionStore({
  //   required this._db,
  //   required this.isSupabaseConfigured,
  //   this.deviceId = 'gx-device-local',
  //   SupabaseClient Function()? supabaseClientProvider,
  // }) : _supabaseClientProvider = supabaseClientProvider {
    activeWorkspace = signal<ActiveWorkspace?>(null);
    availableOrgs = signal<List<OrgSummary>>(const []);
    isAuthenticated = signal<bool>(false);
    userEmail = signal<String?>(null);
    isLoading = signal<bool>(false);
    errorMessage = signal<String?>(null);
  }

  final AppDatabase _db;
  final bool isSupabaseConfigured;
  final String deviceId;
  final SupabaseClient Function()? _supabaseClientProvider;

  late final Signal<ActiveWorkspace?> activeWorkspace;
  late final Signal<List<OrgSummary>> availableOrgs;
  late final Signal<bool> isAuthenticated;
  late final Signal<String?> userEmail;
  late final Signal<bool> isLoading;
  late final Signal<String?> errorMessage;

  SupabaseClient get _client =>
      _supabaseClientProvider?.call() ?? Supabase.instance.client;

  Future<void> restoreSupabaseSessionIfPresent() async {
    if (!isSupabaseConfigured) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    batch(() {
      isAuthenticated.value = true;
      userEmail.value = user.email;
    });
    await _loadSupabaseOrgs(autoEnterSingle: true);
  }

  Future<void> signInWithSupabase({
    required String email,
    required String password,
  }) async {
    if (!isSupabaseConfigured) {
      errorMessage.value =
          'Supabase is not configured. Pass --dart-define SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY, or use Local Demo Mode.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      batch(() {
        isAuthenticated.value = res.user != null;
        userEmail.value = res.user?.email;
      });
      await _loadSupabaseOrgs(autoEnterSingle: true);
    } catch (err) {
      errorMessage.value = err.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signUpWithSupabase({
    required String email,
    required String password,
  }) async {
    if (!isSupabaseConfigured) {
      errorMessage.value =
          'Supabase is not configured. Pass --dart-define SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.';
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session == null) {
        errorMessage.value =
            'Account created! Check your inbox to verify your email, then sign in.';
      } else {
        batch(() {
          isAuthenticated.value = true;
          userEmail.value = res.user?.email;
        });
        await _loadSupabaseOrgs(autoEnterSingle: true);
      }
    } catch (err) {
      errorMessage.value = err.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadSupabaseOrgs({required bool autoEnterSingle}) async {
    final admin = SupabaseAdminService(_client);
    final orgs = await admin.listOrganizations();
    availableOrgs.value = orgs;
    if (autoEnterSingle && orgs.length == 1) {
      await enterSupabaseOrg(orgs.first);
    }
  }

  Future<void> createAndEnterSupabaseOrg({
    required String name,
    required String slug,
    String mainWarehouseName = 'Main Warehouse',
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final admin = SupabaseAdminService(_client);
      final org = await admin.createOrganization(
        name: name,
        slug: slug,
        mainWarehouseName: mainWarehouseName,
      );
      availableOrgs.value = [...availableOrgs.value, org];
      await enterSupabaseOrg(org);
    } catch (err) {
      errorMessage.value = err.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> enterSupabaseOrg(OrgSummary org) async {
    await _disposeActiveWorkspace();
    final admin = SupabaseAdminService(_client);
    final remote = SupabaseSyncService(_client);
    final connectivity = DeviceConnectivityMonitor();
    await _mountWorkspace(
      org: org,
      isDemoMode: false,
      admin: admin,
      remote: remote,
      connectivity: connectivity,
    );
  }

  Future<void> enterDemoWorkspace({
    LocalDemoBackend? backend,
    DemoConnectivityMonitor? demoConnectivity,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      await _disposeActiveWorkspace();
      final demo = backend ?? LocalDemoBackend();
      final org = (await demo.listOrganizations()).first;
      final connectivity = demoConnectivity ?? DemoConnectivityMonitor();

      await _mountWorkspace(
        org: org,
        isDemoMode: true,
        admin: demo,
        remote: demo,
        connectivity: connectivity,
        demoConnectivity: connectivity,
      );
    } catch (err) {
      errorMessage.value = err.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _mountWorkspace({
    required OrgSummary org,
    required bool isDemoMode,
    required WorkspaceAdminService admin,
    required SyncRemoteService remote,
    required ConnectivityMonitor connectivity,
    DemoConnectivityMonitor? demoConnectivity,
  }) async {
    late final SyncEngine engine;
    engine = SyncEngine(
      db: _db,
      remote: remote,
      connectivity: connectivity,
      orgId: org.id,
      deviceId: deviceId,
    );

    final catalogRepo = CatalogRepository(_db);
    final inventoryRepo = InventoryRepository(
      _db,
      remote: remote,
      connectivity: connectivity,
      onLocalMutation: engine.scheduleDebouncedSync,
      onOnlineWriteCommitted: engine.pullNow,
    );

    final nodeTreeStore = NodeTreeStore(db: _db, orgId: org.id);
    final inventoryStore = InventoryStore(
      db: _db,
      orgId: org.id,
      nodeTreeStore: nodeTreeStore,
    );
    final catalogStore = CatalogStore(
      catalogRepository: catalogRepo,
      orgId: org.id,
    );
    final transferStore = TransferStore(db: _db, orgId: org.id);
    final syncStatusStore = SyncStatusStore(
      db: _db,
      engine: engine,
      orgId: org.id,
    );
    final settingsStore = SettingsStore(
      db: _db,
      orgId: org.id,
      syncEngine: engine,
    );

    await engine.start();
    // Run an immediate pull so initial hierarchy and balances hydrate before first render
    await engine.pullNow();

    final nodes = await _db.catalogDao.getNodes(org.id);
    final firstWarehouse =
        nodes.where((n) => !n.isSystem && n.parentId == null).firstOrNull ??
            nodes.where((n) => !n.isSystem).firstOrNull;
    if (firstWarehouse != null) {
      nodeTreeStore.selectNode(firstWarehouse.id);
    }

    activeWorkspace.value = ActiveWorkspace(
      org: org,
      isDemoMode: isDemoMode,
      deviceId: deviceId,
      db: _db,
      adminService: admin,
      catalogRepository: catalogRepo,
      inventoryRepository: inventoryRepo,
      syncEngine: engine,
      syncStatusStore: syncStatusStore,
      nodeTreeStore: nodeTreeStore,
      inventoryStore: inventoryStore,
      catalogStore: catalogStore,
      transferStore: transferStore,
      settingsStore: settingsStore,
      demoConnectivity: demoConnectivity,
    );
  }

  Future<void> signOut() async {
    final wasCloud = activeWorkspace.value?.isDemoMode == false;
    await _disposeActiveWorkspace();
    if (wasCloud && isSupabaseConfigured) {
      await _client.auth.signOut();
    }
    batch(() {
      isAuthenticated.value = false;
      userEmail.value = null;
      availableOrgs.value = const [];
      errorMessage.value = null;
    });
  }

  Future<void> _disposeActiveWorkspace() async {
    final current = activeWorkspace.value;
    activeWorkspace.value = null;
    if (current != null) {
      await current.dispose();
    }
  }

  Future<void> dispose() => _disposeActiveWorkspace();
}
