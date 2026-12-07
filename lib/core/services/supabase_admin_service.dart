// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/product_catalog.dart';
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

    final rows = await _client
        .from('org_members')
        .select('role, organizations(id, name, slug)')
        .eq('user_id', userId);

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

  @override
  Future<PosTerminal> createPosTerminal({
    required String orgId,
    required String locationNodeId,
    required String code,
    required String name,
    required bool dedicatedStockNode,
  }) async {
    final normalizedCode = code.trim().toUpperCase();
    var stockNodeId = locationNodeId;

    if (dedicatedStockNode) {
      final station = await createStockNode(
        orgId: orgId,
        parentId: locationNodeId,
        nodeType: StockNodeType.posStation,
        code: '${normalizedCode}_STOCK',
        name: '${name.trim()} Stock',
      );
      stockNodeId = station.id;
    }

    final row = await _client
        .from('pos_terminals')
        .insert({
          'org_id': orgId,
          'location_node_id': locationNodeId,
          'stock_node_id': stockNodeId,
          'code': normalizedCode,
          'name': name.trim(),
        })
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
    final prodRow = await _client
        .from('products')
        .insert({
          'org_id': orgId,
          'sku': sku.trim().toUpperCase(),
          'name': name.trim(),
          'base_uom': cleanBase,
          'cost_minor': costMinor,
          'price_minor': priceMinor,
        })
        .select()
        .single();
    final product = Product.fromJson(Map<String, dynamic>.from(prodRow));

    final uom = await addProductUom(
      orgId: orgId,
      productId: product.id,
      uomCode: cleanBase,
      name: 'Single ($cleanBase)',
      multiplierToBase: 1,
      sellPriceMinor: priceMinor,
      isDefaultSell: true,
    );

    if (barcode != null && barcode.trim().isNotEmpty) {
      await addProductBarcode(
        orgId: orgId,
        productId: product.id,
        productUomId: uom.id,
        barcode: barcode.trim(),
      );
    }
    return product;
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
    final row = await _client
        .from('product_uoms')
        .insert({
          'org_id': orgId,
          'product_id': productId,
          'uom_code': uomCode.trim(),
          'name': name.trim(),
          'multiplier_to_base': multiplierToBase,
          'sell_price_minor': sellPriceMinor,
          'is_default_receive': isDefaultReceive,
          'is_default_sell': isDefaultSell,
        })
        .select()
        .single();
    final uom = ProductUom.fromJson(Map<String, dynamic>.from(row));

    if (barcode != null && barcode.trim().isNotEmpty) {
      await addProductBarcode(
        orgId: orgId,
        productId: productId,
        productUomId: uom.id,
        barcode: barcode.trim(),
      );
    }
    return uom;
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
    final userId = _client.auth.currentUser?.id;
    await _client
        .from('stock_discrepancies')
        .update({
          'status': 'resolved',
          'resolution_note': resolutionNote.trim(),
          'resolved_by': userId,
          'resolved_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('org_id', orgId)
        .eq('id', discrepancyId);
  }
}
