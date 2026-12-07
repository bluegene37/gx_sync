// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:uuid/uuid.dart';
// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';
// import 'package:gx_sync/core/models/sync_event.dart';
// import 'package:gx_sync/core/services/supabase_sync_service.dart';
// import 'package:gx_sync/core/services/workspace_admin_service.dart';

/// In-memory server mirror for Local Demo mode so all Phase 2 screens work
/// identically in Online-Only and Offline Mode without requiring cloud keys.
class LocalDemoBackend implements WorkspaceAdminService, SyncRemoteService {
  LocalDemoBackend({Uuid? uuid}) : _uuid = uuid ?? const Uuid() {
    _seedDefaultDemoOrg();
  }

  static const demoOrgId = '00000000-0000-4000-8000-000000000100';
  static const whMainId = '00000000-0000-4000-8000-000000000201';
  static const subNorthId = '00000000-0000-4000-8000-000000000202';
  static const subSouthId = '00000000-0000-4000-8000-000000000203';
  static const branch1Id = '00000000-0000-4000-8000-000000000204';
  static const deptRetailId = '00000000-0000-4000-8000-000000000205';
  static const pos2StationId = '00000000-0000-4000-8000-000000000206';
  static const outlet2Id = '00000000-0000-4000-8000-000000000207';

  static const pos1Id = '00000000-0000-4000-8000-000000000301';
  static const pos2Id = '00000000-0000-4000-8000-000000000302';
  static const pos3Id = '00000000-0000-4000-8000-000000000303';

  static const prodWaterId = '00000000-0000-4000-8000-000000000401';
  static const prodCoffeeId = '00000000-0000-4000-8000-000000000402';
  static const prodChipsId = '00000000-0000-4000-8000-000000000403';

  static const uomWaterPcsId = '00000000-0000-4000-8000-000000000501';
  static const uomWaterPack6Id = '00000000-0000-4000-8000-000000000502';
  static const uomWaterCase24Id = '00000000-0000-4000-8000-000000000503';
  static const uomCoffeePcsId = '00000000-0000-4000-8000-000000000504';
  static const uomCoffeeCase12Id = '00000000-0000-4000-8000-000000000505';
  static const uomChipsPcsId = '00000000-0000-4000-8000-000000000506';
  static const uomChipsBox20Id = '00000000-0000-4000-8000-000000000507';

  static const sampleTransferId = '00000000-0000-4000-8000-000000000601';
  static const sampleDiscrepancyId = '00000000-0000-4000-8000-000000000701';

  final Uuid _uuid;
  int _seq = 0;
  int _nextSeq() => ++_seq;

  final List<OrgSummary> _orgs = [];
  final Map<String, StockNode> _nodes = {};
  final Map<String, PosTerminal> _terminals = {};
  final Map<String, Product> _products = {};
  final Map<String, ProductUom> _uoms = {};
  final Map<String, ProductBarcode> _barcodes = {};
  final Map<String, ServerStockBalance> _balances = {};
  final Map<String, StockTransfer> _transfers = {};
  final Map<String, StockTransferLine> _transferLines = {};
  final Map<String, StockDiscrepancy> _discrepancies = {};
  final Set<String> _processedKeys = {};

  String _balKey(String orgId, String nodeId, String productId) =>
      '$orgId|$nodeId|$productId';

  void _seedDefaultDemoOrg() {
    _orgs.add(
      const OrgSummary(
        id: demoOrgId,
        name: 'Acme Retail (Local Demo)',
        slug: 'acme-demo',
        role: 'owner',
      ),
    );

    void addNode(StockNode n) => _nodes[n.id] = n;
    addNode(StockNode(
      id: whMainId,
      orgId: demoOrgId,
      parentId: null,
      nodeType: StockNodeType.warehouse,
      code: 'WH_MAIN',
      name: 'Main Warehouse',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: subNorthId,
      orgId: demoOrgId,
      parentId: whMainId,
      nodeType: StockNodeType.subWarehouse,
      code: 'SUB_NORTH',
      name: 'North Sub-Warehouse',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: subSouthId,
      orgId: demoOrgId,
      parentId: whMainId,
      nodeType: StockNodeType.subWarehouse,
      code: 'SUB_SOUTH',
      name: 'South Backroom Warehouse',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: branch1Id,
      orgId: demoOrgId,
      parentId: subNorthId,
      nodeType: StockNodeType.location,
      code: 'BR_MALL1',
      name: 'Mall Branch 1',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: deptRetailId,
      orgId: demoOrgId,
      parentId: branch1Id,
      nodeType: StockNodeType.department,
      code: 'DEPT_RETAIL',
      name: 'Retail Floor',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: pos2StationId,
      orgId: demoOrgId,
      parentId: deptRetailId,
      nodeType: StockNodeType.posStation,
      code: 'POS02_STOCK',
      name: 'Kiosk 2 Stock',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));
    addNode(StockNode(
      id: outlet2Id,
      orgId: demoOrgId,
      parentId: subSouthId,
      nodeType: StockNodeType.location,
      code: 'BR_OUTLET2',
      name: 'South Outlet 2',
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    ));

    _terminals[pos1Id] = PosTerminal(
      id: pos1Id,
      orgId: demoOrgId,
      locationNodeId: deptRetailId,
      stockNodeId: deptRetailId,
      code: 'POS-01',
      name: 'Checkout Lane 1 (Shared)',
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _terminals[pos2Id] = PosTerminal(
      id: pos2Id,
      orgId: demoOrgId,
      locationNodeId: deptRetailId,
      stockNodeId: pos2StationId,
      code: 'POS-02',
      name: 'Kiosk Counter 2 (Dedicated)',
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _terminals[pos3Id] = PosTerminal(
      id: pos3Id,
      orgId: demoOrgId,
      locationNodeId: outlet2Id,
      stockNodeId: outlet2Id,
      code: 'POS-03',
      name: 'Outlet 2 Register (Shared)',
      isActive: true,
      syncSeq: _nextSeq(),
    );

    _products[prodWaterId] = Product(
      id: prodWaterId,
      orgId: demoOrgId,
      sku: 'WATER-500',
      name: 'Bottled Water 500ml',
      baseUom: 'pcs',
      costMinor: 80,
      priceMinor: 150,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _products[prodCoffeeId] = Product(
      id: prodCoffeeId,
      orgId: demoOrgId,
      sku: 'COFFEE-250',
      name: 'Roast Coffee Beans 250g',
      baseUom: 'pcs',
      costMinor: 420,
      priceMinor: 750,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _products[prodChipsId] = Product(
      id: prodChipsId,
      orgId: demoOrgId,
      sku: 'SNACK-100',
      name: 'Sea Salt Chips 100g',
      baseUom: 'pcs',
      costMinor: 110,
      priceMinor: 220,
      isActive: true,
      syncSeq: _nextSeq(),
    );

    void addUom(ProductUom u) => _uoms[u.id] = u;
    addUom(ProductUom(
      id: uomWaterPcsId,
      orgId: demoOrgId,
      productId: prodWaterId,
      uomCode: 'pcs',
      name: 'Single Bottle',
      multiplierToBase: 1,
      sellPriceMinor: 150,
      isDefaultReceive: false,
      isDefaultSell: true,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomWaterPack6Id,
      orgId: demoOrgId,
      productId: prodWaterId,
      uomCode: 'pack6',
      name: '6-Pack',
      multiplierToBase: 6,
      sellPriceMinor: 840,
      isDefaultReceive: false,
      isDefaultSell: false,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomWaterCase24Id,
      orgId: demoOrgId,
      productId: prodWaterId,
      uomCode: 'case24',
      name: 'Case of 24',
      multiplierToBase: 24,
      sellPriceMinor: 3200,
      isDefaultReceive: true,
      isDefaultSell: false,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomCoffeePcsId,
      orgId: demoOrgId,
      productId: prodCoffeeId,
      uomCode: 'pcs',
      name: 'Single Bag',
      multiplierToBase: 1,
      sellPriceMinor: 750,
      isDefaultReceive: false,
      isDefaultSell: true,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomCoffeeCase12Id,
      orgId: demoOrgId,
      productId: prodCoffeeId,
      uomCode: 'case12',
      name: 'Case of 12',
      multiplierToBase: 12,
      sellPriceMinor: 8400,
      isDefaultReceive: true,
      isDefaultSell: false,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomChipsPcsId,
      orgId: demoOrgId,
      productId: prodChipsId,
      uomCode: 'pcs',
      name: 'Single Pack',
      multiplierToBase: 1,
      sellPriceMinor: 220,
      isDefaultReceive: false,
      isDefaultSell: true,
      syncSeq: _nextSeq(),
    ));
    addUom(ProductUom(
      id: uomChipsBox20Id,
      orgId: demoOrgId,
      productId: prodChipsId,
      uomCode: 'box20',
      name: 'Box of 20',
      multiplierToBase: 20,
      sellPriceMinor: 4000,
      isDefaultReceive: true,
      isDefaultSell: false,
      syncSeq: _nextSeq(),
    ));

    void addBarcode(String id, String pId, String uId, String code) {
      _barcodes[id] = ProductBarcode(
        id: id,
        orgId: demoOrgId,
        productId: pId,
        productUomId: uId,
        barcode: code,
        syncSeq: _nextSeq(),
      );
    }

    addBarcode('bc-1', prodWaterId, uomWaterPcsId, '480000100001');
    addBarcode('bc-2', prodWaterId, uomWaterPack6Id, '480000100006');
    addBarcode('bc-3', prodWaterId, uomWaterCase24Id, '480000100024');
    addBarcode('bc-4', prodCoffeeId, uomCoffeePcsId, '480000200001');
    addBarcode('bc-5', prodCoffeeId, uomCoffeeCase12Id, '480000200012');
    addBarcode('bc-6', prodChipsId, uomChipsPcsId, '480000300001');
    addBarcode('bc-7', prodChipsId, uomChipsBox20Id, '480000300020');

    void setBal(String nodeId, String prodId, int qty) {
      _balances[_balKey(demoOrgId, nodeId, prodId)] = ServerStockBalance(
        orgId: demoOrgId,
        nodeId: nodeId,
        productId: prodId,
        onHandBase: qty,
        syncSeq: _nextSeq(),
        updatedAt: DateTime.now().toUtc(),
      );
    }

    setBal(whMainId, prodWaterId, 480);
    setBal(whMainId, prodCoffeeId, 120);
    setBal(whMainId, prodChipsId, 200);
    setBal(subNorthId, prodWaterId, 144);
    setBal(subNorthId, prodCoffeeId, 36);
    setBal(deptRetailId, prodWaterId, 72);
    setBal(deptRetailId, prodCoffeeId, 18);
    setBal(deptRetailId, prodChipsId, 40);
    setBal(pos2StationId, prodWaterId, 24);
    setBal(pos2StationId, prodChipsId, -2);
    setBal(subSouthId, prodWaterId, 96);
    setBal(outlet2Id, prodWaterId, 48);
    setBal(outlet2Id, prodCoffeeId, 12);

    _transfers[sampleTransferId] = StockTransfer(
      id: sampleTransferId,
      orgId: demoOrgId,
      transferNo: 'TRF-DEMO-001',
      fromNodeId: whMainId,
      toNodeId: deptRetailId,
      status: TransferStatus.dispatched,
      notes: 'Weekly restock shipment to Mall Branch 1',
      dispatchedAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
      syncSeq: _nextSeq(),
    );
    _transferLines['tl-demo-1'] = StockTransferLine(
      id: 'tl-demo-1',
      orgId: demoOrgId,
      transferId: sampleTransferId,
      productId: prodWaterId,
      inputUomId: uomWaterCase24Id,
      requestedBase: 48,
      dispatchedBase: 48,
      receivedBase: 0,
      damagedBase: 0,
      syncSeq: _nextSeq(),
    );
    _transferLines['tl-demo-2'] = StockTransferLine(
      id: 'tl-demo-2',
      orgId: demoOrgId,
      transferId: sampleTransferId,
      productId: prodCoffeeId,
      inputUomId: uomCoffeeCase12Id,
      requestedBase: 24,
      dispatchedBase: 24,
      receivedBase: 0,
      damagedBase: 0,
      syncSeq: _nextSeq(),
    );

    _discrepancies[sampleDiscrepancyId] = StockDiscrepancy(
      id: sampleDiscrepancyId,
      orgId: demoOrgId,
      nodeId: pos2StationId,
      productId: prodChipsId,
      discrepancyType: DiscrepancyType.negativeStock,
      expectedBase: 0,
      actualBase: -2,
      varianceBase: -2,
      status: 'open',
      referenceType: 'pos_sale',
      syncSeq: _nextSeq(),
    );
  }

  void _adjustBalance(String orgId, String nodeId, String productId, int delta) {
    final key = _balKey(orgId, nodeId, productId);
    final current = _balances[key]?.onHandBase ?? 0;
    _balances[key] = ServerStockBalance(
      orgId: orgId,
      nodeId: nodeId,
      productId: productId,
      onHandBase: current + delta,
      syncSeq: _nextSeq(),
      updatedAt: DateTime.now().toUtc(),
    );
  }

  int _getBalance(String orgId, String nodeId, String productId) =>
      _balances[_balKey(orgId, nodeId, productId)]?.onHandBase ?? 0;

  @override
  Future<List<OrgSummary>> listOrganizations() async => List.unmodifiable(_orgs);

  @override
  Future<OrgSummary> createOrganization({
    required String name,
    required String slug,
    String mainWarehouseName = 'Main Warehouse',
  }) async {
    final orgId = _uuid.v7();
    final org = OrgSummary(
      id: orgId,
      name: name.trim(),
      slug: slug.trim().toLowerCase(),
      role: 'owner',
    );
    _orgs.add(org);
    final whId = _uuid.v7();
    _nodes[whId] = StockNode(
      id: whId,
      orgId: orgId,
      parentId: null,
      nodeType: StockNodeType.warehouse,
      code: 'WH_MAIN',
      name: mainWarehouseName.trim(),
      isSystem: false,
      allowNegativeStock: false,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    return org;
  }

  @override
  Future<StockNode> createStockNode({
    required String orgId,
    String? parentId,
    required StockNodeType nodeType,
    required String code,
    required String name,
    bool allowNegativeStock = false,
  }) async {
    final cleanCode = code.trim().toUpperCase();
    final duplicate = _nodes.values.any(
      (n) => n.orgId == orgId && n.code == cleanCode,
    );
    if (duplicate) {
      throw StateError('Node code $cleanCode already exists.');
    }
    final node = StockNode(
      id: _uuid.v7(),
      orgId: orgId,
      parentId: parentId,
      nodeType: nodeType,
      code: cleanCode,
      name: name.trim(),
      isSystem: false,
      allowNegativeStock: allowNegativeStock,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _nodes[node.id] = node;
    return node;
  }

  @override
  Future<PosTerminal> createPosTerminal({
    required String orgId,
    required String locationNodeId,
    required String code,
    required String name,
    required bool dedicatedStockNode,
  }) async {
    final cleanCode = code.trim().toUpperCase();
    var stockNodeId = locationNodeId;
    if (dedicatedStockNode) {
      final station = await createStockNode(
        orgId: orgId,
        parentId: locationNodeId,
        nodeType: StockNodeType.posStation,
        code: '${cleanCode}_STOCK',
        name: '${name.trim()} Stock',
      );
      stockNodeId = station.id;
    }

    final terminal = PosTerminal(
      id: _uuid.v7(),
      orgId: orgId,
      locationNodeId: locationNodeId,
      stockNodeId: stockNodeId,
      code: cleanCode,
      name: name.trim(),
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _terminals[terminal.id] = terminal;
    return terminal;
  }

  @override
  Future<Product> createProductWithBaseUom({
    required String orgId,
    required String sku,
    required String name,
    String baseUom = 'pcs',
    required int costMinor,
    required int priceMinor,
    String? barcode,
  }) async {
    final cleanSku = sku.trim().toUpperCase();
    final cleanBase = baseUom.trim().isEmpty ? 'pcs' : baseUom.trim();
    final product = Product(
      id: _uuid.v7(),
      orgId: orgId,
      sku: cleanSku,
      name: name.trim(),
      baseUom: cleanBase,
      costMinor: costMinor,
      priceMinor: priceMinor,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _products[product.id] = product;

    final uom = await addProductUom(
      orgId: orgId,
      productId: product.id,
      uomCode: cleanBase,
      name: 'Single ($cleanBase)',
      multiplierToBase: 1,
      sellPriceMinor: priceMinor,
      isDefaultSell: true,
    );

    if (barcode != null && barcode.trim().isNotEmpty) {
      await addProductBarcode(
        orgId: orgId,
        productId: product.id,
        productUomId: uom.id,
        barcode: barcode.trim(),
      );
    }
    return product;
  }

  @override
  Future<ProductUom> addProductUom({
    required String orgId,
    required String productId,
    required String uomCode,
    required String name,
    required int multiplierToBase,
    int? sellPriceMinor,
    bool isDefaultReceive = false,
    bool isDefaultSell = false,
    String? barcode,
  }) async {
    final uom = ProductUom(
      id: _uuid.v7(),
      orgId: orgId,
      productId: productId,
      uomCode: uomCode.trim(),
      name: name.trim(),
      multiplierToBase: multiplierToBase,
      sellPriceMinor: sellPriceMinor,
      isDefaultReceive: isDefaultReceive,
      isDefaultSell: isDefaultSell,
      syncSeq: _nextSeq(),
    );
    _uoms[uom.id] = uom;
    if (barcode != null && barcode.trim().isNotEmpty) {
      await addProductBarcode(
        orgId: orgId,
        productId: productId,
        productUomId: uom.id,
        barcode: barcode.trim(),
      );
    }
    return uom;
  }

  @override
  Future<ProductBarcode> addProductBarcode({
    required String orgId,
    required String productId,
    required String productUomId,
    required String barcode,
  }) async {
    final item = ProductBarcode(
      id: _uuid.v7(),
      orgId: orgId,
      productId: productId,
      productUomId: productUomId,
      barcode: barcode.trim(),
      syncSeq: _nextSeq(),
    );
    _barcodes[item.id] = item;
    return item;
  }

  @override
  Future<void> resolveDiscrepancy({
    required String orgId,
    required String discrepancyId,
    required String resolutionNote,
  }) async {
    final existing = _discrepancies[discrepancyId];
    if (existing == null || existing.orgId != orgId) return;
    _discrepancies[discrepancyId] = StockDiscrepancy(
      id: existing.id,
      orgId: existing.orgId,
      nodeId: existing.nodeId,
      productId: existing.productId,
      discrepancyType: existing.discrepancyType,
      expectedBase: existing.expectedBase,
      actualBase: existing.actualBase,
      varianceBase: existing.varianceBase,
      status: 'resolved',
      referenceType: existing.referenceType,
      referenceId: existing.referenceId,
      resolutionNote: resolutionNote.trim(),
      syncSeq: _nextSeq(),
    );
  }

  @override
  Future<List<SyncEventAck>> pushBatch({
    required String orgId,
    required String deviceId,
    required List<Map<String, dynamic>> events,
  }) async {
    final acks = <SyncEventAck>[];

    for (final raw in events) {
      final idemKey = raw['idempotency_key'] as String;
      final eventType = raw['event_type'] as String;
      final payload =
          Map<String, dynamic>.from(raw['payload'] as Map? ?? const {});

      if (_processedKeys.contains('$orgId|$idemKey')) {
        acks.add(SyncEventAck(
          idempotencyKey: idemKey,
          status: SyncAckStatus.duplicate,
        ));
        continue;
      }

      try {
        _applyDemoEvent(orgId, eventType, payload);
        _processedKeys.add('$orgId|$idemKey');
        acks.add(SyncEventAck(
          idempotencyKey: idemKey,
          status: SyncAckStatus.applied,
          serverSyncSeq: _seq,
        ));
      } catch (err) {
        acks.add(SyncEventAck(
          idempotencyKey: idemKey,
          status: SyncAckStatus.rejected,
          errorCode: 'DEMO_REJECT',
          errorMessage: err.toString().replaceFirst('StateError: ', ''),
        ));
      }
    }
    return acks;
  }

  void _applyDemoEvent(
    String orgId,
    String eventType,
    Map<String, dynamic> payload,
  ) {
    switch (eventType) {
      case 'receive_stock':
        final target = payload['target_node_id'] as String;
        for (final line in (payload['lines'] as List<dynamic>)) {
          final m = Map<String, dynamic>.from(line as Map);
          _adjustBalance(
            orgId,
            target,
            m['product_id'] as String,
            (m['qty_base'] as num).toInt(),
          );
        }

      case 'transfer_dispatch':
        final transferId = payload['transfer_id'] as String;
        final fromNodeId = payload['from_node_id'] as String;
        final toNodeId = payload['to_node_id'] as String;
        final fromNode = _nodes[fromNodeId];
        final lines = (payload['lines'] as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        // Check available stock before mutating
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          final available = _getBalance(orgId, fromNodeId, prodId);
          if (fromNode != null && !fromNode.allowNegativeStock && available < qty) {
            throw StateError(
              'INSUFFICIENT_STOCK: only $available base units available, requested $qty',
            );
          }
        }

        _transfers[transferId] = StockTransfer(
          id: transferId,
          orgId: orgId,
          transferNo: payload['transfer_no'] as String? ?? 'TRF-LOCAL',
          fromNodeId: fromNodeId,
          toNodeId: toNodeId,
          status: TransferStatus.dispatched,
          notes: payload['notes'] as String?,
          dispatchedAt: DateTime.now().toUtc(),
          syncSeq: _nextSeq(),
        );

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          _adjustBalance(orgId, fromNodeId, prodId, -qty);
          final lineId = _uuid.v7();
          _transferLines[lineId] = StockTransferLine(
            id: lineId,
            orgId: orgId,
            transferId: transferId,
            productId: prodId,
            inputUomId: m['input_uom_id'] as String?,
            requestedBase: qty,
            dispatchedBase: qty,
            receivedBase: 0,
            damagedBase: 0,
            syncSeq: _nextSeq(),
          );
        }

      case 'transfer_receive':
        final transferId = payload['transfer_id'] as String;
        final transfer = _transfers[transferId];
        if (transfer == null) {
          throw StateError('TRANSFER_NOT_FOUND');
        }
        if (transfer.status != TransferStatus.dispatched) {
          throw StateError('INVALID_TRANSFER_STATE: already ${transfer.status.wire}');
        }

        var hasVariance = false;
        for (final rawLine in (payload['lines'] as List<dynamic>)) {
          final m = Map<String, dynamic>.from(rawLine as Map);
          final prodId = m['product_id'] as String;
          final received = (m['received_base'] as num).toInt();
          final damaged = (m['damaged_base'] as num).toInt();

          final existingEntry = _transferLines.entries.firstWhere(
            (e) => e.value.transferId == transferId && e.value.productId == prodId,
            orElse: () => throw StateError('TRANSFER_LINE_NOT_FOUND'),
          );
          final line = existingEntry.value;
          if (received < 0 || damaged < 0 || (received + damaged) > line.dispatchedBase) {
            throw StateError('INVALID_RECEIVE_QTY: received + damaged exceeds dispatched');
          }
          final shortage = line.dispatchedBase - received - damaged;
          if (received > 0) {
            _adjustBalance(orgId, transfer.toNodeId, prodId, received);
          }
          if (damaged > 0) {
            hasVariance = true;
            final discId = _uuid.v7();
            _discrepancies[discId] = StockDiscrepancy(
              id: discId,
              orgId: orgId,
              nodeId: transfer.toNodeId,
              productId: prodId,
              discrepancyType: DiscrepancyType.transferDamage,
              expectedBase: line.dispatchedBase,
              actualBase: received,
              varianceBase: -damaged,
              status: 'open',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              syncSeq: _nextSeq(),
            );
          }
          if (shortage > 0) {
            hasVariance = true;
            final discId = _uuid.v7();
            _discrepancies[discId] = StockDiscrepancy(
              id: discId,
              orgId: orgId,
              nodeId: transfer.toNodeId,
              productId: prodId,
              discrepancyType: DiscrepancyType.transferShortage,
              expectedBase: line.dispatchedBase,
              actualBase: received,
              varianceBase: -shortage,
              status: 'open',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              syncSeq: _nextSeq(),
            );
          }

          _transferLines[existingEntry.key] = StockTransferLine(
            id: line.id,
            orgId: line.orgId,
            transferId: line.transferId,
            productId: line.productId,
            inputUomId: line.inputUomId,
            requestedBase: line.requestedBase,
            dispatchedBase: line.dispatchedBase,
            receivedBase: received,
            damagedBase: damaged,
            syncSeq: _nextSeq(),
          );
        }

        _transfers[transferId] = StockTransfer(
          id: transfer.id,
          orgId: transfer.orgId,
          transferNo: transfer.transferNo,
          fromNodeId: transfer.fromNodeId,
          toNodeId: transfer.toNodeId,
          status: hasVariance
              ? TransferStatus.partiallyReceived
              : TransferStatus.received,
          notes: transfer.notes,
          dispatchedAt: transfer.dispatchedAt,
          receivedAt: DateTime.now().toUtc(),
          syncSeq: _nextSeq(),
        );

      case 'direct_transfer':
        final fromNodeId = payload['from_node_id'] as String;
        final toNodeId = payload['to_node_id'] as String;
        final fromNode = _nodes[fromNodeId];
        final lines = (payload['lines'] as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          final available = _getBalance(orgId, fromNodeId, prodId);
          if (fromNode != null && !fromNode.allowNegativeStock && available < qty) {
            throw StateError(
              'INSUFFICIENT_STOCK: only $available base units available, requested $qty',
            );
          }
        }
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          _adjustBalance(orgId, fromNodeId, prodId, -qty);
          _adjustBalance(orgId, toNodeId, prodId, qty);
        }

      case 'pos_sale':
        final termId = payload['pos_terminal_id'] as String;
        final terminal = _terminals[termId];
        if (terminal == null) throw StateError('POS_NOT_FOUND');
        final stockNode = _nodes[terminal.stockNodeId];
        for (final rawLine in (payload['lines'] as List<dynamic>)) {
          final m = Map<String, dynamic>.from(rawLine as Map);
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          _adjustBalance(orgId, terminal.stockNodeId, prodId, -qty);
          final nextBal = _getBalance(orgId, terminal.stockNodeId, prodId);
          if (stockNode != null && !stockNode.allowNegativeStock && nextBal < 0) {
            final discId = _uuid.v7();
            _discrepancies[discId] = StockDiscrepancy(
              id: discId,
              orgId: orgId,
              nodeId: terminal.stockNodeId,
              productId: prodId,
              discrepancyType: DiscrepancyType.negativeStock,
              expectedBase: 0,
              actualBase: nextBal,
              varianceBase: nextBal,
              status: 'open',
              referenceType: 'pos_sale',
              referenceId: payload['sale_id'] as String?,
              syncSeq: _nextSeq(),
            );
          }
        }

      case 'pos_return':
        final termId = payload['pos_terminal_id'] as String;
        final terminal = _terminals[termId];
        if (terminal == null) throw StateError('POS_NOT_FOUND');
        for (final rawLine in (payload['lines'] as List<dynamic>)) {
          final m = Map<String, dynamic>.from(rawLine as Map);
          final isDamaged = m['is_damaged'] as bool? ?? false;
          if (!isDamaged) {
            _adjustBalance(
              orgId,
              terminal.stockNodeId,
              m['product_id'] as String,
              (m['qty_base'] as num).toInt(),
            );
          }
        }

      case 'stock_adjustment':
        _adjustBalance(
          orgId,
          payload['target_node_id'] as String,
          payload['product_id'] as String,
          (payload['delta_base'] as num).toInt(),
        );

      default:
        throw StateError('UNSUPPORTED_EVENT: $eventType');
    }
  }

  @override
  Future<SyncPullResponse> pullChanges({
    required String orgId,
    required int cursor,
    String? nodeId,
    int limit = 500,
  }) async {
    final nodes = _nodes.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final terminals = _terminals.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final products = _products.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final uoms = _uoms.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final barcodes = _barcodes.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final balances = _balances.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (nodeId == null || e.nodeId == nodeId),
        )
        .toList();
    final transfers = _transfers.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (nodeId == null || e.fromNodeId == nodeId || e.toNodeId == nodeId),
        )
        .toList();
    final transferLines = _transferLines.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final discrepancies = _discrepancies.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (nodeId == null || e.nodeId == nodeId),
        )
        .toList();

    return SyncPullResponse(
      nextCursor: _seq > cursor ? _seq : cursor,
      hasMore: false,
      stockNodes: nodes,
      posTerminals: terminals,
      products: products,
      productUoms: uoms,
      productBarcodes: barcodes,
      stockBalances: balances,
      stockTransfers: transfers,
      stockTransferLines: transferLines,
      stockDiscrepancies: discrepancies,
    );
  }
}
