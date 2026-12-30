// Gene - Dec, 30, 2026: support offline AnalyticsDao fallback and isOfflineSnapshot badge state
// Gene - Dec, 25, 2026: reactive Milestone 6 AnalyticsStore for valuation, margin trend, top SKUs, and shrinkage
import 'package:genexync/core/db/daos/analytics_dao.dart';
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/services/connectivity_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:signals_flutter/signals_flutter.dart';

class AnalyticsStore {
  AnalyticsStore({
    required this._adminService,
    required this._orgId,
    this.localAnalyticsDao,
    this.connectivity,
    this.isOfflineModeEnabled,
    this.allowedNodeIdsProvider,
  }) {
    periodDays = signal<int>(30);
    isLoading = signal<bool>(false);
    isOfflineSnapshot = signal<bool>(false);
    errorMessage = signal<String?>(null);
    valuation = signal<InventoryValuationSummary?>(null);
    salesReport = signal<SalesAnalyticsReport?>(null);
    topProducts = signal<List<TopProductMetric>>(const []);
    shrinkage = signal<ShrinkageSummary?>(null);
    // Gene - Dec, 30, 2026: add ABC intelligence & stockout metrics signal
    intelligenceMetrics = signal<List<SkuIntelligenceMetric>>(const []);
  }

  final WorkspaceAdminService _adminService;
  final String _orgId;
  final AnalyticsDao? localAnalyticsDao;
  final ConnectivityMonitor? connectivity;
  final Future<bool> Function()? isOfflineModeEnabled;
  final Set<String>? Function()? allowedNodeIdsProvider;
  bool _disposed = false;

  late final Signal<int> periodDays;
  late final Signal<bool> isLoading;
  late final Signal<bool> isOfflineSnapshot;
  late final Signal<String?> errorMessage;
  late final Signal<InventoryValuationSummary?> valuation;
  late final Signal<SalesAnalyticsReport?> salesReport;
  late final Signal<List<TopProductMetric>> topProducts;
  late final Signal<ShrinkageSummary?> shrinkage;
  late final Signal<List<SkuIntelligenceMetric>> intelligenceMetrics;

  Future<void> setPeriod(int days) async {
    if (periodDays.value == days && salesReport.value != null) return;
    periodDays.value = days;
    await refresh();
  }

  Future<void> _loadLocalSnapshot({String? nodeId, required int days}) async {
    final dao = localAnalyticsDao;
    if (dao == null) return;
    final allowed = allowedNodeIdsProvider?.call();
    final results = await Future.wait<Object>([
      dao.getValuationSummary(_orgId, nodeId: nodeId, allowedNodeIds: allowed),
      dao.getSalesAnalytics(
        _orgId,
        days: days,
        nodeId: nodeId,
        allowedNodeIds: allowed,
      ),
      dao.getTopProducts(_orgId, days: days, allowedNodeIds: allowed),
      dao.getShrinkageSummary(_orgId, days: days, allowedNodeIds: allowed),
      dao.computeLocalInventoryIntelligence(
        _orgId,
        days: days,
        nodeId: nodeId,
        allowedNodeIds: allowed,
      ),
    ]);
    if (_disposed) return;
    batch(() {
      valuation.value = results[0] as InventoryValuationSummary;
      salesReport.value = results[1] as SalesAnalyticsReport;
      topProducts.value = results[2] as List<TopProductMetric>;
      shrinkage.value = results[3] as ShrinkageSummary;
      intelligenceMetrics.value = results[4] as List<SkuIntelligenceMetric>;
      isOfflineSnapshot.value = true;
      errorMessage.value = null;
    });
  }

  Future<void> refresh({String? nodeId}) async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;
    final days = periodDays.value;
    try {
      final offlineConnectivity =
          connectivity != null && !(await connectivity!.isOnline());
      final offlineMode = isOfflineModeEnabled != null
          ? await isOfflineModeEnabled!()
          : false;
      if ((offlineConnectivity || offlineMode) && localAnalyticsDao != null) {
        if (offlineConnectivity) {
          await _loadLocalSnapshot(nodeId: nodeId, days: days);
          return;
        }
      }

      final results = await Future.wait<Object>([
        _adminService.getInventoryValuationSummary(
          orgId: _orgId,
          nodeId: nodeId,
        ),
        _adminService.getSalesAnalytics(
          orgId: _orgId,
          days: days,
          nodeId: nodeId,
        ),
        _adminService.getTopProductsAnalytics(orgId: _orgId, days: days),
        _adminService.getShrinkageSummary(orgId: _orgId, days: days),
        _adminService.getInventoryIntelligence(
          orgId: _orgId,
          days: days,
          nodeId: nodeId,
        ),
      ]);
      if (_disposed) return;
      batch(() {
        valuation.value = results[0] as InventoryValuationSummary;
        salesReport.value = results[1] as SalesAnalyticsReport;
        topProducts.value = results[2] as List<TopProductMetric>;
        shrinkage.value = results[3] as ShrinkageSummary;
        intelligenceMetrics.value = results[4] as List<SkuIntelligenceMetric>;
        isOfflineSnapshot.value = false;
      });
    } catch (e) {
      if (_disposed) return;
      if (localAnalyticsDao != null) {
        try {
          await _loadLocalSnapshot(nodeId: nodeId, days: days);
          return;
        } catch (localErr) {
          errorMessage.value = localErr.toString();
          return;
        }
      }
      errorMessage.value = e.toString();
    } finally {
      if (!_disposed) {
        isLoading.value = false;
      }
    }
  }

  Future<void> dispose() async {
    _disposed = true;
  }
}
// class AnalyticsStore {
//   AnalyticsStore({required this._adminService, required this._orgId}) {
//     periodDays = signal<int>(30);
//     isLoading = signal<bool>(false);
//     errorMessage = signal<String?>(null);
//     valuation = signal<InventoryValuationSummary?>(null);
//     salesReport = signal<SalesAnalyticsReport?>(null);
//     topProducts = signal<List<TopProductMetric>>(const []);
//     shrinkage = signal<ShrinkageSummary?>(null);
//   }
//   ...
// }
