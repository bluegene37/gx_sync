import 'dart:convert';

import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/transfer_tables.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosShift models for local held carts and split payment persistence
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/stock_transfer.dart';
// Gene - Dec, 30, 2026: import PosReturnLinePayload for local return persistence
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/sync_event.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/db/tables/pos_sale_tables.dart';
// import 'package:gx_sync/core/db/tables/transfer_tables.dart';
// import 'package:gx_sync/core/models/pos_sale.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';

part 'transfer_dao.g.dart';

@DriftAccessor(
  tables: [
    StockTransfersTable,
    StockTransferLinesTable,
    LocalPosSalesTable,
    LocalPosSaleLinesTable,
    LocalHeldCartsTable,
    // Gene - Dec, 30, 2026: include shift tables on TransferDao for offline shift persistence
    PosShiftsTable,
    PosShiftCashMovementsTable,
  ],
)
class TransferDao extends DatabaseAccessor<AppDatabase>
    with _$TransferDaoMixin {
  TransferDao(super.db);

  Stream<List<StockTransfer>> watchTransfers(String orgId, {String? nodeId}) {
    final query = select(stockTransfersTable)
      ..where((t) {
        final orgMatch = t.orgId.equals(orgId);
        if (nodeId == null) return orgMatch;
        return orgMatch &
            (t.fromNodeId.equals(nodeId) | t.toNodeId.equals(nodeId));
      })
      ..orderBy([(t) => OrderingTerm.desc(t.syncSeq)]);
    return query.watch().map((rows) => rows.map(_mapTransfer).toList());
  }

  Stream<List<StockTransferLine>> watchTransferLines(
    String orgId,
    String transferId,
  ) {
    final query = select(stockTransferLinesTable)
      ..where((t) => t.orgId.equals(orgId) & t.transferId.equals(transferId));
    return query.watch().map((rows) => rows.map(_mapTransferLine).toList());
  }

  // Gene - Dec, 6, 2026: one-shot line fetch avoids allocating a temporary stream for modal dialogs
  Future<List<StockTransferLine>> getTransferLines(
    String orgId,
    String transferId,
  ) async {
    final rows =
        await (select(stockTransferLinesTable)..where(
              (t) => t.orgId.equals(orgId) & t.transferId.equals(transferId),
            ))
            .get();
    return rows.map(_mapTransferLine).toList();
  }

  // Gene - Dec, 20, 2026: watch all transfer lines once per org to render cards without N+1 queries
  Stream<List<StockTransferLine>> watchAllTransferLines(String orgId) {
    final query = select(stockTransferLinesTable)
      ..where((t) => t.orgId.equals(orgId));
    return query.watch().map((rows) => rows.map(_mapTransferLine).toList());
  }

  // Gene - Dec, 20, 2026: track pendingOutboxKey and replace matching (transferId, productId) lines
  Future<void> upsertOptimisticTransfer(
    StockTransfer transfer,
    List<StockTransferLine> lines, {
    String? pendingOutboxKey,
  }) async {
    await into(stockTransfersTable).insertOnConflictUpdate(
      StockTransfersTableCompanion(
        id: Value(transfer.id),
        orgId: Value(transfer.orgId),
        transferNo: Value(transfer.transferNo),
        fromNodeId: Value(transfer.fromNodeId),
        toNodeId: Value(transfer.toNodeId),
        status: Value(transfer.status.wire),
        notes: Value(transfer.notes),
        dispatchedAt: Value(transfer.dispatchedAt),
        receivedAt: Value(transfer.receivedAt),
        syncSeq: Value(transfer.syncSeq),
        pendingOutboxKey: Value(pendingOutboxKey),
      ),
    );
    if (lines.isNotEmpty) {
      for (final line in lines) {
        await (delete(stockTransferLinesTable)..where(
              (t) =>
                  t.transferId.equals(line.transferId) &
                  t.productId.equals(line.productId) &
                  t.id.isNotValue(line.id),
            ))
            .go();
      }
      await batch((b) {
        b.insertAllOnConflictUpdate(stockTransferLinesTable, [
          for (final line in lines)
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
      });
    }
  }

  // Gene - Dec, 20, 2026: mark local transfer received/cancelled/rolled back cleanly for offline safety
  Future<void> markOptimisticTransferReceived({
    required String orgId,
    required String transferId,
    required String outboxKey,
    required TransferStatus optimisticStatus,
    required List<({String productId, int receivedBase, int damagedBase})>
    lines,
    DateTime? receivedAt,
  }) async {
    await (update(
      stockTransfersTable,
    )..where((t) => t.orgId.equals(orgId) & t.id.equals(transferId))).write(
      StockTransfersTableCompanion(
        status: Value(optimisticStatus.wire),
        receivedAt: Value((receivedAt ?? DateTime.now()).toUtc()),
        pendingOutboxKey: Value(outboxKey),
      ),
    );
    for (final line in lines) {
      await (update(stockTransferLinesTable)..where(
            (t) =>
                t.orgId.equals(orgId) &
                t.transferId.equals(transferId) &
                t.productId.equals(line.productId),
          ))
          .write(
            StockTransferLinesTableCompanion(
              receivedBase: Value(line.receivedBase),
              damagedBase: Value(line.damagedBase),
            ),
          );
    }
  }

  Future<void> markOptimisticTransferCancelled({
    required String orgId,
    required String transferId,
    required String outboxKey,
    String? reason,
  }) async {
    await (update(
      stockTransfersTable,
    )..where((t) => t.orgId.equals(orgId) & t.id.equals(transferId))).write(
      StockTransfersTableCompanion(
        status: Value(TransferStatus.cancelled.wire),
        notes: reason != null ? Value(reason) : const Value.absent(),
        pendingOutboxKey: Value(outboxKey),
      ),
    );
  }

  // Gene - Dec, 23, 2026: rollback transfer status and line counts per rejected event type
  Future<void> rollbackOptimisticTransfer(
    String outboxKey, {
    String? eventType,
  }) async {
    final matching = await (select(
      stockTransfersTable,
    )..where((t) => t.pendingOutboxKey.equals(outboxKey))).get();
    for (final row in matching) {
      if (row.syncSeq == 0) {
        await (delete(
          stockTransferLinesTable,
        )..where((t) => t.transferId.equals(row.id))).go();
        await (delete(
          stockTransfersTable,
        )..where((t) => t.id.equals(row.id))).go();
      } else if (eventType == 'transfer_cancel' ||
          eventType == 'transfer_dispatch') {
        // Gene - Dec, 25, 2026: keep dispatched status if a cancel failed on an already-dispatched transfer
        final restoreStatus =
            (eventType == 'transfer_cancel' && row.dispatchedAt != null)
            ? TransferStatus.dispatched
            : TransferStatus.requested;
        await (update(
          stockTransfersTable,
        )..where((t) => t.id.equals(row.id))).write(
          StockTransfersTableCompanion(
            status: Value(restoreStatus.wire),
            dispatchedAt: restoreStatus == TransferStatus.dispatched
                ? Value(row.dispatchedAt)
                : const Value(null),
            pendingOutboxKey: const Value(null),
          ),
        );
        if (eventType == 'transfer_dispatch') {
          await (update(
            stockTransferLinesTable,
          )..where((t) => t.transferId.equals(row.id))).write(
            const StockTransferLinesTableCompanion(dispatchedBase: Value(0)),
          );
        }
        // await (update(
        //   stockTransfersTable,
        // )..where((t) => t.id.equals(row.id))).write(
        //   StockTransfersTableCompanion(
        //     status: Value(TransferStatus.requested.wire),
        //     dispatchedAt: const Value(null),
        //     pendingOutboxKey: const Value(null),
        //   ),
        // );
        // if (eventType == 'transfer_dispatch') {
        //   await (update(
        //     stockTransferLinesTable,
        //   )..where((t) => t.transferId.equals(row.id))).write(
        //     const StockTransferLinesTableCompanion(dispatchedBase: Value(0)),
        //   );
        // }
      } else {
        await (update(
          stockTransfersTable,
        )..where((t) => t.id.equals(row.id))).write(
          StockTransfersTableCompanion(
            status: Value(TransferStatus.dispatched.wire),
            receivedAt: const Value(null),
            pendingOutboxKey: const Value(null),
          ),
        );
        await (update(
          stockTransferLinesTable,
        )..where((t) => t.transferId.equals(row.id))).write(
          const StockTransferLinesTableCompanion(
            receivedBase: Value(0),
            damagedBase: Value(0),
          ),
        );
      }
    }
  }
  // Future<void> rollbackOptimisticTransfer(String outboxKey) async {
  //   final matching = await (select(stockTransfersTable)
  //         ..where((t) => t.pendingOutboxKey.equals(outboxKey)))
  //       .get();
  //   for (final row in matching) {
  //     if (row.syncSeq == 0) {
  //       await (delete(stockTransferLinesTable)
  //             ..where((t) => t.transferId.equals(row.id)))
  //           .go();
  //       await (delete(stockTransfersTable)..where((t) => t.id.equals(row.id)))
  //           .go();
  //     } else {
  //       await (update(stockTransfersTable)..where((t) => t.id.equals(row.id)))
  //           .write(
  //         StockTransfersTableCompanion(
  //           status: Value(TransferStatus.dispatched.wire),
  //           receivedAt: const Value(null),
  //           pendingOutboxKey: const Value(null),
  //         ),
  //       );
  //     }
  //   }
  // }

  // Future<void> upsertOptimisticTransfer(
  //   StockTransfer transfer,
  //   List<StockTransferLine> lines,
  // ) async {
  //   await into(stockTransfersTable).insertOnConflictUpdate(
  //     StockTransfersTableCompanion(
  //       id: Value(transfer.id),
  //       orgId: Value(transfer.orgId),
  //       transferNo: Value(transfer.transferNo),
  //       fromNodeId: Value(transfer.fromNodeId),
  //       toNodeId: Value(transfer.toNodeId),
  //       status: Value(transfer.status.wire),
  //       notes: Value(transfer.notes),
  //       dispatchedAt: Value(transfer.dispatchedAt),
  //       receivedAt: Value(transfer.receivedAt),
  //       syncSeq: Value(transfer.syncSeq),
  //     ),
  //   );
  //   if (lines.isNotEmpty) {
  //     await batch((b) {
  //       b.insertAllOnConflictUpdate(
  //         stockTransferLinesTable,
  //         [
  //           for (final line in lines)
  //             StockTransferLinesTableCompanion(
  //               id: Value(line.id),
  //               orgId: Value(line.orgId),
  //               transferId: Value(line.transferId),
  //               productId: Value(line.productId),
  //               inputUomId: Value(line.inputUomId),
  //               requestedBase: Value(line.requestedBase),
  //               dispatchedBase: Value(line.dispatchedBase),
  //               receivedBase: Value(line.receivedBase),
  //               damagedBase: Value(line.damagedBase),
  //               syncSeq: Value(line.syncSeq),
  //             ),
  //         ],
  //       );
  //     });
  //   }
  // }

  // Gene - Dec, 25, 2026: wrap header and line inserts in one transaction so watchers never see 0-line sales
  Future<void> saveLocalPosSale(PosSale sale) async {
    await transaction(() async {
      await into(localPosSalesTable).insertOnConflictUpdate(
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
          soldAt: Value(sale.soldAt),
          shiftId: Value(sale.shiftId),
          subtotalMinor: Value(sale.subtotalMinor),
          discountMinor: Value(sale.discountMinor),
          taxMinor: Value(sale.taxMinor),
          taxInclusive: Value(sale.taxInclusive),
          tenderedMinor: Value(sale.tenderedMinor),
          changeMinor: Value(sale.changeMinor),
          // Gene - Dec, 30, 2026: persist customerId, promoCode, and loyalty points in Drift
          customerId: Value(sale.customerId),
          customerName: Value(sale.customerName),
          promoCode: Value(sale.promoCode),
          loyaltyPointsEarned: Value(sale.loyaltyPointsEarned),
          loyaltyPointsRedeemed: Value(sale.loyaltyPointsRedeemed),
          authorizerUserId: Value(sale.authorizerUserId),
          notes: Value(sale.notes),
          paymentsJson: Value(
            jsonEncode(sale.payments.map((p) => p.toRpcJson()).toList()),
          ),
          // Gene - Dec, 30, 2026: persist void metadata and line returnedBase in Drift
          voidReason: Value(sale.voidReason),
          voidedAt: Value(sale.voidedAt),
        ),
      );
      await (delete(
        localPosSaleLinesTable,
      )..where((t) => t.saleId.equals(sale.id))).go();
      await batch((b) {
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
      });
    });
  }
  // Future<void> saveLocalPosSale(PosSale sale) async {
  //   await into(localPosSalesTable).insertOnConflictUpdate(
  //     LocalPosSalesTableCompanion(
  //       id: Value(sale.id),
  //       orgId: Value(sale.orgId),
  //       posTerminalId: Value(sale.posTerminalId),
  //       locationNodeId: Value(sale.locationNodeId),
  //       stockNodeId: Value(sale.stockNodeId),
  //       receiptNo: Value(sale.receiptNo),
  //       totalMinor: Value(sale.totalMinor),
  //       status: Value(sale.status.wire),
  //       idempotencyKey: Value(sale.idempotencyKey),
  //       soldAt: Value(sale.soldAt),
  //     ),
  //   );
  //   await (delete(
  //     localPosSaleLinesTable,
  //   )..where((t) => t.saleId.equals(sale.id))).go();
  //   await batch((b) {
  //     b.insertAll(localPosSaleLinesTable, [
  //       for (final line in sale.lines)
  //         LocalPosSaleLinesTableCompanion.insert(
  //           saleId: sale.id,
  //           productId: line.productId,
  //           productUomId: Value(line.productUomId),
  //           inputQty: line.inputQty,
  //           qtyBase: line.qtyBase,
  //           unitPriceMinor: line.unitPriceMinor,
  //           lineTotalMinor: line.lineTotalMinor,
  //         ),
  //     ]);
  //   });
  // }

  Stream<List<LocalPosSaleRow>> watchLocalSales(
    String orgId, {
    String? posTerminalId,
  }) {
    final query = select(localPosSalesTable)
      ..where((t) {
        final orgMatch = t.orgId.equals(orgId);
        if (posTerminalId == null) return orgMatch;
        return orgMatch & t.posTerminalId.equals(posTerminalId);
      })
      ..orderBy([(t) => OrderingTerm.desc(t.soldAt)]);
    return query.watch();
  }

  // Gene - Dec, 25, 2026: join local_pos_sale_lines in the watched query so line inserts always trigger updates
  Stream<List<PosSale>> watchLocalPosSalesWithLines(
    String orgId, {
    String? posTerminalId,
  }) {
    final query =
        select(localPosSalesTable).join([
            leftOuterJoin(
              localPosSaleLinesTable,
              localPosSaleLinesTable.saleId.equalsExp(localPosSalesTable.id),
            ),
          ])
          ..where(
            posTerminalId == null
                ? localPosSalesTable.orgId.equals(orgId)
                : localPosSalesTable.orgId.equals(orgId) &
                      localPosSalesTable.posTerminalId.equals(posTerminalId),
          )
          ..orderBy([
            OrderingTerm.desc(localPosSalesTable.soldAt),
            // Gene - Dec, 30, 2026: break 1-second SQLite timestamp ties using monotonic UUIDv7 id
            OrderingTerm.desc(localPosSalesTable.id),
            OrderingTerm.asc(localPosSaleLinesTable.id),
          ]);

    return query.watch().map((rows) {
      if (rows.isEmpty) return const <PosSale>[];
      final salesOrder = <String>[];
      final salesById = <String, LocalPosSaleRow>{};
      final linesBySale = <String, List<PosSaleLine>>{};

      for (final row in rows) {
        final sale = row.readTable(localPosSalesTable);
        if (!salesById.containsKey(sale.id)) {
          salesOrder.add(sale.id);
          salesById[sale.id] = sale;
        }
        final line = row.readTableOrNull(localPosSaleLinesTable);
        if (line != null) {
          linesBySale
              .putIfAbsent(sale.id, () => [])
              .add(
                PosSaleLine(
                  productId: line.productId,
                  productUomId: line.productUomId,
                  inputQty: line.inputQty,
                  qtyBase: line.qtyBase,
                  unitPriceMinor: line.unitPriceMinor,
                  lineTotalMinor: line.lineTotalMinor,
                  discountMinor: line.discountMinor,
                  taxMinor: line.taxMinor,
                  unitCostMinor: line.unitCostMinor,
                  // Gene - Dec, 30, 2026: hydrate returnedBase and serialNos from Drift
                  returnedBase: line.returnedBase,
                  serialNos: parseSerialNosJson(line.serialNosJson),
                ),
              );
        }
      }

      return [
        for (final id in salesOrder)
          () {
            final s = salesById[id]!;
            final payments = <PosSalePayment>[];
            try {
              final raw = jsonDecode(s.paymentsJson);
              if (raw is List) {
                for (final item in raw) {
                  if (item is Map) {
                    payments.add(
                      PosSalePayment.fromJson(Map<String, dynamic>.from(item)),
                    );
                  }
                }
              }
            } catch (_) {}
            return PosSale(
              id: s.id,
              orgId: s.orgId,
              posTerminalId: s.posTerminalId,
              locationNodeId: s.locationNodeId,
              stockNodeId: s.stockNodeId,
              receiptNo: s.receiptNo,
              totalMinor: s.totalMinor,
              status: PosSaleStatus.values.firstWhere(
                (v) => v.wire == s.status,
                orElse: () => PosSaleStatus.completed,
              ),
              idempotencyKey: s.idempotencyKey,
              soldAt: s.soldAt,
              lines: linesBySale[s.id] ?? const [],
              shiftId: s.shiftId,
              subtotalMinor: s.subtotalMinor,
              discountMinor: s.discountMinor,
              taxMinor: s.taxMinor,
              taxInclusive: s.taxInclusive,
              tenderedMinor: s.tenderedMinor,
              changeMinor: s.changeMinor,
              customerId: s.customerId,
              customerName: s.customerName,
              promoCode: s.promoCode,
              loyaltyPointsEarned: s.loyaltyPointsEarned,
              loyaltyPointsRedeemed: s.loyaltyPointsRedeemed,
              authorizerUserId: s.authorizerUserId,
              notes: s.notes,
              // Gene - Dec, 30, 2026: hydrate void metadata on local POS sales
              voidReason: s.voidReason,
              voidedAt: s.voidedAt,
              payments: payments,
            );
          }(),
      ];
    });
  }

  // Gene - Dec, 25, 2026: offline parked / held POS carts persistence
  Stream<List<HeldCartSummary>> watchHeldCarts(
    String orgId, {
    String? posTerminalId,
  }) {
    final query = select(localHeldCartsTable)
      ..where((t) {
        final orgMatch = t.orgId.equals(orgId);
        if (posTerminalId == null) return orgMatch;
        return orgMatch & t.posTerminalId.equals(posTerminalId);
      })
      ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (r) => HeldCartSummary(
              id: r.id,
              orgId: r.orgId,
              posTerminalId: r.posTerminalId,
              label: r.label,
              itemCount: r.itemCount,
              totalMinor: r.totalMinor,
              payloadJson: r.payloadJson,
              savedAt: r.savedAt,
            ),
          )
          .toList(),
    );
  }

  Future<void> saveHeldCart(HeldCartSummary cart) async {
    await into(localHeldCartsTable).insertOnConflictUpdate(
      LocalHeldCartsTableCompanion(
        id: Value(cart.id),
        orgId: Value(cart.orgId),
        posTerminalId: Value(cart.posTerminalId),
        label: Value(cart.label),
        itemCount: Value(cart.itemCount),
        totalMinor: Value(cart.totalMinor),
        payloadJson: Value(cart.payloadJson),
        savedAt: Value(cart.savedAt),
      ),
    );
  }

  Future<void> deleteHeldCart(String id) async {
    await (delete(localHeldCartsTable)..where((t) => t.id.equals(id))).go();
  }
  // // Gene - Dec, 20, 2026: watch local POS sales together with their lines for Phase 3 receipts screen
  // Stream<List<PosSale>> watchLocalPosSalesWithLines(
  //   String orgId, {
  //   String? posTerminalId,
  // }) {
  //   final query = select(localPosSalesTable)
  //     ..where((t) {
  //       final orgMatch = t.orgId.equals(orgId);
  //       if (posTerminalId == null) return orgMatch;
  //       return orgMatch & t.posTerminalId.equals(posTerminalId);
  //     })
  //     ..orderBy([(t) => OrderingTerm.desc(t.soldAt)]);
  //   return query.watch().asyncMap((sales) async { ... });
  // }

  Future<void> markLocalSaleStatus(String idempotencyKey, String status) async {
    await (update(localPosSalesTable)
          ..where((t) => t.idempotencyKey.equals(idempotencyKey)))
        .write(LocalPosSalesTableCompanion(status: Value(status)));
  }

  // Gene - Dec, 23, 2026: flip a previously voided local sale back to completed after retry ack
  Future<void> restoreVoidedLocalSale(String idempotencyKey) async {
    await (update(localPosSalesTable)..where(
          (t) =>
              t.idempotencyKey.equals(idempotencyKey) &
              t.status.equals('voided'),
        ))
        .write(
          LocalPosSalesTableCompanion(
            status: Value(PosSaleStatus.completed.wire),
          ),
        );
  }

  Future<void> markLocalSaleRefunded(String saleId) async {
    await (update(localPosSalesTable)..where((t) => t.id.equals(saleId))).write(
      LocalPosSalesTableCompanion(status: Value(PosSaleStatus.refunded.wire)),
    );
  }

  // Gene - Dec, 25, 2026: revert a local sale back to completed when an offline pos_return is rejected
  Future<void> restoreRefundedLocalSale(String saleId) async {
    await (update(localPosSalesTable)..where(
          (t) =>
              t.id.equals(saleId) &
              t.status.equals(PosSaleStatus.refunded.wire),
        ))
        .write(
          LocalPosSalesTableCompanion(
            status: Value(PosSaleStatus.completed.wire),
          ),
        );
  }

  // Gene - Dec, 30, 2026: local POS sale return, void, and shift persistence helpers
  Future<PosSale?> getLocalPosSale(String orgId, String saleId) async {
    final saleRow =
        await (select(localPosSalesTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(saleId)))
            .getSingleOrNull();
    if (saleRow == null) return null;
    final lineRows =
        await (select(localPosSaleLinesTable)
              ..where((t) => t.saleId.equals(saleId))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    final payments = <PosSalePayment>[];
    try {
      final raw = jsonDecode(saleRow.paymentsJson);
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            payments.add(
              PosSalePayment.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
    } catch (_) {}
    return PosSale(
      id: saleRow.id,
      orgId: saleRow.orgId,
      posTerminalId: saleRow.posTerminalId,
      locationNodeId: saleRow.locationNodeId,
      stockNodeId: saleRow.stockNodeId,
      receiptNo: saleRow.receiptNo,
      totalMinor: saleRow.totalMinor,
      status: PosSaleStatus.values.firstWhere(
        (v) => v.wire == saleRow.status,
        orElse: () => PosSaleStatus.completed,
      ),
      idempotencyKey: saleRow.idempotencyKey,
      soldAt: saleRow.soldAt,
      shiftId: saleRow.shiftId,
      subtotalMinor: saleRow.subtotalMinor,
      discountMinor: saleRow.discountMinor,
      taxMinor: saleRow.taxMinor,
      taxInclusive: saleRow.taxInclusive,
      tenderedMinor: saleRow.tenderedMinor,
      changeMinor: saleRow.changeMinor,
      customerId: saleRow.customerId,
      customerName: saleRow.customerName,
      promoCode: saleRow.promoCode,
      loyaltyPointsEarned: saleRow.loyaltyPointsEarned,
      loyaltyPointsRedeemed: saleRow.loyaltyPointsRedeemed,
      authorizerUserId: saleRow.authorizerUserId,
      notes: saleRow.notes,
      voidReason: saleRow.voidReason,
      voidedAt: saleRow.voidedAt,
      payments: payments,
      lines: [
        for (final l in lineRows)
          PosSaleLine(
            productId: l.productId,
            productUomId: l.productUomId,
            inputQty: l.inputQty,
            qtyBase: l.qtyBase,
            unitPriceMinor: l.unitPriceMinor,
            lineTotalMinor: l.lineTotalMinor,
            discountMinor: l.discountMinor,
            taxMinor: l.taxMinor,
            unitCostMinor: l.unitCostMinor,
            returnedBase: l.returnedBase,
            serialNos: parseSerialNosJson(l.serialNosJson),
          ),
      ],
    );
  }

  Future<void> applyLocalPosReturn({
    required String orgId,
    required String saleId,
    required List<PosReturnLinePayload> lines,
  }) async {
    await transaction(() async {
      final saleRow =
          await (select(localPosSalesTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(saleId)))
              .getSingleOrNull();
      if (saleRow == null) return;

      final saleLines =
          await (select(localPosSaleLinesTable)
                ..where((t) => t.saleId.equals(saleId))
                ..orderBy([(t) => OrderingTerm.asc(t.id)]))
              .get();

      final mutableReturned = <int, int>{
        for (final l in saleLines) l.id: l.returnedBase,
      };

      for (final req in lines) {
        var remainingToAllocate = req.qtyBase;
        for (final sl in saleLines) {
          if (sl.productId != req.productId) continue;
          final currentReturned = mutableReturned[sl.id] ?? 0;
          final available = sl.qtyBase - currentReturned;
          if (available <= 0) continue;
          final take = remainingToAllocate < available
              ? remainingToAllocate
              : available;
          mutableReturned[sl.id] = currentReturned + take;
          remainingToAllocate -= take;
          if (remainingToAllocate <= 0) break;
        }
        if (remainingToAllocate > 0) {
          throw StateError(
            'RETURN_EXCEEDS_SOLD: return exceeds remaining returnable qty for ${req.productId}',
          );
        }
      }

      for (final sl in saleLines) {
        final nextVal = mutableReturned[sl.id] ?? sl.returnedBase;
        if (nextVal != sl.returnedBase) {
          await (update(
            localPosSaleLinesTable,
          )..where((t) => t.id.equals(sl.id))).write(
            LocalPosSaleLinesTableCompanion(returnedBase: Value(nextVal)),
          );
        }
      }

      final totalSold = saleLines.fold<int>(0, (s, l) => s + l.qtyBase);
      final totalReturned = mutableReturned.values.fold<int>(
        0,
        (s, v) => s + v,
      );
      final nextStatus = (totalSold > 0 && totalReturned >= totalSold)
          ? PosSaleStatus.refunded.wire
          : PosSaleStatus.partiallyRefunded.wire;

      await (update(localPosSalesTable)
            ..where((t) => t.orgId.equals(orgId) & t.id.equals(saleId)))
          .write(LocalPosSalesTableCompanion(status: Value(nextStatus)));
    });
  }

  Future<void> rollbackLocalPosReturn({
    required String orgId,
    required String saleId,
    required List<({String productId, int qtyBase})> lines,
  }) async {
    await transaction(() async {
      final saleLines =
          await (select(localPosSaleLinesTable)
                ..where((t) => t.saleId.equals(saleId))
                ..orderBy([(t) => OrderingTerm.desc(t.id)]))
              .get();
      if (saleLines.isEmpty) {
        await restoreRefundedLocalSale(saleId);
        return;
      }

      final mutableReturned = <int, int>{
        for (final l in saleLines) l.id: l.returnedBase,
      };
      for (final req in lines) {
        var toRevert = req.qtyBase;
        for (final sl in saleLines) {
          if (sl.productId != req.productId) continue;
          final currentReturned = mutableReturned[sl.id] ?? 0;
          if (currentReturned <= 0) continue;
          final drop = toRevert < currentReturned ? toRevert : currentReturned;
          mutableReturned[sl.id] = currentReturned - drop;
          toRevert -= drop;
          if (toRevert <= 0) break;
        }
      }
      for (final sl in saleLines) {
        final nextVal = mutableReturned[sl.id] ?? sl.returnedBase;
        if (nextVal != sl.returnedBase) {
          await (update(
            localPosSaleLinesTable,
          )..where((t) => t.id.equals(sl.id))).write(
            LocalPosSaleLinesTableCompanion(returnedBase: Value(nextVal)),
          );
        }
      }
      final totalReturned = mutableReturned.values.fold<int>(
        0,
        (s, v) => s + v,
      );
      final nextStatus = totalReturned > 0
          ? PosSaleStatus.partiallyRefunded.wire
          : PosSaleStatus.completed.wire;
      await (update(localPosSalesTable)
            ..where((t) => t.orgId.equals(orgId) & t.id.equals(saleId)))
          .write(LocalPosSalesTableCompanion(status: Value(nextStatus)));
    });
  }

  Future<void> markLocalSaleVoided({
    required String orgId,
    required String saleId,
    required String reason,
    required DateTime voidedAt,
  }) async {
    await (update(
      localPosSalesTable,
    )..where((t) => t.orgId.equals(orgId) & t.id.equals(saleId))).write(
      LocalPosSalesTableCompanion(
        status: Value(PosSaleStatus.voided.wire),
        voidReason: Value(reason.trim().isEmpty ? null : reason.trim()),
        voidedAt: Value(voidedAt.toUtc()),
      ),
    );
  }

  Future<void> rollbackLocalPosVoid(String orgId, String saleId) async {
    await (update(localPosSalesTable)..where(
          (t) =>
              t.orgId.equals(orgId) &
              t.id.equals(saleId) &
              t.status.equals(PosSaleStatus.voided.wire),
        ))
        .write(
          LocalPosSalesTableCompanion(
            status: Value(PosSaleStatus.completed.wire),
            voidReason: const Value(null),
            voidedAt: const Value(null),
          ),
        );
  }

  Future<void> saveLocalShift(PosShift shift) async {
    await transaction(() async {
      await into(posShiftsTable).insertOnConflictUpdate(
        PosShiftsTableCompanion(
          id: Value(shift.id),
          orgId: Value(shift.orgId),
          posTerminalId: Value(shift.posTerminalId),
          cashierUserId: Value(shift.cashierUserId),
          status: Value(shift.status.wire),
          openingFloatMinor: Value(shift.openingFloatMinor),
          expectedCashMinor: Value(shift.expectedCashMinor),
          countedCashMinor: Value(shift.countedCashMinor),
          cashVarianceMinor: Value(shift.cashVarianceMinor),
          openedAt: Value(shift.openedAt.toUtc()),
          closedAt: Value(shift.closedAt?.toUtc()),
          notes: Value(shift.notes),
          syncSeq: Value(shift.syncSeq),
        ),
      );
      if (shift.cashMovements.isNotEmpty) {
        await batch((b) {
          b.insertAllOnConflictUpdate(posShiftCashMovementsTable, [
            for (final m in shift.cashMovements)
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
        });
      }
    });
  }

  Future<void> recordLocalCashMovement(PosShiftCashMovement move) async {
    await transaction(() async {
      await into(posShiftCashMovementsTable).insertOnConflictUpdate(
        PosShiftCashMovementsTableCompanion(
          id: Value(move.id),
          orgId: Value(move.orgId),
          shiftId: Value(move.shiftId),
          movementType: Value(move.movementType.wire),
          amountMinor: Value(move.amountMinor),
          reason: Value(move.reason),
          occurredAt: Value(move.occurredAt.toUtc()),
          syncSeq: Value(move.syncSeq),
        ),
      );
      await adjustOpenShiftExpectedCash(
        move.orgId,
        move.shiftId,
        move.signedCashDeltaMinor,
      );
    });
  }

  Future<void> adjustOpenShiftExpectedCash(
    String orgId,
    String shiftId,
    int deltaMinor,
  ) async {
    if (deltaMinor == 0) return;
    final row =
        await (select(posShiftsTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.id.equals(shiftId) &
                  t.status.equals('open'),
            ))
            .getSingleOrNull();
    if (row == null) return;
    await (update(
      posShiftsTable,
    )..where((t) => t.orgId.equals(orgId) & t.id.equals(shiftId))).write(
      PosShiftsTableCompanion(
        expectedCashMinor: Value(row.expectedCashMinor + deltaMinor),
      ),
    );
  }

  Future<PosShift?> closeLocalShift({
    required String orgId,
    required String shiftId,
    required int countedCashMinor,
    String notes = '',
    DateTime? closedAt,
  }) async {
    return transaction(() async {
      final row =
          await (select(posShiftsTable)..where(
                (t) =>
                    t.orgId.equals(orgId) &
                    t.id.equals(shiftId) &
                    t.status.equals('open'),
              ))
              .getSingleOrNull();
      if (row == null) return null;
      final variance = countedCashMinor - row.expectedCashMinor;
      final nextNotes = notes.trim().isNotEmpty ? notes.trim() : row.notes;
      final when = (closedAt ?? DateTime.now()).toUtc();
      await (update(
        posShiftsTable,
      )..where((t) => t.orgId.equals(orgId) & t.id.equals(shiftId))).write(
        PosShiftsTableCompanion(
          status: Value(PosShiftStatus.closed.wire),
          countedCashMinor: Value(countedCashMinor),
          cashVarianceMinor: Value(variance),
          closedAt: Value(when),
          notes: Value(nextNotes),
        ),
      );
      return getShiftById(orgId, shiftId);
    });
  }

  Future<PosShift?> getShiftById(String orgId, String shiftId) async {
    final row =
        await (select(posShiftsTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(shiftId)))
            .getSingleOrNull();
    if (row == null) return null;
    final moves =
        await (select(posShiftCashMovementsTable)
              ..where((t) => t.orgId.equals(orgId) & t.shiftId.equals(shiftId))
              ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
            .get();
    return _mapShift(row, moves);
  }

  Future<PosShift?> getOpenShift(String orgId, String terminalId) async {
    final row =
        await (select(posShiftsTable)
              ..where(
                (t) =>
                    t.orgId.equals(orgId) &
                    t.posTerminalId.equals(terminalId) &
                    t.status.equals('open'),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;
    final moves =
        await (select(posShiftCashMovementsTable)
              ..where((t) => t.orgId.equals(orgId) & t.shiftId.equals(row.id))
              ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
            .get();
    return _mapShift(row, moves);
  }

  Stream<PosShift?> watchOpenShift(String orgId, String terminalId) {
    final query =
        select(posShiftsTable).join([
            leftOuterJoin(
              posShiftCashMovementsTable,
              posShiftCashMovementsTable.shiftId.equalsExp(posShiftsTable.id),
            ),
          ])
          ..where(
            posShiftsTable.orgId.equals(orgId) &
                posShiftsTable.posTerminalId.equals(terminalId) &
                posShiftsTable.status.equals('open'),
          )
          ..orderBy([
            OrderingTerm.desc(posShiftsTable.openedAt),
            OrderingTerm.asc(posShiftCashMovementsTable.occurredAt),
          ]);
    return query.watch().map((rows) {
      if (rows.isEmpty) return null;
      final shift = rows.first.readTable(posShiftsTable);
      final moves = <PosShiftCashMovementRow>[];
      for (final r in rows) {
        final s = r.readTable(posShiftsTable);
        if (s.id != shift.id) continue;
        final m = r.readTableOrNull(posShiftCashMovementsTable);
        if (m != null) moves.add(m);
      }
      return _mapShift(shift, moves);
    });
  }

  Future<List<PosShift>> listLocalShifts(
    String orgId, {
    String? terminalId,
    int limit = 30,
  }) async {
    final query = select(posShiftsTable)
      ..where((t) {
        final orgMatch = t.orgId.equals(orgId);
        if (terminalId == null) return orgMatch;
        return orgMatch & t.posTerminalId.equals(terminalId);
      })
      ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
      ..limit(limit);
    final rows = await query.get();
    if (rows.isEmpty) return const [];
    final shiftIds = rows.map((r) => r.id).toList();
    final moves =
        await (select(posShiftCashMovementsTable)
              ..where((t) => t.orgId.equals(orgId) & t.shiftId.isIn(shiftIds))
              ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
            .get();
    final movesByShift = <String, List<PosShiftCashMovementRow>>{};
    for (final m in moves) {
      movesByShift.putIfAbsent(m.shiftId, () => []).add(m);
    }
    return [
      for (final r in rows)
        _mapShift(r, movesByShift[r.id] ?? const <PosShiftCashMovementRow>[]),
    ];
  }

  PosShift _mapShift(PosShiftRow row, List<PosShiftCashMovementRow> moveRows) =>
      PosShift(
        id: row.id,
        orgId: row.orgId,
        posTerminalId: row.posTerminalId,
        cashierUserId: row.cashierUserId,
        status: PosShiftStatus.fromWire(row.status),
        openingFloatMinor: row.openingFloatMinor,
        expectedCashMinor: row.expectedCashMinor,
        countedCashMinor: row.countedCashMinor,
        cashVarianceMinor: row.cashVarianceMinor,
        openedAt: row.openedAt,
        closedAt: row.closedAt,
        notes: row.notes,
        syncSeq: row.syncSeq,
        cashMovements: [
          for (final m in moveRows)
            PosShiftCashMovement(
              id: m.id,
              orgId: m.orgId,
              shiftId: m.shiftId,
              movementType: CashMovementType.fromWire(m.movementType),
              amountMinor: m.amountMinor,
              reason: m.reason,
              occurredAt: m.occurredAt,
              syncSeq: m.syncSeq,
            ),
        ],
      );

  StockTransfer _mapTransfer(StockTransferRow row) => StockTransfer(
    id: row.id,
    orgId: row.orgId,
    transferNo: row.transferNo,
    fromNodeId: row.fromNodeId,
    toNodeId: row.toNodeId,
    status: TransferStatus.fromWire(row.status),
    notes: row.notes,
    dispatchedAt: row.dispatchedAt,
    receivedAt: row.receivedAt,
    syncSeq: row.syncSeq,
  );

  StockTransferLine _mapTransferLine(StockTransferLineRow row) =>
      StockTransferLine(
        id: row.id,
        orgId: row.orgId,
        transferId: row.transferId,
        productId: row.productId,
        inputUomId: row.inputUomId,
        requestedBase: row.requestedBase,
        dispatchedBase: row.dispatchedBase,
        receivedBase: row.receivedBase,
        damagedBase: row.damagedBase,
        serialNos: parseSerialNosJson(row.serialNosJson),
        syncSeq: row.syncSeq,
      );
}
