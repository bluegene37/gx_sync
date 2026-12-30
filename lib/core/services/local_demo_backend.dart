// Gene - Dec, 30, 2026: import AP models and link local_demo_ap_audit_part
import 'package:genexync/core/models/ap_audit_models.dart';
// Gene - Dec, 30, 2026: import serial/kit models and link local_demo_serials_kits_part
import 'package:genexync/core/models/serial_kit_models.dart';
// Gene - Dec, 30, 2026: import CRM models and link local_demo_crm_part
import 'package:genexync/core/models/crm_models.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import models for demo ledger history, POS sales, and team members
// Gene - Dec, 25, 2026: import org settings and invitation models and link demo part files
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosShift models for demo shift management and split tender
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/sync_event.dart';
// Gene - Dec, 25, 2026: import Milestone 5 warehouse operations and Milestone 6 analytics models
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
// Gene - Dec, 25, 2026: wire LocalDemoRealtimeSyncListener so Demo mode fires sub-second Realtime wakeups
import 'package:genexync/core/services/realtime_sync_listener.dart';
import 'package:genexync/core/services/supabase_sync_service.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
// Gene - Dec, 30, 2026: import PinHasher for seeded demo manager/cashier floor PINs
import 'package:genexync/core/utils/pin_hasher.dart';
import 'package:uuid/uuid.dart';

part 'demo/local_demo_analytics_part.dart';
part 'demo/local_demo_ap_audit_part.dart';
part 'demo/local_demo_crm_part.dart';
part 'demo/local_demo_governance_part.dart';
// Gene - Dec, 30, 2026: wire offline POS shift, return, and void demo handlers
part 'demo/local_demo_offline_pos_part.dart';
part 'demo/local_demo_serials_kits_part.dart';
part 'demo/local_demo_warehouse_ops_part.dart';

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
    _seedMilestone2Governance();
    _seedMilestone5WarehouseOps();
    _seedMilestone6Analytics();
    _seedMilestone8Crm();
    _seedMilestone11Ap();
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
  // Gene - Dec, 25, 2026: seeded product category IDs for Local Demo mode
  static const catBeveragesId = '00000000-0000-4000-8000-000000000801';
  static const catSnacksId = '00000000-0000-4000-8000-000000000802';
  // Gene - Dec, 25, 2026: seeded supplier and purchase order IDs for Milestone 5 Local Demo parity
  static const supAquaId = '00000000-0000-4000-8000-000000000901';
  static const supRoastId = '00000000-0000-4000-8000-000000000902';
  static const samplePoId = '00000000-0000-4000-8000-000000000911';
  // Gene - Dec, 30, 2026: seeded Customer CRM and promo IDs for Local Demo mode
  static const custVipId = '00000000-0000-4000-8000-000000000951';
  static const custWholesaleId = '00000000-0000-4000-8000-000000000952';
  static const promoWelcomeId = '00000000-0000-4000-8000-000000000961';

  final Uuid _uuid;
  int _seq = 0;
  // Gene - Dec, 25, 2026: broadcast watermark changes for Local Demo Realtime sync parity
  final LocalDemoRealtimeSyncListener realtimeListener =
      LocalDemoRealtimeSyncListener();

  int _nextSeq() {
    final next = ++_seq;
    realtimeListener.notifyRemoteChange(next);
    return next;
  }

  final List<OrgSummary> _orgs = [];
  final Map<String, OrgSettings> _orgSettings = {};
  final Map<String, ProductCategory> _categories = {};
  final Map<String, OrgInvitation> _invitations = {};
  final Map<String, PosShift> _shifts = {};
  final Map<String, NodeReorderPolicy> _reorderPolicies = {};
  final Map<String, StocktakeSession> _stocktakes = {};
  final Map<String, StocktakeLine> _stocktakeLines = {};
  final Map<String, Supplier> _suppliers = {};
  final Map<String, PurchaseOrder> _purchaseOrders = {};
  final Map<String, PurchaseOrderLine> _poLines = {};
  final Map<String, InventoryLot> _lots = {};
  final Map<String, LotBalance> _lotBalances = {};
  final Map<String, StockValuation> _valuations = {};
  final List<SyncTombstone> _tombstones = [];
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
  // Gene - Dec, 25, 2026: keep seeded historical analytics sales separate so live POS Receipts starts clean
  final List<PosSale> _seededAnalyticsSales = [];
  final Map<String, OrgMember> _members = {};
  // Gene - Dec, 30, 2026: in-memory CRM, credit/loyalty ledgers, tier pricing, and promotions
  final Map<String, Customer> _customers = {};
  final List<CustomerCreditEntry> _creditLedger = [];
  final List<CustomerLoyaltyEntry> _loyaltyLedger = [];
  final Map<String, ProductTierPrice> _tierPrices = {};
  final Map<String, Promotion> _promotions = {};
  // Gene - Dec, 30, 2026: in-memory serials, BOMs, floor PINs, and audit logs
  final Map<String, InventorySerial> _serials = {};
  final Map<String, ProductBomComponent> _bomComponents = {};
  final Map<String, OrgMemberPin> _memberPins = {};
  final List<AuditLogEntry> _auditLogs = [];
  // Gene - Dec, 30, 2026: in-memory AP supplier invoices, lines, and payments
  final Map<String, SupplierInvoice> _supplierInvoices = {};
  final Map<String, SupplierInvoiceLine> _supplierInvoiceLines = {};
  final Map<String, SupplierPayment> _supplierPayments = {};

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
    // Gene - Dec, 30, 2026: seed default floor PINs (owner: 1234, manager: 5678, cashier: 0000) for demo testing
    void seedPin(String userId, String role, String rawPin) {
      final salt = 'demo-$userId-salt';
      _memberPins[_pinKey(demoOrgId, userId)] = OrgMemberPin(
        orgId: demoOrgId,
        userId: userId,
        role: role,
        pinSalt: salt,
        pinHashSha256: PinHasher.hashPin(pin: rawPin, salt: salt),
        updatedAt: DateTime.now().toUtc(),
        syncSeq: _nextSeq(),
      );
    }

    seedPin('demo-owner', 'owner', '1234');
    seedPin('demo-wh-mgr', 'warehouse_manager', '5678');
    seedPin('demo-cashier', 'cashier', '0000');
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
    String? categoryId,
    int? taxRateBps,
    bool trackLots = false,
    bool trackSerials = false,
    KitMode kitMode = KitMode.none,
    String? preferredSupplierId,
    int reorderPointBase = 0,
    int reorderQtyBase = 0,
    String description = '',
  }) async {
    if (kitMode == KitMode.virtual && (trackLots || trackSerials)) {
      throw StateError(
        'INVALID_KIT_MODE: virtual bundles cannot track lots or serials.',
      );
    }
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
      categoryId: categoryId,
      taxRateBps: taxRateBps,
      trackLots: trackLots,
      trackSerials: trackSerials,
      kitMode: kitMode,
      preferredSupplierId: preferredSupplierId,
      reorderPointBase: reorderPointBase,
      reorderQtyBase: reorderQtyBase,
      description: description.trim(),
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
    String? categoryId,
    bool clearCategory = false,
    int? taxRateBps,
    bool clearTaxRate = false,
    bool? trackLots,
    bool? trackSerials,
    KitMode? kitMode,
    String? preferredSupplierId,
    bool clearPreferredSupplier = false,
    int? reorderPointBase,
    int? reorderQtyBase,
    String? description,
  }) async {
    final existing = _products[productId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Product not found.');
    }
    if (costMinor < 0 || priceMinor < 0) {
      throw StateError('Cost and price must be >= 0.');
    }
    final nextLots = trackLots ?? existing.trackLots;
    final nextSerials = trackSerials ?? existing.trackSerials;
    final nextKit = kitMode ?? existing.kitMode;
    if (nextKit == KitMode.virtual && (nextLots || nextSerials)) {
      throw StateError(
        'INVALID_KIT_MODE: virtual bundles cannot track lots or serials.',
      );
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
      categoryId: clearCategory ? null : (categoryId ?? existing.categoryId),
      taxRateBps: clearTaxRate ? null : (taxRateBps ?? existing.taxRateBps),
      trackLots: nextLots,
      trackSerials: nextSerials,
      kitMode: nextKit,
      preferredSupplierId: clearPreferredSupplier
          ? null
          : (preferredSupplierId ?? existing.preferredSupplierId),
      reorderPointBase: reorderPointBase ?? existing.reorderPointBase,
      reorderQtyBase: reorderQtyBase ?? existing.reorderQtyBase,
      description: description?.trim() ?? existing.description,
    );
    _products[productId] = updated;
    return updated;
  }

  // Gene - Dec, 25, 2026: Milestone 2 demo handlers for categories, UOM/barcode edit-delete, org settings, and invites
  @override
  Future<ProductCategory> createProductCategory({
    required String orgId,
    required String code,
    required String name,
    String colorHex = '#1D4ED8',
  }) async {
    final cleanCode = code.trim().toUpperCase();
    if (_categories.values.any(
      (c) => c.orgId == orgId && c.code == cleanCode,
    )) {
      throw StateError('Category code $cleanCode already exists.');
    }
    final cat = ProductCategory(
      id: _uuid.v7(),
      orgId: orgId,
      code: cleanCode,
      name: name.trim(),
      colorHex: colorHex.trim(),
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _categories[cat.id] = cat;
    return cat;
  }

  @override
  Future<ProductCategory> updateProductCategory({
    required String orgId,
    required String categoryId,
    required String name,
    required String colorHex,
    required bool isActive,
  }) async {
    final existing = _categories[categoryId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Category not found.');
    }
    final updated = ProductCategory(
      id: existing.id,
      orgId: existing.orgId,
      code: existing.code,
      name: name.trim(),
      colorHex: colorHex.trim(),
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _categories[categoryId] = updated;
    return updated;
  }

  @override
  Future<void> deleteProductCategory({
    required String orgId,
    required String categoryId,
  }) async {
    final existing = _categories.remove(categoryId);
    if (existing == null || existing.orgId != orgId) return;
    _tombstones.add(
      SyncTombstone(
        tableName: 'product_categories',
        recordId: categoryId,
        syncSeq: _nextSeq(),
      ),
    );
    for (final p
        in _products.values.where((p) => p.categoryId == categoryId).toList()) {
      _products[p.id] = Product(
        id: p.id,
        orgId: p.orgId,
        sku: p.sku,
        name: p.name,
        baseUom: p.baseUom,
        costMinor: p.costMinor,
        priceMinor: p.priceMinor,
        isActive: p.isActive,
        syncSeq: _nextSeq(),
        categoryId: null,
        taxRateBps: p.taxRateBps,
        trackLots: p.trackLots,
        reorderPointBase: p.reorderPointBase,
        reorderQtyBase: p.reorderQtyBase,
        description: p.description,
      );
    }
  }

  @override
  Future<ProductUom> updateProductUom({
    required String orgId,
    required String uomId,
    required String name,
    int? sellPriceMinor,
    bool isDefaultReceive = false,
    bool isDefaultSell = false,
  }) async {
    final existing = _uoms[uomId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('UOM not found.');
    }
    if (sellPriceMinor != null && sellPriceMinor < 0) {
      throw StateError('Sell price must be >= 0.');
    }
    final updated = ProductUom(
      id: existing.id,
      orgId: existing.orgId,
      productId: existing.productId,
      uomCode: existing.uomCode,
      name: name.trim().isEmpty ? existing.name : name.trim(),
      multiplierToBase: existing.multiplierToBase,
      sellPriceMinor: sellPriceMinor,
      isDefaultReceive: isDefaultReceive,
      isDefaultSell: isDefaultSell,
      syncSeq: _nextSeq(),
    );
    _uoms[uomId] = updated;
    return updated;
  }

  @override
  Future<void> deleteProductUom({
    required String orgId,
    required String uomId,
  }) async {
    final existing = _uoms[uomId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('UOM not found.');
    }
    if (existing.multiplierToBase == 1) {
      throw StateError('INVALID_OPERATION: base UOM (x1) cannot be deleted.');
    }
    final inUse =
        _sales.values.any((s) => s.lines.any((l) => l.productUomId == uomId)) ||
        _transferLines.values.any((l) => l.inputUomId == uomId);
    if (inUse) {
      throw StateError(
        'UOM_IN_USE: cannot delete UOM referenced by existing sales or transfers.',
      );
    }
    _uoms.remove(uomId);
    _tombstones.add(
      SyncTombstone(
        tableName: 'product_uoms',
        recordId: uomId,
        syncSeq: _nextSeq(),
      ),
    );
  }

  @override
  Future<void> deleteProductBarcode({
    required String orgId,
    required String barcodeId,
  }) async {
    final existing = _barcodes.remove(barcodeId);
    if (existing == null || existing.orgId != orgId) return;
    _tombstones.add(
      SyncTombstone(
        tableName: 'product_barcodes',
        recordId: barcodeId,
        syncSeq: _nextSeq(),
      ),
    );
  }

  @override
  Future<OrgSettings> upsertOrgSettings(OrgSettings settings) async {
    if (settings.defaultTaxRateBps < 0 || settings.defaultTaxRateBps > 10000) {
      throw StateError('Tax rate must be between 0% and 100%.');
    }
    final saved = settings.copyWith(
      updatedAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _orgSettings[settings.orgId] = saved;
    _recordDemoAudit(
      orgId: settings.orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'org_settings_updated',
      entityType: 'org_settings',
      entityId: settings.orgId,
      summary:
          'Updated org settings (${saved.currencyCode}, tax ${saved.defaultTaxRateBps} bps)',
    );
    return saved;
  }

  @override
  Future<List<OrgInvitation>> listOrgInvitations({
    required String orgId,
  }) async {
    final list = _invitations.values.where((i) => i.orgId == orgId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<OrgInvitation> createOrgInvitation({
    required String orgId,
    required String email,
    required String role,
    String? scopedNodeId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!cleanEmail.contains('@')) {
      throw StateError('Enter a valid email address.');
    }
    if ((role == 'location_manager' || role == 'cashier') &&
        scopedNodeId == null) {
      throw StateError('Branch/node scope is required for $role invitations.');
    }
    final rawHex = _uuid.v4().replaceAll('-', '').toUpperCase();
    final code = 'GX-${rawHex.substring(0, 4)}-${rawHex.substring(4, 8)}';
    final inv = OrgInvitation(
      id: _uuid.v7(),
      orgId: orgId,
      email: cleanEmail,
      role: role,
      scopedNodeId: (role == 'location_manager' || role == 'cashier')
          ? scopedNodeId
          : null,
      inviteCode: code,
      status: OrgInvitationStatus.pending,
      createdAt: DateTime.now().toUtc(),
      expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
    );
    _invitations[inv.id] = inv;
    return inv;
  }

  @override
  Future<OrgInvitation> revokeOrgInvitation({
    required String orgId,
    required String invitationId,
  }) async {
    final existing = _invitations[invitationId];
    if (existing == null ||
        existing.orgId != orgId ||
        existing.status != OrgInvitationStatus.pending) {
      throw StateError('Pending invitation not found.');
    }
    final revoked = OrgInvitation(
      id: existing.id,
      orgId: existing.orgId,
      email: existing.email,
      role: existing.role,
      scopedNodeId: existing.scopedNodeId,
      inviteCode: existing.inviteCode,
      status: OrgInvitationStatus.revoked,
      invitedBy: existing.invitedBy,
      createdAt: existing.createdAt,
      expiresAt: existing.expiresAt,
    );
    _invitations[invitationId] = revoked;
    return revoked;
  }

  @override
  Future<OrgSummary> acceptOrgInvitation({required String inviteCode}) async {
    final clean = inviteCode.trim().toUpperCase();
    final match = _invitations.values
        .where((i) => i.inviteCode.toUpperCase() == clean)
        .firstOrNull;
    if (match == null) {
      throw StateError('Invitation code not found.');
    }
    if (!match.isPending) {
      throw StateError('Invitation is already ${match.status.wire}.');
    }
    final accepted = OrgInvitation(
      id: match.id,
      orgId: match.orgId,
      email: match.email,
      role: match.role,
      scopedNodeId: match.scopedNodeId,
      inviteCode: match.inviteCode,
      status: OrgInvitationStatus.accepted,
      invitedBy: match.invitedBy,
      createdAt: match.createdAt,
      expiresAt: match.expiresAt,
      acceptedAt: DateTime.now().toUtc(),
    );
    _invitations[match.id] = accepted;
    final newUserId = _uuid.v7();
    _members[newUserId] = OrgMember(
      orgId: match.orgId,
      userId: newUserId,
      role: match.role,
      scopedNodeId: match.scopedNodeId,
      email: match.email,
      displayLabel: match.email,
    );
    final org = _orgs.firstWhere((o) => o.id == match.orgId);
    return OrgSummary(
      id: org.id,
      name: org.name,
      slug: org.slug,
      role: match.role,
      scopedNodeId: match.scopedNodeId,
    );
  }

  // Gene - Dec, 25, 2026: Milestone 4 demo POS shift management handlers
  @override
  Future<List<PosShift>> listPosShifts({
    required String orgId,
    String? terminalId,
    int limit = 30,
  }) async {
    final list =
        _shifts.values
            .where(
              (s) =>
                  s.orgId == orgId &&
                  (terminalId == null || s.posTerminalId == terminalId),
            )
            .toList()
          ..sort((a, b) => b.openedAt.compareTo(a.openedAt));
    return list.take(limit).toList();
  }

  @override
  Future<PosShift> openPosShift({
    required String orgId,
    required String terminalId,
    required int openingFloatMinor,
    String notes = '',
  }) async {
    if (openingFloatMinor < 0) {
      throw StateError('Opening float must be >= 0.');
    }
    final alreadyOpen = _shifts.values.any(
      (s) => s.orgId == orgId && s.posTerminalId == terminalId && s.isOpen,
    );
    if (alreadyOpen) {
      throw StateError('A shift is already open on this terminal.');
    }
    final shift = PosShift(
      id: _uuid.v7(),
      orgId: orgId,
      posTerminalId: terminalId,
      status: PosShiftStatus.open,
      openingFloatMinor: openingFloatMinor,
      expectedCashMinor: openingFloatMinor,
      openedAt: DateTime.now().toUtc(),
      notes: notes.trim(),
      syncSeq: _nextSeq(),
    );
    _shifts[shift.id] = shift;
    return shift;
  }

  @override
  Future<PosShiftCashMovement> recordPosCashMovement({
    required String orgId,
    required String shiftId,
    required CashMovementType movementType,
    required int amountMinor,
    required String reason,
  }) async {
    final existing = _shifts[shiftId];
    if (existing == null || existing.orgId != orgId || !existing.isOpen) {
      throw StateError('Open shift not found.');
    }
    if (amountMinor <= 0) {
      throw StateError('Cash movement amount must be > 0.');
    }
    final move = PosShiftCashMovement(
      id: _uuid.v7(),
      orgId: orgId,
      shiftId: shiftId,
      movementType: movementType,
      amountMinor: amountMinor,
      reason: reason.trim(),
      occurredAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _shifts[shiftId] = PosShift(
      id: existing.id,
      orgId: existing.orgId,
      posTerminalId: existing.posTerminalId,
      cashierUserId: existing.cashierUserId,
      status: existing.status,
      openingFloatMinor: existing.openingFloatMinor,
      expectedCashMinor: existing.expectedCashMinor + move.signedCashDeltaMinor,
      openedAt: existing.openedAt,
      notes: existing.notes,
      syncSeq: _nextSeq(),
      cashMovements: [...existing.cashMovements, move],
    );
    return move;
  }

  @override
  Future<PosShift> closePosShift({
    required String orgId,
    required String shiftId,
    required int countedCashMinor,
    String notes = '',
  }) async {
    final existing = _shifts[shiftId];
    if (existing == null || existing.orgId != orgId || !existing.isOpen) {
      throw StateError('Open shift not found.');
    }
    if (countedCashMinor < 0) {
      throw StateError('Counted cash must be >= 0.');
    }
    var cashSalesNet = 0;
    for (final s in _sales.values) {
      if (s.orgId == orgId &&
          s.shiftId == shiftId &&
          s.status == PosSaleStatus.completed) {
        if (s.payments.isNotEmpty) {
          final cashPaid = s.payments
              .where((p) => p.method == PosPaymentMethod.cash)
              .fold<int>(0, (sum, p) => sum + p.amountMinor);
          cashSalesNet += (cashPaid - s.changeMinor);
        } else {
          cashSalesNet += s.totalMinor;
        }
      }
    }
    final cashMovesNet = existing.cashMovements.fold<int>(
      0,
      (sum, m) => sum + m.signedCashDeltaMinor,
    );
    final expected = existing.openingFloatMinor + cashSalesNet + cashMovesNet;
    final closed = PosShift(
      id: existing.id,
      orgId: existing.orgId,
      posTerminalId: existing.posTerminalId,
      cashierUserId: existing.cashierUserId,
      status: PosShiftStatus.closed,
      openingFloatMinor: existing.openingFloatMinor,
      expectedCashMinor: expected,
      countedCashMinor: countedCashMinor,
      cashVarianceMinor: countedCashMinor - expected,
      openedAt: existing.openedAt,
      closedAt: DateTime.now().toUtc(),
      notes: notes.trim().isNotEmpty ? notes.trim() : existing.notes,
      syncSeq: _nextSeq(),
      cashMovements: existing.cashMovements,
    );
    _shifts[shiftId] = closed;
    return closed;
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
    _recordDemoAudit(
      orgId: orgId,
      actorUserId: _members.values.firstOrNull?.userId,
      action: 'discrepancy_resolved',
      entityType: 'stock_discrepancy',
      entityId: discrepancyId,
      summary:
          'Resolved ${existing.discrepancyType.wire}: ${resolutionNote.trim()}',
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
    if (existing.role != role) {
      final existingPin = _memberPins[_pinKey(orgId, userId)];
      if (existingPin != null) {
        _memberPins[_pinKey(orgId, userId)] = OrgMemberPin(
          orgId: existingPin.orgId,
          userId: existingPin.userId,
          role: role,
          pinSalt: existingPin.pinSalt,
          pinHashSha256: existingPin.pinHashSha256,
          updatedAt: DateTime.now().toUtc(),
          syncSeq: _nextSeq(),
        );
      }
      _recordDemoAudit(
        orgId: orgId,
        actorUserId: _members.values.firstOrNull?.userId,
        action: 'member_role_updated',
        entityType: 'org_member',
        entityId: userId,
        summary: 'Updated member role from ${existing.role} to $role',
      );
    }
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
          final prod = _products[prodId]!;
          if (prod.trackSerials) {
            final serials = _extractDemoSerials(m['serial_nos']);
            if (serials.length != qty) {
              throw StateError(
                'SERIAL_COUNT_MISMATCH: expected $qty serials for product $prodId, got ${serials.length}',
              );
            }
            _demoReceiveSerials(
              orgId: orgId,
              productId: prodId,
              nodeId: target,
              serialNos: serials,
              unitCostMinor: prod.costMinor,
            );
          }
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
          final prod = _products[prodId];
          final serials = prod?.trackSerials == true
              ? _extractDemoSerials(m['serial_nos'])
              : const <String>[];
          if (prod?.trackSerials == true) {
            if (serials.length != qty) {
              throw StateError(
                'SERIAL_COUNT_MISMATCH: expected $qty serials for product $prodId',
              );
            }
            _demoUpdateSerials(
              orgId: orgId,
              productId: prodId,
              serialNos: serials,
              expectedStatus: SerialStatus.inStock,
              expectedNodeId: fromNodeId,
              nextStatus: SerialStatus.inTransit,
              nextNodeId: null,
            );
          }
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
            serialNos: serials,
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
                List<String> serialNos,
                List<String> damagedSerialNos,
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
          final prod = _products[prodId];
          final goodSerials = prod?.trackSerials == true
              ? _extractDemoSerials(m['serial_nos'])
              : const <String>[];
          final dmgSerials = prod?.trackSerials == true
              ? _extractDemoSerials(m['damaged_serial_nos'])
              : const <String>[];
          if (prod?.trackSerials == true) {
            if (goodSerials.length != received ||
                dmgSerials.length != damaged) {
              throw StateError(
                'SERIAL_COUNT_MISMATCH: transfer receive serial count mismatch for $prodId',
              );
            }
          }
          final shortage = line.dispatchedBase - received - damaged;
          staged.add((
            key: existingEntry.key,
            line: line,
            received: received,
            damaged: damaged,
            shortage: shortage,
            serialNos: goodSerials,
            damagedSerialNos: dmgSerials,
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
          if (_products[line.productId]?.trackSerials == true) {
            if (s.serialNos.isNotEmpty) {
              _demoUpdateSerials(
                orgId: orgId,
                productId: line.productId,
                serialNos: s.serialNos,
                expectedStatus: SerialStatus.inTransit,
                nextStatus: SerialStatus.inStock,
                nextNodeId: transfer.toNodeId,
              );
            }
            if (s.damagedSerialNos.isNotEmpty) {
              _demoUpdateSerials(
                orgId: orgId,
                productId: line.productId,
                serialNos: s.damagedSerialNos,
                expectedStatus: SerialStatus.inTransit,
                nextStatus: SerialStatus.quarantined,
                nextNodeId: null,
              );
            }
            if (s.shortage > 0 && line.serialNos.isNotEmpty) {
              final missing = line.serialNos
                  .where(
                    (sn) =>
                        !s.serialNos.contains(sn) &&
                        !s.damagedSerialNos.contains(sn),
                  )
                  .toList();
              if (missing.isNotEmpty) {
                _demoUpdateSerials(
                  orgId: orgId,
                  productId: line.productId,
                  serialNos: missing,
                  expectedStatus: SerialStatus.inTransit,
                  nextStatus: SerialStatus.scrapped,
                  nextNodeId: null,
                );
              }
            }
          }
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
            serialNos: line.serialNos,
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
          final prod = _products[prodId];
          if (prod?.trackSerials == true) {
            final serials = _extractDemoSerials(m['serial_nos']);
            if (serials.length != qty) {
              throw StateError(
                'SERIAL_COUNT_MISMATCH: expected $qty serials for product $prodId',
              );
            }
            _demoUpdateSerials(
              orgId: orgId,
              productId: prodId,
              serialNos: serials,
              expectedStatus: SerialStatus.inStock,
              expectedNodeId: fromNodeId,
              nextStatus: SerialStatus.inStock,
              nextNodeId: toNodeId,
            );
          }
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
        final discountMinor = (payload['discount_minor'] as num?)?.toInt() ?? 0;
        final taxMinor = (payload['tax_minor'] as num?)?.toInt() ?? 0;
        final taxInclusive = payload['tax_inclusive'] as bool? ?? false;
        final expectedTotal = taxInclusive
            ? (computedTotalMinor - discountMinor)
            : (computedTotalMinor - discountMinor + taxMinor);
        if (declaredTotal != null && declaredTotal != expectedTotal) {
          throw StateError(
            'TOTAL_MISMATCH: total_minor $declaredTotal does not match expected total $expectedTotal',
          );
        }
        for (final m in lines) {
          final prodId = m['product_id'] as String;
          final qty = (m['qty_base'] as num).toInt();
          final prod = _products[prodId]!;
          var lineUnitCost = _demoUnitCostAtNode(
            orgId,
            terminal.stockNodeId,
            prodId,
          );
          var lineSerials = const <String>[];

          if (prod.kitMode == KitMode.virtual) {
            final bom = _demoBomForParent(orgId, prodId);
            if (bom.isEmpty) {
              throw StateError(
                'EMPTY_KIT_BOM: virtual kit ${prod.sku} has no BOM components',
              );
            }
            lineUnitCost = 0;
            for (final comp in bom) {
              final compQty = comp.qtyBase * qty;
              final compCost = _demoUnitCostAtNode(
                orgId,
                terminal.stockNodeId,
                comp.componentProductId,
              );
              lineUnitCost += comp.qtyBase * compCost;
              _adjustBalance(
                orgId,
                terminal.stockNodeId,
                comp.componentProductId,
                -compQty,
              );
              _recordDemoLedger(
                orgId: orgId,
                fromNodeId: terminal.stockNodeId,
                toNodeId: 'SYS_CUSTOMER',
                productId: comp.componentProductId,
                qtyBase: compQty,
                reason: 'pos_sale',
                referenceType: 'pos_sale',
                referenceId: saleId,
                deviceId: deviceId,
                note: 'Virtual kit ${prod.sku}',
              );
              final nextCompBal = _getBalance(
                orgId,
                terminal.stockNodeId,
                comp.componentProductId,
              );
              if (stockNode != null &&
                  !stockNode.allowNegativeStock &&
                  nextCompBal < 0) {
                final discId = _uuid.v7();
                _discrepancies[discId] = StockDiscrepancy(
                  id: discId,
                  orgId: orgId,
                  nodeId: terminal.stockNodeId,
                  productId: comp.componentProductId,
                  discrepancyType: DiscrepancyType.negativeStock,
                  expectedBase: 0,
                  actualBase: nextCompBal,
                  varianceBase: nextCompBal,
                  status: 'open',
                  referenceType: 'pos_sale',
                  referenceId: saleId,
                  syncSeq: _nextSeq(),
                );
              }
            }
          } else {
            if (prod.trackSerials) {
              lineSerials = _extractDemoSerials(m['serial_nos']);
              if (lineSerials.length != qty) {
                throw StateError(
                  'SERIAL_COUNT_MISMATCH: expected $qty serials for product $prodId',
                );
              }
              _demoUpdateSerials(
                orgId: orgId,
                productId: prodId,
                serialNos: lineSerials,
                expectedStatus: SerialStatus.inStock,
                expectedNodeId: terminal.stockNodeId,
                nextStatus: SerialStatus.sold,
                nextNodeId: null,
                nextSaleId: saleId,
              );
            }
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
          saleLines.add(
            PosSaleLine(
              productId: prodId,
              productUomId: m['product_uom_id'] as String?,
              inputQty: (m['input_qty'] as num?)?.toInt() ?? qty,
              qtyBase: qty,
              unitPriceMinor: (m['unit_price_minor'] as num?)?.toInt() ?? 0,
              lineTotalMinor: (m['line_total_minor'] as num?)?.toInt() ?? 0,
              discountMinor: (m['discount_minor'] as num?)?.toInt() ?? 0,
              taxMinor: (m['tax_minor'] as num?)?.toInt() ?? 0,
              unitCostMinor: lineUnitCost,
              serialNos: lineSerials,
            ),
          );
        }
        final rawPayments = payload['payments'] as List<dynamic>? ?? const [];
        final parsedPayments = [
          for (final p in rawPayments)
            if (p is Map) PosSalePayment.fromJson(Map<String, dynamic>.from(p)),
        ];
        final shiftId = payload['shift_id'] as String?;
        final saleTotal = declaredTotal ?? expectedTotal;
        final tenderedMinor =
            (payload['tendered_minor'] as num?)?.toInt() ?? saleTotal;
        final changeMinor = (payload['change_minor'] as num?)?.toInt() ?? 0;
        // Gene - Dec, 30, 2026: validate and apply customer store credit, promo, and loyalty on demo pos_sale
        final saleCustomerId =
            (payload['customer_id'] as String?)?.trim().isNotEmpty == true
            ? (payload['customer_id'] as String).trim()
            : null;
        final promoCode =
            (payload['promo_code'] as String?)?.trim().isNotEmpty == true
            ? (payload['promo_code'] as String).trim().toUpperCase()
            : null;
        final loyaltyRedeemed =
            ((payload['loyalty_points_redeemed'] as num?)?.toInt() ?? 0).clamp(
              0,
              1 << 50,
            );
        final earnRate = _orgSettings[orgId]?.loyaltyEarnPtsPerMajor ?? 1;
        final loyaltyEarned = saleCustomerId != null && saleTotal > 0
            ? (saleTotal ~/ 100) * earnRate
            : 0;
        final receiptNo = payload['receipt_no'] as String? ?? 'RCP-DEMO';
        final nowUtc = DateTime.now().toUtc();
        _applyPosSaleCrm(
          orgId: orgId,
          saleId: saleId,
          receiptNo: receiptNo,
          customerId: saleCustomerId,
          promoCode: promoCode,
          subtotalMinor: computedTotalMinor,
          totalMinor: saleTotal,
          payments: parsedPayments,
          loyaltyRedeemed: loyaltyRedeemed,
          loyaltyEarned: loyaltyEarned,
          occurredAt: nowUtc,
        );
        final resolvedCustomerName =
            (payload['customer_name'] as String?)?.trim().isNotEmpty == true
            ? (payload['customer_name'] as String).trim()
            : (saleCustomerId != null
                  ? _customers[saleCustomerId]?.name
                  : null);
        _sales[saleId] = PosSale(
          id: saleId,
          orgId: orgId,
          posTerminalId: terminal.id,
          locationNodeId: terminal.locationNodeId,
          stockNodeId: terminal.stockNodeId,
          receiptNo: receiptNo,
          totalMinor: saleTotal,
          status: PosSaleStatus.completed,
          idempotencyKey: idempotencyKey,
          soldAt: nowUtc,
          lines: saleLines,
          shiftId: shiftId,
          subtotalMinor:
              (payload['subtotal_minor'] as num?)?.toInt() ??
              computedTotalMinor,
          discountMinor: discountMinor,
          taxMinor: taxMinor,
          taxInclusive: taxInclusive,
          tenderedMinor: tenderedMinor,
          changeMinor: changeMinor,
          customerId: saleCustomerId,
          customerName: resolvedCustomerName,
          promoCode: promoCode,
          loyaltyPointsEarned: loyaltyEarned,
          loyaltyPointsRedeemed: loyaltyRedeemed,
          authorizerUserId: payload['authorizer_user_id'] as String?,
          notes: payload['notes'] as String?,
          // Gene - Dec, 30, 2026: stamp syncSeq on demo sales so pullChanges streams them
          syncSeq: _nextSeq(),
          payments: parsedPayments,
        );
        // Gene - Dec, 30, 2026: log manager POS override audit matching Postgres apply_commercial_pos_sale
        final saleAuthorizer = payload['authorizer_user_id'] as String?;
        if (saleAuthorizer != null && saleAuthorizer.isNotEmpty) {
          _recordDemoAudit(
            orgId: orgId,
            actorUserId: _members.values.firstOrNull?.userId,
            authorizerUserId: saleAuthorizer,
            action: 'pos_override_sale',
            entityType: 'pos_sale',
            entityId: saleId,
            summary: 'Manager-authorized POS override on $receiptNo',
            metadata: {
              'discount_minor': discountMinor,
              'total_minor': saleTotal,
            },
          );
        }
        if (shiftId != null && _shifts[shiftId]?.isOpen == true) {
          final sh = _shifts[shiftId]!;
          final cashDelta = parsedPayments.isNotEmpty
              ? parsedPayments
                        .where((p) => p.method == PosPaymentMethod.cash)
                        .fold<int>(0, (s, p) => s + p.amountMinor) -
                    changeMinor
              : saleTotal;
          _shifts[shiftId] = PosShift(
            id: sh.id,
            orgId: sh.orgId,
            posTerminalId: sh.posTerminalId,
            cashierUserId: sh.cashierUserId,
            status: sh.status,
            openingFloatMinor: sh.openingFloatMinor,
            expectedCashMinor: sh.expectedCashMinor + cashDelta,
            openedAt: sh.openedAt,
            notes: sh.notes,
            syncSeq: _nextSeq(),
            cashMovements: sh.cashMovements,
          );
        }

      // Gene - Dec, 30, 2026: route pos_return, pos_shift_open, pos_cash_movement, pos_shift_close, and pos_void through LocalDemoOfflinePos
      case 'pos_return':
        _applyPosReturnEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
        );

      case 'pos_shift_open':
        _applyPosShiftOpenEvent(orgId: orgId, payload: payload);

      case 'pos_cash_movement':
        _applyPosCashMovementEvent(orgId: orgId, payload: payload);

      case 'pos_shift_close':
        _applyPosShiftCloseEvent(orgId: orgId, payload: payload);

      case 'pos_void':
        _applyPosVoidEvent(orgId: orgId, deviceId: deviceId, payload: payload);

      case 'kit_assemble':
        _applyKitAssembleEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
          disassemble: false,
        );

      case 'kit_disassemble':
        _applyKitAssembleEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
          disassemble: true,
        );
      // case 'pos_return':
      //   final termId = payload['pos_terminal_id'] as String;
      //   final terminal = _terminals[termId];
      //   ...
      //   if (origSaleId != null) { ... }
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

      case 'stocktake_commit':
        _applyStocktakeCommitEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
        );

      case 'po_receive':
        _applyPoReceiveEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
        );

      case 'lot_quarantine':
        _applyLotQuarantineEvent(
          orgId: orgId,
          deviceId: deviceId,
          payload: payload,
        );

      default:
        throw StateError('UNSUPPORTED_EVENT: $eventType');
    }
  }

  // Gene - Dec, 25, 2026: Milestone 5 Local Demo admin RPCs (reorder policies, suppliers, POs)
  @override
  Future<NodeReorderPolicy> upsertReorderPolicy({
    required String orgId,
    required String nodeId,
    required String productId,
    required int minStockBase,
    required int reorderQtyBase,
  }) async {
    if (minStockBase < 0 || reorderQtyBase < 0) {
      throw StateError('Thresholds must be >= 0.');
    }
    final policy = NodeReorderPolicy(
      orgId: orgId,
      nodeId: nodeId,
      productId: productId,
      minStockBase: minStockBase,
      reorderQtyBase: reorderQtyBase,
      updatedAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );
    _reorderPolicies['$orgId|$nodeId|$productId'] = policy;
    return policy;
  }

  @override
  Future<Supplier> createSupplier({
    required String orgId,
    required String code,
    required String name,
    String contactName = '',
    String email = '',
    String phone = '',
    String address = '',
    int leadTimeDays = 3,
  }) async {
    final cleanCode = code.trim().toUpperCase();
    final cleanName = name.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      throw StateError('Supplier code and name are required.');
    }
    final dup = _suppliers.values.any(
      (s) => s.orgId == orgId && s.code.toUpperCase() == cleanCode,
    );
    if (dup) throw StateError('Supplier code $cleanCode already exists.');
    final sup = Supplier(
      id: _uuid.v7(),
      orgId: orgId,
      code: cleanCode,
      name: cleanName,
      contactName: contactName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      address: address.trim(),
      leadTimeDays: leadTimeDays < 0 ? 0 : leadTimeDays,
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _suppliers[sup.id] = sup;
    return sup;
  }

  @override
  Future<Supplier> updateSupplier({
    required String orgId,
    required String supplierId,
    required String name,
    String contactName = '',
    String email = '',
    String phone = '',
    String address = '',
    int leadTimeDays = 3,
    bool isActive = true,
  }) async {
    final existing = _suppliers[supplierId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Supplier not found.');
    }
    final updated = Supplier(
      id: existing.id,
      orgId: existing.orgId,
      code: existing.code,
      name: name.trim().isEmpty ? existing.name : name.trim(),
      contactName: contactName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      address: address.trim(),
      leadTimeDays: leadTimeDays < 0 ? 0 : leadTimeDays,
      isActive: isActive,
      syncSeq: _nextSeq(),
    );
    _suppliers[supplierId] = updated;
    return updated;
  }

  @override
  Future<PurchaseOrder> createPurchaseOrder({
    required String orgId,
    required String supplierId,
    required String targetNodeId,
    required List<PurchaseOrderLineInput> lines,
    DateTime? expectedAt,
    int shippingCostMinor = 0,
    int otherCostMinor = 0,
    String notes = '',
    PurchaseOrderStatus initialStatus = PurchaseOrderStatus.ordered,
  }) async {
    if (!_suppliers.containsKey(supplierId)) {
      throw StateError('Supplier not found.');
    }
    if (lines.isEmpty) {
      throw StateError('Add at least one line item to the purchase order.');
    }
    final poId = _uuid.v7();
    final now = DateTime.now().toUtc();
    final status = initialStatus == PurchaseOrderStatus.draft
        ? PurchaseOrderStatus.draft
        : PurchaseOrderStatus.ordered;
    final poNo =
        'PO-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${poId.replaceAll('-', '').substring(0, 6).toUpperCase()}';
    final po = PurchaseOrder(
      id: poId,
      orgId: orgId,
      supplierId: supplierId,
      targetNodeId: targetNodeId,
      poNo: poNo,
      status: status,
      expectedAt: expectedAt,
      shippingCostMinor: shippingCostMinor < 0 ? 0 : shippingCostMinor,
      otherCostMinor: otherCostMinor < 0 ? 0 : otherCostMinor,
      notes: notes.trim(),
      createdAt: now,
      orderedAt: status == PurchaseOrderStatus.ordered ? now : null,
      syncSeq: _nextSeq(),
    );
    _purchaseOrders[poId] = po;
    for (final line in lines) {
      if (line.orderedBase <= 0) {
        throw StateError('Ordered quantity must be > 0.');
      }
      final lineId = _uuid.v7();
      _poLines[lineId] = PurchaseOrderLine(
        id: lineId,
        orgId: orgId,
        poId: poId,
        productId: line.productId,
        inputUomId: line.inputUomId,
        orderedBase: line.orderedBase,
        receivedBase: 0,
        unitCostMinor: line.unitCostMinor < 0 ? 0 : line.unitCostMinor,
        syncSeq: _nextSeq(),
      );
    }
    return po;
  }

  @override
  Future<PurchaseOrder> updatePurchaseOrderStatus({
    required String orgId,
    required String poId,
    required PurchaseOrderStatus status,
  }) async {
    final existing = _purchaseOrders[poId];
    if (existing == null || existing.orgId != orgId) {
      throw StateError('Purchase order not found.');
    }
    if (status == PurchaseOrderStatus.ordered &&
        existing.status != PurchaseOrderStatus.draft) {
      throw StateError('Only draft POs can be marked ordered.');
    }
    if (status == PurchaseOrderStatus.cancelled &&
        existing.status != PurchaseOrderStatus.draft &&
        existing.status != PurchaseOrderStatus.ordered) {
      throw StateError('Cannot cancel a PO after receiving has started.');
    }
    final updated = PurchaseOrder(
      id: existing.id,
      orgId: existing.orgId,
      supplierId: existing.supplierId,
      targetNodeId: existing.targetNodeId,
      poNo: existing.poNo,
      status: status,
      expectedAt: existing.expectedAt,
      shippingCostMinor: existing.shippingCostMinor,
      otherCostMinor: existing.otherCostMinor,
      notes: existing.notes,
      createdAt: existing.createdAt,
      orderedAt: status == PurchaseOrderStatus.ordered
          ? (existing.orderedAt ?? DateTime.now().toUtc())
          : existing.orderedAt,
      receivedAt: existing.receivedAt,
      syncSeq: _nextSeq(),
    );
    _purchaseOrders[poId] = updated;
    return updated;
  }

  // Gene - Dec, 25, 2026: Milestone 6 Local Demo analytics RPCs
  @override
  Future<InventoryValuationSummary> getInventoryValuationSummary({
    required String orgId,
    String? nodeId,
  }) async => _computeDemoValuationSummary(orgId: orgId, nodeId: nodeId);

  @override
  Future<SalesAnalyticsReport> getSalesAnalytics({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) async =>
      _computeDemoSalesAnalytics(orgId: orgId, days: days, nodeId: nodeId);

  @override
  Future<List<TopProductMetric>> getTopProductsAnalytics({
    required String orgId,
    int days = 30,
    int limit = 10,
  }) async => _computeDemoTopProducts(orgId: orgId, days: days, limit: limit);

  @override
  Future<ShrinkageSummary> getShrinkageSummary({
    required String orgId,
    int days = 30,
  }) async => _computeDemoShrinkage(orgId: orgId, days: days);

  // Gene - Dec, 30, 2026: Milestone 8 Local Demo CRM, store credit, loyalty, tier pricing, and promotion overrides
  @override
  Future<Customer> upsertCustomer({
    required String orgId,
    String? id,
    required String code,
    required String name,
    String email = '',
    String phone = '',
    CustomerTier tier = CustomerTier.retail,
    int creditLimitMinor = 0,
    String notes = '',
    bool isActive = true,
  }) async => _upsertDemoCustomer(
    orgId: orgId,
    id: id,
    code: code,
    name: name,
    email: email,
    phone: phone,
    tier: tier,
    creditLimitMinor: creditLimitMinor,
    notes: notes,
    isActive: isActive,
  );

  @override
  Future<Customer> adjustCustomerStoreCredit({
    required String orgId,
    required String customerId,
    required int deltaMinor,
    String note = '',
  }) async => _adjustDemoCustomerStoreCredit(
    orgId: orgId,
    customerId: customerId,
    deltaMinor: deltaMinor,
    note: note,
  );

  @override
  Future<Customer> adjustCustomerLoyalty({
    required String orgId,
    required String customerId,
    required int deltaPoints,
    String note = '',
  }) async => _adjustDemoCustomerLoyalty(
    orgId: orgId,
    customerId: customerId,
    deltaPoints: deltaPoints,
    note: note,
  );

  @override
  Future<ProductTierPrice> upsertProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
    required int priceMinor,
  }) async => _upsertDemoProductTierPrice(
    orgId: orgId,
    productId: productId,
    productUomId: productUomId,
    tier: tier,
    priceMinor: priceMinor,
  );

  @override
  Future<void> deleteProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
  }) async => _deleteDemoProductTierPrice(
    orgId: orgId,
    productId: productId,
    productUomId: productUomId,
    tier: tier,
  );

  @override
  Future<Promotion> upsertPromotion({
    required String orgId,
    String? id,
    required String code,
    required String name,
    PromotionType promoType = PromotionType.percentBps,
    required int valueInt,
    int minSubtotalMinor = 0,
    String? categoryId,
    bool autoApply = false,
    DateTime? startsAt,
    DateTime? endsAt,
    bool isActive = true,
  }) async => _upsertDemoPromotion(
    orgId: orgId,
    id: id,
    code: code,
    name: name,
    promoType: promoType,
    valueInt: valueInt,
    minSubtotalMinor: minSubtotalMinor,
    categoryId: categoryId,
    autoApply: autoApply,
    startsAt: startsAt,
    endsAt: endsAt,
    isActive: isActive,
  );

  // Gene - Dec, 30, 2026: Milestone 9 & 10 BOM, serial update, floor PIN, and audit log demo overrides
  @override
  Future<List<ProductBomComponent>> upsertProductBom({
    required String orgId,
    required String parentProductId,
    required List<BomComponentInput> components,
  }) => _demoUpsertProductBom(
    orgId: orgId,
    parentProductId: parentProductId,
    components: components,
  );

  @override
  Future<InventorySerial> updateInventorySerial({
    required String orgId,
    required String serialId,
    SerialStatus? status,
    DateTime? warrantyExpiresAt,
    bool clearWarranty = false,
    String? notes,
  }) => _demoUpdateInventorySerial(
    orgId: orgId,
    serialId: serialId,
    status: status,
    warrantyExpiresAt: warrantyExpiresAt,
    clearWarranty: clearWarranty,
    notes: notes,
  );

  @override
  Future<OrgMemberPin> setOrgMemberPin({
    required String orgId,
    required String targetUserId,
    required String pinSalt,
    required String pinHashSha256,
  }) => _demoSetOrgMemberPin(
    orgId: orgId,
    targetUserId: targetUserId,
    pinSalt: pinSalt,
    pinHashSha256: pinHashSha256,
  );

  @override
  Future<void> clearOrgMemberPin({
    required String orgId,
    required String targetUserId,
  }) => _demoClearOrgMemberPin(orgId: orgId, targetUserId: targetUserId);

  @override
  Future<List<AuditLogEntry>> listAuditLogs({
    required String orgId,
    String? action,
    int limit = 100,
  }) async {
    final filtered =
        _auditLogs
            .where(
              (a) => a.orgId == orgId && (action == null || a.action == action),
            )
            .toList()
          ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return filtered.take(limit).toList();
  }

  // Gene - Dec, 30, 2026: Milestone 11 inventory intelligence and 3-way AP demo implementations
  @override
  Future<List<SkuIntelligenceMetric>> getInventoryIntelligence({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) async {
    return _computeDemoInventoryIntelligence(
      orgId: orgId,
      days: days,
      nodeId: nodeId,
    );
  }

  @override
  Future<SupplierInvoice> createSupplierInvoice({
    required String orgId,
    required String supplierId,
    required String invoiceNo,
    required List<SupplierInvoiceLineInput> lines,
    String? poId,
    int taxMinor = 0,
    DateTime? issuedAt,
    DateTime? dueAt,
    String notes = '',
    bool autoDisputeOnVariance = true,
  }) {
    return _demoCreateSupplierInvoice(
      orgId: orgId,
      supplierId: supplierId,
      invoiceNo: invoiceNo,
      lines: lines,
      poId: poId,
      taxMinor: taxMinor,
      issuedAt: issuedAt,
      dueAt: dueAt,
      notes: notes,
      autoDisputeOnVariance: autoDisputeOnVariance,
    );
  }

  @override
  Future<SupplierInvoice> recordSupplierPayment({
    required String orgId,
    required String invoiceId,
    required int amountMinor,
    String paymentMethod = 'bank_transfer',
    String referenceNo = '',
    DateTime? paidAt,
    String notes = '',
  }) {
    return _demoRecordSupplierPayment(
      orgId: orgId,
      invoiceId: invoiceId,
      amountMinor: amountMinor,
      paymentMethod: paymentMethod,
      referenceNo: referenceNo,
      paidAt: paidAt,
      notes: notes,
    );
  }

  @override
  Future<SupplierInvoice> voidSupplierInvoice({
    required String orgId,
    required String invoiceId,
    String reason = '',
  }) {
    return _demoVoidSupplierInvoice(
      orgId: orgId,
      invoiceId: invoiceId,
      reason: reason,
    );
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

    final settingsList = _orgSettings.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final categories = _categories.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final reorderPolicies = _reorderPolicies.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.nodeId)),
        )
        .toList();
    final suppliers = _suppliers.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final purchaseOrders = _purchaseOrders.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.targetNodeId)),
        )
        .toList();
    final poLines = _poLines.values.where((e) {
      if (e.orgId != orgId || e.syncSeq <= cursor) return false;
      if (allowedIds == null) return true;
      final po = _purchaseOrders[e.poId];
      return po != null && allowedIds.contains(po.targetNodeId);
    }).toList();
    final lots = _lots.values
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final lotBalances = _lotBalances.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.nodeId)),
        )
        .toList();
    final stocktakes = _stocktakes.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.nodeId)),
        )
        .toList();
    final stocktakeLines = _stocktakeLines.values.where((e) {
      if (e.orgId != orgId || e.syncSeq <= cursor) return false;
      if (allowedIds == null) return true;
      final st = _stocktakes[e.sessionId];
      return st != null && allowedIds.contains(st.nodeId);
    }).toList();
    final valuations = _valuations.values
        .where(
          (e) =>
              e.orgId == orgId &&
              e.syncSeq > cursor &&
              (allowedIds == null || allowedIds.contains(e.nodeId)),
        )
        .toList();
    // Gene - Dec, 30, 2026: stream POS shifts, cash movements, and sales in demo pullChanges
    final posShifts = _shifts.values.where((sh) {
      if (sh.orgId != orgId || sh.syncSeq <= cursor) return false;
      if (allowedIds == null) return true;
      final t = _terminals[sh.posTerminalId];
      return t != null &&
          (allowedIds.contains(t.locationNodeId) ||
              allowedIds.contains(t.stockNodeId));
    }).toList();
    final posShiftCashMovements = [
      for (final sh in _shifts.values)
        if (sh.orgId == orgId &&
            (allowedIds == null ||
                (_terminals[sh.posTerminalId] != null &&
                    (allowedIds.contains(
                          _terminals[sh.posTerminalId]!.locationNodeId,
                        ) ||
                        allowedIds.contains(
                          _terminals[sh.posTerminalId]!.stockNodeId,
                        )))))
          for (final m in sh.cashMovements)
            if (m.syncSeq > cursor) m,
    ];
    final posSales = _sales.values
        .where(
          (s) =>
              s.orgId == orgId &&
              s.syncSeq > cursor &&
              (allowedIds == null ||
                  allowedIds.contains(s.locationNodeId) ||
                  allowedIds.contains(s.stockNodeId)),
        )
        .toList();
    // Gene - Dec, 30, 2026: stream CRM customers, credit/loyalty ledgers, tier prices, and promotions in demo pull
    final customers = _customers.values
        .where((c) => c.orgId == orgId && c.syncSeq > cursor)
        .toList();
    final creditLedger = _creditLedger
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final loyaltyLedger = _loyaltyLedger
        .where((e) => e.orgId == orgId && e.syncSeq > cursor)
        .toList();
    final tierPrices = _tierPrices.values
        .where((t) => t.orgId == orgId && t.syncSeq > cursor)
        .toList();
    final promotions = _promotions.values
        .where((p) => p.orgId == orgId && p.syncSeq > cursor)
        .toList();
    // Gene - Dec, 30, 2026: stream v10 serials, BOMs, floor PINs, and audit logs in demo pullChanges
    final inventorySerials = _serials.values
        .where((s) => s.orgId == orgId && s.syncSeq > cursor)
        .toList();
    final bomComponents = _bomComponents.values
        .where((b) => b.orgId == orgId && b.syncSeq > cursor)
        .toList();
    final memberPins = _memberPins.values
        .where((p) => p.orgId == orgId && p.syncSeq > cursor)
        .toList();
    final auditLogs = _auditLogs
        .where((a) => a.orgId == orgId && a.syncSeq > cursor)
        .toList();
    // Gene - Dec, 30, 2026: stream v11 AP invoices, lines, and payments in demo pullChanges
    final supplierInvoices = _supplierInvoices.values
        .where((i) => i.orgId == orgId && i.syncSeq > cursor)
        .toList();
    final supplierInvoiceLines = _supplierInvoiceLines.values
        .where((l) => l.orgId == orgId && l.syncSeq > cursor)
        .toList();
    final supplierPayments = _supplierPayments.values
        .where((p) => p.orgId == orgId && p.syncSeq > cursor)
        .toList();
    final tombstones = _tombstones.where((e) => e.syncSeq > cursor).toList();

    return SyncPullResponse(
      nextCursor: _seq > cursor ? _seq : cursor,
      hasMore: false,
      orgSettings: settingsList,
      productCategories: categories,
      stockNodes: nodes,
      posTerminals: terminals,
      products: products,
      productUoms: uoms,
      productBarcodes: barcodes,
      stockBalances: balances,
      stockTransfers: transfers,
      stockTransferLines: transferLines,
      stockDiscrepancies: discrepancies,
      nodeReorderPolicies: reorderPolicies,
      suppliers: suppliers,
      purchaseOrders: purchaseOrders,
      purchaseOrderLines: poLines,
      inventoryLots: lots,
      lotBalances: lotBalances,
      stocktakeSessions: stocktakes,
      stocktakeLines: stocktakeLines,
      stockValuations: valuations,
      posShifts: posShifts,
      posShiftCashMovements: posShiftCashMovements,
      posSales: posSales,
      customers: customers,
      customerCreditLedger: creditLedger,
      customerLoyaltyLedger: loyaltyLedger,
      productTierPrices: tierPrices,
      promotions: promotions,
      inventorySerials: inventorySerials,
      productBomComponents: bomComponents,
      orgMemberPins: memberPins,
      auditLogs: auditLogs,
      supplierInvoices: supplierInvoices,
      supplierInvoiceLines: supplierInvoiceLines,
      supplierPayments: supplierPayments,
      tombstones: tombstones,
    );
  }
}
