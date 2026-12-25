// Gene - Dec, 25, 2026: Drift DAO for Milestone 5 warehouse operations tables
import 'package:drift/drift.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/warehouse_ops_tables.dart';
import 'package:genexync/core/models/warehouse_ops.dart';

part 'warehouse_ops_dao.g.dart';

@DriftAccessor(
  tables: [
    NodeReorderPoliciesTable,
    StocktakeSessionsTable,
    StocktakeLinesTable,
    SuppliersTable,
    PurchaseOrdersTable,
    PurchaseOrderLinesTable,
    InventoryLotsTable,
    LotBalancesTable,
  ],
)
class WarehouseOpsDao extends DatabaseAccessor<AppDatabase>
    with _$WarehouseOpsDaoMixin {
  WarehouseOpsDao(super.db);

  Stream<List<NodeReorderPolicy>> watchReorderPolicies(String orgId) {
    return (select(
      nodeReorderPoliciesTable,
    )..where((t) => t.orgId.equals(orgId))).watch().map(
      (rows) => rows
          .map(
            (r) => NodeReorderPolicy(
              orgId: r.orgId,
              nodeId: r.nodeId,
              productId: r.productId,
              minStockBase: r.minStockBase,
              reorderQtyBase: r.reorderQtyBase,
              syncSeq: r.syncSeq,
              updatedAt: r.updatedAt,
            ),
          )
          .toList(),
    );
  }

  Stream<List<StocktakeSession>> watchStocktakeSessions(String orgId) {
    return (select(stocktakeSessionsTable)
          ..where((t) => t.orgId.equals(orgId))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => StocktakeSession(
                  id: r.id,
                  orgId: r.orgId,
                  nodeId: r.nodeId,
                  sessionNo: r.sessionNo,
                  status: StocktakeStatus.fromWire(r.status),
                  notes: r.notes,
                  startedAt: r.startedAt,
                  committedAt: r.committedAt,
                  syncSeq: r.syncSeq,
                ),
              )
              .toList(),
        );
  }

  Stream<List<StocktakeLine>> watchStocktakeLines(String orgId) {
    return (select(
      stocktakeLinesTable,
    )..where((t) => t.orgId.equals(orgId))).watch().map(
      (rows) => rows
          .map(
            (r) => StocktakeLine(
              id: r.id,
              orgId: r.orgId,
              sessionId: r.sessionId,
              productId: r.productId,
              expectedBase: r.expectedBase,
              countedBase: r.countedBase,
              varianceBase: r.varianceBase,
              unitCostMinor: r.unitCostMinor,
              syncSeq: r.syncSeq,
            ),
          )
          .toList(),
    );
  }

  Stream<List<Supplier>> watchSuppliers(String orgId) {
    return (select(suppliersTable)
          ..where((t) => t.orgId.equals(orgId))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => Supplier(
                  id: r.id,
                  orgId: r.orgId,
                  code: r.code,
                  name: r.name,
                  contactName: r.contactName,
                  email: r.email,
                  phone: r.phone,
                  address: r.address,
                  leadTimeDays: r.leadTimeDays,
                  isActive: r.isActive,
                  syncSeq: r.syncSeq,
                ),
              )
              .toList(),
        );
  }

  Stream<List<PurchaseOrder>> watchPurchaseOrders(String orgId) {
    return (select(purchaseOrdersTable)
          ..where((t) => t.orgId.equals(orgId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => PurchaseOrder(
                  id: r.id,
                  orgId: r.orgId,
                  supplierId: r.supplierId,
                  targetNodeId: r.targetNodeId,
                  poNo: r.poNo,
                  status: PurchaseOrderStatus.fromWire(r.status),
                  expectedAt: r.expectedAt,
                  shippingCostMinor: r.shippingCostMinor,
                  otherCostMinor: r.otherCostMinor,
                  notes: r.notes,
                  createdAt: r.createdAt,
                  orderedAt: r.orderedAt,
                  receivedAt: r.receivedAt,
                  syncSeq: r.syncSeq,
                ),
              )
              .toList(),
        );
  }

  Stream<List<PurchaseOrderLine>> watchPurchaseOrderLines(String orgId) {
    return (select(
      purchaseOrderLinesTable,
    )..where((t) => t.orgId.equals(orgId))).watch().map(
      (rows) => rows
          .map(
            (r) => PurchaseOrderLine(
              id: r.id,
              orgId: r.orgId,
              poId: r.poId,
              productId: r.productId,
              inputUomId: r.inputUomId,
              orderedBase: r.orderedBase,
              receivedBase: r.receivedBase,
              unitCostMinor: r.unitCostMinor,
              syncSeq: r.syncSeq,
            ),
          )
          .toList(),
    );
  }

  Stream<List<InventoryLot>> watchInventoryLots(String orgId) {
    return (select(inventoryLotsTable)
          ..where((t) => t.orgId.equals(orgId))
          ..orderBy([(t) => OrderingTerm.asc(t.expiresAt)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => InventoryLot(
                  id: r.id,
                  orgId: r.orgId,
                  productId: r.productId,
                  lotCode: r.lotCode,
                  manufacturedAt: r.manufacturedAt,
                  expiresAt: r.expiresAt,
                  supplierId: r.supplierId,
                  notes: r.notes,
                  isQuarantined: r.isQuarantined,
                  createdAt: r.createdAt,
                  syncSeq: r.syncSeq,
                ),
              )
              .toList(),
        );
  }

  Stream<List<LotBalance>> watchLotBalances(String orgId) {
    return (select(
      lotBalancesTable,
    )..where((t) => t.orgId.equals(orgId))).watch().map(
      (rows) => rows
          .map(
            (r) => LotBalance(
              orgId: r.orgId,
              nodeId: r.nodeId,
              lotId: r.lotId,
              productId: r.productId,
              onHandBase: r.onHandBase,
              updatedAt: r.updatedAt,
              syncSeq: r.syncSeq,
            ),
          )
          .toList(),
    );
  }

  Future<void> upsertReorderPolicy(NodeReorderPolicy p) {
    return into(nodeReorderPoliciesTable).insertOnConflictUpdate(
      NodeReorderPoliciesTableCompanion.insert(
        orgId: p.orgId,
        nodeId: p.nodeId,
        productId: p.productId,
        minStockBase: Value(p.minStockBase),
        reorderQtyBase: Value(p.reorderQtyBase),
        syncSeq: Value(p.syncSeq),
        updatedAt: Value(p.updatedAt),
      ),
    );
  }

  Future<void> upsertStocktakeSession(StocktakeSession s) {
    return into(stocktakeSessionsTable).insertOnConflictUpdate(
      StocktakeSessionsTableCompanion.insert(
        id: s.id,
        orgId: s.orgId,
        nodeId: s.nodeId,
        sessionNo: s.sessionNo,
        status: Value(s.status.wire),
        notes: Value(s.notes),
        startedAt: s.startedAt,
        committedAt: Value(s.committedAt),
        syncSeq: Value(s.syncSeq),
      ),
    );
  }

  Future<void> upsertStocktakeLine(StocktakeLine l) {
    return into(stocktakeLinesTable).insertOnConflictUpdate(
      StocktakeLinesTableCompanion.insert(
        id: l.id,
        orgId: l.orgId,
        sessionId: l.sessionId,
        productId: l.productId,
        expectedBase: Value(l.expectedBase),
        countedBase: Value(l.countedBase),
        varianceBase: Value(l.varianceBase),
        unitCostMinor: Value(l.unitCostMinor),
        syncSeq: Value(l.syncSeq),
      ),
    );
  }

  Future<void> upsertSupplier(Supplier s) {
    return into(suppliersTable).insertOnConflictUpdate(
      SuppliersTableCompanion.insert(
        id: s.id,
        orgId: s.orgId,
        code: s.code,
        name: s.name,
        contactName: Value(s.contactName),
        email: Value(s.email),
        phone: Value(s.phone),
        address: Value(s.address),
        leadTimeDays: Value(s.leadTimeDays),
        isActive: Value(s.isActive),
        syncSeq: Value(s.syncSeq),
      ),
    );
  }

  Future<void> upsertPurchaseOrder(PurchaseOrder po) {
    return into(purchaseOrdersTable).insertOnConflictUpdate(
      PurchaseOrdersTableCompanion.insert(
        id: po.id,
        orgId: po.orgId,
        supplierId: po.supplierId,
        targetNodeId: po.targetNodeId,
        poNo: po.poNo,
        status: Value(po.status.wire),
        expectedAt: Value(po.expectedAt),
        shippingCostMinor: Value(po.shippingCostMinor),
        otherCostMinor: Value(po.otherCostMinor),
        notes: Value(po.notes),
        createdAt: po.createdAt,
        orderedAt: Value(po.orderedAt),
        receivedAt: Value(po.receivedAt),
        syncSeq: Value(po.syncSeq),
      ),
    );
  }

  Future<void> upsertPurchaseOrderLine(PurchaseOrderLine l) {
    return into(purchaseOrderLinesTable).insertOnConflictUpdate(
      PurchaseOrderLinesTableCompanion.insert(
        id: l.id,
        orgId: l.orgId,
        poId: l.poId,
        productId: l.productId,
        inputUomId: Value(l.inputUomId),
        orderedBase: l.orderedBase,
        receivedBase: Value(l.receivedBase),
        unitCostMinor: Value(l.unitCostMinor),
        syncSeq: Value(l.syncSeq),
      ),
    );
  }

  Future<void> upsertInventoryLot(InventoryLot lot) {
    return into(inventoryLotsTable).insertOnConflictUpdate(
      InventoryLotsTableCompanion.insert(
        id: lot.id,
        orgId: lot.orgId,
        productId: lot.productId,
        lotCode: lot.lotCode,
        manufacturedAt: Value(lot.manufacturedAt),
        expiresAt: Value(lot.expiresAt),
        supplierId: Value(lot.supplierId),
        notes: Value(lot.notes),
        isQuarantined: Value(lot.isQuarantined),
        createdAt: lot.createdAt,
        syncSeq: Value(lot.syncSeq),
      ),
    );
  }

  Future<void> upsertLotBalance(LotBalance b) {
    return into(lotBalancesTable).insertOnConflictUpdate(
      LotBalancesTableCompanion.insert(
        orgId: b.orgId,
        nodeId: b.nodeId,
        lotId: b.lotId,
        productId: b.productId,
        onHandBase: Value(b.onHandBase),
        updatedAt: Value(b.updatedAt),
        syncSeq: Value(b.syncSeq),
      ),
    );
  }
}
