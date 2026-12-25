// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'transfer_dao.dart';

// ignore_for_file: type=lint
mixin _$TransferDaoMixin on DatabaseAccessor<AppDatabase> {
  $StockTransfersTableTable get stockTransfersTable =>
      attachedDatabase.stockTransfersTable;
  $StockTransferLinesTableTable get stockTransferLinesTable =>
      attachedDatabase.stockTransferLinesTable;
  $LocalPosSalesTableTable get localPosSalesTable =>
      attachedDatabase.localPosSalesTable;
  $LocalPosSaleLinesTableTable get localPosSaleLinesTable =>
      attachedDatabase.localPosSaleLinesTable;
  $LocalHeldCartsTableTable get localHeldCartsTable =>
      attachedDatabase.localHeldCartsTable;
  TransferDaoManager get managers => TransferDaoManager(this);
}

class TransferDaoManager {
  final _$TransferDaoMixin _db;
  TransferDaoManager(this._db);
  $$StockTransfersTableTableTableManager get stockTransfersTable =>
      $$StockTransfersTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransfersTable,
      );
  $$StockTransferLinesTableTableTableManager get stockTransferLinesTable =>
      $$StockTransferLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.stockTransferLinesTable,
      );
  $$LocalPosSalesTableTableTableManager get localPosSalesTable =>
      $$LocalPosSalesTableTableTableManager(
        _db.attachedDatabase,
        _db.localPosSalesTable,
      );
  $$LocalPosSaleLinesTableTableTableManager get localPosSaleLinesTable =>
      $$LocalPosSaleLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.localPosSaleLinesTable,
      );
  $$LocalHeldCartsTableTableTableManager get localHeldCartsTable =>
      $$LocalHeldCartsTableTableTableManager(
        _db.attachedDatabase,
        _db.localHeldCartsTable,
      );
}
