// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
// Gene - Dec, 23, 2026: imports for friendlyError mapping
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/stock_transfer.dart';

class GxFormatters {
  GxFormatters._();

  /// Formats integer minor currency units (e.g. 3250 -> "$32.50").
  static String formatMinor(int minor, {String symbol = '\$'}) {
    final negative = minor < 0;
    final absVal = minor.abs();
    final whole = absVal ~/ 100;
    final cents = (absVal % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}$symbol$whole.$cents';
  }

  /// Parses user money text (e.g. "32.5" -> 3250) using integer math with zero float drift.
  static int? parseMinor(String raw) {
    // Gene - Dec, 23, 2026: strip all supported currency symbols and cap digits to avoid overflow
    final cleaned = raw.trim().replaceAll(
      RegExp(r'[\$\u20B1\u20AC\u00A3\u00A5,\s]'),
      '',
    );
    // final cleaned = raw.trim().replaceAll(RegExp(r'[\$,\s]'), '');
    if (cleaned.isEmpty) return null;
    final negative = cleaned.startsWith('-');
    final unsigned = negative ? cleaned.substring(1) : cleaned;
    if (!RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(unsigned)) return null;
    // if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(unsigned)) return null;

    final parts = unsigned.split('.');
    final whole = int.parse(parts[0]);
    final frac = parts.length > 1 ? parts[1].padRight(2, '0') : '00';
    final cents = int.parse(frac);
    final total = whole * 100 + cents;
    return negative ? -total : total;
  }

  // Gene - Dec, 23, 2026: map raw exceptions and Postgres codes to readable messages
  static String friendlyError(Object error) {
    if (error is OfflineModeDisabledException) return error.message;
    if (error is PendingSyncEventsException) {
      return '${error.pendingCount} unsynced event(s) must sync before turning Offline Mode off.';
    }
    if (error is RemoteWriteRejectedException) {
      return _stripErrorCode(error.message);
    }
    if (error is PostgrestException) {
      return _stripErrorCode(error.message);
    }
    if (error is AuthException) {
      return error.message;
    }
    if (error is StateError) {
      return _stripErrorCode(error.message);
    }
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Invalid input.';
    }
    return _stripErrorCode(error.toString());
  }

  static String _stripErrorCode(String raw) {
    final cleaned = raw
        .replaceFirst(RegExp(r'^(Exception|StateError):\s*'), '')
        .replaceFirst(RegExp(r'^[A-Z][A-Z0-9_]{2,}:\s*'), '')
        .trim();
    return cleaned.isEmpty
        ? 'Something went wrong. Please try again.'
        : cleaned;
  }

  static String formatBaseWithPack(
    int baseQty, {
    required String baseUom,
    ProductUom? packUom,
  }) {
    if (packUom == null || packUom.multiplierToBase <= 1) {
      return '$baseQty $baseUom';
    }
    final sign = baseQty < 0 ? '-' : '';
    final absQty = baseQty.abs();
    final packs = absQty ~/ packUom.multiplierToBase;
    final rem = absQty % packUom.multiplierToBase;
    if (packs == 0) return '$baseQty $baseUom';
    if (rem == 0) return '$baseQty $baseUom ($sign$packs ${packUom.uomCode})';
    return '$baseQty $baseUom ($sign$packs ${packUom.uomCode} + $rem)';
  }

  static String nodeTypeLabel(StockNodeType type) => switch (type) {
    StockNodeType.warehouse => 'Main Warehouse',
    StockNodeType.subWarehouse => 'Sub-Warehouse',
    StockNodeType.location => 'Location',
    StockNodeType.department => 'Department',
    StockNodeType.posStation => 'POS Station',
    StockNodeType.inTransit => 'In Transit',
    StockNodeType.supplier => 'Supplier',
    StockNodeType.customer => 'Customer',
    StockNodeType.quarantine => 'Quarantine',
    StockNodeType.adjustment => 'Adjustment',
  };

  static String transferStatusLabel(TransferStatus status) => switch (status) {
    TransferStatus.draft => 'Draft',
    TransferStatus.requested => 'Requested',
    TransferStatus.dispatched => 'In Transit',
    TransferStatus.received => 'Received',
    TransferStatus.partiallyReceived => 'Partial / Variance',
    TransferStatus.cancelled => 'Cancelled',
  };

  static String discrepancyTypeLabel(DiscrepancyType type) => switch (type) {
    DiscrepancyType.negativeStock => 'Negative Stock',
    DiscrepancyType.transferShortage => 'Transfer Shortage',
    DiscrepancyType.transferDamage => 'Transfer Damage',
    DiscrepancyType.stocktakeVariance => 'Stocktake Variance',
  };

  // Gene - Dec, 20, 2026: readable labels for stock_ledger movement reasons
  static String ledgerReasonLabel(String reason) => switch (reason) {
    'receive' => 'Inbound Receive',
    'transfer_dispatch' => 'Transfer Dispatch',
    'transfer_receive' => 'Transfer Receive',
    'transfer_damage' => 'Transfer Damage',
    'transfer_shortage' => 'Transfer Shortage',
    'direct_transfer' => 'Direct Move',
    'pos_sale' => 'POS Sale',
    'pos_return' => 'POS Return',
    // Gene - Dec, 30, 2026: label pos_void entries in ledger views
    'pos_void' => 'POS Void',
    'adjustment' => 'Stocktake Adj',
    'opening_balance' => 'Opening Balance',
    _ => reason,
  };
}
