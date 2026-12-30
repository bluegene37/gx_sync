import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
// Gene - Dec, 25, 2026: expose scoped physical node access helpers on ActiveWorkspace
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/connectivity_service.dart';
// Gene - Dec, 30, 2026: import HidScannerService for global wedge barcode scanning
import 'package:genexync/core/services/hid_scanner_service.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
// Gene - Dec, 25, 2026: import Realtime sync listener for Cloud and Demo engines
import 'package:genexync/core/services/realtime_sync_listener.dart';
import 'package:genexync/core/services/supabase_admin_service.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/catalog_store.dart';
// Gene - Dec, 30, 2026: wire ApAuditStore onto ActiveWorkspace
import 'package:genexync/core/state/ap_audit_store.dart';
// Gene - Dec, 30, 2026: wire CrmStore onto ActiveWorkspace
import 'package:genexync/core/state/crm_store.dart';
import 'package:genexync/core/state/inventory_store.dart';
import 'package:genexync/core/state/node_tree_store.dart';
// Gene - Dec, 25, 2026: wire OrgSettingsStore onto ActiveWorkspace
import 'package:genexync/core/state/org_settings_store.dart';
// Gene - Dec, 20, 2026: wire PosCartStore into ActiveWorkspace
import 'package:genexync/core/state/pos_cart_store.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/sync_status_store.dart';
import 'package:genexync/core/state/transfer_store.dart';
// Gene - Dec, 25, 2026: wire WarehouseOpsStore and AnalyticsStore onto ActiveWorkspace
import 'package:genexync/core/state/analytics_store.dart';
import 'package:genexync/core/state/warehouse_ops_store.dart';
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
  // Gene - Dec, 23, 2026: store connectivity monitor for cloud and demo offline gating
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
    // Gene - Dec, 30, 2026: expose CrmStore on ActiveWorkspace
    CrmStore? crmStore,
    // Gene - Dec, 25, 2026: expose synced org settings, warehouse ops, and analytics stores on ActiveWorkspace
    OrgSettingsStore? orgSettingsStore,
    WarehouseOpsStore? warehouseOpsStore,
    AnalyticsStore? analyticsStore,
    ApAuditStore? apAuditStore,
    // Gene - Dec, 20, 2026: expose PosCartStore on ActiveWorkspace
    required this.posCartStore,
    // Gene - Dec, 30, 2026: expose currentUserId and HidScannerService on ActiveWorkspace
    this.currentUserId,
    HidScannerService? hidScanner,
    this.connectivity,
    this.demoConnectivity,
  }) : hidScanner = hidScanner ?? HidScannerService(),
       crmStore = crmStore ?? CrmStore(db: db, orgId: org.id),
       orgSettingsStore =
           orgSettingsStore ?? OrgSettingsStore(db: db, orgId: org.id),
       warehouseOpsStore =
           warehouseOpsStore ??
           WarehouseOpsStore(
             db: db,
             orgId: org.id,
             nodeTreeStore: nodeTreeStore,
             catalogStore: catalogStore,
             inventoryStore: inventoryStore,
           ),
       analyticsStore =
           analyticsStore ??
           AnalyticsStore(
             adminService: adminService,
             orgId: org.id,
             // Gene - Dec, 30, 2026: wire offline AnalyticsDao and connectivity into AnalyticsStore
             localAnalyticsDao: db.analyticsDao,
             connectivity: connectivity,
             isOfflineModeEnabled: db.settingsDao.getOfflineModeEnabled,
             allowedNodeIdsProvider: () {
               if (const {
                 'owner',
                 'admin',
                 'warehouse_manager',
               }.contains(org.role)) {
                 return null;
               }
               final scope = org.scopedNodeId;
               if (scope == null) return const <String>{};
               return nodeTreeStore.subtreeIdsOf(scope);
             },
           ),
       apAuditStore = apAuditStore ?? ApAuditStore(db: db, orgId: org.id);
  // analyticsStore =
  //     analyticsStore ??
  //     AnalyticsStore(adminService: adminService, orgId: org.id);

  final OrgSummary org;
  final bool isDemoMode;
  final String deviceId;
  final String? currentUserId;
  final HidScannerService hidScanner;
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
  final CrmStore crmStore;
  final OrgSettingsStore orgSettingsStore;
  final WarehouseOpsStore warehouseOpsStore;
  final AnalyticsStore analyticsStore;
  final ApAuditStore apAuditStore;
  final PosCartStore posCartStore;
  final ConnectivityMonitor? connectivity;
  final DemoConnectivityMonitor? demoConnectivity;

  // Gene - Dec, 30, 2026: resolve active user id in cloud or local demo mode for floor PINs and audits
  String? get resolvedCurrentUserId {
    if (currentUserId != null && currentUserId!.isNotEmpty) {
      return currentUserId;
    }
    if (!isDemoMode) return null;
    return switch (org.role) {
      'cashier' => 'demo-cashier',
      'warehouse_manager' => 'demo-wh-mgr',
      _ => 'demo-owner',
    };
  }

  bool get canManageInventory => org.role != 'cashier';
  // Gene - Dec, 23, 2026: match Postgres role permissions per admin action
  bool get canManageCatalog =>
      const {'owner', 'admin', 'warehouse_manager'}.contains(org.role);
  bool get canManagePosTerminals => const {
    'owner',
    'admin',
    'warehouse_manager',
    'location_manager',
  }.contains(org.role);
  bool get canManageRoles => const {'owner', 'admin'}.contains(org.role);

  // Gene - Dec, 25, 2026: match Postgres fail-closed node scope for UI dropdowns and actions
  bool get isOrgWideRole =>
      const {'owner', 'admin', 'warehouse_manager'}.contains(org.role);

  bool canAccessNode(String nodeId) {
    if (isOrgWideRole) return true;
    final scope = org.scopedNodeId;
    if (scope == null) return false;
    return nodeTreeStore.subtreeIdsOf(scope).contains(nodeId);
  }

  List<StockNode> get accessiblePhysicalNodes {
    final all = nodeTreeStore.physicalNodes.value;
    if (isOrgWideRole) return all;
    final scope = org.scopedNodeId;
    if (scope == null) return const [];
    final allowed = nodeTreeStore.subtreeIdsOf(scope);
    return all.where((n) => allowed.contains(n.id)).toList();
  }

  /// Runs a master-data admin write and immediately pulls updated rows into Drift.
  Future<T> runAdminAction<T>(
    Future<T> Function(WorkspaceAdminService admin) action,
  ) async {
    // Gene - Dec, 23, 2026: block admin mutations offline in both cloud and demo modes
    if (connectivity != null && !(await connectivity!.isOnline())) {
      throw const OfflineModeDisabledException(
        'Internet connection is required for master-data updates.',
      );
    }
    if (demoConnectivity != null && !demoConnectivity!.currentOnline) {
      throw const OfflineModeDisabledException(
        'Internet connection is required for master-data updates.',
      );
    }
    final result = await action(adminService);
    await syncEngine.pullNow();
    await crmStore.refresh();
    return result;
  }

  // Gene - Dec, 25, 2026: cancel all store subscriptions in parallel for fast sign-out and clean teardown
  Future<void> dispose() async {
    syncEngine.stopTimers();
    await Future.wait<void>([
      hidScanner.dispose(),
      posCartStore.dispose(),
      analyticsStore.dispose(),
      apAuditStore.dispose(),
      warehouseOpsStore.dispose(),
      crmStore.dispose(),
      orgSettingsStore.dispose(),
      syncStatusStore.dispose(),
      settingsStore.dispose(),
      transferStore.dispose(),
      catalogStore.dispose(),
      inventoryStore.dispose(),
      nodeTreeStore.dispose(),
      syncEngine.dispose(),
      if (demoConnectivity != null) demoConnectivity!.dispose(),
    ]);
  }
  // Future<void> dispose() async {
  //   syncEngine.stopTimers();
  //   await posCartStore.dispose();
  //   await orgSettingsStore.dispose();
  //   await syncStatusStore.dispose();
  //   await settingsStore.dispose();
  //   await transferStore.dispose();
  //   await catalogStore.dispose();
  //   await inventoryStore.dispose();
  //   await nodeTreeStore.dispose();
  //   await syncEngine.dispose();
  //   await demoConnectivity?.dispose();
  // }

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
  // Gene - Dec, 20, 2026: generate and persist deviceId per install when omitted
  WorkspaceSessionStore({
    required this._db,
    required this.isSupabaseConfigured,
    this.deviceId,
    this._supabaseClientProvider,
  }) {
    // WorkspaceSessionStore({
    //   required this._db,
    //   required this.isSupabaseConfigured,
    //   // Gene - Dec, 8, 2026: use genexync default local device id
    //   this.deviceId = 'genexync-device-local',
    //   this._supabaseClientProvider,
    // }) {
    activeWorkspace = signal<ActiveWorkspace?>(null);
    availableOrgs = signal<List<OrgSummary>>(const []);
    isAuthenticated = signal<bool>(false);
    userEmail = signal<String?>(null);
    isLoading = signal<bool>(false);
    errorMessage = signal<String?>(null);
  }

  final AppDatabase _db;
  final bool isSupabaseConfigured;
  final String? deviceId;
  final SupabaseClient Function()? _supabaseClientProvider;

  late final Signal<ActiveWorkspace?> activeWorkspace;
  late final Signal<List<OrgSummary>> availableOrgs;
  late final Signal<bool> isAuthenticated;
  late final Signal<String?> userEmail;
  late final Signal<bool> isLoading;
  late final Signal<String?> errorMessage;
  // Gene - Dec, 23, 2026: track Supabase auth listener to clear expired/signed-out cloud sessions
  StreamSubscription<AuthState>? _authStateSub;

  SupabaseClient get _client =>
      _supabaseClientProvider?.call() ?? Supabase.instance.client;

  Future<void> restoreSupabaseSessionIfPresent() async {
    if (!isSupabaseConfigured) return;
    _authStateSub ??= _client.auth.onAuthStateChange.listen((authState) {
      if (authState.event == AuthChangeEvent.signedOut) {
        unawaited(_handleRemoteSignOut());
      }
    });
    final user = _client.auth.currentUser;
    if (user == null) return;

    batch(() {
      isAuthenticated.value = true;
      userEmail.value = user.email;
    });
    // Gene - Dec, 20, 2026: fall back to cached org when offline mode is on and startup cannot reach Supabase
    try {
      await _loadSupabaseOrgs(autoEnterSingle: true);
    } catch (err) {
      final offlineEnabled = await _db.settingsDao.getOfflineModeEnabled();
      final cached = await _db.settingsDao.getCachedOrg();
      // Gene - Dec, 24, 2026: require exact userId match before restoring cached org offline
      if (offlineEnabled && cached != null && cached.userId == user.id) {
        // if (offlineEnabled &&
        //     cached != null &&
        //     (cached.userId == null || cached.userId == user.id)) {
        availableOrgs.value = [cached.org];
        await enterSupabaseOrg(cached.org, persistCache: false);
      } else {
        errorMessage.value = err.toString();
      }
    }
    // await _loadSupabaseOrgs(autoEnterSingle: true);
  }

  Future<void> signInWithSupabase({
    required String email,
    required String password,
  }) async {
    if (!isSupabaseConfigured) {
      errorMessage.value = 'Supabase is not configured. Pass --dart-define SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY, or use Local Demo Mode.';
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
      errorMessage.value = 'Supabase is not configured. Pass --dart-define SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.';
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
        errorMessage.value = 'Account created! Check your inbox to verify your email, then sign in.';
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

  Future<void> enterSupabaseOrg(
    OrgSummary org, {
    bool persistCache = true,
  }) async {
    await _disposeActiveWorkspace();
    // Gene - Dec, 24, 2026: wipe stale cached Drift rows when user, org scope, or role changes
    if (isSupabaseConfigured) {
      final user = _client.auth.currentUser;
      final cached = await _db.settingsDao.getCachedOrg();
      if (cached != null) {
        if (cached.userId != user?.id) {
          // Gene - Dec, 25, 2026: wipe all cached orgs when switching accounts on a shared device
          await _db.syncOutboxDao.clearAllOrgData();
          // await _db.syncOutboxDao.clearOrgData(cached.org.id);
          // await _db.syncOutboxDao.clearOrgData(org.id);
          await _db.settingsDao.setBoundPosTerminalId(null);
        } else if (cached.org.id == org.id &&
            (cached.org.role != org.role ||
                cached.org.scopedNodeId != org.scopedNodeId)) {
          await _db.syncOutboxDao.clearOrgData(org.id);
          await _db.settingsDao.setBoundPosTerminalId(null);
        } else if (cached.org.id != org.id) {
          await _db.settingsDao.setBoundPosTerminalId(null);
        }
      }
      if (persistCache) {
        await _db.settingsDao.saveCachedOrg(
          org,
          userId: user?.id,
          userEmail: user?.email,
        );
      }
    }
    // // Gene - Dec, 20, 2026: cache active cloud org for offline restart
    // if (persistCache && isSupabaseConfigured) {
    //   final user = _client.auth.currentUser;
    //   await _db.settingsDao.saveCachedOrg(
    //     org,
    //     userId: user?.id,
    //     userEmail: user?.email,
    //   );
    // }
    final admin = SupabaseAdminService(_client);
    final remote = SupabaseSyncService(_client);
    final connectivity = DeviceConnectivityMonitor();
    await _mountWorkspace(
      org: org,
      isDemoMode: false,
      admin: admin,
      remote: remote,
      connectivity: connectivity,
      realtimeListener: SupabaseRealtimeSyncListener(_client),
    );
  }

  // Gene - Dec, 20, 2026: allow switching orgs without signing out and sending password reset emails
  Future<void> switchSupabaseOrg(OrgSummary org) => enterSupabaseOrg(org);

  // Gene - Dec, 25, 2026: redeem an org invitation code and enter the joined workspace
  Future<void> acceptSupabaseInvitation(String inviteCode) async {
    if (!isSupabaseConfigured) {
      errorMessage.value = 'Supabase is not configured.';
      return;
    }
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final admin = SupabaseAdminService(_client);
      final joined = await admin.acceptOrgInvitation(inviteCode: inviteCode);
      final current = List<OrgSummary>.of(availableOrgs.value)
        ..removeWhere((o) => o.id == joined.id)
        ..add(joined);
      availableOrgs.value = current;
      await enterSupabaseOrg(joined);
    } catch (err) {
      errorMessage.value = err.toString();
      rethrow;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    if (!isSupabaseConfigured) {
      errorMessage.value = 'Supabase is not configured.';
      return;
    }
    isLoading.value = true;
    errorMessage.value = null;
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } catch (err) {
      errorMessage.value = err.toString();
      rethrow;
    } finally {
      isLoading.value = false;
    }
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
      // Gene - Dec, 20, 2026: reset cached demo rows/cursor when booting a fresh LocalDemoBackend
      if (backend == null) {
        await _db.syncOutboxDao.clearOrgData(org.id);
      }
      final connectivity = demoConnectivity ?? DemoConnectivityMonitor();

      await _mountWorkspace(
        org: org,
        isDemoMode: true,
        admin: demo,
        remote: demo,
        connectivity: connectivity,
        demoConnectivity: connectivity,
        realtimeListener: demo.realtimeListener,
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
    SyncRealtimeListener? realtimeListener,
  }) async {
    final resolvedDeviceId =
        deviceId ?? await _db.settingsDao.getOrCreateDeviceId();

    late final SyncEngine engine;
    engine = SyncEngine(
      db: _db,
      remote: remote,
      connectivity: connectivity,
      orgId: org.id,
      deviceId: resolvedDeviceId,
      scopedNodeId: org.scopedNodeId,
      realtimeListener: realtimeListener,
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
    final orgSettingsStore = OrgSettingsStore(db: _db, orgId: org.id);
    final crmStore = CrmStore(db: _db, orgId: org.id);
    final posCartStore = PosCartStore(
      db: _db,
      orgId: org.id,
      nodeTreeStore: nodeTreeStore,
      catalogStore: catalogStore,
      inventoryRepository: inventoryRepo,
      orgSettingsStore: orgSettingsStore,
      crmStore: crmStore,
      // Gene - Dec, 23, 2026: pass member role and scope so POS dropdown respects subtree
      scopedNodeId: org.scopedNodeId,
      orgRole: org.role,
    );

    await engine.start();
    // Run an immediate pull so initial hierarchy and balances hydrate before first render
    await engine.pullNow();

    final nodes = await _db.catalogDao.getNodes(org.id);
    // Gene - Dec, 25, 2026: default selection to the member's scoped branch when set
    final scopedNode = org.scopedNodeId == null
        ? null
        : nodes
              .where((n) => !n.isSystem && n.id == org.scopedNodeId)
              .firstOrNull;
    final firstWarehouse =
        scopedNode ??
        nodes.where((n) => !n.isSystem && n.parentId == null).firstOrNull ??
        nodes.where((n) => !n.isSystem).firstOrNull;
    // final firstWarehouse =
    //     nodes.where((n) => !n.isSystem && n.parentId == null).firstOrNull ??
    //     nodes.where((n) => !n.isSystem).firstOrNull;
    if (firstWarehouse != null) {
      nodeTreeStore.selectNode(firstWarehouse.id);
    }

    activeWorkspace.value = ActiveWorkspace(
      org: org,
      isDemoMode: isDemoMode,
      deviceId: resolvedDeviceId,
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
      crmStore: crmStore,
      orgSettingsStore: orgSettingsStore,
      posCartStore: posCartStore,
      currentUserId: isDemoMode
          ? switch (org.role) {
              'cashier' => 'demo-cashier',
              'warehouse_manager' => 'demo-wh-mgr',
              _ => 'demo-owner',
            }
          : _client.auth.currentUser?.id,
      connectivity: connectivity,
      demoConnectivity: demoConnectivity,
    );
  }

  // Gene - Dec, 23, 2026: clear local cloud state if Supabase revokes or signs out the session
  Future<void> _handleRemoteSignOut() async {
    final active = activeWorkspace.value;
    final wasCloud = active != null && !active.isDemoMode;
    if (!wasCloud && !isAuthenticated.value) return;
    // Gene - Dec, 25, 2026: wipe every cached org on remote sign-out so multi-org sessions leave no residue
    if (wasCloud) {
      await _disposeActiveWorkspace();
    }
    await _db.syncOutboxDao.clearAllOrgData();
    await _db.settingsDao.setBoundPosTerminalId(null);
    await _db.settingsDao.clearCachedOrg();
    // // Gene - Dec, 24, 2026: clear cached cloud data and bound terminal on remote sign-out
    // if (wasCloud) {
    //   await _disposeActiveWorkspace();
    //   await _db.syncOutboxDao.clearOrgData(active.org.id);
    //   await _db.settingsDao.setBoundPosTerminalId(null);
    //   await _db.settingsDao.clearCachedOrg();
    // } else {
    //   final cached = await _db.settingsDao.getCachedOrg();
    //   if (cached != null) {
    //     await _db.syncOutboxDao.clearOrgData(cached.org.id);
    //   }
    //   await _db.settingsDao.setBoundPosTerminalId(null);
    //   await _db.settingsDao.clearCachedOrg();
    // }
    // if (wasCloud) {
    //   await _disposeActiveWorkspace();
    //   await _db.settingsDao.clearCachedOrg();
    // }
    batch(() {
      isAuthenticated.value = false;
      userEmail.value = null;
      availableOrgs.value = const [];
    });
  }

  Future<void> signOut() async {
    // Gene - Dec, 24, 2026: sign out of Supabase from org picker too and wipe cached org rows
    final active = activeWorkspace.value;
    final isDemo = active?.isDemoMode == true;
    final wasCloud = active != null && !isDemo;
    final shouldSignOutCloud =
        isSupabaseConfigured &&
        (wasCloud || (!isDemo && isAuthenticated.value));
    await _disposeActiveWorkspace();
    // Gene - Dec, 25, 2026: wipe all cached orgs on cloud sign-out so previous orgs are never left on disk
    if (wasCloud || shouldSignOutCloud) {
      await _db.syncOutboxDao.clearAllOrgData();
      await _db.settingsDao.setBoundPosTerminalId(null);
      await _db.settingsDao.clearCachedOrg();
    }
    // if (wasCloud) {
    //   await _db.syncOutboxDao.clearOrgData(active.org.id);
    //   await _db.settingsDao.setBoundPosTerminalId(null);
    //   await _db.settingsDao.clearCachedOrg();
    // } else if (shouldSignOutCloud) {
    //   final cached = await _db.settingsDao.getCachedOrg();
    //   if (cached != null) {
    //     await _db.syncOutboxDao.clearOrgData(cached.org.id);
    //   }
    //   await _db.settingsDao.setBoundPosTerminalId(null);
    //   await _db.settingsDao.clearCachedOrg();
    // }
    if (shouldSignOutCloud) {
      await _client.auth.signOut();
    }
    // final wasCloud = activeWorkspace.value?.isDemoMode == false;
    // await _disposeActiveWorkspace();
    // if (wasCloud) {
    //   await _db.settingsDao.clearCachedOrg();
    // }
    // if (wasCloud && isSupabaseConfigured) {
    //   await _client.auth.signOut();
    // }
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

  Future<void> dispose() async {
    await _authStateSub?.cancel();
    _authStateSub = null;
    await _disposeActiveWorkspace();
  }
  // Future<void> dispose() => _disposeActiveWorkspace();
}
