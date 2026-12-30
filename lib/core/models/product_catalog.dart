// Gene - Dec, 30, 2026: import KitMode for virtual and assembled kit product types
import 'package:genexync/core/models/serial_kit_models.dart';

// Gene - Dec, 25, 2026: add ProductCategory and extend Product with category, tax, lot tracking, and reorder defaults
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.orgId,
    required this.code,
    required this.name,
    this.colorHex = '#1D4ED8',
    this.isActive = true,
    this.syncSeq = 0,
  });

  final String id;
  final String orgId;
  final String code;
  final String name;
  final String colorHex;
  final bool isActive;
  final int syncSeq;

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    return ProductCategory(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      colorHex: json['color_hex'] as String? ?? '#1D4ED8',
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.orgId,
    required this.sku,
    required this.name,
    required this.baseUom,
    required this.costMinor,
    required this.priceMinor,
    required this.isActive,
    required this.syncSeq,
    this.categoryId,
    this.taxRateBps,
    this.trackLots = false,
    // Gene - Dec, 30, 2026: add serial tracking and kit mode fields to Product
    this.trackSerials = false,
    this.kitMode = KitMode.none,
    // Gene - Dec, 30, 2026: add preferredSupplierId for auto-replenishment batching
    this.preferredSupplierId,
    this.reorderPointBase = 0,
    this.reorderQtyBase = 0,
    this.description = '',
  });

  final String id;
  final String orgId;
  final String sku;
  final String name;
  final String baseUom;
  final int costMinor;
  final int priceMinor;
  final bool isActive;
  final int syncSeq;
  final String? categoryId;
  final int? taxRateBps;
  final bool trackLots;
  final bool trackSerials;
  final KitMode kitMode;
  final String? preferredSupplierId;
  final int reorderPointBase;
  final int reorderQtyBase;
  final String description;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      sku: json['sku'] as String,
      name: json['name'] as String,
      baseUom: json['base_uom'] as String? ?? 'pcs',
      costMinor: (json['cost_minor'] as num?)?.toInt() ?? 0,
      priceMinor: (json['price_minor'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
      categoryId: json['category_id'] as String?,
      taxRateBps: (json['tax_rate_bps'] as num?)?.toInt(),
      trackLots: json['track_lots'] as bool? ?? false,
      trackSerials: json['track_serials'] as bool? ?? false,
      kitMode: KitMode.fromWire(json['kit_mode'] as String? ?? 'none'),
      preferredSupplierId: json['preferred_supplier_id'] as String?,
      reorderPointBase: (json['reorder_point_base'] as num?)?.toInt() ?? 0,
      reorderQtyBase: (json['reorder_qty_base'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
    );
  }
}

class ProductUom {
  const ProductUom({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.uomCode,
    required this.name,
    required this.multiplierToBase,
    required this.sellPriceMinor,
    required this.isDefaultReceive,
    required this.isDefaultSell,
    required this.syncSeq,
  });

  final String id;
  final String orgId;
  final String productId;
  final String uomCode;
  final String name;
  final int multiplierToBase;
  final int? sellPriceMinor;
  final bool isDefaultReceive;
  final bool isDefaultSell;
  final int syncSeq;

  factory ProductUom.fromJson(Map<String, dynamic> json) {
    return ProductUom(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      productId: json['product_id'] as String,
      uomCode: json['uom_code'] as String,
      name: json['name'] as String,
      multiplierToBase: (json['multiplier_to_base'] as num).toInt(),
      sellPriceMinor: (json['sell_price_minor'] as num?)?.toInt(),
      isDefaultReceive: json['is_default_receive'] as bool? ?? false,
      isDefaultSell: json['is_default_sell'] as bool? ?? false,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class ProductBarcode {
  const ProductBarcode({
    required this.id,
    required this.orgId,
    required this.productId,
    required this.productUomId,
    required this.barcode,
    required this.syncSeq,
  });

  final String id;
  final String orgId;
  final String productId;
  final String productUomId;
  final String barcode;
  final int syncSeq;

  factory ProductBarcode.fromJson(Map<String, dynamic> json) {
    return ProductBarcode(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      productId: json['product_id'] as String,
      productUomId: json['product_uom_id'] as String,
      barcode: json['barcode'] as String,
      syncSeq: (json['sync_seq'] as num?)?.toInt() ?? 0,
    );
  }
}

class ResolvedBarcodeItem {
  const ResolvedBarcodeItem({
    required this.barcode,
    required this.product,
    required this.uom,
  });

  final String barcode;
  final Product product;
  final ProductUom uom;

  int get effectiveUnitPriceMinor =>
      uom.sellPriceMinor ?? (product.priceMinor * uom.multiplierToBase);

  int toBaseQty(int inputQty) => inputQty * uom.multiplierToBase;
}
