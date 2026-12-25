// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import models for demo ledger history, POS sales, and team members
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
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
  // Gene - Dec, 20, 2026: track demo ledger entries, POS sales, and org members in memory
  final List<StockLedgerEntry> _ledger = [];
  final Map<String, PosSale> _sales = {};
  final Map<String, OrgMember> _members = {};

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
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );
    addNode(
      StockNode(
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
      ),
    );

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
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );
    addUom(
      ProductUom(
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
      ),
    );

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

    // Gene - Dec, 20, 2026: seed demo org members and opening ledger rows
    _members['demo-owner'] = const OrgMember(
      orgId: demoOrgId,
      userId: 'demo-owner',
      role: 'owner',
      displayLabel: 'Store Owner (Demo)',
    );
    _members['demo-wh-mgr'] = const OrgMember(
      orgId: demoOrgId,
      userId: 'demo-wh-mgr',
      role: 'warehouse_manager',
      displayLabel: 'Warehouse Manager (Demo)',
    );
    _members['demo-cashier'] = const OrgMember(
      orgId: demoOrgId,
      userId: 'demo-cashier',
      role: 'cashier',
      scopedNodeId: deptRetailId,
      displayLabel: 'Floor Cashier (Demo)',
    );
    final seededTime = DateTime.now().toUtc().subtract(
      const Duration(hours: 6),
    );
    for (final bal in _balances.values) {
      if (bal.onHandBase != 0) {
        _recordDemoLedger(
          orgId: demoOrgId,
          fromNodeId: bal.onHandBase > 0 ? 'SYS_ADJUSTMENT' : bal.nodeId,
          toNodeId: bal.onHandBase > 0 ? bal.nodeId : 'SYS_ADJUSTMENT',
          productId: bal.productId,
          qtyBase: bal.onHandBase.abs(),
          reason: bal.onHandBase > 0 ? 'opening_balance' : 'pos_sale',
          deviceId: 'demo-seed',
          note: bal.onHandBase > 0
              ? 'Initial demo opening balance'
              : 'Initial demo oversell',
          occurredAt: seededTime,
        );
      }
    }
  }

  void _recordDemoLedger({
    required String orgId,
    required String fromNodeId,
    required String toNodeId,
    required String productId,
    required int qtyBase,
    required String reason,
    required String deviceId,
    String? inputUomId,
    int? inputQty,
    String? referenceType,
    String? referenceId,
    String? note,
    DateTime? occurredAt,
  }) {
    if (qtyBase <= 0) return;
    final groupId = _uuid.v7();
    final now = DateTime.now().toUtc();
    final when = occurredAt ?? now;
    final seq = _nextSeq();
    _ledger.add(
      StockLedgerEntry(
        id: _uuid.v7(),
        orgId: orgId,
        movementGroupId: groupId,
        nodeId: fromNodeId,
        counterpartyNodeId: toNodeId,
        productId: productId,
        deltaBase: -qtyBase,
        inputUomId: inputUomId,
        inputQty: inputQty,
        reason: reason,
        referenceType: referenceType,
        referenceId: referenceId,
        deviceId: deviceId,
        note: note,
        occurredAt: when,
        recordedAt: now,
        syncSeq: seq,
      ),
    );
    _ledger.add(
      StockLedgerEntry(
        id: _uuid.v7(),
        orgId: orgId,
        movementGroupId: groupId,
        nodeId: toNodeId,
        counterpartyNodeId: fromNodeId,
        productId: productId,
        deltaBase: qtyBase,
        inputUomId: inputUomId,
        inputQty: inputQty,
        reason: reason,
        referenceType: referenceType,
        referenceId: referenceId,
        deviceId: deviceId,
        note: note,
        occurredAt: when,
        recordedAt: now,
        syncSeq: seq,
      ),
    );
  }

  // Gene - Dec, 23, 2026: validate active product and compute node subtree for demo parity
  void _assertActiveProduct(String orgId, String productId) {
    final prod = _products[productId];
    if (prod == null || prod.orgId != orgId) {
      throw StateError('PRODUCT_NOT_FOUND: product $productId not in org');
    }
    if (!prod.isActive) {
      throw StateError('PRODUCT_INACTIVE: product ${prod.sku} is inactive');
    }
  }

  Set<String> _subtreeNodeIds(String orgId, String rootNodeId) {
    final result = <String>{rootNodeId};
    final queue = <String>[rootNodeId];
    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      for (final node in _nodes.values) {
        if (node.orgId == orgId &&
            node.parentId == current &&
            result.add(node.id)) {
          queue.add(node.id);
        }
      }
    }
    return result;
  }

  void _assertPhysicalNode(String orgId, String nodeId) {
    final node = _nodes[nodeId];
    if (node == null ||
        node.orgId != orgId ||
        node.isSystem ||
        !node.isActive) {
      throw StateError(
        'INVALID_NODE: node must be an active physical node in org',
      );
    }
  }

  List<Map<String, dynamic>> _requireLines(Map<String, dynamic> payload) {
    final raw = payload['lines'];
    if (raw is! List || raw.isEmpty) {
      throw StateError('INVALID_PAYLOAD: at least one line is required');
    }
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  void _adjustBalance(
    String orgId,
    String nodeId,
    String productId,
    int delta,
  ) {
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
  Future<List<OrgSummary>> listOrganizations() async =>
      List.unmodifiable(_orgs);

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

  // Gene - Dec, 20, 2026: support updating nodes, terminals, products, ledger, sales, and team roles in demo mode
  @override
  Future<StockNode> updateStockNode({
    required String orgId,
    required String nodeId,
    required String name,
    required bool allowNegativeStock,
    required bool isActive,
  }) async {
    final existing = _nodes[nodeId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Stock node not found.');
    }
    // Gene - Dec, 25, 2026: block deactivating a node while active children or POS terminals depend on it
    if (!isActive) {
      final hasActiveChild = _nodes.values.any(
        (n) => n.orgId == orgId && n.parentId == nodeId && n.isActive,
      );
      if (hasActiveChild) {
        throw StateError(
          'NODE_HAS_ACTIVE_CHILDREN: deactivate or move child locations first.',
        );
      }
      final hasActiveTerminal = _terminals.values.any(
        (t) =>
            t.orgId == orgId &&
            t.isActive &&
            (t.locationNodeId == nodeId || t.stockNodeId == nodeId),
      );
      if (hasActiveTerminal) {
        throw StateError(
          'NODE_HAS_ACTIVE_TERMINALS: deactivate attached POS terminals first.',
        );
      }
    }
    final updated = StockNode(
      id: existing.id,
      orgId: existing.orgId,
      parentId: existing.parentId,
      nodeType: existing.nodeType,
      code: existing.code,
      name: name.trim(),
      isSystem: existing.isSystem,
      allowNegativeStock: allowNegativeStock,
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _nodes[nodeId] = updated;
    return updated;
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
  Future<PosTerminal> updatePosTerminal({
    required String orgId,
    required String terminalId,
    required String name,
    required bool isActive,
  }) async {
    final existing = _terminals[terminalId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('POS terminal not found.');
    }
    final updated = PosTerminal(
      id: existing.id,
      orgId: existing.orgId,
      locationNodeId: existing.locationNodeId,
      stockNodeId: existing.stockNodeId,
      code: existing.code,
      name: name.trim(),
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _terminals[terminalId] = updated;
    return updated;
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
  Future<Product> updateProduct({
    required String orgId,
    required String productId,
    required String name,
    required int costMinor,
    required int priceMinor,
    required bool isActive,
  }) async {
    final existing = _products[productId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Product not found.');
    }
    if (costMinor < 0 || priceMinor < 0) {
      throw StateError('Cost and price must be >= 0.');
    }
    final updated = Product(
      id: existing.id,
      orgId: existing.orgId,
      sku: existing.sku,
      name: name.trim(),
      baseUom: existing.baseUom,
      costMinor: costMinor,
      priceMinor: priceMinor,
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _products[productId] = updated;
    return updated;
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
  Future<List<StockLedgerEntry>> listLedgerEntries({
    required String orgId,
    String? nodeId,
    String? productId,
    String? reason,
    int limit = 100,
  }) async {
    final filtered =
        _ledger
            .where(
              (e) =>
                  e.orgId == orgId &&
                  (nodeId == null || e.nodeId == nodeId) &&
                  (productId == null || e.productId == productId) &&
                  (reason == null || e.reason == reason),
            )
            .toList()
          ..sort((a, b) {
            final cmp = b.recordedAt.compareTo(a.recordedAt);
            return cmp != 0 ? cmp : b.syncSeq.compareTo(a.syncSeq);
          });
    return filtered.take(limit).toList();
  }

  @override
  Future<List<PosSale>> listPosSales({
    required String orgId,
    String? terminalId,
    int limit = 50,
  }) async {
    final filtered =
        _sales.values
            .where(
              (s) =>
                  s.orgId == orgId &&
                  (terminalId == null || s.posTerminalId == terminalId),
            )
            .toList()
          ..sort((a, b) => b.soldAt.compareTo(a.soldAt));
    return filtered.take(limit).toList();
  }

  @override
  Future<List<OrgMember>> listOrgMembers({required String orgId}) async {
    return _members.values.where((m) => m.orgId == orgId).toList();
  }

  @override
  Future<OrgMember> updateOrgMember({
    required String orgId,
    required String userId,
    required String role,
    String? scopedNodeId,
  }) async {
    final existing = _members[userId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Member not found.');
    }
    // Gene - Dec, 25, 2026: require a branch scope for location_manager and cashier roles
    if ((role == 'location_manager' || role == 'cashier') &&
        scopedNodeId == null) {
      throw StateError(
        'SCOPE_REQUIRED: $role must be assigned a branch or location node.',
      );
    }
    // Gene - Dec, 23, 2026: enforce valid scope node and protect last owner in demo mode
    if (scopedNodeId != null) {
      final scopeNode = _nodes[scopedNodeId];
      if (scopeNode == null || scopeNode.orgId != orgId || scopeNode.isSystem) {
        throw StateError(
          'INVALID_SCOPE: scoped node must be a physical node in this organization.',
        );
      }
    }
    if (existing.role == 'owner' && role != 'owner') {
      final otherOwnerExists = _members.values.any(
        (m) => m.orgId == orgId && m.role == 'owner' && m.userId != userId,
      );
      if (!otherOwnerExists) {
        throw StateError(
          'LAST_OWNER_PROTECTED: organization must keep at least one owner.',
        );
      }
    }
    final updated = OrgMember(
      orgId: existing.orgId,
      userId: existing.userId,
      role: role,
      scopedNodeId: scopedNodeId,
      displayLabel: existing.displayLabel,
    );
    _members[userId] = updated;
    return updated;
  }
  // @override
  // Future<OrgMember> updateOrgMember({
  //   required String orgId,
  //   required String userId,
  //   required String role,
  //   String? scopedNodeId,
  // }) async {
  //   final existing = _members[userId];
  //   if (existing == null || existing.orgId != orgId) {
  //     throw StateError('Member not found.');
  //   }
  //   final updated = OrgMember(
  //     orgId: existing.orgId,
  //     userId: existing.userId,
  //     role: role,
  //     scopedNodeId: scopedNodeId,
  //     displayLabel: existing.displayLabel,
  //   );
  //   _members[userId] = updated;
  //   return updated;
  // }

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
      final payload = Map<String, dynamic>.from(
        raw['payload'] as Map? ?? const {},
      );

      if (_processedKeys.contains('$orgId|$idemKey')) {
        acks.add(
          SyncEventAck(
            idempotencyKey: idemKey,
            status: SyncAckStatus.duplicate,
          ),
        );
        continue;
      }

      try {
        _applyDemoEvent(orgId, deviceId, idemKey, eventType, payload);
        _processedKeys.add('$orgId|$idemKey');
        acks.add(
          SyncEventAck(
            idempotencyKey: idemKey,
            status: SyncAckStatus.applied,
            serverSyncSeq: _seq,
          ),
        );
      } catch (err) {
        acks.add(
          SyncEventAck(
            idempotencyKey: idemKey,
            status: SyncAckStatus.rejected,
            errorCode: 'DEMO_REJECT',
            errorMessage: err.toString().replaceFirst('StateError: ', ''),
          ),
        );
      }
    }
    return acks;
  }

  // Gene - Dec, 20, 2026: enforce physical nodes, line_id parity, complete receive, request/cancel, notes, and sales log
  void _applyDemoEvent(
    String orgId,
    String deviceId,
    String idempotencyKey,
    String eventType,
    Map<String, dynamic> payload,
  ) {
    switch (eventType) {
      case 'receive_stock':
        final target = payload['target_node_id'] as String;
        _assertPhysicalNode(orgId, target);
        final lines = _requireLines(payload);
        for (final m in lines) {
          final qty = (m['qty_base'] as num).toInt();
          if (qty <= 0) throw StateError('INVALID_QTY: qty_base must be > 0');
          final prodId = m['product_id'] as String;
          // Gene - Dec, 23, 2026: block receiving inactive products
          _assertActiveProduct(orgId, prodId);
          _adjustBalance(orgId, target, prodId, qty);
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: 'SYS_SUPPLIER',
            toNodeId: target,
            productId: prodId,
            qtyBase: qty,
            inputUomId: m['input_uom_id'] as String?,
            inputQty: (m['input_qty'] as num?)?.toInt(),
            reason: 'receive',
            referenceType: 'receive',
            deviceId: deviceId,
          );
        }

      case 'transfer_request':
        final transferId = payload['transfer_id'] as String;
        final fromNodeId = payload['from_node_id'] as String;
        final toNodeId = payload['to_node_id'] as String;
        _assertPhysicalNode(orgId, fromNodeId);
        _assertPhysicalNode(orgId, toNodeId);
        final lines = _requireLines(payload);
        final seen = <String>{};
        _transfers[transferId] = StockTransfer(
          id: transferId,
          orgId: orgId,
          transferNo: payload['transfer_no'] as String? ?? 'REQ-LOCAL',
          fromNodeId: fromNodeId,
          toNodeId: toNodeId,
          status: TransferStatus.requested,
          notes: payload['notes'] as String?,
          syncSeq: _nextSeq(),
        );
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          if (!seen.add(prodId)) {
            throw StateError(
              'DUPLICATE_TRANSFER_LINE: duplicate product $prodId',
            );
          }
          // Gene - Dec, 23, 2026: block requesting inactive products
          _assertActiveProduct(orgId, prodId);
          final qty = (m['qty_base'] as num).toInt();
          final lineId = (m['line_id'] as String?) ?? _uuid.v7();
          _transferLines[lineId] = StockTransferLine(
            id: lineId,
            orgId: orgId,
            transferId: transferId,
            productId: prodId,
            inputUomId: m['input_uom_id'] as String?,
            requestedBase: qty,
            dispatchedBase: 0,
            receivedBase: 0,
            damagedBase: 0,
            syncSeq: _nextSeq(),
          );
        }

      case 'transfer_cancel':
        final transferId = payload['transfer_id'] as String;
        final transfer = _transfers[transferId];
        if (transfer == null) throw StateError('TRANSFER_NOT_FOUND');
        if (transfer.status != TransferStatus.draft &&
            transfer.status != TransferStatus.requested) {
          throw StateError(
            'INVALID_TRANSFER_STATE: cannot cancel ${transfer.status.wire}',
          );
        }
        _transfers[transferId] = StockTransfer(
          id: transfer.id,
          orgId: transfer.orgId,
          transferNo: transfer.transferNo,
          fromNodeId: transfer.fromNodeId,
          toNodeId: transfer.toNodeId,
          status: TransferStatus.cancelled,
          notes: (payload['reason'] as String?) ?? transfer.notes,
          dispatchedAt: transfer.dispatchedAt,
          receivedAt: transfer.receivedAt,
          syncSeq: _nextSeq(),
        );

      case 'transfer_dispatch':
        final transferId = payload['transfer_id'] as String;
        final fromNodeId = payload['from_node_id'] as String;
        final toNodeId = payload['to_node_id'] as String;
        _assertPhysicalNode(orgId, fromNodeId);
        _assertPhysicalNode(orgId, toNodeId);
        final existingTransfer = _transfers[transferId];
        if (existingTransfer != null &&
            existingTransfer.status != TransferStatus.draft &&
            existingTransfer.status != TransferStatus.requested) {
          throw StateError(
            'INVALID_TRANSFER_STATE: transfer cannot be dispatched',
          );
        }
        // Gene - Dec, 24, 2026: match Postgres guard against changing nodes on dispatch
        if (existingTransfer != null &&
            (existingTransfer.fromNodeId != fromNodeId ||
                existingTransfer.toNodeId != toNodeId)) {
          throw StateError(
            'TRANSFER_NODE_MISMATCH: dispatch nodes must match requested transfer',
          );
        }
        final fromNode = _nodes[fromNodeId];
        final lines = _requireLines(payload);
        final seen = <String>{};

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          if (!seen.add(prodId)) {
            throw StateError(
              'DUPLICATE_TRANSFER_LINE: duplicate product $prodId',
            );
          }
          // Gene - Dec, 23, 2026: block dispatching inactive products
          _assertActiveProduct(orgId, prodId);
          final qty = (m['qty_base'] as num).toInt();
          final available = _getBalance(orgId, fromNodeId, prodId);
          if (fromNode != null &&
              !fromNode.allowNegativeStock &&
              available < qty) {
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
          notes: (payload['notes'] as String?) ?? existingTransfer?.notes,
          dispatchedAt: DateTime.now().toUtc(),
          syncSeq: _nextSeq(),
        );

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          _adjustBalance(orgId, fromNodeId, prodId, -qty);
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: fromNodeId,
            toNodeId: 'SYS_IN_TRANSIT',
            productId: prodId,
            qtyBase: qty,
            inputUomId: m['input_uom_id'] as String?,
            inputQty: (m['input_qty'] as num?)?.toInt(),
            reason: 'transfer_dispatch',
            referenceType: 'stock_transfer',
            referenceId: transferId,
            deviceId: deviceId,
          );
          final existingLine = _transferLines.entries
              .where(
                (e) =>
                    e.value.transferId == transferId &&
                    e.value.productId == prodId,
              )
              .firstOrNull;
          final lineId =
              existingLine?.key ?? (m['line_id'] as String?) ?? _uuid.v7();
          _transferLines[lineId] = StockTransferLine(
            id: lineId,
            orgId: orgId,
            transferId: transferId,
            productId: prodId,
            inputUomId:
                (m['input_uom_id'] as String?) ??
                existingLine?.value.inputUomId,
            requestedBase:
                existingLine?.value.requestedBase ??
                (m['requested_base'] as num?)?.toInt() ??
                qty,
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
          throw StateError(
            'INVALID_TRANSFER_STATE: already ${transfer.status.wire}',
          );
        }
        final lines = _requireLines(payload);
        final seenProducts = <String>{};
        final staged =
            <
              ({
                String key,
                StockTransferLine line,
                int received,
                int damaged,
                int shortage,
              })
            >[];

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          if (!seenProducts.add(prodId)) {
            throw StateError(
              'DUPLICATE_TRANSFER_LINE: duplicate product $prodId',
            );
          }
          final received = (m['received_base'] as num).toInt();
          final damaged = (m['damaged_base'] as num).toInt();

          final existingEntry = _transferLines.entries.firstWhere(
            (e) =>
                e.value.transferId == transferId && e.value.productId == prodId,
            orElse: () => throw StateError('TRANSFER_LINE_NOT_FOUND'),
          );
          final line = existingEntry.value;
          if (received < 0 ||
              damaged < 0 ||
              (received + damaged) > line.dispatchedBase) {
            throw StateError(
              'INVALID_RECEIVE_QTY: received + damaged exceeds dispatched',
            );
          }
          final shortage = line.dispatchedBase - received - damaged;
          staged.add((
            key: existingEntry.key,
            line: line,
            received: received,
            damaged: damaged,
            shortage: shortage,
          ));
        }

        // Gene - Dec, 25, 2026: count only dispatched lines when verifying complete transfer receipt
        final expectedCount = _transferLines.values
            .where(
              (l) =>
                  l.transferId == transferId &&
                  l.orgId == orgId &&
                  l.dispatchedBase > 0,
            )
            .length;
        // final expectedCount = _transferLines.values
        //     .where((l) => l.transferId == transferId && l.orgId == orgId)
        //     .length;
        if (seenProducts.length != expectedCount) {
          throw StateError(
            'INCOMPLETE_TRANSFER_RECEIVE: received ${seenProducts.length} of $expectedCount lines',
          );
        }

        var hasVariance = false;
        for (final s in staged) {
          final line = s.line;
          if (s.received > 0) {
            _adjustBalance(
              orgId,
              transfer.toNodeId,
              line.productId,
              s.received,
            );
            _recordDemoLedger(
              orgId: orgId,
              fromNodeId: 'SYS_IN_TRANSIT',
              toNodeId: transfer.toNodeId,
              productId: line.productId,
              qtyBase: s.received,
              reason: 'transfer_receive',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              deviceId: deviceId,
            );
          }
          if (s.damaged > 0) {
            hasVariance = true;
            _recordDemoLedger(
              orgId: orgId,
              fromNodeId: 'SYS_IN_TRANSIT',
              toNodeId: 'SYS_QUARANTINE',
              productId: line.productId,
              qtyBase: s.damaged,
              reason: 'transfer_damage',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              deviceId: deviceId,
            );
            final discId = _uuid.v7();
            _discrepancies[discId] = StockDiscrepancy(
              id: discId,
              orgId: orgId,
              nodeId: transfer.toNodeId,
              productId: line.productId,
              discrepancyType: DiscrepancyType.transferDamage,
              expectedBase: line.dispatchedBase,
              actualBase: s.received,
              varianceBase: -s.damaged,
              status: 'open',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              syncSeq: _nextSeq(),
            );
          }
          if (s.shortage > 0) {
            hasVariance = true;
            _recordDemoLedger(
              orgId: orgId,
              fromNodeId: 'SYS_IN_TRANSIT',
              toNodeId: 'SYS_ADJUSTMENT',
              productId: line.productId,
              qtyBase: s.shortage,
              reason: 'transfer_shortage',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              deviceId: deviceId,
            );
            final discId = _uuid.v7();
            _discrepancies[discId] = StockDiscrepancy(
              id: discId,
              orgId: orgId,
              nodeId: transfer.toNodeId,
              productId: line.productId,
              discrepancyType: DiscrepancyType.transferShortage,
              expectedBase: line.dispatchedBase,
              actualBase: s.received,
              varianceBase: -s.shortage,
              status: 'open',
              referenceType: 'stock_transfer',
              referenceId: transferId,
              syncSeq: _nextSeq(),
            );
          }
          _transferLines[s.key] = StockTransferLine(
            id: line.id,
            orgId: line.orgId,
            transferId: line.transferId,
            productId: line.productId,
            inputUomId: line.inputUomId,
            requestedBase: line.requestedBase,
            dispatchedBase: line.dispatchedBase,
            receivedBase: s.received,
            damagedBase: s.damaged,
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
        _assertPhysicalNode(orgId, fromNodeId);
        _assertPhysicalNode(orgId, toNodeId);
        final fromNode = _nodes[fromNodeId];
        final lines = _requireLines(payload);

        for (final m in lines) {
          final prodId = m['product_id'] as String;
          // Gene - Dec, 23, 2026: block direct transfers of inactive products
          _assertActiveProduct(orgId, prodId);
          final qty = (m['qty_base'] as num).toInt();
          final available = _getBalance(orgId, fromNodeId, prodId);
          if (fromNode != null &&
              !fromNode.allowNegativeStock &&
              available < qty) {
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
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: fromNodeId,
            toNodeId: toNodeId,
            productId: prodId,
            qtyBase: qty,
            inputUomId: m['input_uom_id'] as String?,
            inputQty: (m['input_qty'] as num?)?.toInt(),
            reason: 'direct_transfer',
            referenceType: 'direct_transfer',
            deviceId: deviceId,
          );
        }

      case 'pos_sale':
        final termId = payload['pos_terminal_id'] as String;
        final terminal = _terminals[termId];
        if (terminal == null) throw StateError('POS_NOT_FOUND');
        final lines = _requireLines(payload);
        final stockNode = _nodes[terminal.stockNodeId];
        final saleId = (payload['sale_id'] as String?) ?? _uuid.v7();
        final saleLines = <PosSaleLine>[];
        // Gene - Dec, 23, 2026: validate active products and total_minor parity before mutating balances
        var computedTotalMinor = 0;
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          _assertActiveProduct(orgId, prodId);
          final qty = (m['qty_base'] as num).toInt();
          final inputQty = (m['input_qty'] as num?)?.toInt() ?? qty;
          final unitPrice = (m['unit_price_minor'] as num?)?.toInt() ?? 0;
          if (unitPrice < 0) {
            throw StateError('INVALID_PRICE: unit_price_minor must be >= 0');
          }
          final lineTotal = m['line_total_minor'] != null
              ? (m['line_total_minor'] as num).toInt()
              : inputQty * unitPrice;
          if (lineTotal != inputQty * unitPrice) {
            throw StateError(
              'TOTAL_MISMATCH: line total $lineTotal does not match $inputQty * $unitPrice',
            );
          }
          computedTotalMinor += lineTotal;
        }
        final declaredTotal = (payload['total_minor'] as num?)?.toInt();
        if (declaredTotal != null && declaredTotal != computedTotalMinor) {
          throw StateError(
            'TOTAL_MISMATCH: total_minor $declaredTotal does not match lines sum $computedTotalMinor',
          );
        }
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          _adjustBalance(orgId, terminal.stockNodeId, prodId, -qty);
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: terminal.stockNodeId,
            toNodeId: 'SYS_CUSTOMER',
            productId: prodId,
            qtyBase: qty,
            inputUomId: m['product_uom_id'] as String?,
            inputQty: (m['input_qty'] as num?)?.toInt(),
            reason: 'pos_sale',
            referenceType: 'pos_sale',
            referenceId: saleId,
            deviceId: deviceId,
          );
          saleLines.add(
            PosSaleLine(
              productId: prodId,
              productUomId: m['product_uom_id'] as String?,
              inputQty: (m['input_qty'] as num?)?.toInt() ?? qty,
              qtyBase: qty,
              unitPriceMinor: (m['unit_price_minor'] as num?)?.toInt() ?? 0,
              lineTotalMinor: (m['line_total_minor'] as num?)?.toInt() ?? 0,
            ),
          );
          final nextBal = _getBalance(orgId, terminal.stockNodeId, prodId);
          if (stockNode != null &&
              !stockNode.allowNegativeStock &&
              nextBal < 0) {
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
              referenceId: saleId,
              syncSeq: _nextSeq(),
            );
          }
        }
        _sales[saleId] = PosSale(
          id: saleId,
          orgId: orgId,
          posTerminalId: terminal.id,
          locationNodeId: terminal.locationNodeId,
          stockNodeId: terminal.stockNodeId,
          receiptNo: payload['receipt_no'] as String? ?? 'RCP-DEMO',
          totalMinor: (payload['total_minor'] as num?)?.toInt() ?? 0,
          status: PosSaleStatus.completed,
          idempotencyKey: idempotencyKey,
          soldAt: DateTime.now().toUtc(),
          lines: saleLines,
        );

      case 'pos_return':
        final termId = payload['pos_terminal_id'] as String;
        final terminal = _terminals[termId];
        if (terminal == null) throw StateError('POS_NOT_FOUND');
        final lines = _requireLines(payload);
        final origSaleId = payload['original_sale_id'] as String?;
        // Gene - Dec, 23, 2026: enforce sale status and return quantity bounds for parity with Postgres
        if (origSaleId != null) {
          final origSale = _sales[origSaleId];
          if (origSale == null || origSale.orgId != orgId) {
            throw StateError(
              'SALE_NOT_FOUND: original sale $origSaleId not found',
            );
          }
          if (origSale.status != PosSaleStatus.completed) {
            throw StateError(
              'SALE_ALREADY_REFUNDED: sale $origSaleId has status ${origSale.status.wire}',
            );
          }
          final requestedByProduct = <String, int>{};
          for (final m in lines) {
            final prodId = m['product_id'] as String;
            final qty = (m['qty_base'] as num).toInt();
            if (qty <= 0) {
              throw StateError('INVALID_QTY: qty_base must be > 0');
            }
            requestedByProduct[prodId] =
                (requestedByProduct[prodId] ?? 0) + qty;
          }
          for (final entry in requestedByProduct.entries) {
            final soldBase = origSale.lines
                .where((l) => l.productId == entry.key)
                .fold<int>(0, (sum, l) => sum + l.qtyBase);
            final alreadyReturned = _ledger
                .where(
                  (e) =>
                      e.orgId == orgId &&
                      e.referenceType == 'pos_sale' &&
                      e.referenceId == origSaleId &&
                      e.reason == 'pos_return' &&
                      e.productId == entry.key &&
                      e.deltaBase > 0,
                )
                .fold<int>(0, (sum, e) => sum + e.deltaBase);
            if (alreadyReturned + entry.value > soldBase) {
              throw StateError(
                'RETURN_EXCEEDS_SOLD: return exceeds sold qty ($soldBase)',
              );
            }
          }
        }
        for (final m in lines) {
          final isDamaged = m['is_damaged'] as bool? ?? false;
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          if (!isDamaged) {
            _adjustBalance(orgId, terminal.stockNodeId, prodId, qty);
          }
          _recordDemoLedger(
            orgId: orgId,
            fromNodeId: 'SYS_CUSTOMER',
            toNodeId: isDamaged ? 'SYS_QUARANTINE' : terminal.stockNodeId,
            productId: prodId,
            qtyBase: qty,
            inputUomId: m['product_uom_id'] as String?,
            inputQty: (m['input_qty'] as num?)?.toInt(),
            reason: 'pos_return',
            referenceType: 'pos_sale',
            referenceId: origSaleId,
            deviceId: deviceId,
          );
        }
        // Gene - Dec, 25, 2026: mark sale refunded only after all sold units are returned
        if (origSaleId != null) {
          final existing = _sales[origSaleId];
          if (existing != null && existing.status == PosSaleStatus.completed) {
            final totalSoldBase = existing.lines.fold<int>(
              0,
              (sum, l) => sum + l.qtyBase,
            );
            final totalReturnedBase = _ledger
                .where(
                  (e) =>
                      e.orgId == orgId &&
                      e.referenceType == 'pos_sale' &&
                      e.referenceId == origSaleId &&
                      e.reason == 'pos_return' &&
                      e.deltaBase > 0,
                )
                .fold<int>(0, (sum, e) => sum + e.deltaBase);
            if (totalSoldBase > 0 && totalReturnedBase >= totalSoldBase) {
              _sales[origSaleId] = PosSale(
                id: existing.id,
                orgId: existing.orgId,
                posTerminalId: existing.posTerminalId,
                locationNodeId: existing.locationNodeId,
                stockNodeId: existing.stockNodeId,
                receiptNo: existing.receiptNo,
                totalMinor: existing.totalMinor,
                status: PosSaleStatus.refunded,
                idempotencyKey: existing.idempotencyKey,
                soldAt: existing.soldAt,
                lines: existing.lines,
              );
            }
          }
        }
      // if ((payload['mark_refunded'] as bool? ?? false) &&
      //     origSaleId != null) {
      //   final existing = _sales[origSaleId];
      //   if (existing != null && existing.status == PosSaleStatus.completed) {
      //     _sales[origSaleId] = PosSale(
      //       id: existing.id,
      //       orgId: existing.orgId,
      //       posTerminalId: existing.posTerminalId,
      //       locationNodeId: existing.locationNodeId,
      //       stockNodeId: existing.stockNodeId,
      //       receiptNo: existing.receiptNo,
      //       totalMinor: existing.totalMinor,
      //       status: PosSaleStatus.refunded,
      //       idempotencyKey: existing.idempotencyKey,
      //       soldAt: existing.soldAt,
      //       lines: existing.lines,
      //     );
      //   }
      // }

      case 'stock_adjustment':
        final target = payload['target_node_id'] as String;
        _assertPhysicalNode(orgId, target);
        final prodId = payload['product_id'] as String;
        // Gene - Dec, 23, 2026: allowlist adjustment reasons and log negative stock discrepancies
        final prod = _products[prodId];
        if (prod == null || prod.orgId != orgId) {
          throw StateError('PRODUCT_NOT_FOUND: product $prodId not in org');
        }
        final adjReason = (payload['reason'] as String?)?.isNotEmpty == true
            ? payload['reason'] as String
            : 'adjustment';
        if (adjReason != 'adjustment' && adjReason != 'opening_balance') {
          throw StateError(
            'INVALID_REASON: adjustment reason $adjReason is not allowed',
          );
        }
        final delta = (payload['delta_base'] as num).toInt();
        if (delta == 0) {
          throw StateError('INVALID_DELTA: delta_base must be non-zero');
        }
        _adjustBalance(orgId, target, prodId, delta);
        final targetNode = _nodes[target];
        final nextBal = _getBalance(orgId, target, prodId);
        if (delta < 0 &&
            targetNode != null &&
            !targetNode.allowNegativeStock &&
            nextBal < 0) {
          final discId = _uuid.v7();
          _discrepancies[discId] = StockDiscrepancy(
            id: discId,
            orgId: orgId,
            nodeId: target,
            productId: prodId,
            discrepancyType: DiscrepancyType.negativeStock,
            expectedBase: 0,
            actualBase: nextBal,
            varianceBase: nextBal,
            status: 'open',
            referenceType: 'adjustment',
            syncSeq: _nextSeq(),
          );
        }
        _recordDemoLedger(
          orgId: orgId,
          fromNodeId: delta > 0 ? 'SYS_ADJUSTMENT' : target,
          toNodeId: delta > 0 ? target : 'SYS_ADJUSTMENT',
          productId: prodId,
          qtyBase: delta.abs(),
          reason: adjReason,
          referenceType: 'adjustment',
          deviceId: deviceId,
          note: payload['note'] as String?,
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
    // Gene - Dec, 23, 2026: filter pull results by full subtree including posTerminals and transferLines
    final allowedIds = nodeId == null ? null : _subtreeNodeIds(orgId, nodeId);
    final nodes = _nodes.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final terminals = _terminals.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null ||
                  allowedIds.contains(e.locationNodeId) ||
                  allowedIds.contains(e.stockNodeId)),
        )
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
              (allowedIds == null || allowedIds.contains(e.nodeId)),
        )
        .toList();
    final transfers = _transfers.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null ||
                  allowedIds.contains(e.fromNodeId) ||
                  allowedIds.contains(e.toNodeId)),
        )
        .toList();
    final transferLines = _transferLines.values.where((e) {
      if (e.orgId != orgId || e.syncSeq <= cursor) return false;
      if (allowedIds == null) return true;
      final parent = _transfers[e.transferId];
      if (parent == null) return false;
      return allowedIds.contains(parent.fromNodeId) ||
          allowedIds.contains(parent.toNodeId);
    }).toList();
    final discrepancies = _discrepancies.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.nodeId)),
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
