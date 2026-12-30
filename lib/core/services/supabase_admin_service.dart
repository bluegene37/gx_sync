// Gene - Dec, 30, 2026: import AP models for 3-way supplier invoice and payment RPC wrappers
import 'package:genexync/core/models/ap_audit_models.dart';
// Gene - Dec, 30, 2026: import serial/kit models for BOM, serial, PIN, and audit log RPCs
import 'package:genexync/core/models/serial_kit_models.dart';
// Gene - Dec, 30, 2026: import CRM models for customer, tier pricing, and promotion RPC wrappers
import 'package:genexync/core/models/crm_models.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import ledger, POS sale, and org member models for atomic RPCs
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
// Gene - Dec, 25, 2026: import Milestone 5 warehouse ops and Milestone 6 analytics models
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/warehouse_ops.dart';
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
        .update({'name': name.trim(), 'is_active': isActive})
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
    String? categoryId,
    int? taxRateBps,
    bool trackLots = false,
    bool trackSerials = false,
    KitMode kitMode = KitMode.none,
    String? preferredSupplierId,
    int reorderPointBase = 0,
    int reorderQtyBase = 0,
    String description = '',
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
        'p_track_serials': trackSerials,
        'p_kit_mode': kitMode.wire,
        'p_preferred_supplier_id': preferredSupplierId,
      },
    );
    var product = Product.fromJson(Map<String, dynamic>.from(raw as Map));
    // Gene - Dec, 25, 2026: persist Milestone 2 catalog metadata if supplied
    if (categoryId != null ||
        taxRateBps != null ||
        trackLots ||
        reorderPointBase > 0 ||
        reorderQtyBase > 0 ||
        description.trim().isNotEmpty) {
      product = await updateProduct(
        orgId: orgId,
        productId: product.id,
        name: product.name,
        costMinor: product.costMinor,
        priceMinor: product.priceMinor,
        isActive: product.isActive,
        categoryId: categoryId,
        taxRateBps: taxRateBps,
        trackLots: trackLots,
        trackSerials: trackSerials,
        kitMode: kitMode,
        reorderPointBase: reorderPointBase,
        reorderQtyBase: reorderQtyBase,
        description: description.trim(),
      );
    }
    return product;
  }

  @override
  Future<Product> updateProduct({
    required String orgId,
    required String productId,
    required String name,
    required int costMinor,
    required int priceMinor,
    required bool isActive,
    String? categoryId,
    bool clearCategory = false,
    int? taxRateBps,
    bool clearTaxRate = false,
    bool? trackLots,
    bool? trackSerials,
    KitMode? kitMode,
    String? preferredSupplierId,
    bool clearPreferredSupplier = false,
    int? reorderPointBase,
    int? reorderQtyBase,
    String? description,
  }) async {
    final patch = <String, dynamic>{
      'name': name.trim(),
      'cost_minor': costMinor,
      'price_minor': priceMinor,
      'is_active': isActive,
      if (clearCategory) 'category_id': null else 'category_id': ?categoryId,
      if (clearTaxRate) 'tax_rate_bps': null else 'tax_rate_bps': ?taxRateBps,
      'track_lots': ?trackLots,
      'track_serials': ?trackSerials,
      if (kitMode != null) 'kit_mode': kitMode.wire,
      if (clearPreferredSupplier)
        'preferred_supplier_id': null
      else
        'preferred_supplier_id': ?preferredSupplierId,
      'reorder_point_base': ?reorderPointBase,
      'reorder_qty_base': ?reorderQtyBase,
      if (description != null) 'description': description.trim(),
    };
    final row = await _client
        .from('products')
        .update(patch)
        .eq('org_id', orgId)
        .eq('id', productId)
        .select()
        .single();
    return Product.fromJson(Map<String, dynamic>.from(row));
  }

  // Gene - Dec, 25, 2026: Milestone 2 category, UOM/barcode edit-delete, org settings, and invite RPCs
  @override
  Future<ProductCategory> createProductCategory({
    required String orgId,
    required String code,
    required String name,
    String colorHex = '#1D4ED8',
  }) async {
    final row = await _client
        .from('product_categories')
        .insert({
          'org_id': orgId,
          'code': code.trim().toUpperCase(),
          'name': name.trim(),
          'color_hex': colorHex.trim(),
        })
        .select()
        .single();
    return ProductCategory.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<ProductCategory> updateProductCategory({
    required String orgId,
    required String categoryId,
    required String name,
    required String colorHex,
    required bool isActive,
  }) async {
    final row = await _client
        .from('product_categories')
        .update({
          'name': name.trim(),
          'color_hex': colorHex.trim(),
          'is_active': isActive,
        })
        .eq('org_id', orgId)
        .eq('id', categoryId)
        .select()
        .single();
    return ProductCategory.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteProductCategory({
    required String orgId,
    required String categoryId,
  }) async {
    await _client
        .from('product_categories')
        .delete()
        .eq('org_id', orgId)
        .eq('id', categoryId);
  }

  @override
  Future<ProductUom> updateProductUom({
    required String orgId,
    required String uomId,
    required String name,
    int? sellPriceMinor,
    bool isDefaultReceive = false,
    bool isDefaultSell = false,
  }) async {
    final raw = await _client.rpc(
      'update_product_uom',
      params: {
        'p_org_id': orgId,
        'p_uom_id': uomId,
        'p_name': name.trim(),
        'p_sell_price_minor': sellPriceMinor,
        'p_is_default_receive': isDefaultReceive,
        'p_is_default_sell': isDefaultSell,
      },
    );
    return ProductUom.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<void> deleteProductUom({
    required String orgId,
    required String uomId,
  }) async {
    await _client.rpc(
      'delete_product_uom',
      params: {'p_org_id': orgId, 'p_uom_id': uomId},
    );
  }

  @override
  Future<void> deleteProductBarcode({
    required String orgId,
    required String barcodeId,
  }) async {
    await _client.rpc(
      'delete_product_barcode',
      params: {'p_org_id': orgId, 'p_barcode_id': barcodeId},
    );
  }

  @override
  Future<OrgSettings> upsertOrgSettings(OrgSettings settings) async {
    final raw = await _client.rpc(
      'upsert_org_settings',
      params: {
        'p_org_id': settings.orgId,
        'p_currency_code': settings.currencyCode,
        'p_currency_symbol': settings.currencySymbol,
        'p_default_tax_rate_bps': settings.defaultTaxRateBps,
        'p_tax_inclusive': settings.taxInclusive,
        'p_receipt_header': settings.receiptHeader,
        'p_receipt_footer': settings.receiptFooter,
        'p_low_stock_default_threshold': settings.lowStockDefaultThreshold,
        'p_sku_prefix': settings.skuPrefix,
        // Gene - Dec, 30, 2026: pass loyalty earn rate and point value to upsert_org_settings
        'p_loyalty_earn_pts_per_major': settings.loyaltyEarnPtsPerMajor,
        'p_loyalty_point_value_minor': settings.loyaltyPointValueMinor,
      },
    );
    return OrgSettings.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<List<OrgInvitation>> listOrgInvitations({
    required String orgId,
  }) async {
    final raw = await _client.rpc(
      'list_org_invitations',
      params: {'p_org_id': orgId},
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map((e) => OrgInvitation.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<OrgInvitation> createOrgInvitation({
    required String orgId,
    required String email,
    required String role,
    String? scopedNodeId,
  }) async {
    final raw = await _client.rpc(
      'create_org_invitation',
      params: {
        'p_org_id': orgId,
        'p_email': email.trim(),
        'p_role': role,
        'p_scoped_node_id': scopedNodeId,
      },
    );
    return OrgInvitation.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<OrgInvitation> revokeOrgInvitation({
    required String orgId,
    required String invitationId,
  }) async {
    final raw = await _client.rpc(
      'revoke_org_invitation',
      params: {'p_org_id': orgId, 'p_invitation_id': invitationId},
    );
    return OrgInvitation.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<OrgSummary> acceptOrgInvitation({required String inviteCode}) async {
    final raw = await _client.rpc(
      'accept_org_invitation',
      params: {'p_invite_code': inviteCode.trim()},
    );
    return OrgSummary.fromJson(Map<String, dynamic>.from(raw as Map));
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
    // Gene - Dec, 30, 2026: reuse PosSale.fromJson so returned_base and void metadata parse consistently
    return list
        .map(
          (rawSale) =>
              PosSale.fromJson(Map<String, dynamic>.from(rawSale as Map)),
        )
        .toList();
    // return list.map((rawSale) {
    //   final map = Map<String, dynamic>.from(rawSale as Map);
    //   final rawLines = map['lines'] as List<dynamic>? ?? const [];
    //   final rawPayments = map['payments'] as List<dynamic>? ?? const [];
    //   return PosSale(
    //     id: map['id'] as String,
    //     orgId: map['org_id'] as String,
    //     posTerminalId: map['pos_terminal_id'] as String,
    //     locationNodeId: map['location_node_id'] as String,
    //     stockNodeId: map['stock_node_id'] as String,
    //     receiptNo: map['receipt_no'] as String,
    //     totalMinor: (map['total_minor'] as num?)?.toInt() ?? 0,
    //     status: PosSaleStatus.fromWire(map['status'] as String? ?? 'completed'),
    //     idempotencyKey: map['idempotency_key'] as String,
    //     soldAt: DateTime.parse(map['sold_at'] as String),
    //     shiftId: map['shift_id'] as String?,
    //     subtotalMinor: (map['subtotal_minor'] as num?)?.toInt() ?? 0,
    //     discountMinor: (map['discount_minor'] as num?)?.toInt() ?? 0,
    //     taxMinor: (map['tax_minor'] as num?)?.toInt() ?? 0,
    //     taxInclusive: map['tax_inclusive'] as bool? ?? false,
    //     tenderedMinor: (map['tendered_minor'] as num?)?.toInt() ?? 0,
    //     changeMinor: (map['change_minor'] as num?)?.toInt() ?? 0,
    //     customerName: map['customer_name'] as String?,
    //     notes: map['notes'] as String?,
    //     payments: [
    //       for (final p in rawPayments)
    //         PosSalePayment.fromJson(Map<String, dynamic>.from(p as Map)),
    //     ],
    //     lines: [
    //       for (final l in rawLines)
    //         () {
    //           final lm = Map<String, dynamic>.from(l as Map);
    //           return PosSaleLine(
    //             productId: lm['product_id'] as String,
    //             productUomId: lm['product_uom_id'] as String?,
    //             inputQty: (lm['input_qty'] as num).toInt(),
    //             qtyBase: (lm['qty_base'] as num).toInt(),
    //             unitPriceMinor: (lm['unit_price_minor'] as num).toInt(),
    //             lineTotalMinor: (lm['line_total_minor'] as num).toInt(),
    //             discountMinor: (lm['discount_minor'] as num?)?.toInt() ?? 0,
    //             taxMinor: (lm['tax_minor'] as num?)?.toInt() ?? 0,
    //             unitCostMinor: (lm['unit_cost_minor'] as num?)?.toInt() ?? 0,
    //           );
    //         }(),
    //     ],
    //   );
    // }).toList();
  }

  // Gene - Dec, 25, 2026: Milestone 4 POS shift management RPC wrappers
  @override
  Future<List<PosShift>> listPosShifts({
    required String orgId,
    String? terminalId,
    int limit = 30,
  }) async {
    final raw = await _client.rpc(
      'list_pos_shifts',
      params: {
        'p_org_id': orgId,
        'p_terminal_id': terminalId,
        'p_limit': limit,
      },
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map((e) => PosShift.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<PosShift> openPosShift({
    required String orgId,
    required String terminalId,
    required int openingFloatMinor,
    String notes = '',
  }) async {
    final raw = await _client.rpc(
      'open_pos_shift',
      params: {
        'p_org_id': orgId,
        'p_pos_terminal_id': terminalId,
        'p_opening_float_minor': openingFloatMinor,
        'p_notes': notes,
      },
    );
    return PosShift.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<PosShiftCashMovement> recordPosCashMovement({
    required String orgId,
    required String shiftId,
    required CashMovementType movementType,
    required int amountMinor,
    required String reason,
  }) async {
    final raw = await _client.rpc(
      'record_pos_cash_movement',
      params: {
        'p_org_id': orgId,
        'p_shift_id': shiftId,
        'p_movement_type': movementType.wire,
        'p_amount_minor': amountMinor,
        'p_reason': reason,
      },
    );
    return PosShiftCashMovement.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<PosShift> closePosShift({
    required String orgId,
    required String shiftId,
    required int countedCashMinor,
    String notes = '',
  }) async {
    final raw = await _client.rpc(
      'close_pos_shift',
      params: {
        'p_org_id': orgId,
        'p_shift_id': shiftId,
        'p_counted_cash_minor': countedCashMinor,
        'p_notes': notes,
      },
    );
    return PosShift.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<List<OrgMember>> listOrgMembers({required String orgId}) async {
    // Gene - Dec, 25, 2026: call detailed member RPC so admins see emails and display names
    try {
      final raw = await _client.rpc(
        'list_org_members_detailed',
        params: {'p_org_id': orgId},
      );
      final list = raw as List<dynamic>? ?? const [];
      return list
          .map((e) => OrgMember.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      final rows = await _client
          .from('org_members')
          .select('org_id, user_id, role, scoped_node_id')
          .eq('org_id', orgId)
          .order('role');
      return (rows as List<dynamic>)
          .map((e) => OrgMember.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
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
        .update({'role': role, 'scoped_node_id': scopedNodeId})
        .eq('org_id', orgId)
        .eq('user_id', userId)
        .select('org_id, user_id, role, scoped_node_id')
        .single();
    return OrgMember.fromJson(Map<String, dynamic>.from(row));
  }

  // Gene - Dec, 25, 2026: Milestone 5 reorder policy, supplier, and purchase order RPCs
  @override
  Future<NodeReorderPolicy> upsertReorderPolicy({
    required String orgId,
    required String nodeId,
    required String productId,
    required int minStockBase,
    required int reorderQtyBase,
  }) async {
    final raw = await _client.rpc(
      'upsert_reorder_policy',
      params: {
        'p_org_id': orgId,
        'p_node_id': nodeId,
        'p_product_id': productId,
        'p_min_stock_base': minStockBase,
        'p_reorder_qty_base': reorderQtyBase,
      },
    );
    return NodeReorderPolicy.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<Supplier> createSupplier({
    required String orgId,
    required String code,
    required String name,
    String contactName = '',
    String email = '',
    String phone = '',
    String address = '',
    int leadTimeDays = 3,
  }) async {
    final raw = await _client.rpc(
      'create_supplier',
      params: {
        'p_org_id': orgId,
        'p_code': code,
        'p_name': name,
        'p_contact_name': contactName,
        'p_email': email,
        'p_phone': phone,
        'p_address': address,
        'p_lead_time_days': leadTimeDays,
      },
    );
    return Supplier.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<Supplier> updateSupplier({
    required String orgId,
    required String supplierId,
    required String name,
    String contactName = '',
    String email = '',
    String phone = '',
    String address = '',
    int leadTimeDays = 3,
    bool isActive = true,
  }) async {
    final raw = await _client.rpc(
      'update_supplier',
      params: {
        'p_org_id': orgId,
        'p_supplier_id': supplierId,
        'p_name': name,
        'p_contact_name': contactName,
        'p_email': email,
        'p_phone': phone,
        'p_address': address,
        'p_lead_time_days': leadTimeDays,
        'p_is_active': isActive,
      },
    );
    return Supplier.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<PurchaseOrder> createPurchaseOrder({
    required String orgId,
    required String supplierId,
    required String targetNodeId,
    required List<PurchaseOrderLineInput> lines,
    DateTime? expectedAt,
    int shippingCostMinor = 0,
    int otherCostMinor = 0,
    String notes = '',
    PurchaseOrderStatus initialStatus = PurchaseOrderStatus.ordered,
  }) async {
    final raw = await _client.rpc(
      'create_purchase_order',
      params: {
        'p_org_id': orgId,
        'p_supplier_id': supplierId,
        'p_target_node_id': targetNodeId,
        'p_lines': [for (final l in lines) l.toRpcJson()],
        'p_expected_at': expectedAt?.toUtc().toIso8601String(),
        'p_shipping_cost_minor': shippingCostMinor,
        'p_other_cost_minor': otherCostMinor,
        'p_notes': notes,
        'p_status': initialStatus.wire,
      },
    );
    return PurchaseOrder.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<PurchaseOrder> updatePurchaseOrderStatus({
    required String orgId,
    required String poId,
    required PurchaseOrderStatus status,
  }) async {
    final raw = await _client.rpc(
      'update_purchase_order_status',
      params: {'p_org_id': orgId, 'p_po_id': poId, 'p_status': status.wire},
    );
    return PurchaseOrder.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  // Gene - Dec, 25, 2026: Milestone 6 scoped analytics RPC wrappers
  @override
  Future<InventoryValuationSummary> getInventoryValuationSummary({
    required String orgId,
    String? nodeId,
  }) async {
    final raw = await _client.rpc(
      'get_inventory_valuation_summary',
      params: {'p_org_id': orgId, 'p_node_id': nodeId},
    );
    return InventoryValuationSummary.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
  }

  @override
  Future<SalesAnalyticsReport> getSalesAnalytics({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) async {
    final raw = await _client.rpc(
      'get_sales_analytics',
      params: {'p_org_id': orgId, 'p_days': days, 'p_node_id': nodeId},
    );
    return SalesAnalyticsReport.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<List<TopProductMetric>> getTopProductsAnalytics({
    required String orgId,
    int days = 30,
    int limit = 10,
  }) async {
    final raw = await _client.rpc(
      'get_top_products_analytics',
      params: {'p_org_id': orgId, 'p_days': days, 'p_limit': limit},
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map(
          (e) => TopProductMetric.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<ShrinkageSummary> getShrinkageSummary({
    required String orgId,
    int days = 30,
  }) async {
    final raw = await _client.rpc(
      'get_shrinkage_summary',
      params: {'p_org_id': orgId, 'p_days': days},
    );
    return ShrinkageSummary.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  // Gene - Dec, 30, 2026: Milestone 8 Customer CRM, store credit, loyalty, tier pricing, and promotion RPCs
  @override
  Future<Customer> upsertCustomer({
    required String orgId,
    String? id,
    required String code,
    required String name,
    String email = '',
    String phone = '',
    CustomerTier tier = CustomerTier.retail,
    int creditLimitMinor = 0,
    String notes = '',
    bool isActive = true,
  }) async {
    final raw = await _client.rpc(
      'upsert_customer',
      params: {
        'p_org_id': orgId,
        'p_id': id,
        'p_code': code.trim().toUpperCase(),
        'p_name': name.trim(),
        'p_email': email.trim(),
        'p_phone': phone.trim(),
        'p_tier_code': tier.wire,
        'p_credit_limit_minor': creditLimitMinor,
        'p_notes': notes.trim(),
        'p_is_active': isActive,
      },
    );
    return Customer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<Customer> adjustCustomerStoreCredit({
    required String orgId,
    required String customerId,
    required int deltaMinor,
    String note = '',
  }) async {
    final raw = await _client.rpc(
      'adjust_customer_store_credit',
      params: {
        'p_org_id': orgId,
        'p_customer_id': customerId,
        'p_delta_minor': deltaMinor,
        'p_note': note.trim(),
      },
    );
    return Customer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<Customer> adjustCustomerLoyalty({
    required String orgId,
    required String customerId,
    required int deltaPoints,
    String note = '',
  }) async {
    final raw = await _client.rpc(
      'adjust_customer_loyalty',
      params: {
        'p_org_id': orgId,
        'p_customer_id': customerId,
        'p_delta_points': deltaPoints,
        'p_note': note.trim(),
      },
    );
    return Customer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<ProductTierPrice> upsertProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
    required int priceMinor,
  }) async {
    final raw = await _client.rpc(
      'upsert_product_tier_price',
      params: {
        'p_org_id': orgId,
        'p_product_id': productId,
        'p_product_uom_id': productUomId,
        'p_tier_code': tier.wire,
        'p_price_minor': priceMinor,
      },
    );
    return ProductTierPrice.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<void> deleteProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
  }) async {
    await _client.rpc(
      'delete_product_tier_price',
      params: {
        'p_org_id': orgId,
        'p_product_id': productId,
        'p_product_uom_id': productUomId,
        'p_tier_code': tier.wire,
      },
    );
  }

  @override
  Future<Promotion> upsertPromotion({
    required String orgId,
    String? id,
    required String code,
    required String name,
    PromotionType promoType = PromotionType.percentBps,
    required int valueInt,
    int minSubtotalMinor = 0,
    String? categoryId,
    bool autoApply = false,
    DateTime? startsAt,
    DateTime? endsAt,
    bool isActive = true,
  }) async {
    final raw = await _client.rpc(
      'upsert_promotion',
      params: {
        'p_org_id': orgId,
        'p_id': id,
        'p_code': code.trim().toUpperCase(),
        'p_name': name.trim(),
        'p_promo_type': promoType.wire,
        'p_value_int': valueInt,
        'p_min_subtotal_minor': minSubtotalMinor,
        'p_category_id': categoryId,
        'p_auto_apply': autoApply,
        'p_starts_at': startsAt?.toUtc().toIso8601String(),
        'p_ends_at': endsAt?.toUtc().toIso8601String(),
        'p_is_active': isActive,
      },
    );
    return Promotion.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  // Gene - Dec, 30, 2026: Milestone 9 & 10 BOM, serial update, floor PIN, and audit log RPC wrappers
  @override
  Future<List<ProductBomComponent>> upsertProductBom({
    required String orgId,
    required String parentProductId,
    required List<BomComponentInput> components,
  }) async {
    final raw = await _client.rpc(
      'upsert_product_bom',
      params: {
        'p_org_id': orgId,
        'p_parent_product_id': parentProductId,
        'p_components': [for (final c in components) c.toRpcJson()],
      },
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map(
          (e) =>
              ProductBomComponent.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<InventorySerial> updateInventorySerial({
    required String orgId,
    required String serialId,
    SerialStatus? status,
    DateTime? warrantyExpiresAt,
    bool clearWarranty = false,
    String? notes,
  }) async {
    final raw = await _client.rpc(
      'update_inventory_serial',
      params: {
        'p_org_id': orgId,
        'p_serial_id': serialId,
        'p_status': status?.wire,
        'p_warranty_expires_at': warrantyExpiresAt?.toUtc().toIso8601String(),
        'p_clear_warranty': clearWarranty,
        'p_notes': notes,
      },
    );
    return InventorySerial.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<OrgMemberPin> setOrgMemberPin({
    required String orgId,
    required String targetUserId,
    required String pinSalt,
    required String pinHashSha256,
  }) async {
    final raw = await _client.rpc(
      'set_org_member_pin',
      params: {
        'p_org_id': orgId,
        'p_target_user_id': targetUserId,
        'p_pin_salt': pinSalt,
        'p_pin_hash_sha256': pinHashSha256,
      },
    );
    return OrgMemberPin.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<void> clearOrgMemberPin({
    required String orgId,
    required String targetUserId,
  }) async {
    await _client.rpc(
      'clear_org_member_pin',
      params: {'p_org_id': orgId, 'p_target_user_id': targetUserId},
    );
  }

  @override
  Future<List<AuditLogEntry>> listAuditLogs({
    required String orgId,
    String? action,
    int limit = 100,
  }) async {
    final raw = await _client.rpc(
      'list_audit_logs',
      params: {'p_org_id': orgId, 'p_action': action, 'p_limit': limit},
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map((e) => AuditLogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  // Gene - Dec, 30, 2026: Milestone 11 ABC intelligence and 3-way AP invoice RPC wrappers
  @override
  Future<List<SkuIntelligenceMetric>> getInventoryIntelligence({
    required String orgId,
    int days = 30,
    String? nodeId,
  }) async {
    final raw = await _client.rpc(
      'get_inventory_intelligence',
      params: {'p_org_id': orgId, 'p_days': days, 'p_node_id': nodeId},
    );
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map(
          (e) => SkuIntelligenceMetric.fromJson(
            Map<String, dynamic>.from(e as Map),
          ),
        )
        .toList();
  }

  @override
  Future<SupplierInvoice> createSupplierInvoice({
    required String orgId,
    required String supplierId,
    required String invoiceNo,
    required List<SupplierInvoiceLineInput> lines,
    String? poId,
    int taxMinor = 0,
    DateTime? issuedAt,
    DateTime? dueAt,
    String notes = '',
    bool autoDisputeOnVariance = true,
  }) async {
    final raw = await _client.rpc(
      'create_supplier_invoice',
      params: {
        'p_org_id': orgId,
        'p_supplier_id': supplierId,
        'p_invoice_no': invoiceNo.trim(),
        'p_lines': [for (final l in lines) l.toRpcJson()],
        'p_po_id': poId,
        'p_tax_minor': taxMinor,
        'p_issued_at': issuedAt?.toUtc().toIso8601String(),
        'p_due_at': dueAt?.toUtc().toIso8601String(),
        'p_notes': notes.trim(),
        'p_auto_dispute_on_variance': autoDisputeOnVariance,
      },
    );
    return SupplierInvoice.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<SupplierInvoice> recordSupplierPayment({
    required String orgId,
    required String invoiceId,
    required int amountMinor,
    String paymentMethod = 'bank_transfer',
    String referenceNo = '',
    DateTime? paidAt,
    String notes = '',
  }) async {
    final raw = await _client.rpc(
      'record_supplier_payment',
      params: {
        'p_org_id': orgId,
        'p_invoice_id': invoiceId,
        'p_amount_minor': amountMinor,
        'p_payment_method': paymentMethod,
        'p_reference_no': referenceNo.trim(),
        'p_paid_at': paidAt?.toUtc().toIso8601String(),
        'p_notes': notes.trim(),
      },
    );
    return SupplierInvoice.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  @override
  Future<SupplierInvoice> voidSupplierInvoice({
    required String orgId,
    required String invoiceId,
    String reason = '',
  }) async {
    final raw = await _client.rpc(
      'void_supplier_invoice',
      params: {
        'p_org_id': orgId,
        'p_invoice_id': invoiceId,
        'p_reason': reason.trim(),
      },
    );
    return SupplierInvoice.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}
