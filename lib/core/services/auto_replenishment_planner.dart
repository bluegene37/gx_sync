// Gene - Dec, 30, 2026: Milestone 11 auto-replenishment batch planner for draft POs and child transfer requests
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/inventory_balance.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/models/stock_transfer.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';

class PlannedPoLine {
  const PlannedPoLine({
    required this.productId,
    required this.sku,
    required this.productName,
    required this.baseUom,
    required this.onHandBase,
    required this.minStockBase,
    required this.baseReorderQty,
    required this.leadTimeDemandBase,
    required this.orderQtyBase,
    required this.unitCostMinor,
  });

  final String productId;
  final String sku;
  final String productName;
  final String baseUom;
  final int onHandBase;
  final int minStockBase;
  final int baseReorderQty;
  final int leadTimeDemandBase;
  final int orderQtyBase;
  final int unitCostMinor;
}

class PlannedPoBatch {
  const PlannedPoBatch({
    required this.supplierId,
    required this.supplierName,
    required this.leadTimeDays,
    required this.targetNodeId,
    required this.targetNodeName,
    required this.lines,
  });

  final String supplierId;
  final String supplierName;
  final int leadTimeDays;
  final String targetNodeId;
  final String targetNodeName;
  final List<PlannedPoLine> lines;
}

class PlannedTransferLine {
  const PlannedTransferLine({
    required this.productId,
    required this.sku,
    required this.productName,
    required this.baseUom,
    required this.onHandBase,
    required this.minStockBase,
    required this.requestQtyBase,
  });

  final String productId;
  final String sku;
  final String productName;
  final String baseUom;
  final int onHandBase;
  final int minStockBase;
  final int requestQtyBase;
}

class PlannedTransferBatch {
  const PlannedTransferBatch({
    required this.fromNodeId,
    required this.fromNodeName,
    required this.toNodeId,
    required this.toNodeName,
    required this.lines,
  });

  final String fromNodeId;
  final String fromNodeName;
  final String toNodeId;
  final String toNodeName;
  final List<PlannedTransferLine> lines;
}

class ReplenishmentPlan {
  const ReplenishmentPlan({
    required this.poBatches,
    required this.transferBatches,
    this.skippedNoSupplierCount = 0,
  });

  final List<PlannedPoBatch> poBatches;
  final List<PlannedTransferBatch> transferBatches;
  final int skippedNoSupplierCount;

  bool get isEmpty => poBatches.isEmpty && transferBatches.isEmpty;
}

class ReplenishmentExecutionResult {
  const ReplenishmentExecutionResult({
    required this.createdPos,
    required this.createdTransfers,
  });

  final List<PurchaseOrder> createdPos;
  final List<StockTransfer> createdTransfers;
}

class AutoReplenishmentPlanner {
  AutoReplenishmentPlanner._();

  static ReplenishmentPlan plan({
    required List<StockNode> nodes,
    required List<Product> products,
    required List<EffectiveBalance> balances,
    required List<NodeReorderPolicy> reorderPolicies,
    required List<Supplier> suppliers,
    required List<SkuIntelligenceMetric> intelligenceMetrics,
    String? fallbackSupplierId,
  }) {
    final activeNodes = {
      for (final n in nodes)
        if (!n.isSystem && n.isActive) n.id: n,
    };
    final activeProducts = {
      for (final p in products)
        if (p.isActive) p.id: p,
    };
    final activeSuppliers = {
      for (final s in suppliers)
        if (s.isActive) s.id: s,
    };
    final fallbackSup = fallbackSupplierId != null
        ? activeSuppliers[fallbackSupplierId]
        : null;
    final velocityByProd = {
      for (final m in intelligenceMetrics) m.productId: m.dailyVelocityMilli,
    };
    final balByKey = <String, int>{
      for (final b in balances)
        '${b.nodeId}|${b.productId}': b.effectiveOnHandBase,
    };

    final poGroups = <String, List<PlannedPoLine>>{};
    final poMeta = <String, ({Supplier sup, StockNode node})>{};
    final trfGroups = <String, List<PlannedTransferLine>>{};
    final trfMeta = <String, ({StockNode from, StockNode to})>{};
    final checkedKeys = <String>{};
    var skippedNoSupplier = 0;

    void evaluateItem({
      required StockNode node,
      required Product prod,
      required int onHand,
      required int minStock,
      required int policyReorderQty,
    }) {
      if (minStock <= 0 || onHand > minStock) return;
      final deficit = (minStock - onHand).clamp(0, 1 << 50);
      final baseReorder = policyReorderQty > 0
          ? policyReorderQty
          : (deficit > 0 ? deficit : minStock);

      final parent = node.parentId == null ? null : activeNodes[node.parentId!];
      if (parent != null) {
        final key = '${parent.id}|${node.id}';
        trfMeta[key] = (from: parent, to: node);
        trfGroups
            .putIfAbsent(key, () => <PlannedTransferLine>[])
            .add(
              PlannedTransferLine(
                productId: prod.id,
                sku: prod.sku,
                productName: prod.name,
                baseUom: prod.baseUom,
                onHandBase: onHand,
                minStockBase: minStock,
                requestQtyBase: baseReorder,
              ),
            );
        return;
      }

      final preferred = prod.preferredSupplierId != null
          ? activeSuppliers[prod.preferredSupplierId!]
          : null;
      final supplier = preferred ?? fallbackSup;
      if (supplier == null) {
        skippedNoSupplier++;
        return;
      }

      final velocityMilli = velocityByProd[prod.id] ?? 0;
      final leadTimeDemand =
          (velocityMilli * supplier.leadTimeDays + 999) ~/ 1000;
      final orderQty = baseReorder + leadTimeDemand;

      final key = '${supplier.id}|${node.id}';
      poMeta[key] = (sup: supplier, node: node);
      poGroups
          .putIfAbsent(key, () => <PlannedPoLine>[])
          .add(
            PlannedPoLine(
              productId: prod.id,
              sku: prod.sku,
              productName: prod.name,
              baseUom: prod.baseUom,
              onHandBase: onHand,
              minStockBase: minStock,
              baseReorderQty: baseReorder,
              leadTimeDemandBase: leadTimeDemand,
              orderQtyBase: orderQty,
              unitCostMinor: prod.costMinor,
            ),
          );
    }

    for (final pol in reorderPolicies) {
      final node = activeNodes[pol.nodeId];
      final prod = activeProducts[pol.productId];
      if (node == null || prod == null) continue;
      final key = '${pol.nodeId}|${pol.productId}';
      checkedKeys.add(key);
      evaluateItem(
        node: node,
        prod: prod,
        onHand: balByKey[key] ?? 0,
        minStock: pol.minStockBase,
        policyReorderQty: pol.reorderQtyBase,
      );
    }

    for (final bal in balances) {
      final key = '${bal.nodeId}|${bal.productId}';
      if (checkedKeys.contains(key)) continue;
      final node = activeNodes[bal.nodeId];
      final prod = activeProducts[bal.productId];
      if (node == null || prod == null || prod.reorderPointBase <= 0) continue;
      evaluateItem(
        node: node,
        prod: prod,
        onHand: bal.effectiveOnHandBase,
        minStock: prod.reorderPointBase,
        policyReorderQty: prod.reorderQtyBase,
      );
    }

    final poBatches = [
      for (final e in poGroups.entries)
        PlannedPoBatch(
          supplierId: poMeta[e.key]!.sup.id,
          supplierName: poMeta[e.key]!.sup.name,
          leadTimeDays: poMeta[e.key]!.sup.leadTimeDays,
          targetNodeId: poMeta[e.key]!.node.id,
          targetNodeName: poMeta[e.key]!.node.name,
          lines: e.value..sort((a, b) => a.sku.compareTo(b.sku)),
        ),
    ]..sort((a, b) => a.supplierName.compareTo(b.supplierName));

    final transferBatches = [
      for (final e in trfGroups.entries)
        PlannedTransferBatch(
          fromNodeId: trfMeta[e.key]!.from.id,
          fromNodeName: trfMeta[e.key]!.from.name,
          toNodeId: trfMeta[e.key]!.to.id,
          toNodeName: trfMeta[e.key]!.to.name,
          lines: e.value..sort((a, b) => a.sku.compareTo(b.sku)),
        ),
    ]..sort((a, b) => a.toNodeName.compareTo(b.toNodeName));

    return ReplenishmentPlan(
      poBatches: poBatches,
      transferBatches: transferBatches,
      skippedNoSupplierCount: skippedNoSupplier,
    );
  }

  static Future<ReplenishmentExecutionResult> execute({
    required ActiveWorkspace workspace,
    required ReplenishmentPlan plan,
  }) async {
    final createdPos = <PurchaseOrder>[];
    final createdTransfers = <StockTransfer>[];

    for (final batch in plan.poBatches) {
      final po = await workspace.runAdminAction(
        (admin) => admin.createPurchaseOrder(
          orgId: workspace.org.id,
          supplierId: batch.supplierId,
          targetNodeId: batch.targetNodeId,
          initialStatus: PurchaseOrderStatus.draft,
          notes:
              'Auto-replenish (${batch.leadTimeDays}d supplier lead-time demand included)',
          lines: [
            for (final l in batch.lines)
              PurchaseOrderLineInput(
                productId: l.productId,
                orderedBase: l.orderQtyBase,
                unitCostMinor: l.unitCostMinor,
              ),
          ],
        ),
      );
      createdPos.add(po);
    }

    for (final batch in plan.transferBatches) {
      final trf = await workspace.inventoryRepository.requestTransfer(
        orgId: workspace.org.id,
        fromNodeId: batch.fromNodeId,
        toNodeId: batch.toNodeId,
        deviceId: workspace.deviceId,
        notes: 'Auto-replenish branch transfer request',
        lines: [
          for (final l in batch.lines)
            MovementLineInput(
              productId: l.productId,
              inputQty: l.requestQtyBase,
            ),
        ],
      );
      createdTransfers.add(trf);
    }

    return ReplenishmentExecutionResult(
      createdPos: createdPos,
      createdTransfers: createdTransfers,
    );
  }
}
