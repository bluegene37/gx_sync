import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:signals_flutter/signals_flutter.dart';
// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';

class TransferStore {
  TransferStore({
    required this._db,
    required this._orgId,
  }) {
    transfers = signal<List<StockTransfer>>(const []);
    // Gene - Dec, 20, 2026: watch all transfer lines once to display lines directly on transfer cards
    allLines = signal<List<StockTransferLine>>(const []);
    statusFilter = signal<TransferStatus?>(null);

    filteredTransfers = computed(() {
      final filter = statusFilter.value;
      if (filter == null) return transfers.value;
      return transfers.value.where((t) => t.status == filter).toList();
    });

    linesByTransferId = computed(() {
      final map = <String, List<StockTransferLine>>{};
      for (final line in allLines.value) {
        map.putIfAbsent(line.transferId, () => []).add(line);
      }
      return map;
    });

    inTransitCount = computed(
      () => transfers.value
          .where((t) => t.status == TransferStatus.dispatched)
          .length,
    );

    _sub = _db.transferDao.watchTransfers(_orgId).listen((list) {
      transfers.value = list;
    });
    _linesSub = _db.transferDao.watchAllTransferLines(_orgId).listen((list) {
      allLines.value = list;
    });
  }

  final AppDatabase _db;
  final String _orgId;

  late final Signal<List<StockTransfer>> transfers;
  late final Signal<List<StockTransferLine>> allLines;
  late final Signal<TransferStatus?> statusFilter;
  late final Computed<List<StockTransfer>> filteredTransfers;
  late final Computed<Map<String, List<StockTransferLine>>> linesByTransferId;
  late final Computed<int> inTransitCount;

  StreamSubscription<List<StockTransfer>>? _sub;
  StreamSubscription<List<StockTransferLine>>? _linesSub;

  Stream<List<StockTransferLine>> watchLines(String transferId) =>
      _db.transferDao.watchTransferLines(_orgId, transferId);

  // Gene - Dec, 6, 2026: expose one-shot getLines for receive verification dialogs
  Future<List<StockTransferLine>> getLines(String transferId) =>
      _db.transferDao.getTransferLines(_orgId, transferId);

  Future<void> dispose() async {
    await _sub?.cancel();
    await _linesSub?.cancel();
  }
}
