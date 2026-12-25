import 'dart:async';

// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/repositories/catalog_repository.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/models/product_catalog.dart';
// import 'package:gx_sync/core/repositories/catalog_repository.dart';

class CatalogStore {
  CatalogStore({
    required CatalogRepository catalogRepository,
    required String orgId,
  }) : _catalogRepo = catalogRepository,
       _orgId = orgId {
    products = signal<List<Product>>(const []);
    // Gene - Dec, 25, 2026: track active and inactive products and product categories
    allProducts = signal<List<Product>>(const []);
    categories = signal<List<ProductCategory>>(const []);
    allCategories = signal<List<ProductCategory>>(const []);
    // Gene - Dec, 20, 2026: keep org UOMs and barcodes cached in memory instead of per-card streams
    allUoms = signal<List<ProductUom>>(const []);
    allBarcodes = signal<List<ProductBarcode>>(const []);
    searchQuery = signal<String>('');

    categoryById = computed(
      () => {for (final c in allCategories.value) c.id: c},
    );

    filteredProducts = computed(() {
      final q = searchQuery.value.trim().toLowerCase();
      if (q.isEmpty) return products.value;
      return products.value
          .where(
            (p) =>
                p.name.toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q),
          )
          .toList();
    });

    uomsByProductId = computed(() {
      final map = <String, List<ProductUom>>{};
      for (final u in allUoms.value) {
        map.putIfAbsent(u.productId, () => []).add(u);
      }
      return map;
    });

    barcodesByProductId = computed(() {
      final map = <String, List<ProductBarcode>>{};
      for (final bc in allBarcodes.value) {
        map.putIfAbsent(bc.productId, () => []).add(bc);
      }
      return map;
    });

    barcodesByUomId = computed(() {
      final map = <String, List<ProductBarcode>>{};
      for (final bc in allBarcodes.value) {
        map.putIfAbsent(bc.productUomId, () => []).add(bc);
      }
      return map;
    });

    _productsSub = catalogRepository.watchProducts(orgId).listen((list) {
      products.value = list;
    });
    _allProductsSub = catalogRepository.watchAllProducts(orgId).listen((list) {
      allProducts.value = list;
    });
    _categoriesSub = catalogRepository.watchCategories(orgId).listen((list) {
      categories.value = list;
    });
    _allCategoriesSub = catalogRepository.watchAllCategories(orgId).listen((
      list,
    ) {
      allCategories.value = list;
    });
    _uomsSub = catalogRepository.watchAllUoms(orgId).listen((list) {
      allUoms.value = list;
    });
    _barcodesSub = catalogRepository.watchAllBarcodes(orgId).listen((list) {
      allBarcodes.value = list;
    });
  }

  final CatalogRepository _catalogRepo;
  final String _orgId;

  late final Signal<List<Product>> products;
  late final Signal<List<Product>> allProducts;
  late final Signal<List<ProductCategory>> categories;
  late final Signal<List<ProductCategory>> allCategories;
  late final Signal<List<ProductUom>> allUoms;
  late final Signal<List<ProductBarcode>> allBarcodes;
  late final Signal<String> searchQuery;
  late final Computed<List<Product>> filteredProducts;
  late final Computed<Map<String, ProductCategory>> categoryById;
  late final Computed<Map<String, List<ProductUom>>> uomsByProductId;
  late final Computed<Map<String, List<ProductBarcode>>> barcodesByProductId;
  late final Computed<Map<String, List<ProductBarcode>>> barcodesByUomId;

  StreamSubscription<List<Product>>? _productsSub;
  StreamSubscription<List<Product>>? _allProductsSub;
  StreamSubscription<List<ProductCategory>>? _categoriesSub;
  StreamSubscription<List<ProductCategory>>? _allCategoriesSub;
  StreamSubscription<List<ProductUom>>? _uomsSub;
  StreamSubscription<List<ProductBarcode>>? _barcodesSub;

  Future<ResolvedBarcodeItem?> resolveBarcode(String barcode) =>
      _catalogRepo.resolveBarcode(_orgId, barcode);

  Future<void> dispose() async {
    await _productsSub?.cancel();
    await _allProductsSub?.cancel();
    await _categoriesSub?.cancel();
    await _allCategoriesSub?.cancel();
    await _uomsSub?.cancel();
    await _barcodesSub?.cancel();
  }
}
