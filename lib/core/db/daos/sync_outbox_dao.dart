import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/catalog_tables.dart';
// Gene - Dec, 30, 2026: import v11 AP tables for sync hydration and wipe
import 'package:genexync/core/db/tables/ap_tables.dart';
// Gene - Dec, 30, 2026: import v10 serial, BOM, PIN, and audit tables for sync hydration and wipe
import 'package:genexync/core/db/tables/serial_kit_tables.dart';
// Gene - Dec, 30, 2026: import CRM tables for sync pull hydration and org wipe
import 'package:genexync/core/db/tables/crm_tables.dart';
import 'package:genexync/core/db/tables/inventory_tables.dart';
import 'package:genexync/core/db/tables/org_settings_tables.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/stock_node_tables.dart';
import 'package:genexync/core/db/tables/sync_tables.dart';
import 'package:genexync/core/db/tables/transfer_tables.dart';
import 'package:genexync/core/db/tables/warehouse_ops_tables.dart';
import 'package:genexync/core/models/sync_event.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/catalog_tables.dart';
// import 'package:gx_sync/core/db/tables/inventory_tables.dart';
// import 'package:gx_sync/core/db/tables/stock_node_tables.dart';
// import 'package:gx_sync/core/db/tables/sync_tables.dart';
// import 'package:gx_sync/core/db/tables/transfer_tables.dart';
// import 'package:gx_sync/core/models/sync_event.dart';

part 'sync_outbox_dao.g.dart';

@DriftAccessor(
  tables: [
    SyncOutboxTable,
    LocalPendingDeltasTable,
    SyncCursorsTable,
    OrgSettingsTable,
    ProductCategoriesTable,
    StockNodesTable,
    PosTerminalsTable,
    ProductsTable,
    ProductUomsTable,
    ProductBarcodesTable,
    StockBalancesTable,
    StockValuationsTable,
    StockTransfersTable,
    StockTransferLinesTable,
    StockDiscrepanciesTable,
    LocalPosSalesTable,
    LocalPosSaleLinesTable,
    LocalHeldCartsTable,
    // Gene - Dec, 30, 2026: add shift tables so pull hydration and wipe include shifts
    PosShiftsTable,
    PosShiftCashMovementsTable,
    NodeReorderPoliciesTable,
    StocktakeSessionsTable,
    StocktakeLinesTable,
    SuppliersTable,
    PurchaseOrdersTable,
    PurchaseOrderLinesTable,
    InventoryLotsTable,
    LotBalancesTable,
    CustomersTable,
    CustomerCreditLedgerTable,
    CustomerLoyaltyLedgerTable,
    ProductTierPricesTable,
    PromotionsTable,
    InventorySerialsTable,
    ProductBomComponentsTable,
    OrgMemberPinsTable,
    AuditLogsTable,
    SupplierInvoicesTable,
    SupplierInvoiceLinesTable,
    SupplierPaymentsTable,
  ],
)
class SyncOutboxDao extends DatabaseAccessor<AppDatabase>
    with _$SyncOutboxDaoMixin {
  SyncOutboxDao(super.db);

  /// Atomically enqueues an offline event, its optimistic stock deltas, and any local projection.
  Future<void> enqueueEvent(
    SyncEvent event, {
    DateTime? createdAt,
    Future<void> Function()? extraLocalWrites,
  }) async {
    final now = (createdAt ?? DateTime.now()).toUtc();
    final deltas = event.toLocalDeltas();

    await transaction(() async {
      await into(syncOutboxTable).insert(
        SyncOutboxTableCompanion.insert(
          idempotencyKey: event.idempotencyKey,
          orgId: event.orgId,
          deviceId: event.deviceId,
          eventType: event.eventType,
          payloadJson: jsonEncode(event.toRpcJson()),
          occurredAt: event.occurredAt.toUtc(),
          createdAt: now,
        ),
      );

      if (deltas.isNotEmpty) {
        await batch((b) {
          b.insertAll(localPendingDeltasTable, [
            for (final d in deltas)
              LocalPendingDeltasTableCompanion.insert(
                idempotencyKey: event.idempotencyKey,
                orgId: event.orgId,
                nodeId: d.nodeId,
                productId: d.productId,
                deltaBase: d.deltaBase,
              ),
          ]);
        });
      }

      if (extraLocalWrites != null) {
        await extraLocalWrites();
      }
    });
  }

  Future<List<SyncOutboxRow>> fetchPendingBatch(
    String orgId, {
    int limit = 50,
    required DateTime now,
  }) {
    final nowUtc = now.toUtc();
    final query = select(syncOutboxTable)
      ..where(
        (t) =>
            t.orgId.equals(orgId) &
            t.status.equals('pending') &
            (t.nextRetryAt.isNull() |
                t.nextRetryAt.isSmallerOrEqualValue(nowUtc)),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.idempotencyKey),
      ])
      ..limit(limit);
    return query.get();
  }

  Stream<int> watchPendingCount(String orgId) {
    final countExp = syncOutboxTable.idempotencyKey.count();
    final query = selectOnly(syncOutboxTable)
      ..addColumns([countExp])
      ..where(
        syncOutboxTable.orgId.equals(orgId) &
            syncOutboxTable.status.equals('pending'),
      );
    return query.watchSingle().map((row) => row.read(countExp) ?? 0);
  }

  // Gene - Dec, 6, 2026: synchronous count check used before disabling Offline Mode
  Future<int> countPending({String? orgId}) async {
    final countExp = syncOutboxTable.idempotencyKey.count();
    final query = selectOnly(syncOutboxTable)..addColumns([countExp]);
    if (orgId != null) {
      query.where(
        syncOutboxTable.orgId.equals(orgId) &
            syncOutboxTable.status.equals('pending'),
      );
    } else {
      query.where(syncOutboxTable.status.equals('pending'));
    }
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Stream<List<SyncOutboxRow>> watchFailedEvents(String orgId) {
    final query = select(syncOutboxTable)
      ..where((t) => t.orgId.equals(orgId) & t.status.equals('failed'))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.watch();
  }

  // Gene - Dec, 25, 2026: expose pending outbox stream for the Outbox & Conflict Inspector UI
  Stream<List<SyncOutboxRow>> watchPendingEvents(String orgId) {
    final query = select(syncOutboxTable)
      ..where((t) => t.orgId.equals(orgId) & t.status.equals('pending'))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch();
  }

  /// Applies server push acks atomically and clears optimistic pending deltas for acked/rejected keys.
  Future<void> applyPushAcks(List<SyncEventAck> acks) async {
    if (acks.isEmpty) return;

    await transaction(() async {
      for (final ack in acks) {
        final isSuccess =
            ack.status == SyncAckStatus.applied ||
            ack.status == SyncAckStatus.duplicate;

        // Gene - Dec, 23, 2026: pass eventType on rollback and restore retried local POS sales on success
        final outboxRow =
            await (select(syncOutboxTable)
                  ..where((t) => t.idempotencyKey.equals(ack.idempotencyKey)))
                .getSingleOrNull();

        await (update(
          syncOutboxTable,
        )..where((t) => t.idempotencyKey.equals(ack.idempotencyKey))).write(
          SyncOutboxTableCompanion(
            status: Value(isSuccess ? 'acked' : 'failed'),
            errorMessage: Value(isSuccess ? null : ack.errorMessage),
          ),
        );

        // Clear local delta both on success (server snapshot takes over) and on reject (rollback).
        await (delete(
          localPendingDeltasTable,
        )..where((t) => t.idempotencyKey.equals(ack.idempotencyKey))).go();

        if (isSuccess && outboxRow?.eventType == 'pos_sale') {
          await db.transferDao.restoreVoidedLocalSale(ack.idempotencyKey);
        } else if (!isSuccess && outboxRow != null) {
          if (outboxRow.eventType == 'transfer_dispatch' ||
              outboxRow.eventType == 'transfer_receive' ||
              outboxRow.eventType == 'transfer_request' ||
              outboxRow.eventType == 'transfer_cancel') {
            await db.transferDao.rollbackOptimisticTransfer(
              ack.idempotencyKey,
              eventType: outboxRow.eventType,
            );
          } else if (outboxRow.eventType == 'pos_sale') {
            await db.transferDao.markLocalSaleStatus(
              ack.idempotencyKey,
              'voided',
            );
            // Gene - Dec, 30, 2026: roll back optimistic CRM store credit and loyalty updates when pos_sale is rejected
            try {
              final raw = jsonDecode(outboxRow.payloadJson);
              if (raw is Map && raw['payload'] is Map) {
                final payload = raw['payload'] as Map;
                final custId = payload['customer_id'] as String?;
                final saleId = payload['sale_id'] as String?;
                if (custId != null && saleId != null) {
                  final localSale = await db.transferDao.getLocalPosSale(
                    outboxRow.orgId,
                    saleId,
                  );
                  final rawPays = payload['payments'] as List? ?? const [];
                  var scUsed = 0;
                  for (final p in rawPays) {
                    if (p is Map && p['payment_method'] == 'store_credit') {
                      scUsed += (p['amount_minor'] as num?)?.toInt() ?? 0;
                    }
                  }
                  await db.crmDao.rollbackLocalSaleCrmUpdates(
                    orgId: outboxRow.orgId,
                    saleId: saleId,
                    customerId: custId,
                    storeCreditUsedMinor: scUsed,
                    loyaltyRedeemed:
                        (payload['loyalty_points_redeemed'] as num?)?.toInt() ??
                        0,
                    loyaltyEarned: localSale?.loyaltyPointsEarned ?? 0,
                  );
                }
              }
            } catch (_) {}
            // Gene - Dec, 25, 2026: undo optimistic refunded flag if a pos_return is rejected
          } else if (outboxRow.eventType == 'pos_return') {
            try {
              final raw = jsonDecode(outboxRow.payloadJson);
              if (raw is Map) {
                final payload = raw['payload'];
                // Gene - Dec, 30, 2026: roll back returnedBase counts and status when pos_return fails
                if (payload is Map && payload['original_sale_id'] is String) {
                  final origSaleId = payload['original_sale_id'] as String;
                  final rawLines = payload['lines'] as List? ?? const [];
                  final revertLines = [
                    for (final item in rawLines)
                      if (item is Map &&
                          item['product_id'] is String &&
                          item['qty_base'] is num)
                        (
                          productId: item['product_id'] as String,
                          qtyBase: (item['qty_base'] as num).toInt(),
                        ),
                  ];
                  if (revertLines.isNotEmpty) {
                    await db.transferDao.rollbackLocalPosReturn(
                      orgId: outboxRow.orgId,
                      saleId: origSaleId,
                      lines: revertLines,
                    );
                  } else if (payload['mark_refunded'] == true) {
                    await db.transferDao.restoreRefundedLocalSale(origSaleId);
                  }
                  final origSale = await db.transferDao.getLocalPosSale(
                    outboxRow.orgId,
                    origSaleId,
                  );
                  final custId =
                      (payload['customer_id'] as String?) ??
                      origSale?.customerId;
                  if (custId != null) {
                    await db.crmDao.rollbackLocalReturnCrmUpdates(
                      orgId: outboxRow.orgId,
                      returnEventKey: ack.idempotencyKey,
                      customerId: custId,
                    );
                  }
                } else if (payload is Map && payload['customer_id'] is String) {
                  await db.crmDao.rollbackLocalReturnCrmUpdates(
                    orgId: outboxRow.orgId,
                    returnEventKey: ack.idempotencyKey,
                    customerId: payload['customer_id'] as String,
                  );
                }
                // if (payload is Map &&
                //     payload['mark_refunded'] == true &&
                //     payload['original_sale_id'] is String) {
                //   await db.transferDao.restoreRefundedLocalSale(
                //     payload['original_sale_id'] as String,
                //   );
                // }
              }
            } catch (_) {
              // Ignore malformed payload JSON during rollback.
            }
          } else if (outboxRow.eventType == 'pos_void') {
            try {
              final raw = jsonDecode(outboxRow.payloadJson);
              if (raw is Map) {
                final payload = raw['payload'];
                if (payload is Map && payload['sale_id'] is String) {
                  final saleId = payload['sale_id'] as String;
                  await db.transferDao.rollbackLocalPosVoid(
                    outboxRow.orgId,
                    saleId,
                  );
                  final localSale = await db.transferDao.getLocalPosSale(
                    outboxRow.orgId,
                    saleId,
                  );
                  if (localSale?.customerId != null) {
                    await db.crmDao.rollbackLocalVoidCrmUpdates(
                      orgId: outboxRow.orgId,
                      saleId: saleId,
                      customerId: localSale!.customerId!,
                    );
                  }
                }
              }
            } catch (_) {
              // Ignore malformed payload JSON during rollback.
            }
          }
        }
        // // Gene - Dec, 20, 2026: look up rejected event type so optimistic transfers and sales roll back
        // final outboxRow = isSuccess
        //     ? null
        //     : await (select(syncOutboxTable)
        //           ..where((t) => t.idempotencyKey.equals(ack.idempotencyKey)))
        //         .getSingleOrNull();
        // ...
        // if (!isSuccess && outboxRow != null) {
        //   if (...) {
        //     await db.transferDao.rollbackOptimisticTransfer(ack.idempotencyKey);
        //   } else if (outboxRow.eventType == 'pos_sale') {
        //     await db.transferDao
        //         .markLocalSaleStatus(ack.idempotencyKey, 'voided');
        //   }
        // }
      }
    });
  }

  /// Marks a failed network batch for jittered exponential backoff retry (1s..60s).
  // Gene - Dec, 25, 2026: add equal jitter (50%..100%) to exponential backoff to avoid retry storms
  Future<void> markBatchRetry(
    List<String> idempotencyKeys, {
    required String errorMessage,
    required DateTime now,
    math.Random? random,
    bool applyJitter = true,
  }) async {
    if (idempotencyKeys.isEmpty) return;
    final nowUtc = now.toUtc();
    final rng = random ?? math.Random();

    await transaction(() async {
      final rows = await (select(
        syncOutboxTable,
      )..where((t) => t.idempotencyKey.isIn(idempotencyKeys))).get();

      for (final row in rows) {
        final nextRetryCount = row.retryCount + 1;
        final baseSec = math.min(60, math.pow(2, nextRetryCount).toInt());
        // Keep retry 1 at exact 2s (SQLite stores DateTime at 1s precision); apply [50%, 100%] equal jitter on retry 2+.
        final delaySec = (applyJitter && nextRetryCount >= 2)
            ? (baseSec ~/ 2) + rng.nextInt((baseSec - (baseSec ~/ 2)) + 1)
            : baseSec;
        await (update(
          syncOutboxTable,
        )..where((t) => t.idempotencyKey.equals(row.idempotencyKey))).write(
          SyncOutboxTableCompanion(
            retryCount: Value(nextRetryCount),
            nextRetryAt: Value(nowUtc.add(Duration(seconds: delaySec))),
            errorMessage: Value(errorMessage),
          ),
        );
      }
    });
  }

  Future<int> getCursor(String orgId, String scopeKey) async {
    final row =
        await (select(syncCursorsTable)..where(
              (t) => t.orgId.equals(orgId) & t.scopeKey.equals(scopeKey),
            ))
            .getSingleOrNull();
    return row?.lastSyncSeq ?? 0;
  }

  /// Atomically applies a cursor pull page across all synced tables and advances the cursor.
  Future<void> applyPullPage(
    String orgId,
    String scopeKey,
    SyncPullResponse page, {
    DateTime? syncedAt,
  }) async {
    final now = (syncedAt ?? DateTime.now()).toUtc();

    await transaction(() async {
      await batch((b) {
        // Gene - Dec, 25, 2026: upsert synced org_settings and product_categories
        if (page.orgSettings.isNotEmpty) {
          b.insertAllOnConflictUpdate(orgSettingsTable, [
            for (final s in page.orgSettings)
              OrgSettingsTableCompanion(
                orgId: Value(s.orgId),
                currencyCode: Value(s.currencyCode),
                currencySymbol: Value(s.currencySymbol),
                defaultTaxRateBps: Value(s.defaultTaxRateBps),
                taxInclusive: Value(s.taxInclusive),
                receiptHeader: Value(s.receiptHeader),
                receiptFooter: Value(s.receiptFooter),
                lowStockDefaultThreshold: Value(s.lowStockDefaultThreshold),
                skuPrefix: Value(s.skuPrefix),
                // Gene - Dec, 30, 2026: hydrate loyalty settings on pull
                loyaltyEarnPtsPerMajor: Value(s.loyaltyEarnPtsPerMajor),
                loyaltyPointValueMinor: Value(s.loyaltyPointValueMinor),
                updatedAt: Value(s.updatedAt),
                syncSeq: Value(s.syncSeq),
              ),
          ]);
        }

        if (page.productCategories.isNotEmpty) {
          b.insertAllOnConflictUpdate(productCategoriesTable, [
            for (final c in page.productCategories)
              ProductCategoriesTableCompanion(
                id: Value(c.id),
                orgId: Value(c.orgId),
                code: Value(c.code),
                name: Value(c.name),
                colorHex: Value(c.colorHex),
                isActive: Value(c.isActive),
                syncSeq: Value(c.syncSeq),
              ),
          ]);
        }

        if (page.stockNodes.isNotEmpty) {
          b.insertAllOnConflictUpdate(stockNodesTable, [
            for (final n in page.stockNodes)
              StockNodesTableCompanion(
                id: Value(n.id),
                orgId: Value(n.orgId),
                parentId: Value(n.parentId),
                nodeType: Value(n.nodeType.wire),
                code: Value(n.code),
                name: Value(n.name),
                isSystem: Value(n.isSystem),
                allowNegativeStock: Value(n.allowNegativeStock),
                isActive: Value(n.isActive),
                syncSeq: Value(n.syncSeq),
              ),
          ]);
        }

        if (page.posTerminals.isNotEmpty) {
          b.insertAllOnConflictUpdate(posTerminalsTable, [
            for (final t in page.posTerminals)
              PosTerminalsTableCompanion(
                id: Value(t.id),
                orgId: Value(t.orgId),
                locationNodeId: Value(t.locationNodeId),
                stockNodeId: Value(t.stockNodeId),
                code: Value(t.code),
                name: Value(t.name),
                isActive: Value(t.isActive),
                syncSeq: Value(t.syncSeq),
              ),
          ]);
        }

        if (page.products.isNotEmpty) {
          b.insertAllOnConflictUpdate(productsTable, [
            for (final p in page.products)
              ProductsTableCompanion(
                id: Value(p.id),
                orgId: Value(p.orgId),
                sku: Value(p.sku),
                name: Value(p.name),
                baseUom: Value(p.baseUom),
                costMinor: Value(p.costMinor),
                priceMinor: Value(p.priceMinor),
                isActive: Value(p.isActive),
                syncSeq: Value(p.syncSeq),
                categoryId: Value(p.categoryId),
                taxRateBps: Value(p.taxRateBps),
                trackLots: Value(p.trackLots),
                trackSerials: Value(p.trackSerials),
                kitMode: Value(p.kitMode.wire),
                preferredSupplierId: Value(p.preferredSupplierId),
                reorderPointBase: Value(p.reorderPointBase),
                reorderQtyBase: Value(p.reorderQtyBase),
                description: Value(p.description),
              ),
          ]);
        }

        if (page.productUoms.isNotEmpty) {
          b.insertAllOnConflictUpdate(productUomsTable, [
            for (final u in page.productUoms)
              ProductUomsTableCompanion(
                id: Value(u.id),
                orgId: Value(u.orgId),
                productId: Value(u.productId),
                uomCode: Value(u.uomCode),
                name: Value(u.name),
                multiplierToBase: Value(u.multiplierToBase),
                sellPriceMinor: Value(u.sellPriceMinor),
                isDefaultReceive: Value(u.isDefaultReceive),
                isDefaultSell: Value(u.isDefaultSell),
                syncSeq: Value(u.syncSeq),
              ),
          ]);
        }

        if (page.productBarcodes.isNotEmpty) {
          b.insertAllOnConflictUpdate(productBarcodesTable, [
            for (final bc in page.productBarcodes)
              ProductBarcodesTableCompanion(
                id: Value(bc.id),
                orgId: Value(bc.orgId),
                productId: Value(bc.productId),
                productUomId: Value(bc.productUomId),
                barcode: Value(bc.barcode),
                syncSeq: Value(bc.syncSeq),
              ),
          ]);
        }

        if (page.stockBalances.isNotEmpty) {
          b.insertAllOnConflictUpdate(stockBalancesTable, [
            for (final bal in page.stockBalances)
              StockBalancesTableCompanion(
                orgId: Value(bal.orgId),
                nodeId: Value(bal.nodeId),
                productId: Value(bal.productId),
                onHandBase: Value(bal.onHandBase),
                updatedAt: Value(bal.updatedAt),
                syncSeq: Value(bal.syncSeq),
              ),
          ]);
        }

        if (page.stockTransfers.isNotEmpty) {
          b.insertAllOnConflictUpdate(stockTransfersTable, [
            for (final trf in page.stockTransfers)
              StockTransfersTableCompanion(
                id: Value(trf.id),
                orgId: Value(trf.orgId),
                transferNo: Value(trf.transferNo),
                fromNodeId: Value(trf.fromNodeId),
                toNodeId: Value(trf.toNodeId),
                status: Value(trf.status.wire),
                notes: Value(trf.notes),
                dispatchedAt: Value(trf.dispatchedAt),
                receivedAt: Value(trf.receivedAt),
                syncSeq: Value(trf.syncSeq),
                // Gene - Dec, 20, 2026: clear pending outbox link once server state lands
                pendingOutboxKey: const Value(null),
              ),
          ]);
        }

        if (page.stockTransferLines.isNotEmpty) {
          // Gene - Dec, 20, 2026: drop any stale optimistic row for same (transferId, productId) with a different id
          for (final line in page.stockTransferLines) {
            b.deleteWhere(
              stockTransferLinesTable,
              (t) =>
                  t.transferId.equals(line.transferId) &
                  t.productId.equals(line.productId) &
                  t.id.isNotValue(line.id),
            );
          }
          b.insertAllOnConflictUpdate(stockTransferLinesTable, [
            for (final line in page.stockTransferLines)
              StockTransferLinesTableCompanion(
                id: Value(line.id),
                orgId: Value(line.orgId),
                transferId: Value(line.transferId),
                productId: Value(line.productId),
                inputUomId: Value(line.inputUomId),
                requestedBase: Value(line.requestedBase),
                dispatchedBase: Value(line.dispatchedBase),
                receivedBase: Value(line.receivedBase),
                damagedBase: Value(line.damagedBase),
                serialNosJson: Value(jsonEncode(line.serialNos)),
                syncSeq: Value(line.syncSeq),
              ),
          ]);
        }

        if (page.stockDiscrepancies.isNotEmpty) {
          b.insertAllOnConflictUpdate(stockDiscrepanciesTable, [
            for (final d in page.stockDiscrepancies)
              StockDiscrepanciesTableCompanion(
                id: Value(d.id),
                orgId: Value(d.orgId),
                nodeId: Value(d.nodeId),
                productId: Value(d.productId),
                discrepancyType: Value(d.discrepancyType.wire),
                expectedBase: Value(d.expectedBase),
                actualBase: Value(d.actualBase),
                varianceBase: Value(d.varianceBase),
                referenceType: Value(d.referenceType),
                referenceId: Value(d.referenceId),
                status: Value(d.status),
                resolutionNote: Value(d.resolutionNote),
                syncSeq: Value(d.syncSeq),
              ),
          ]);
        }

        // Gene - Dec, 25, 2026: upsert Milestone 5 warehouse operations pull pages
        if (page.nodeReorderPolicies.isNotEmpty) {
          b.insertAllOnConflictUpdate(nodeReorderPoliciesTable, [
            for (final p in page.nodeReorderPolicies)
              NodeReorderPoliciesTableCompanion(
                orgId: Value(p.orgId),
                nodeId: Value(p.nodeId),
                productId: Value(p.productId),
                minStockBase: Value(p.minStockBase),
                reorderQtyBase: Value(p.reorderQtyBase),
                updatedAt: Value(p.updatedAt),
                syncSeq: Value(p.syncSeq),
              ),
          ]);
        }

        if (page.suppliers.isNotEmpty) {
          b.insertAllOnConflictUpdate(suppliersTable, [
            for (final s in page.suppliers)
              SuppliersTableCompanion(
                id: Value(s.id),
                orgId: Value(s.orgId),
                code: Value(s.code),
                name: Value(s.name),
                contactName: Value(s.contactName),
                email: Value(s.email),
                phone: Value(s.phone),
                address: Value(s.address),
                leadTimeDays: Value(s.leadTimeDays),
                isActive: Value(s.isActive),
                syncSeq: Value(s.syncSeq),
              ),
          ]);
        }

        if (page.purchaseOrders.isNotEmpty) {
          b.insertAllOnConflictUpdate(purchaseOrdersTable, [
            for (final po in page.purchaseOrders)
              PurchaseOrdersTableCompanion(
                id: Value(po.id),
                orgId: Value(po.orgId),
                supplierId: Value(po.supplierId),
                targetNodeId: Value(po.targetNodeId),
                poNo: Value(po.poNo),
                status: Value(po.status.wire),
                expectedAt: Value(po.expectedAt),
                shippingCostMinor: Value(po.shippingCostMinor),
                otherCostMinor: Value(po.otherCostMinor),
                notes: Value(po.notes),
                createdAt: Value(po.createdAt),
                orderedAt: Value(po.orderedAt),
                receivedAt: Value(po.receivedAt),
                syncSeq: Value(po.syncSeq),
              ),
          ]);
        }

        if (page.purchaseOrderLines.isNotEmpty) {
          b.insertAllOnConflictUpdate(purchaseOrderLinesTable, [
            for (final l in page.purchaseOrderLines)
              PurchaseOrderLinesTableCompanion(
                id: Value(l.id),
                orgId: Value(l.orgId),
                poId: Value(l.poId),
                productId: Value(l.productId),
                inputUomId: Value(l.inputUomId),
                orderedBase: Value(l.orderedBase),
                receivedBase: Value(l.receivedBase),
                unitCostMinor: Value(l.unitCostMinor),
                syncSeq: Value(l.syncSeq),
              ),
          ]);
        }

        if (page.inventoryLots.isNotEmpty) {
          b.insertAllOnConflictUpdate(inventoryLotsTable, [
            for (final lot in page.inventoryLots)
              InventoryLotsTableCompanion(
                id: Value(lot.id),
                orgId: Value(lot.orgId),
                productId: Value(lot.productId),
                lotCode: Value(lot.lotCode),
                manufacturedAt: Value(lot.manufacturedAt),
                expiresAt: Value(lot.expiresAt),
                supplierId: Value(lot.supplierId),
                notes: Value(lot.notes),
                isQuarantined: Value(lot.isQuarantined),
                createdAt: Value(lot.createdAt),
                syncSeq: Value(lot.syncSeq),
              ),
          ]);
        }

        if (page.lotBalances.isNotEmpty) {
          b.insertAllOnConflictUpdate(lotBalancesTable, [
            for (final lb in page.lotBalances)
              LotBalancesTableCompanion(
                orgId: Value(lb.orgId),
                nodeId: Value(lb.nodeId),
                lotId: Value(lb.lotId),
                productId: Value(lb.productId),
                onHandBase: Value(lb.onHandBase),
                updatedAt: Value(lb.updatedAt),
                syncSeq: Value(lb.syncSeq),
              ),
          ]);
        }

        if (page.stocktakeSessions.isNotEmpty) {
          b.insertAllOnConflictUpdate(stocktakeSessionsTable, [
            for (final st in page.stocktakeSessions)
              StocktakeSessionsTableCompanion(
                id: Value(st.id),
                orgId: Value(st.orgId),
                nodeId: Value(st.nodeId),
                sessionNo: Value(st.sessionNo),
                status: Value(st.status.wire),
                notes: Value(st.notes),
                startedAt: Value(st.startedAt),
                committedAt: Value(st.committedAt),
                syncSeq: Value(st.syncSeq),
              ),
          ]);
        }

        if (page.stocktakeLines.isNotEmpty) {
          b.insertAllOnConflictUpdate(stocktakeLinesTable, [
            for (final stl in page.stocktakeLines)
              StocktakeLinesTableCompanion(
                id: Value(stl.id),
                orgId: Value(stl.orgId),
                sessionId: Value(stl.sessionId),
                productId: Value(stl.productId),
                expectedBase: Value(stl.expectedBase),
                countedBase: Value(stl.countedBase),
                varianceBase: Value(stl.varianceBase),
                unitCostMinor: Value(stl.unitCostMinor),
                syncSeq: Value(stl.syncSeq),
              ),
          ]);
        }

        if (page.stockValuations.isNotEmpty) {
          b.insertAllOnConflictUpdate(stockValuationsTable, [
            for (final v in page.stockValuations)
              StockValuationsTableCompanion(
                orgId: Value(v.orgId),
                nodeId: Value(v.nodeId),
                productId: Value(v.productId),
                avgUnitCostMinor: Value(v.avgUnitCostMinor),
                totalValueMinor: Value(v.totalValueMinor),
                updatedAt: Value(v.updatedAt),
                syncSeq: Value(v.syncSeq),
              ),
          ]);
        }

        // Gene - Dec, 30, 2026: hydrate pulled POS shifts, drawer movements, and sales into Drift
        if (page.posShifts.isNotEmpty) {
          b.insertAllOnConflictUpdate(posShiftsTable, [
            for (final sh in page.posShifts)
              PosShiftsTableCompanion(
                id: Value(sh.id),
                orgId: Value(sh.orgId),
                posTerminalId: Value(sh.posTerminalId),
                cashierUserId: Value(sh.cashierUserId),
                status: Value(sh.status.wire),
                openingFloatMinor: Value(sh.openingFloatMinor),
                expectedCashMinor: Value(sh.expectedCashMinor),
                countedCashMinor: Value(sh.countedCashMinor),
                cashVarianceMinor: Value(sh.cashVarianceMinor),
                openedAt: Value(sh.openedAt.toUtc()),
                closedAt: Value(sh.closedAt?.toUtc()),
                notes: Value(sh.notes),
                syncSeq: Value(sh.syncSeq),
              ),
          ]);
        }

        if (page.posShiftCashMovements.isNotEmpty) {
          b.insertAllOnConflictUpdate(posShiftCashMovementsTable, [
            for (final m in page.posShiftCashMovements)
              PosShiftCashMovementsTableCompanion(
                id: Value(m.id),
                orgId: Value(m.orgId),
                shiftId: Value(m.shiftId),
                movementType: Value(m.movementType.wire),
                amountMinor: Value(m.amountMinor),
                reason: Value(m.reason),
                occurredAt: Value(m.occurredAt.toUtc()),
                syncSeq: Value(m.syncSeq),
              ),
          ]);
        }

        if (page.posSales.isNotEmpty) {
          b.insertAllOnConflictUpdate(localPosSalesTable, [
            for (final sale in page.posSales)
              LocalPosSalesTableCompanion(
                id: Value(sale.id),
                orgId: Value(sale.orgId),
                posTerminalId: Value(sale.posTerminalId),
                locationNodeId: Value(sale.locationNodeId),
                stockNodeId: Value(sale.stockNodeId),
                receiptNo: Value(sale.receiptNo),
                totalMinor: Value(sale.totalMinor),
                status: Value(sale.status.wire),
                idempotencyKey: Value(sale.idempotencyKey),
                soldAt: Value(sale.soldAt.toUtc()),
                shiftId: Value(sale.shiftId),
                subtotalMinor: Value(sale.subtotalMinor),
                discountMinor: Value(sale.discountMinor),
                taxMinor: Value(sale.taxMinor),
                taxInclusive: Value(sale.taxInclusive),
                tenderedMinor: Value(sale.tenderedMinor),
                changeMinor: Value(sale.changeMinor),
                customerId: Value(sale.customerId),
                customerName: Value(sale.customerName),
                promoCode: Value(sale.promoCode),
                loyaltyPointsEarned: Value(sale.loyaltyPointsEarned),
                loyaltyPointsRedeemed: Value(sale.loyaltyPointsRedeemed),
                authorizerUserId: Value(sale.authorizerUserId),
                notes: Value(sale.notes),
                voidReason: Value(sale.voidReason),
                voidedAt: Value(sale.voidedAt?.toUtc()),
                paymentsJson: Value(
                  jsonEncode(sale.payments.map((p) => p.toRpcJson()).toList()),
                ),
              ),
          ]);
          for (final sale in page.posSales) {
            b.deleteWhere(
              localPosSaleLinesTable,
              (t) => t.saleId.equals(sale.id),
            );
            if (sale.lines.isNotEmpty) {
              b.insertAll(localPosSaleLinesTable, [
                for (final line in sale.lines)
                  LocalPosSaleLinesTableCompanion.insert(
                    saleId: sale.id,
                    productId: line.productId,
                    productUomId: Value(line.productUomId),
                    inputQty: line.inputQty,
                    qtyBase: line.qtyBase,
                    unitPriceMinor: line.unitPriceMinor,
                    lineTotalMinor: line.lineTotalMinor,
                    discountMinor: Value(line.discountMinor),
                    taxMinor: Value(line.taxMinor),
                    unitCostMinor: Value(line.unitCostMinor),
                    returnedBase: Value(line.returnedBase),
                    serialNosJson: Value(jsonEncode(line.serialNos)),
                  ),
              ]);
            }
          }
        }

        // Gene - Dec, 30, 2026: hydrate CRM, credit/loyalty ledgers, tier prices, and promotions
        if (page.customers.isNotEmpty) {
          b.insertAllOnConflictUpdate(customersTable, [
            for (final c in page.customers)
              CustomersTableCompanion(
                id: Value(c.id),
                orgId: Value(c.orgId),
                code: Value(c.code),
                name: Value(c.name),
                email: Value(c.email),
                phone: Value(c.phone),
                tierCode: Value(c.tier.wire),
                storeCreditMinor: Value(c.storeCreditMinor),
                creditLimitMinor: Value(c.creditLimitMinor),
                loyaltyPoints: Value(c.loyaltyPoints),
                notes: Value(c.notes),
                isActive: Value(c.isActive),
                createdAt: Value(c.createdAt?.toUtc()),
                updatedAt: Value(c.updatedAt?.toUtc()),
                syncSeq: Value(c.syncSeq),
              ),
          ]);
        }

        if (page.customerCreditLedger.isNotEmpty) {
          final refSaleIds = page.customerCreditLedger
              .map((e) => e.referenceSaleId)
              .whereType<String>()
              .toSet();
          if (refSaleIds.isNotEmpty) {
            b.deleteWhere(
              customerCreditLedgerTable,
              (t) =>
                  t.orgId.equals(orgId) &
                  t.id.like('local-%') &
                  t.referenceSaleId.isIn(refSaleIds),
            );
          }
          b.insertAllOnConflictUpdate(customerCreditLedgerTable, [
            for (final e in page.customerCreditLedger)
              CustomerCreditLedgerTableCompanion(
                id: Value(e.id),
                orgId: Value(e.orgId),
                customerId: Value(e.customerId),
                entryType: Value(e.entryType.wire),
                deltaMinor: Value(e.deltaMinor),
                balanceAfterMinor: Value(e.balanceAfterMinor),
                referenceSaleId: Value(e.referenceSaleId),
                note: Value(e.note),
                createdBy: Value(e.createdBy),
                occurredAt: Value(e.occurredAt.toUtc()),
                syncSeq: Value(e.syncSeq),
              ),
          ]);
        }

        if (page.customerLoyaltyLedger.isNotEmpty) {
          final refSaleIds = page.customerLoyaltyLedger
              .map((e) => e.referenceSaleId)
              .whereType<String>()
              .toSet();
          if (refSaleIds.isNotEmpty) {
            b.deleteWhere(
              customerLoyaltyLedgerTable,
              (t) =>
                  t.orgId.equals(orgId) &
                  t.id.like('local-%') &
                  t.referenceSaleId.isIn(refSaleIds),
            );
          }
          b.insertAllOnConflictUpdate(customerLoyaltyLedgerTable, [
            for (final e in page.customerLoyaltyLedger)
              CustomerLoyaltyLedgerTableCompanion(
                id: Value(e.id),
                orgId: Value(e.orgId),
                customerId: Value(e.customerId),
                entryType: Value(e.entryType.wire),
                deltaPoints: Value(e.deltaPoints),
                pointsAfter: Value(e.pointsAfter),
                referenceSaleId: Value(e.referenceSaleId),
                note: Value(e.note),
                occurredAt: Value(e.occurredAt.toUtc()),
                syncSeq: Value(e.syncSeq),
              ),
          ]);
        }

        if (page.productTierPrices.isNotEmpty) {
          b.insertAllOnConflictUpdate(productTierPricesTable, [
            for (final tp in page.productTierPrices)
              ProductTierPricesTableCompanion(
                orgId: Value(tp.orgId),
                productId: Value(tp.productId),
                productUomId: Value(tp.productUomId),
                tierCode: Value(tp.tier.wire),
                priceMinor: Value(tp.priceMinor),
                syncSeq: Value(tp.syncSeq),
              ),
          ]);
        }

        if (page.promotions.isNotEmpty) {
          b.insertAllOnConflictUpdate(promotionsTable, [
            for (final p in page.promotions)
              PromotionsTableCompanion(
                id: Value(p.id),
                orgId: Value(p.orgId),
                code: Value(p.code),
                name: Value(p.name),
                promoType: Value(p.promoType.wire),
                valueInt: Value(p.valueInt),
                minSubtotalMinor: Value(p.minSubtotalMinor),
                categoryId: Value(p.categoryId),
                autoApply: Value(p.autoApply),
                startsAt: Value(p.startsAt?.toUtc()),
                endsAt: Value(p.endsAt?.toUtc()),
                isActive: Value(p.isActive),
                syncSeq: Value(p.syncSeq),
              ),
          ]);
        }

        // Gene - Dec, 30, 2026: hydrate v10 serials, BOM components, floor PINs, and audit logs
        if (page.inventorySerials.isNotEmpty) {
          for (final ser in page.inventorySerials) {
            b.deleteWhere(
              inventorySerialsTable,
              (t) =>
                  t.orgId.equals(orgId) &
                  t.productId.equals(ser.productId) &
                  t.serialNo.equals(ser.serialNo) &
                  t.id.isNotValue(ser.id),
            );
          }
          b.insertAllOnConflictUpdate(inventorySerialsTable, [
            for (final s in page.inventorySerials)
              InventorySerialsTableCompanion(
                id: Value(s.id),
                orgId: Value(s.orgId),
                productId: Value(s.productId),
                serialNo: Value(s.serialNo),
                nodeId: Value(s.nodeId),
                lotId: Value(s.lotId),
                status: Value(s.status.wire),
                unitCostMinor: Value(s.unitCostMinor),
                lastSaleId: Value(s.lastSaleId),
                warrantyExpiresAt: Value(s.warrantyExpiresAt?.toUtc()),
                notes: Value(s.notes),
                updatedAt: Value(s.updatedAt.toUtc()),
                syncSeq: Value(s.syncSeq),
              ),
          ]);
        }

        if (page.productBomComponents.isNotEmpty) {
          b.insertAllOnConflictUpdate(productBomComponentsTable, [
            for (final bom in page.productBomComponents)
              ProductBomComponentsTableCompanion(
                orgId: Value(bom.orgId),
                parentProductId: Value(bom.parentProductId),
                componentProductId: Value(bom.componentProductId),
                qtyBase: Value(bom.qtyBase),
                syncSeq: Value(bom.syncSeq),
              ),
          ]);
        }

        if (page.orgMemberPins.isNotEmpty) {
          b.insertAllOnConflictUpdate(orgMemberPinsTable, [
            for (final pin in page.orgMemberPins)
              OrgMemberPinsTableCompanion(
                orgId: Value(pin.orgId),
                userId: Value(pin.userId),
                role: Value(pin.role),
                pinSalt: Value(pin.pinSalt),
                pinHashSha256: Value(pin.pinHashSha256),
                updatedAt: Value(pin.updatedAt.toUtc()),
                syncSeq: Value(pin.syncSeq),
              ),
          ]);
        }

        if (page.auditLogs.isNotEmpty) {
          b.insertAllOnConflictUpdate(auditLogsTable, [
            for (final log in page.auditLogs)
              AuditLogsTableCompanion(
                id: Value(log.id),
                orgId: Value(log.orgId),
                actorUserId: Value(log.actorUserId),
                authorizerUserId: Value(log.authorizerUserId),
                action: Value(log.action),
                entityType: Value(log.entityType),
                entityId: Value(log.entityId),
                summary: Value(log.summary),
                metadataJson: Value(jsonEncode(log.metadata)),
                occurredAt: Value(log.occurredAt.toUtc()),
                syncSeq: Value(log.syncSeq),
              ),
          ]);
        }

        // Gene - Dec, 30, 2026: hydrate v11 AP invoices, lines, and payments
        if (page.supplierInvoices.isNotEmpty) {
          b.insertAllOnConflictUpdate(supplierInvoicesTable, [
            for (final inv in page.supplierInvoices)
              SupplierInvoicesTableCompanion(
                id: Value(inv.id),
                orgId: Value(inv.orgId),
                supplierId: Value(inv.supplierId),
                poId: Value(inv.poId),
                invoiceNo: Value(inv.invoiceNo),
                status: Value(inv.status.wire),
                subtotalMinor: Value(inv.subtotalMinor),
                taxMinor: Value(inv.taxMinor),
                totalMinor: Value(inv.totalMinor),
                paidMinor: Value(inv.paidMinor),
                matchVarianceMinor: Value(inv.matchVarianceMinor),
                issuedAt: Value(inv.issuedAt.toUtc()),
                dueAt: Value(inv.dueAt?.toUtc()),
                notes: Value(inv.notes),
                createdAt: Value(inv.createdAt.toUtc()),
                syncSeq: Value(inv.syncSeq),
              ),
          ]);
        }

        if (page.supplierInvoiceLines.isNotEmpty) {
          b.insertAllOnConflictUpdate(supplierInvoiceLinesTable, [
            for (final line in page.supplierInvoiceLines)
              SupplierInvoiceLinesTableCompanion(
                id: Value(line.id),
                orgId: Value(line.orgId),
                invoiceId: Value(line.invoiceId),
                productId: Value(line.productId),
                billedQtyBase: Value(line.billedQtyBase),
                unitCostMinor: Value(line.unitCostMinor),
                lineTotalMinor: Value(line.lineTotalMinor),
                qtyVarianceBase: Value(line.qtyVarianceBase),
                costVarianceMinor: Value(line.costVarianceMinor),
                syncSeq: Value(line.syncSeq),
              ),
          ]);
        }

        if (page.supplierPayments.isNotEmpty) {
          b.insertAllOnConflictUpdate(supplierPaymentsTable, [
            for (final pay in page.supplierPayments)
              SupplierPaymentsTableCompanion(
                id: Value(pay.id),
                orgId: Value(pay.orgId),
                invoiceId: Value(pay.invoiceId),
                amountMinor: Value(pay.amountMinor),
                paymentMethod: Value(pay.paymentMethod),
                referenceNo: Value(pay.referenceNo),
                paidAt: Value(pay.paidAt.toUtc()),
                notes: Value(pay.notes),
                createdBy: Value(pay.createdBy),
                syncSeq: Value(pay.syncSeq),
              ),
          ]);
        }

        // Gene - Dec, 25, 2026: remove locally cached master rows deleted on the server
        for (final tomb in page.tombstones) {
          switch (tomb.tableName) {
            case 'stock_nodes':
              b.deleteWhere(
                stockNodesTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'pos_terminals':
              b.deleteWhere(
                posTerminalsTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'products':
              b.deleteWhere(
                productsTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'product_uoms':
              b.deleteWhere(
                productUomsTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'product_barcodes':
              b.deleteWhere(
                productBarcodesTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'product_categories':
              b.deleteWhere(
                productCategoriesTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'suppliers':
              b.deleteWhere(
                suppliersTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'customers':
              b.deleteWhere(
                customersTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'promotions':
              b.deleteWhere(
                promotionsTable,
                (t) => t.orgId.equals(orgId) & t.id.equals(tomb.recordId),
              );
            case 'product_tier_prices':
              final parts = tomb.recordId.split(':');
              if (parts.length == 3) {
                b.deleteWhere(
                  productTierPricesTable,
                  (t) =>
                      t.orgId.equals(orgId) &
                      t.productId.equals(parts[0]) &
                      t.productUomId.equals(parts[1]) &
                      t.tierCode.equals(parts[2]),
                );
              }
            case 'product_bom_components':
              final parts = tomb.recordId.split(':');
              if (parts.length == 2) {
                b.deleteWhere(
                  productBomComponentsTable,
                  (t) =>
                      t.orgId.equals(orgId) &
                      t.parentProductId.equals(parts[0]) &
                      t.componentProductId.equals(parts[1]),
                );
              }
            case 'org_member_pins':
              b.deleteWhere(
                orgMemberPinsTable,
                (t) => t.orgId.equals(orgId) & t.userId.equals(tomb.recordId),
              );
          }
        }
      });

      await into(syncCursorsTable).insertOnConflictUpdate(
        SyncCursorsTableCompanion(
          orgId: Value(orgId),
          scopeKey: Value(scopeKey),
          lastSyncSeq: Value(page.nextCursor),
          updatedAt: Value(now),
        ),
      );
      // Gene - Dec, 30, 2026: cache synced maxCashierDiscountBps in AppSettingsTable without schema bump
      for (final s in page.orgSettings) {
        await db.settingsDao.setOrgMaxCashierDiscountBps(
          s.orgId,
          s.maxCashierDiscountBps,
        );
      }
    });
  }

  // Gene - Dec, 20, 2026: allow retrying or dismissing rejected outbox events from Settings
  Future<void> retryFailedEvent(String idempotencyKey) async {
    await (update(
      syncOutboxTable,
    )..where((t) => t.idempotencyKey.equals(idempotencyKey))).write(
      const SyncOutboxTableCompanion(
        status: Value('pending'),
        retryCount: Value(0),
        nextRetryAt: Value(null),
        errorMessage: Value(null),
      ),
    );
  }

  Future<void> dismissFailedEvent(String idempotencyKey) async {
    await transaction(() async {
      await (delete(
        localPendingDeltasTable,
      )..where((t) => t.idempotencyKey.equals(idempotencyKey))).go();
      await (delete(
        syncOutboxTable,
      )..where((t) => t.idempotencyKey.equals(idempotencyKey))).go();
    });
  }

  // Gene - Dec, 25, 2026: bulk retry, edit-and-retry, and acked history cleanup for Conflict Inspector
  Future<int> retryAllFailedEvents(String orgId) async {
    return (update(
      syncOutboxTable,
    )..where((t) => t.orgId.equals(orgId) & t.status.equals('failed'))).write(
      const SyncOutboxTableCompanion(
        status: Value('pending'),
        retryCount: Value(0),
        nextRetryAt: Value(null),
        errorMessage: Value(null),
      ),
    );
  }

  Future<void> updateAndRetryFailedEvent(
    String idempotencyKey, {
    required String updatedPayloadJson,
  }) async {
    await (update(
      syncOutboxTable,
    )..where((t) => t.idempotencyKey.equals(idempotencyKey))).write(
      SyncOutboxTableCompanion(
        payloadJson: Value(updatedPayloadJson),
        status: const Value('pending'),
        retryCount: const Value(0),
        nextRetryAt: const Value(null),
        errorMessage: const Value(null),
      ),
    );
  }

  Future<int> clearAckedEvents(String orgId) {
    return (delete(
      syncOutboxTable,
    )..where((t) => t.orgId.equals(orgId) & t.status.equals('acked'))).go();
  }

  // Gene - Dec, 20, 2026: clear cached rows for an org (used when starting a fresh Local Demo session)
  Future<void> clearOrgData(String orgId) async {
    await transaction(() async {
      final sales = await (select(
        localPosSalesTable,
      )..where((t) => t.orgId.equals(orgId))).get();
      if (sales.isNotEmpty) {
        final saleIds = sales.map((s) => s.id).toList();
        await (delete(
          localPosSaleLinesTable,
        )..where((t) => t.saleId.isIn(saleIds))).go();
      }
      await (delete(
        localPosSalesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      // Gene - Dec, 30, 2026: clear cached shift movements and shifts on org reset
      await (delete(
        posShiftCashMovementsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(posShiftsTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        localHeldCartsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        lotBalancesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        inventoryLotsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        purchaseOrderLinesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        purchaseOrdersTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(suppliersTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stocktakeLinesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stocktakeSessionsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        nodeReorderPoliciesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stockTransferLinesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stockTransfersTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stockDiscrepanciesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stockBalancesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        stockValuationsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        productBarcodesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        productUomsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(productsTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        productCategoriesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        orgSettingsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      // Gene - Dec, 30, 2026: clear cached CRM tables on org reset
      await (delete(
        customerCreditLedgerTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        customerLoyaltyLedgerTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        productTierPricesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(promotionsTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(customersTable)..where((t) => t.orgId.equals(orgId))).go();
      // Gene - Dec, 30, 2026: clear v10 serials, BOMs, PINs, and audit logs on org reset
      await (delete(
        inventorySerialsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        productBomComponentsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        orgMemberPinsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(auditLogsTable)..where((t) => t.orgId.equals(orgId))).go();
      // Gene - Dec, 30, 2026: clear v11 AP tables on org reset
      await (delete(
        supplierPaymentsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        supplierInvoiceLinesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        supplierInvoicesTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        posTerminalsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(stockNodesTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        localPendingDeltasTable,
      )..where((t) => t.orgId.equals(orgId))).go();
      await (delete(syncOutboxTable)..where((t) => t.orgId.equals(orgId))).go();
      await (delete(
        syncCursorsTable,
      )..where((t) => t.orgId.equals(orgId))).go();
    });
  }

  // Gene - Dec, 25, 2026: wipe all cached tenant tables on sign-out or user switch so multi-org devices never leak data
  Future<void> clearAllOrgData() async {
    await transaction(() async {
      await delete(localPosSaleLinesTable).go();
      await delete(localPosSalesTable).go();
      // Gene - Dec, 30, 2026: clear all cached shift movements and shifts on sign-out
      await delete(posShiftCashMovementsTable).go();
      await delete(posShiftsTable).go();
      await delete(localHeldCartsTable).go();
      await delete(lotBalancesTable).go();
      await delete(inventoryLotsTable).go();
      await delete(purchaseOrderLinesTable).go();
      await delete(purchaseOrdersTable).go();
      await delete(suppliersTable).go();
      await delete(stocktakeLinesTable).go();
      await delete(stocktakeSessionsTable).go();
      await delete(nodeReorderPoliciesTable).go();
      await delete(stockTransferLinesTable).go();
      await delete(stockTransfersTable).go();
      await delete(stockDiscrepanciesTable).go();
      await delete(stockBalancesTable).go();
      await delete(stockValuationsTable).go();
      await delete(productBarcodesTable).go();
      await delete(productUomsTable).go();
      await delete(productsTable).go();
      await delete(productCategoriesTable).go();
      await delete(orgSettingsTable).go();
      // Gene - Dec, 30, 2026: clear all cached CRM tables on sign-out
      await delete(customerCreditLedgerTable).go();
      await delete(customerLoyaltyLedgerTable).go();
      await delete(productTierPricesTable).go();
      await delete(promotionsTable).go();
      await delete(customersTable).go();
      // Gene - Dec, 30, 2026: clear all v10 serials, BOMs, PINs, and audit logs on sign-out
      await delete(inventorySerialsTable).go();
      await delete(productBomComponentsTable).go();
      await delete(orgMemberPinsTable).go();
      await delete(auditLogsTable).go();
      // Gene - Dec, 30, 2026: clear all v11 AP tables on sign-out
      await delete(supplierPaymentsTable).go();
      await delete(supplierInvoiceLinesTable).go();
      await delete(supplierInvoicesTable).go();
      await delete(posTerminalsTable).go();
      await delete(stockNodesTable).go();
      await delete(localPendingDeltasTable).go();
      await delete(syncOutboxTable).go();
      await delete(syncCursorsTable).go();
    });
  }
}
