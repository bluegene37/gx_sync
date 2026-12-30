import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/catalog_tables.dart';
import 'package:genexync/core/db/tables/org_settings_tables.dart';
import 'package:genexync/core/db/tables/stock_node_tables.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/product_catalog.dart';
// Gene - Dec, 30, 2026: import KitMode for CatalogDao product mapping
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/catalog_tables.dart';
// import 'package:gx_sync/core/db/tables/stock_node_tables.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';

part 'catalog_dao.g.dart';

@DriftAccessor(
  tables: [
    OrgSettingsTable,
    ProductCategoriesTable,
    StockNodesTable,
    PosTerminalsTable,
    ProductsTable,
    ProductUomsTable,
    ProductBarcodesTable,
  ],
)
class CatalogDao extends DatabaseAccessor<AppDatabase> with _$CatalogDaoMixin {
  CatalogDao(super.db);

  Stream<List<StockNode>> watchNodes(String orgId) {
    final query = select(stockNodesTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapNode).toList());
  }

  // Gene - Dec, 25, 2026: include inactive records so admins can view and reactivate them in Catalog & Setup
  Stream<List<StockNode>> watchAllNodes(String orgId) {
    final query = select(stockNodesTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapNode).toList());
  }

  Future<List<StockNode>> getNodes(String orgId) async {
    final rows =
        await (select(stockNodesTable)
              ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return rows.map(_mapNode).toList();
  }

  Stream<List<PosTerminal>> watchTerminals(String orgId) {
    final query = select(posTerminalsTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.code)]);
    return query.watch().map((rows) => rows.map(_mapTerminal).toList());
  }

  Stream<List<PosTerminal>> watchAllTerminals(String orgId) {
    final query = select(posTerminalsTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.code)]);
    return query.watch().map((rows) => rows.map(_mapTerminal).toList());
  }

  Future<PosTerminal?> getTerminalById(String orgId, String terminalId) async {
    final row =
        await (select(posTerminalsTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(terminalId)))
            .getSingleOrNull();
    return row == null ? null : _mapTerminal(row);
  }

  Stream<List<Product>> watchProducts(String orgId) {
    final query = select(productsTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapProduct).toList());
  }

  Stream<List<Product>> watchAllProducts(String orgId) {
    final query = select(productsTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapProduct).toList());
  }

  Future<Product?> getProductById(String orgId, String productId) async {
    final row =
        await (select(productsTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(productId)))
            .getSingleOrNull();
    return row == null ? null : _mapProduct(row);
  }

  Stream<List<ProductUom>> watchUomsForProduct(String orgId, String productId) {
    final query = select(productUomsTable)
      ..where((t) => t.orgId.equals(orgId) & t.productId.equals(productId))
      ..orderBy([(t) => OrderingTerm.asc(t.multiplierToBase)]);
    return query.watch().map((rows) => rows.map(_mapUom).toList());
  }

  // Gene - Dec, 20, 2026: watch all UOMs and barcodes once per org so UI avoids per-row streams
  Stream<List<ProductUom>> watchAllUoms(String orgId) {
    final query = select(productUomsTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.multiplierToBase)]);
    return query.watch().map((rows) => rows.map(_mapUom).toList());
  }

  Stream<List<ProductBarcode>> watchAllBarcodes(String orgId) {
    final query = select(productBarcodesTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.barcode)]);
    return query.watch().map((rows) => rows.map(_mapBarcode).toList());
  }

  ProductBarcode _mapBarcode(ProductBarcodeRow row) => ProductBarcode(
    id: row.id,
    orgId: row.orgId,
    productId: row.productId,
    productUomId: row.productUomId,
    barcode: row.barcode,
    syncSeq: row.syncSeq,
  );

  Future<ProductUom?> getUomById(String orgId, String uomId) async {
    final row =
        await (select(productUomsTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(uomId)))
            .getSingleOrNull();
    return row == null ? null : _mapUom(row);
  }

  Future<ResolvedBarcodeItem?> resolveBarcode(
    String orgId,
    String barcode,
  ) async {
    final query =
        select(productBarcodesTable).join([
          innerJoin(
            productsTable,
            productsTable.id.equalsExp(productBarcodesTable.productId),
          ),
          innerJoin(
            productUomsTable,
            productUomsTable.id.equalsExp(productBarcodesTable.productUomId),
          ),
        ])..where(
          productBarcodesTable.orgId.equals(orgId) &
              productBarcodesTable.barcode.equals(barcode) &
              productsTable.isActive.equals(true),
        );

    final row = await query.getSingleOrNull();
    if (row == null) return null;

    return ResolvedBarcodeItem(
      barcode: row.readTable(productBarcodesTable).barcode,
      product: _mapProduct(row.readTable(productsTable)),
      uom: _mapUom(row.readTable(productUomsTable)),
    );
  }

  StockNode _mapNode(StockNodeRow row) => StockNode(
    id: row.id,
    orgId: row.orgId,
    parentId: row.parentId,
    nodeType: StockNodeType.fromWire(row.nodeType),
    code: row.code,
    name: row.name,
    isSystem: row.isSystem,
    allowNegativeStock: row.allowNegativeStock,
    isActive: row.isActive,
    syncSeq: row.syncSeq,
  );

  PosTerminal _mapTerminal(PosTerminalRow row) => PosTerminal(
    id: row.id,
    orgId: row.orgId,
    locationNodeId: row.locationNodeId,
    stockNodeId: row.stockNodeId,
    code: row.code,
    name: row.name,
    isActive: row.isActive,
    syncSeq: row.syncSeq,
  );

  // Gene - Dec, 30, 2026: synchronous one-shot OrgSettings read for repository loyalty math
  Future<OrgSettings> getOrgSettings(String orgId) async {
    final row = await (select(
      orgSettingsTable,
    )..where((t) => t.orgId.equals(orgId))).getSingleOrNull();
    return row == null
        ? OrgSettings(orgId: orgId)
        : OrgSettings(
            orgId: row.orgId,
            currencyCode: row.currencyCode,
            currencySymbol: row.currencySymbol,
            defaultTaxRateBps: row.defaultTaxRateBps,
            taxInclusive: row.taxInclusive,
            receiptHeader: row.receiptHeader,
            receiptFooter: row.receiptFooter,
            lowStockDefaultThreshold: row.lowStockDefaultThreshold,
            skuPrefix: row.skuPrefix,
            loyaltyEarnPtsPerMajor: row.loyaltyEarnPtsPerMajor,
            loyaltyPointValueMinor: row.loyaltyPointValueMinor,
            updatedAt: row.updatedAt,
            syncSeq: row.syncSeq,
          );
  }

  // Gene - Dec, 25, 2026: watch synced org_settings and product_categories
  Stream<OrgSettings> watchOrgSettings(String orgId) {
    final query = select(orgSettingsTable)..where((t) => t.orgId.equals(orgId));
    return query.watchSingleOrNull().map(
      (row) => row == null
          ? OrgSettings(orgId: orgId)
          : OrgSettings(
              orgId: row.orgId,
              currencyCode: row.currencyCode,
              currencySymbol: row.currencySymbol,
              defaultTaxRateBps: row.defaultTaxRateBps,
              taxInclusive: row.taxInclusive,
              receiptHeader: row.receiptHeader,
              receiptFooter: row.receiptFooter,
              lowStockDefaultThreshold: row.lowStockDefaultThreshold,
              skuPrefix: row.skuPrefix,
              // Gene - Dec, 30, 2026: map loyalty earn rate and point value from Drift
              loyaltyEarnPtsPerMajor: row.loyaltyEarnPtsPerMajor,
              loyaltyPointValueMinor: row.loyaltyPointValueMinor,
              updatedAt: row.updatedAt,
              syncSeq: row.syncSeq,
            ),
    );
  }

  Stream<List<ProductCategory>> watchCategories(String orgId) {
    final query = select(productCategoriesTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCategory).toList());
  }

  Stream<List<ProductCategory>> watchAllCategories(String orgId) {
    final query = select(productCategoriesTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCategory).toList());
  }

  ProductCategory _mapCategory(ProductCategoryRow row) => ProductCategory(
    id: row.id,
    orgId: row.orgId,
    code: row.code,
    name: row.name,
    colorHex: row.colorHex,
    isActive: row.isActive,
    syncSeq: row.syncSeq,
  );

  Product _mapProduct(ProductRow row) => Product(
    id: row.id,
    orgId: row.orgId,
    sku: row.sku,
    name: row.name,
    baseUom: row.baseUom,
    costMinor: row.costMinor,
    priceMinor: row.priceMinor,
    isActive: row.isActive,
    syncSeq: row.syncSeq,
    categoryId: row.categoryId,
    taxRateBps: row.taxRateBps,
    trackLots: row.trackLots,
    trackSerials: row.trackSerials,
    kitMode: KitMode.fromWire(row.kitMode),
    // Gene - Dec, 30, 2026: map preferredSupplierId for auto-replenishment
    preferredSupplierId: row.preferredSupplierId,
    reorderPointBase: row.reorderPointBase,
    reorderQtyBase: row.reorderQtyBase,
    description: row.description,
  );

  ProductUom _mapUom(ProductUomRow row) => ProductUom(
    id: row.id,
    orgId: row.orgId,
    productId: row.productId,
    uomCode: row.uomCode,
    name: row.name,
    multiplierToBase: row.multiplierToBase,
    sellPriceMinor: row.sellPriceMinor,
    isDefaultReceive: row.isDefaultReceive,
    isDefaultSell: row.isDefaultSell,
    syncSeq: row.syncSeq,
  );
}
