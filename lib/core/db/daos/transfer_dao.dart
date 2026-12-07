import 'package:drift/drift.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/pos_sale_tables.dart';
import 'package:genexync/core/db/tables/transfer_tables.dart';
import 'package:genexync/core/models/pos_sale.dart';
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
      ..where(
        (t) => t.orgId.equals(orgId) & t.transferId.equals(transferId),
      );
    return query.watch().map((rows) => rows.map(_mapTransferLine).toList());
  }

  // Gene - Dec, 6, 2026: one-shot line fetch avoids allocating a temporary stream for modal dialogs
  Future<List<StockTransferLine>> getTransferLines(
    String orgId,
    String transferId,
  ) async {
    final rows = await (select(stockTransferLinesTable)
          ..where(
            (t) => t.orgId.equals(orgId) & t.transferId.equals(transferId),
          ))
        .get();
    return rows.map(_mapTransferLine).toList();
  }

  Future<void> upsertOptimisticTransfer(
    StockTransfer transfer,
    List<StockTransferLine> lines,
  ) async {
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
      ),
    );
    if (lines.isNotEmpty) {
      await batch((b) {
        b.insertAllOnConflictUpdate(
          stockTransferLinesTable,
          [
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
          ],
        );
      });
    }
  }

  Future<void> saveLocalPosSale(PosSale sale) async {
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
      ),
    );
    await batch((b) {
      b.insertAll(
        localPosSaleLinesTable,
        [
          for (final line in sale.lines)
            LocalPosSaleLinesTableCompanion.insert(
              saleId: sale.id,
              productId: line.productId,
              productUomId: Value(line.productUomId),
              inputQty: line.inputQty,
              qtyBase: line.qtyBase,
              unitPriceMinor: line.unitPriceMinor,
              lineTotalMinor: line.lineTotalMinor,
            ),
        ],
      );
    });
  }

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
