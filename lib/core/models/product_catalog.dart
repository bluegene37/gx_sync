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
