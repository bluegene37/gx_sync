import 'dart:collection';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';

class CatalogRepository {
  CatalogRepository(this._db);

  final AppDatabase _db;

  Stream<List<StockNode>> watchNodes(String orgId) =>
      _db.catalogDao.watchNodes(orgId);

  Stream<List<PosTerminal>> watchTerminals(String orgId) =>
      _db.catalogDao.watchTerminals(orgId);

  // Gene - Dec, 25, 2026: expose product category streams
  Stream<List<ProductCategory>> watchCategories(String orgId) =>
      _db.catalogDao.watchCategories(orgId);

  Stream<List<ProductCategory>> watchAllCategories(String orgId) =>
      _db.catalogDao.watchAllCategories(orgId);

  Stream<List<Product>> watchProducts(String orgId) =>
      _db.catalogDao.watchProducts(orgId);

  // Gene - Dec, 25, 2026: expose unfiltered product stream for Catalog & Setup inactive toggle
  Stream<List<Product>> watchAllProducts(String orgId) =>
      _db.catalogDao.watchAllProducts(orgId);

  Stream<List<ProductUom>> watchUomsForProduct(
    String orgId,
    String productId,
  ) => _db.catalogDao.watchUomsForProduct(orgId, productId);

  // Gene - Dec, 20, 2026: expose org-wide UOM and barcode streams for CatalogStore
  Stream<List<ProductUom>> watchAllUoms(String orgId) =>
      _db.catalogDao.watchAllUoms(orgId);

  Stream<List<ProductBarcode>> watchAllBarcodes(String orgId) =>
      _db.catalogDao.watchAllBarcodes(orgId);

  Future<ResolvedBarcodeItem?> resolveBarcode(String orgId, String barcode) =>
      _db.catalogDao.resolveBarcode(orgId, barcode.trim());

  /// Returns [rootNodeId] plus every descendant node ID in the org tree.
  Future<Set<String>> getNodeSubtreeIds(String orgId, String rootNodeId) async {
    final nodes = await _db.catalogDao.getNodes(orgId);
    final childrenByParent = <String, List<String>>{};
    for (final node in nodes) {
      final parent = node.parentId;
      if (parent != null) {
        childrenByParent.putIfAbsent(parent, () => []).add(node.id);
      }
    }

    final visited = <String>{rootNodeId};
    final queue = Queue<String>()..add(rootNodeId);
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      for (final child in childrenByParent[current] ?? const <String>[]) {
        if (visited.add(child)) {
          queue.add(child);
        }
      }
    }
    return visited;
  }
}
