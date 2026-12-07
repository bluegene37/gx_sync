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
  })  : _catalogRepo = catalogRepository,
        _orgId = orgId {
    products = signal<List<Product>>(const []);
    searchQuery = signal<String>('');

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

    _productsSub = catalogRepository.watchProducts(orgId).listen((list) {
      products.value = list;
    });
  }

  final CatalogRepository _catalogRepo;
  final String _orgId;

  late final Signal<List<Product>> products;
  late final Signal<String> searchQuery;
  late final Computed<List<Product>> filteredProducts;

  StreamSubscription<List<Product>>? _productsSub;

  Future<ResolvedBarcodeItem?> resolveBarcode(String barcode) =>
      _catalogRepo.resolveBarcode(_orgId, barcode);

  Future<void> dispose() async {
    await _productsSub?.cancel();
  }
}
