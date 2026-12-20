// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import ledger, POS sale, and org member models for atomic RPCs
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/services/workspace_admin_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/models/stock_node.dart';
// import 'package:gx_sync/core/services/workspace_admin_service.dart';

/// Live Supabase Cloud implementation backed by Postgres RLS policies and RPCs.
class SupabaseAdminService implements WorkspaceAdminService {
  SupabaseAdminService(this._client);

  final SupabaseClient _client;

  @override
  Future<List<OrgSummary>> listOrganizations() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const [];

    // Gene - Dec, 20, 2026: include scoped_node_id for offline launch caching
    final rows = await _client
        .from('org_members')
        .select('role, scoped_node_id, organizations(id, name, slug)')
        .eq('user_id', userId);
    // final rows = await _client
    //     .from('org_members')
    //     .select('role, organizations(id, name, slug)')
    //     .eq('user_id', userId);

    final result = <OrgSummary>[];
    for (final raw in rows as List<dynamic>) {
      final map = Map<String, dynamic>.from(raw as Map);
      final org = map['organizations'];
      if (org is Map) {
        final orgMap = Map<String, dynamic>.from(org);
        result.add(
          OrgSummary(
            id: orgMap['id'] as String,
            name: orgMap['name'] as String,
            slug: orgMap['slug'] as String,
            role: map['role'] as String? ?? 'member',
            scopedNodeId: map['scoped_node_id'] as String?,
          ),
        );
      }
    }
    return result;
  }

  @override
  Future<OrgSummary> createOrganization({
    required String name,
    required String slug,
    String mainWarehouseName = 'Main Warehouse',
  }) async {
    final raw = await _client.rpc(
      'create_organization_with_defaults',
      params: {
        'p_name': name.trim(),
        'p_slug': slug.trim().toLowerCase(),
        'p_main_warehouse_name': mainWarehouseName.trim(),
      },
    );
    final map = Map<String, dynamic>.from(raw as Map);
    return OrgSummary(
      id: map['org_id'] as String,
      name: name.trim(),
      slug: slug.trim().toLowerCase(),
      role: 'owner',
    );
  }

  @override
  Future<StockNode> createStockNode({
    required String orgId,
    String? parentId,
    required StockNodeType nodeType,
    required String code,
    required String name,
    bool allowNegativeStock = false,
  }) async {
    final row = await _client
        .from('stock_nodes')
        .insert({
          'org_id': orgId,
          'parent_id': parentId,
          'node_type': nodeType.wire,
          'code': code.trim().toUpperCase(),
          'name': name.trim(),
          'allow_negative_stock': allowNegativeStock,
        })
        .select()
        .single();
    return StockNode.fromJson(Map<String, dynamic>.from(row));
  }

  // Gene - Dec, 20, 2026: support editing/deactivating nodes, terminals, and products
  @override
  Future<StockNode> updateStockNode({
    required String orgId,
    required String nodeId,
    required String name,
    required bool allowNegativeStock,
    required bool isActive,
  }) async {
    final row = await _client
        .from('stock_nodes')
        .update({
          'name': name.trim(),
          'allow_negative_stock': allowNegativeStock,
          'is_active': isActive,
        })
        .eq('org_id', orgId)
        .eq('id', nodeId)
        .select()
        .single();
    return StockNode.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<PosTerminal> createPosTerminal({
    required String orgId,
    required String locationNodeId,
    required String code,
    required String name,
    required bool dedicatedStockNode,
  }) async {
    // Gene - Dec, 20, 2026: use atomic RPC so location_manager can create dedicated POS stations cleanly
    final raw = await _client.rpc(
      'create_pos_terminal_atomic',
      params: {
        'p_org_id': orgId,
        'p_location_node_id': locationNodeId,
        'p_code': code.trim().toUpperCase(),
        'p_name': name.trim(),
        'p_dedicated_stock_node': dedicatedStockNode,
      },
    );
    return PosTerminal.fromJson(Map<String, dynamic>.from(raw as Map));
    // final normalizedCode = code.trim().toUpperCase();
    // var stockNodeId = locationNodeId;
    //
    // if (dedicatedStockNode) {
    //   final station = await createStockNode(
    //     orgId: orgId,
    //     parentId: locationNodeId,
    //     nodeType: StockNodeType.posStation,
    //     code: '${normalizedCode}_STOCK',
    //     name: '${name.trim()} Stock',
    //   );
    //   stockNodeId = station.id;
    // }
    //
    // final row = await _client
    //     .from('pos_terminals')
    //     .insert({
    //       'org_id': orgId,
    //       'location_node_id': locationNodeId,
    //       'stock_node_id': stockNodeId,
    //       'code': normalizedCode,
    //       'name': name.trim(),
    //     })
    //     .select()
    //     .single();
    // return PosTerminal.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<PosTerminal> updatePosTerminal({
    required String orgId,
    required String terminalId,
    required String name,
    required bool isActive,
  }) async {
    final row = await _client
        .from('pos_terminals')
        .update({
          'name': name.trim(),
          'is_active': isActive,
        })
        .eq('org_id', orgId)
        .eq('id', terminalId)
        .select()
        .single();
    return PosTerminal.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<Product> createProductWithBaseUom({
    required String orgId,
    required String sku,
    required String name,
    String baseUom = 'pcs',
    required int costMinor,
    required int priceMinor,
    String? barcode,
  }) async {
    final cleanBase = baseUom.trim().isEmpty ? 'pcs' : baseUom.trim();
    // Gene - Dec, 20, 2026: create product, base UOM, and optional barcode in one transaction
    final raw = await _client.rpc(
      'create_product_atomic',
      params: {
        'p_org_id': orgId,
        'p_sku': sku.trim().toUpperCase(),
        'p_name': name.trim(),
        'p_base_uom': cleanBase,
        'p_cost_minor': costMinor,
        'p_price_minor': priceMinor,
        'p_barcode': barcode?.trim().isEmpty ?? true ? null : barcode!.trim(),
      },
    );
    return Product.fromJson(Map<String, dynamic>.from(raw as Map));
    // final prodRow = await _client
    //     .from('products')
    //     .insert({ ... })
    //     .select()
    //     .single();
    // final product = Product.fromJson(Map<String, dynamic>.from(prodRow));
    // final uom = await addProductUom(...);
    // if (barcode != null && barcode.trim().isNotEmpty) { ... }
    // return product;
  }

  @override
  Future<Product> updateProduct({
    required String orgId,
    required String productId,
    required String name,
    required int costMinor,
    required int priceMinor,
    required bool isActive,
  }) async {
    final row = await _client
        .from('products')
        .update({
          'name': name.trim(),
          'cost_minor': costMinor,
          'price_minor': priceMinor,
          'is_active': isActive,
        })
        .eq('org_id', orgId)
        .eq('id', productId)
        .select()
        .single();
    return Product.fromJson(Map<String, dynamic>.from(row));
  }

  @override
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
  }) async {
    // Gene - Dec, 20, 2026: create pack UOM and optional barcode atomically
    final raw = await _client.rpc(
      'add_product_uom_atomic',
      params: {
        'p_org_id': orgId,
        'p_product_id': productId,
        'p_uom_code': uomCode.trim(),
        'p_name': name.trim(),
        'p_multiplier_to_base': multiplierToBase,
        'p_sell_price_minor': sellPriceMinor,
        'p_is_default_receive': isDefaultReceive,
        'p_is_default_sell': isDefaultSell,
        'p_barcode': barcode?.trim().isEmpty ?? true ? null : barcode!.trim(),
      },
    );
    return ProductUom.fromJson(Map<String, dynamic>.from(raw as Map));
    // final row = await _client
    //     .from('product_uoms')
    //     .insert({ ... })
    //     .select()
    //     .single();
    // final uom = ProductUom.fromJson(Map<String, dynamic>.from(row));
    // if (barcode != null && barcode.trim().isNotEmpty) { ... }
    // return uom;
  }

  @override
  Future<ProductBarcode> addProductBarcode({
    required String orgId,
    required String productId,
    required String productUomId,
    required String barcode,
  }) async {
    final row = await _client
        .from('product_barcodes')
        .insert({
          'org_id': orgId,
          'product_id': productId,
          'product_uom_id': productUomId,
          'barcode': barcode.trim(),
        })
        .select()
        .single();
    return ProductBarcode.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> resolveDiscrepancy({
    required String orgId,
    required String discrepancyId,
    required String resolutionNote,
  }) async {
    // Gene - Dec, 20, 2026: resolve via validated RPC instead of unrestricted direct UPDATE
    await _client.rpc(
      'resolve_stock_discrepancy',
      params: {
        'p_org_id': orgId,
        'p_discrepancy_id': discrepancyId,
        'p_resolution_note': resolutionNote.trim(),
      },
    );
    // final userId = _client.auth.currentUser?.id;
    // await _client
    //     .from('stock_discrepancies')
    //     .update({
    //       'status': 'resolved',
    //       'resolution_note': resolutionNote.trim(),
    //       'resolved_by': userId,
    //       'resolved_at': DateTime.now().toUtc().toIso8601String(),
    //     })
    //     .eq('org_id', orgId)
    //     .eq('id', discrepancyId);
  }

  @override
  Future<List<StockLedgerEntry>> listLedgerEntries({
    required String orgId,
    String? nodeId,
    String? productId,
    String? reason,
    int limit = 100,
  }) async {
    final raw = await _client.rpc(
      'list_stock_ledger',
      params: {
        'p_org_id': orgId,
        'p_node_id': nodeId,
        'p_product_id': productId,
        'p_reason': reason,
        'p_limit': limit,
      },
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map(
          (e) => StockLedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<List<PosSale>> listPosSales({
    required String orgId,
    String? terminalId,
    int limit = 50,
  }) async {
    final raw = await _client.rpc(
      'list_pos_sales',
      params: {
        'p_org_id': orgId,
        'p_terminal_id': terminalId,
        'p_limit': limit,
      },
    );
    final list = raw as List<dynamic>? ?? const [];
    return list.map((rawSale) {
      final map = Map<String, dynamic>.from(rawSale as Map);
      final rawLines = map['lines'] as List<dynamic>? ?? const [];
      return PosSale(
        id: map['id'] as String,
        orgId: map['org_id'] as String,
        posTerminalId: map['pos_terminal_id'] as String,
        locationNodeId: map['location_node_id'] as String,
        stockNodeId: map['stock_node_id'] as String,
        receiptNo: map['receipt_no'] as String,
        totalMinor: (map['total_minor'] as num?)?.toInt() ?? 0,
        status: PosSaleStatus.fromWire(map['status'] as String? ?? 'completed'),
        idempotencyKey: map['idempotency_key'] as String,
        soldAt: DateTime.parse(map['sold_at'] as String),
        lines: [
          for (final l in rawLines)
            () {
              final lm = Map<String, dynamic>.from(l as Map);
              return PosSaleLine(
                productId: lm['product_id'] as String,
                productUomId: lm['product_uom_id'] as String?,
                inputQty: (lm['input_qty'] as num).toInt(),
                qtyBase: (lm['qty_base'] as num).toInt(),
                unitPriceMinor: (lm['unit_price_minor'] as num).toInt(),
                lineTotalMinor: (lm['line_total_minor'] as num).toInt(),
              );
            }(),
        ],
      );
    }).toList();
  }

  @override
  Future<List<OrgMember>> listOrgMembers({required String orgId}) async {
    final rows = await _client
        .from('org_members')
        .select('org_id, user_id, role, scoped_node_id')
        .eq('org_id', orgId)
        .order('role');
    return (rows as List<dynamic>)
        .map((e) => OrgMember.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<OrgMember> updateOrgMember({
    required String orgId,
    required String userId,
    required String role,
    String? scopedNodeId,
  }) async {
    final row = await _client
        .from('org_members')
        .update({
          'role': role,
          'scoped_node_id': scopedNodeId,
        })
        .eq('org_id', orgId)
        .eq('user_id', userId)
        .select('org_id, user_id, role, scoped_node_id')
        .single();
    return OrgMember.fromJson(Map<String, dynamic>.from(row));
  }
}
