// Gene - Dec, 30, 2026: import AP models for 3-way supplier invoice and payment contracts
import 'package:genexync/core/models/ap_audit_models.dart';
// Gene - Dec, 30, 2026: import serial/kit models for BOM, serial, PIN, and audit log contracts
import 'package:genexync/core/models/serial_kit_models.dart';
// Gene - Dec, 30, 2026: import CRM models for customer, tier pricing, and promotion contracts
import 'package:genexync/core/models/crm_models.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
// Gene - Dec, 20, 2026: import models for ledger history, POS sales, and org members
// Gene - Dec, 25, 2026: import org settings and invitation models
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
// Gene - Dec, 25, 2026: import PosShift for commercial shift management RPCs
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_ledger_entry.dart';
import 'package:genexync/core/models/stock_node.dart';
// Gene - Dec, 25, 2026: import Milestone 5 warehouse operations and Milestone 6 analytics models
import 'package:genexync/core/models/analytics_models.dart';
import 'package:genexync/core/models/warehouse_ops.dart';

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
    String? categoryId,
    int? taxRateBps,
    bool trackLots = false,
    bool trackSerials = false,
    KitMode kitMode = KitMode.none,
    String? preferredSupplierId,
    int reorderPointBase = 0,
    int reorderQtyBase = 0,
    String description = '',
  });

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
  });

  // Gene - Dec, 25, 2026: category, UOM edit/delete, barcode delete, org settings, and team invite contracts
  Future<ProductCategory> createProductCategory({
    required String orgId,
    required String code,
    required String name,
    String colorHex = '#1D4ED8',
  });

  Future<ProductCategory> updateProductCategory({
    required String orgId,
    required String categoryId,
    required String name,
    required String colorHex,
    required bool isActive,
  });

  Future<void> deleteProductCategory({
    required String orgId,
    required String categoryId,
  });

  Future<ProductUom> updateProductUom({
    required String orgId,
    required String uomId,
    required String name,
    int? sellPriceMinor,
    bool isDefaultReceive = false,
    bool isDefaultSell = false,
  });

  Future<void> deleteProductUom({required String orgId, required String uomId});

  Future<void> deleteProductBarcode({
    required String orgId,
    required String barcodeId,
  });

  Future<OrgSettings> upsertOrgSettings(OrgSettings settings);

  Future<List<OrgInvitation>> listOrgInvitations({required String orgId});

  Future<OrgInvitation> createOrgInvitation({
    required String orgId,
    required String email,
    required String role,
    String? scopedNodeId,
  });

  Future<OrgInvitation> revokeOrgInvitation({
    required String orgId,
    required String invitationId,
  });

  Future<OrgSummary> acceptOrgInvitation({required String inviteCode});

  // Gene - Dec, 25, 2026: POS cashier shift and cash drawer operations
  Future<List<PosShift>> listPosShifts({
    required String orgId,
    String? terminalId,
    int limit = 30,
  });

  Future<PosShift> openPosShift({
    required String orgId,
    required String terminalId,
    required int openingFloatMinor,
    String notes = '',
  });

  Future<PosShiftCashMovement> recordPosCashMovement({
    required String orgId,
    required String shiftId,
    required CashMovementType movementType,
    required int amountMinor,
    required String reason,
  });

  Future<PosShift> closePosShift({
    required String orgId,
    required String shiftId,
    required int countedCashMinor,
    String notes = '',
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

  // Gene - Dec, 25, 2026: Milestone 5 reorder policies, suppliers, and purchase orders RPCs
  Future<NodeReorderPolicy> upsertReorderPolicy({
    required String orgId,
    required String nodeId,
    required String productId,
    required int minStockBase,
    required int reorderQtyBase,
  });

  Future<Supplier> createSupplier({
    required String orgId,
    required String code,
    required String name,
    String contactName = '',
    String email = '',
    String phone = '',
    String address = '',
    int leadTimeDays = 3,
  });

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
  });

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
  });

  Future<PurchaseOrder> updatePurchaseOrderStatus({
    required String orgId,
    required String poId,
    required PurchaseOrderStatus status,
  });

  // Gene - Dec, 25, 2026: Milestone 6 executive valuation, sales margin, top SKU, and shrinkage analytics RPCs
  Future<InventoryValuationSummary> getInventoryValuationSummary({
    required String orgId,
    String? nodeId,
  });

  Future<SalesAnalyticsReport> getSalesAnalytics({
    required String orgId,
    int days = 30,
    String? nodeId,
  });

  Future<List<TopProductMetric>> getTopProductsAnalytics({
    required String orgId,
    int days = 30,
    int limit = 10,
  });

  Future<ShrinkageSummary> getShrinkageSummary({
    required String orgId,
    int days = 30,
  });

  // Gene - Dec, 30, 2026: Milestone 8 Customer CRM, store credit, loyalty, tier pricing, and promotion contracts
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
  });

  Future<Customer> adjustCustomerStoreCredit({
    required String orgId,
    required String customerId,
    required int deltaMinor,
    String note = '',
  });

  Future<Customer> adjustCustomerLoyalty({
    required String orgId,
    required String customerId,
    required int deltaPoints,
    String note = '',
  });

  Future<ProductTierPrice> upsertProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
    required int priceMinor,
  });

  Future<void> deleteProductTierPrice({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
  });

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
  });

  // Gene - Dec, 30, 2026: Milestone 9 & 10 BOM, serial update, floor PIN, and audit log contracts
  Future<List<ProductBomComponent>> upsertProductBom({
    required String orgId,
    required String parentProductId,
    required List<BomComponentInput> components,
  });

  Future<InventorySerial> updateInventorySerial({
    required String orgId,
    required String serialId,
    SerialStatus? status,
    DateTime? warrantyExpiresAt,
    bool clearWarranty = false,
    String? notes,
  });

  Future<OrgMemberPin> setOrgMemberPin({
    required String orgId,
    required String targetUserId,
    required String pinSalt,
    required String pinHashSha256,
  });

  Future<void> clearOrgMemberPin({
    required String orgId,
    required String targetUserId,
  });

  Future<List<AuditLogEntry>> listAuditLogs({
    required String orgId,
    String? action,
    int limit = 100,
  });

  // Gene - Dec, 30, 2026: Milestone 11 ABC inventory intelligence and 3-way AP invoice RPCs
  Future<List<SkuIntelligenceMetric>> getInventoryIntelligence({
    required String orgId,
    int days = 30,
    String? nodeId,
  });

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
  });

  Future<SupplierInvoice> recordSupplierPayment({
    required String orgId,
    required String invoiceId,
    required int amountMinor,
    String paymentMethod = 'bank_transfer',
    String referenceNo = '',
    DateTime? paidAt,
    String notes = '',
  });

  Future<SupplierInvoice> voidSupplierInvoice({
    required String orgId,
    required String invoiceId,
    String reason = '',
  });
}

class PurchaseOrderLineInput {
  const PurchaseOrderLineInput({
    required this.productId,
    this.inputUomId,
    required this.orderedBase,
    required this.unitCostMinor,
  });

  final String productId;
  final String? inputUomId;
  final int orderedBase;
  final int unitCostMinor;

  Map<String, dynamic> toRpcJson() => {
    'product_id': productId,
    if (inputUomId != null) 'input_uom_id': inputUomId,
    'ordered_base': orderedBase,
    'unit_cost_minor': unitCostMinor,
  };
}
