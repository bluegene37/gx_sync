// Gene - Dec, 30, 2026: Drift DAO for serialized inventory, BOM components, floor PINs, and audit logs
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/serial_kit_tables.dart';
import 'package:genexync/core/models/serial_kit_models.dart';

part 'serial_kit_dao.g.dart';

@DriftAccessor(
  tables: [
    InventorySerialsTable,
    ProductBomComponentsTable,
    OrgMemberPinsTable,
    AuditLogsTable,
  ],
)
class SerialKitDao extends DatabaseAccessor<AppDatabase>
    with _$SerialKitDaoMixin {
  SerialKitDao(super.db);

  Stream<List<InventorySerial>> watchSerials(
    String orgId, {
    String? productId,
    String? nodeId,
    SerialStatus? status,
  }) {
    final query = select(inventorySerialsTable)
      ..where((t) {
        Expression<bool> cond = t.orgId.equals(orgId);
        if (productId != null) cond = cond & t.productId.equals(productId);
        if (nodeId != null) cond = cond & t.nodeId.equals(nodeId);
        if (status != null) cond = cond & t.status.equals(status.wire);
        return cond;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.serialNo)]);
    return query.watch().map((rows) => rows.map(_mapSerial).toList());
  }

  Future<List<InventorySerial>> getSerialsForProductAtNode(
    String orgId,
    String productId,
    String nodeId,
  ) async {
    final rows =
        await (select(inventorySerialsTable)
              ..where(
                (t) =>
                    t.orgId.equals(orgId) &
                    t.productId.equals(productId) &
                    t.nodeId.equals(nodeId) &
                    t.status.equals(SerialStatus.inStock.wire),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.serialNo)]))
            .get();
    return rows.map(_mapSerial).toList();
  }

  Future<List<InventorySerial>> getInTransitSerialsForProduct(
    String orgId,
    String productId,
  ) async {
    final rows =
        await (select(inventorySerialsTable)
              ..where(
                (t) =>
                    t.orgId.equals(orgId) &
                    t.productId.equals(productId) &
                    t.status.equals(SerialStatus.inTransit.wire),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.serialNo)]))
            .get();
    return rows.map(_mapSerial).toList();
  }

  Future<List<InventorySerial>> getSoldSerialsForSale(
    String orgId,
    String saleId, {
    String? productId,
  }) async {
    final rows =
        await (select(inventorySerialsTable)
              ..where((t) {
                var cond =
                    t.orgId.equals(orgId) &
                    t.lastSaleId.equals(saleId) &
                    t.status.equals(SerialStatus.sold.wire);
                if (productId != null) {
                  cond = cond & t.productId.equals(productId);
                }
                return cond;
              })
              ..orderBy([(t) => OrderingTerm.asc(t.serialNo)]))
            .get();
    return rows.map(_mapSerial).toList();
  }

  Future<List<InventorySerial>> lookupSerials(
    String orgId,
    String queryText,
  ) async {
    final clean = queryText.trim();
    final query = select(inventorySerialsTable)
      ..where((t) {
        final orgMatch = t.orgId.equals(orgId);
        if (clean.isEmpty) return orgMatch;
        return orgMatch & t.serialNo.like('%$clean%');
      })
      ..orderBy([(t) => OrderingTerm.asc(t.serialNo)])
      ..limit(200);
    final rows = await query.get();
    return rows.map(_mapSerial).toList();
  }

  Stream<List<ProductBomComponent>> watchBomComponents(
    String orgId, {
    String? parentProductId,
  }) {
    final query = select(productBomComponentsTable)
      ..where((t) {
        var cond = t.orgId.equals(orgId);
        if (parentProductId != null) {
          cond = cond & t.parentProductId.equals(parentProductId);
        }
        return cond;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.componentProductId)]);
    return query.watch().map((rows) => rows.map(_mapBom).toList());
  }

  Future<List<ProductBomComponent>> getBomForParent(
    String orgId,
    String parentProductId,
  ) async {
    final rows =
        await (select(productBomComponentsTable)
              ..where(
                (t) =>
                    t.orgId.equals(orgId) &
                    t.parentProductId.equals(parentProductId),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.componentProductId)]))
            .get();
    return rows.map(_mapBom).toList();
  }

  Future<int> getUnitCostMinorAtNode(
    String orgId,
    String nodeId,
    String productId,
  ) async {
    final val =
        await (db.select(db.stockValuationsTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.nodeId.equals(nodeId) &
                  t.productId.equals(productId),
            ))
            .getSingleOrNull();
    if (val != null) return val.avgUnitCostMinor;
    final prod = await db.catalogDao.getProductById(orgId, productId);
    return prod?.costMinor ?? 0;
  }

  Stream<List<OrgMemberPin>> watchOrgMemberPins(String orgId) {
    final query = select(orgMemberPinsTable)
      ..where((t) => t.orgId.equals(orgId));
    return query.watch().map((rows) => rows.map(_mapPin).toList());
  }

  Future<List<OrgMemberPin>> getOrgMemberPins(String orgId) async {
    final rows = await (select(
      orgMemberPinsTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    return rows.map(_mapPin).toList();
  }

  Stream<List<AuditLogEntry>> watchAuditLogs(
    String orgId, {
    String? action,
    int limit = 100,
  }) {
    final query = select(auditLogsTable)
      ..where((t) {
        var cond = t.orgId.equals(orgId);
        if (action != null && action.isNotEmpty) {
          cond = cond & t.action.equals(action);
        }
        return cond;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.syncSeq),
      ])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_mapAudit).toList());
  }

  // Gene - Dec, 30, 2026: one-shot audit query for widgets that refresh on sync/mutations
  Future<List<AuditLogEntry>> getAuditLogs(
    String orgId, {
    String? action,
    int limit = 100,
  }) async {
    final query = select(auditLogsTable)
      ..where((t) {
        var cond = t.orgId.equals(orgId);
        if (action != null && action.isNotEmpty) {
          cond = cond & t.action.equals(action);
        }
        return cond;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.occurredAt),
        (t) => OrderingTerm.desc(t.syncSeq),
      ])
      ..limit(limit);
    final rows = await query.get();
    return rows.map(_mapAudit).toList();
  }

  // Gene - Dec, 30, 2026: write local audit rows (lock, unlock, offline overrides) to Drift
  Future<void> insertLocalAuditLog(AuditLogEntry entry) async {
    await into(auditLogsTable).insertOnConflictUpdate(
      AuditLogsTableCompanion(
        id: Value(entry.id),
        orgId: Value(entry.orgId),
        actorUserId: Value(entry.actorUserId),
        authorizerUserId: Value(entry.authorizerUserId),
        action: Value(entry.action),
        entityType: Value(entry.entityType),
        entityId: Value(entry.entityId),
        summary: Value(entry.summary),
        metadataJson: Value(jsonEncode(entry.metadata)),
        occurredAt: Value(entry.occurredAt.toUtc()),
        syncSeq: Value(entry.syncSeq),
      ),
    );
  }

  Future<void> applyLocalSerialReceive({
    required String orgId,
    required String productId,
    required String nodeId,
    required List<String> serialNos,
    required int unitCostMinor,
    required DateTime now,
  }) async {
    if (serialNos.isEmpty) return;
    await batch((b) {
      b.insertAllOnConflictUpdate(inventorySerialsTable, [
        for (final sn in serialNos)
          InventorySerialsTableCompanion(
            id: Value('local-$productId-$sn'),
            orgId: Value(orgId),
            productId: Value(productId),
            serialNo: Value(sn),
            nodeId: Value(nodeId),
            status: Value(SerialStatus.inStock.wire),
            unitCostMinor: Value(unitCostMinor),
            updatedAt: Value(now.toUtc()),
            syncSeq: const Value(0),
          ),
      ]);
    });
  }

  Future<void> applyLocalSerialStatus({
    required String orgId,
    required String productId,
    required List<String> serialNos,
    required SerialStatus status,
    String? nodeId,
    String? lastSaleId,
    bool clearSaleId = false,
    required DateTime now,
  }) async {
    if (serialNos.isEmpty) return;
    await (update(inventorySerialsTable)..where(
          (t) =>
              t.orgId.equals(orgId) &
              t.productId.equals(productId) &
              t.serialNo.isIn(serialNos),
        ))
        .write(
          InventorySerialsTableCompanion(
            status: Value(status.wire),
            nodeId: Value(nodeId),
            lastSaleId: clearSaleId
                ? const Value(null)
                : (lastSaleId != null
                      ? Value(lastSaleId)
                      : const Value.absent()),
            updatedAt: Value(now.toUtc()),
          ),
        );
  }

  InventorySerial _mapSerial(InventorySerialRow row) => InventorySerial(
    id: row.id,
    orgId: row.orgId,
    productId: row.productId,
    serialNo: row.serialNo,
    nodeId: row.nodeId,
    lotId: row.lotId,
    status: SerialStatus.fromWire(row.status),
    unitCostMinor: row.unitCostMinor,
    lastSaleId: row.lastSaleId,
    warrantyExpiresAt: row.warrantyExpiresAt,
    notes: row.notes,
    updatedAt: row.updatedAt,
    syncSeq: row.syncSeq,
  );

  ProductBomComponent _mapBom(ProductBomComponentRow row) =>
      ProductBomComponent(
        orgId: row.orgId,
        parentProductId: row.parentProductId,
        componentProductId: row.componentProductId,
        qtyBase: row.qtyBase,
        syncSeq: row.syncSeq,
      );

  OrgMemberPin _mapPin(OrgMemberPinRow row) => OrgMemberPin(
    orgId: row.orgId,
    userId: row.userId,
    role: row.role,
    pinSalt: row.pinSalt,
    pinHashSha256: row.pinHashSha256,
    updatedAt: row.updatedAt,
    syncSeq: row.syncSeq,
  );

  AuditLogEntry _mapAudit(AuditLogRow row) {
    Map<String, dynamic> meta = const {};
    try {
      final decoded = jsonDecode(row.metadataJson);
      if (decoded is Map) {
        meta = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return AuditLogEntry(
      id: row.id,
      orgId: row.orgId,
      actorUserId: row.actorUserId,
      authorizerUserId: row.authorizerUserId,
      action: row.action,
      entityType: row.entityType,
      entityId: row.entityId,
      summary: row.summary,
      metadata: meta,
      occurredAt: row.occurredAt,
      syncSeq: row.syncSeq,
    );
  }
}
