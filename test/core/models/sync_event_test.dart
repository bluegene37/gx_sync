import 'package:flutter_test/flutter_test.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/sync_event.dart';

// import 'package:gx_sync/core/models/inventory_balance.dart';
// import 'package:gx_sync/core/models/pos_sale.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/sync_event.dart';

void main() {
  group('StockNodeType', () {
    test('round-trips every Postgres wire value', () {
      for (final type in StockNodeType.values) {
        expect(StockNodeType.fromWire(type.wire), type);
      }
      expect(StockNodeType.subWarehouse.wire, 'sub_warehouse');
      expect(StockNodeType.posStation.wire, 'pos_station');
      expect(StockNodeType.inTransit.wire, 'in_transit');
    });
  });

  group('SyncEvent serialization and local delta math', () {
    final now = DateTime.utc(2026, 12, 6, 8, 0);

    test('ReceiveStockEvent converts case multiplier into base deltas', () {
      final event = ReceiveStockEvent(
        idempotencyKey: 'idem-1',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        targetNodeId: 'wh-main',
        lines: const [
          MovementLinePayload(
            productId: 'prod-water',
            inputUomId: 'uom-case24',
            inputQty: 10,
            qtyBase: 240,
          ),
        ],
      );

      final rpc = event.toRpcJson();
      expect(rpc['idempotency_key'], 'idem-1');
      expect(rpc['event_type'], 'receive_stock');
      final payload = rpc['payload'] as Map<String, dynamic>;
      expect(payload['target_node_id'], 'wh-main');
      expect((payload['lines'] as List).first['qty_base'], 240);

      final deltas = event.toLocalDeltas();
      expect(deltas, hasLength(1));
      expect(deltas.first.nodeId, 'wh-main');
      expect(deltas.first.productId, 'prod-water');
      expect(deltas.first.deltaBase, 240);
    });

    test('DirectTransferEvent produces paired -qty and +qty local deltas', () {
      final event = DirectTransferEvent(
        idempotencyKey: 'idem-2',
        orgId: 'org-1',
        deviceId: 'dev-1',
        occurredAt: now,
        transferId: 'trf-direct-1',
        fromNodeId: 'dept-retail',
        toNodeId: 'pos-station-2',
        lines: const [
          MovementLinePayload(productId: 'prod-water', qtyBase: 20),
        ],
      );

      final deltas = event.toLocalDeltas();
      expect(deltas, hasLength(2));
      expect(
        deltas[0],
        const LocalStockDelta(
          nodeId: 'dept-retail',
          productId: 'prod-water',
          deltaBase: -20,
        ),
      );
      expect(
        deltas[1],
        const LocalStockDelta(
          nodeId: 'pos-station-2',
          productId: 'prod-water',
          deltaBase: 20,
        ),
      );
    });

    test(
      'PosSaleEvent deducts from terminal stockNodeId and preserves snapshot',
      () {
        final event = PosSaleEvent(
          idempotencyKey: 'idem-3',
          orgId: 'org-1',
          deviceId: 'dev-pos-2',
          occurredAt: now,
          saleId: 'sale-1',
          posTerminalId: 'pos-2',
          locationNodeId: 'dept-retail',
          stockNodeId: 'pos-station-2',
          receiptNo: 'RCP-001',
          totalMinor: 450,
          lines: const [
            PosSaleLine(
              productId: 'prod-water',
              productUomId: 'uom-pcs',
              inputQty: 3,
              qtyBase: 3,
              unitPriceMinor: 150,
              lineTotalMinor: 450,
            ),
          ],
        );

        final deltas = event.toLocalDeltas();
        expect(deltas, [
          const LocalStockDelta(
            nodeId: 'pos-station-2',
            productId: 'prod-water',
            deltaBase: -3,
          ),
        ]);
        final payload = event.toRpcJson()['payload'] as Map<String, dynamic>;
        expect(payload['pos_terminal_id'], 'pos-2');
        expect(payload['receipt_no'], 'RCP-001');
        expect(payload['total_minor'], 450);
      },
    );

    test('PosReturnEvent adds back sellable stock but skips damaged stock on POS node', () {
      final event = PosReturnEvent(
        idempotencyKey: 'idem-4',
        orgId: 'org-1',
        deviceId: 'dev-pos-1',
        occurredAt: now,
        posTerminalId: 'pos-1',
        stockNodeId: 'dept-retail',
        originalSaleId: 'sale-1',
        lines: const [
          PosReturnLinePayload(
            productId: 'prod-water',
            qtyBase: 2,
            isDamaged: false,
          ),
          PosReturnLinePayload(
            productId: 'prod-water',
            qtyBase: 1,
            isDamaged: true,
          ),
        ],
      );

      final deltas = event.toLocalDeltas();
      expect(deltas, [
        const LocalStockDelta(
          nodeId: 'dept-retail',
          productId: 'prod-water',
          deltaBase: 2,
        ),
      ]);
    });

    test(
      'TransferReceiveEvent credits only good received qty to destination node',
      () {
        final event = TransferReceiveEvent(
          idempotencyKey: 'idem-5',
          orgId: 'org-1',
          deviceId: 'dev-loc-1',
          occurredAt: now,
          transferId: 'trf-1',
          toNodeId: 'dept-retail',
          lines: const [
            TransferReceiveLinePayload(
              productId: 'prod-water',
              receivedBase: 110,
              damagedBase: 4,
            ),
          ],
        );

        expect(event.toLocalDeltas(), [
          const LocalStockDelta(
            nodeId: 'dept-retail',
            productId: 'prod-water',
            deltaBase: 110,
          ),
        ]);
      },
    );

    test('EffectiveBalance computes server + pending delta cleanly', () {
      const bal = EffectiveBalance(
        orgId: 'org-1',
        nodeId: 'dept-retail',
        productId: 'prod-water',
        serverOnHandBase: 87,
        pendingDeltaBase: -5,
      );
      expect(bal.effectiveOnHandBase, 82);
    });

    test(
      'ResolvedBarcodeItem prefers UOM sell price over base product price',
      () {
        const product = Product(
          id: 'p1',
          orgId: 'org-1',
          sku: 'WATER-500',
          name: 'Bottled Water',
          baseUom: 'pcs',
          costMinor: 80,
          priceMinor: 150,
          isActive: true,
          syncSeq: 1,
        );
        const caseUom = ProductUom(
          id: 'u2',
          orgId: 'org-1',
          productId: 'p1',
          uomCode: 'case24',
          name: 'Case of 24',
          multiplierToBase: 24,
          sellPriceMinor: 3200,
          isDefaultReceive: true,
          isDefaultSell: false,
          syncSeq: 2,
        );
        const resolved = ResolvedBarcodeItem(
          barcode: '480000100024',
          product: product,
          uom: caseUom,
        );
        expect(resolved.effectiveUnitPriceMinor, 3200);
        expect(resolved.toBaseQty(2), 48);
      },
    );
  });
}
