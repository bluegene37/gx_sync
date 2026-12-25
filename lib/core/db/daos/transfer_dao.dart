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
          customerName: Value(sale.customerName),
          notes: Value(sale.notes),
          paymentsJson: Value(
            jsonEncode(sale.payments.map((p) => p.toRpcJson()).toList()),
          ),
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
              customerName: s.customerName,
              notes: s.notes,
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
        syncSeq: row.syncSeq,
      );
}
