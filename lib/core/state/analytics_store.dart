// Gene - Dec, 25, 2026: reactive Milestone 6 AnalyticsStore for valuation, margin trend, top SKUs, and shrinkage
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:signals_flutter/signals_flutter.dart';

class AnalyticsStore {
  AnalyticsStore({required this._adminService, required this._orgId}) {
    periodDays = signal<int>(30);
    isLoading = signal<bool>(false);
    errorMessage = signal<String?>(null);
    valuation = signal<InventoryValuationSummary?>(null);
    salesReport = signal<SalesAnalyticsReport?>(null);
    topProducts = signal<List<TopProductMetric>>(const []);
    shrinkage = signal<ShrinkageSummary?>(null);
  }

  final WorkspaceAdminService _adminService;
  final String _orgId;
  bool _disposed = false;

  late final Signal<int> periodDays;
  late final Signal<bool> isLoading;
  late final Signal<String?> errorMessage;
  late final Signal<InventoryValuationSummary?> valuation;
  late final Signal<SalesAnalyticsReport?> salesReport;
  late final Signal<List<TopProductMetric>> topProducts;
  late final Signal<ShrinkageSummary?> shrinkage;

  Future<void> setPeriod(int days) async {
    if (periodDays.value == days && salesReport.value != null) return;
    periodDays.value = days;
    await refresh();
  }

  Future<void> refresh({String? nodeId}) async {
    if (_disposed) return;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final days = periodDays.value;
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
      ]);
      if (_disposed) return;
      batch(() {
        valuation.value = results[0] as InventoryValuationSummary;
        salesReport.value = results[1] as SalesAnalyticsReport;
        topProducts.value = results[2] as List<TopProductMetric>;
        shrinkage.value = results[3] as ShrinkageSummary;
      });
    } catch (e) {
      if (!_disposed) {
        errorMessage.value = e.toString();
      }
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
