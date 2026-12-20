// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import models for ledger history, POS sales, and org members
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';

class OrgSummary {
  // Gene - Dec, 20, 2026: store optional scopedNodeId and JSON helpers for offline org restore
  const OrgSummary({
    required this.id,
    required this.name,
    required this.slug,
    required this.role,
    this.scopedNodeId,
  });

  final String id;
  final String name;
  final String slug;
  final String role;
  final String? scopedNodeId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'slug': slug,
        'role': role,
        if (scopedNodeId != null) 'scoped_node_id': scopedNodeId,
      };

  factory OrgSummary.fromJson(Map<String, dynamic> json) => OrgSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        role: json['role'] as String? ?? 'cashier',
        scopedNodeId: json['scoped_node_id'] as String?,
      );
}
// class OrgSummary {
//   const OrgSummary({
//     required this.id,
//     required this.name,
//     required this.slug,
//     required this.role,
//   });
//
//   final String id;
//   final String name;
//   final String slug;
//   final String role;
// }

/// Master-data and workspace administration contract shared by Supabase Cloud and Local Demo modes.
abstract interface class WorkspaceAdminService {
  Future<List<OrgSummary>> listOrganizations();

  Future<OrgSummary> createOrganization({
    required String name,
    required String slug,
    String mainWarehouseName = 'Main Warehouse',
  });

  Future<StockNode> createStockNode({
    required String orgId,
    String? parentId,
    required StockNodeType nodeType,
    required String code,
    required String name,
    bool allowNegativeStock = false,
  });

  // Gene - Dec, 20, 2026: allow editing/deactivating nodes, terminals, and products
  Future<StockNode> updateStockNode({
    required String orgId,
    required String nodeId,
    required String name,
    required bool allowNegativeStock,
    required bool isActive,
  });

  /// Creates a POS terminal bound either to [locationNodeId] (shared pool)
  /// or to a newly created child `pos_station` stock node when [dedicatedStockNode] is true.
  Future<PosTerminal> createPosTerminal({
    required String orgId,
    required String locationNodeId,
    required String code,
    required String name,
    required bool dedicatedStockNode,
  });

  Future<PosTerminal> updatePosTerminal({
    required String orgId,
    required String terminalId,
    required String name,
    required bool isActive,
  });

  Future<Product> createProductWithBaseUom({
    required String orgId,
    required String sku,
    required String name,
    String baseUom = 'pcs',
    required int costMinor,
    required int priceMinor,
    String? barcode,
  });

  Future<Product> updateProduct({
    required String orgId,
    required String productId,
    required String name,
    required int costMinor,
    required int priceMinor,
    required bool isActive,
  });

  Future<ProductUom> addProductUom({
    required String orgId,
    required String productId,
    required String uomCode,
    required String name,
    required int multiplierToBase,
    int? sellPriceMinor,
    bool isDefaultReceive = false,
    bool isDefaultSell = false,
    String? barcode,
  });

  Future<ProductBarcode> addProductBarcode({
    required String orgId,
    required String productId,
    required String productUomId,
    required String barcode,
  });

  Future<void> resolveDiscrepancy({
    required String orgId,
    required String discrepancyId,
    required String resolutionNote,
  });

  // Gene - Dec, 20, 2026: read RPCs for stock ledger, POS sales history, and team role management
  Future<List<StockLedgerEntry>> listLedgerEntries({
    required String orgId,
    String? nodeId,
    String? productId,
    String? reason,
    int limit = 100,
  });

  Future<List<PosSale>> listPosSales({
    required String orgId,
    String? terminalId,
    int limit = 50,
  });

  Future<List<OrgMember>> listOrgMembers({required String orgId});

  Future<OrgMember> updateOrgMember({
    required String orgId,
    required String userId,
    required String role,
    String? scopedNodeId,
  });
}
