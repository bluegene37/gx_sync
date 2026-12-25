// Gene - Dec, 25, 2026: modular Milestone 2 demo backend handlers (org settings, categories, invites, UOM/barcode edits)
part of '../local_demo_backend.dart';

extension LocalDemoGovernanceExt on LocalDemoBackend {
  void _seedMilestone2Governance() {
    _orgSettings[LocalDemoBackend.demoOrgId] = OrgSettings(
      orgId: LocalDemoBackend.demoOrgId,
      currencyCode: 'USD',
      currencySymbol: r'$',
      defaultTaxRateBps: 800,
      taxInclusive: false,
      receiptHeader: 'Acme Retail Demo Store',
      receiptFooter: 'Thank you for shopping with Acme Retail!',
      lowStockDefaultThreshold: 25,
      skuPrefix: 'ACM',
      updatedAt: DateTime.now().toUtc(),
      syncSeq: _nextSeq(),
    );

    _categories[LocalDemoBackend.catBeveragesId] = ProductCategory(
      id: LocalDemoBackend.catBeveragesId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'BEV',
      name: 'Beverages',
      colorHex: '#1D4ED8',
      isActive: true,
      syncSeq: _nextSeq(),
    );
    _categories[LocalDemoBackend.catSnacksId] = ProductCategory(
      id: LocalDemoBackend.catSnacksId,
      orgId: LocalDemoBackend.demoOrgId,
      code: 'SNK',
      name: 'Snacks & Pantry',
      colorHex: '#046C4E',
      isActive: true,
      syncSeq: _nextSeq(),
    );

    // Attach default categories and reorder thresholds to seeded products.
    final water = _products[LocalDemoBackend.prodWaterId];
    if (water != null) {
      _products[water.id] = Product(
        id: water.id,
        orgId: water.orgId,
        sku: water.sku,
        name: water.name,
        baseUom: water.baseUom,
        costMinor: water.costMinor,
        priceMinor: water.priceMinor,
        isActive: water.isActive,
        syncSeq: _nextSeq(),
        categoryId: LocalDemoBackend.catBeveragesId,
        reorderPointBase: 48,
        reorderQtyBase: 120,
        trackLots: true,
        description: 'Purified spring water 500ml bottle',
      );
    }
    final coffee = _products[LocalDemoBackend.prodCoffeeId];
    if (coffee != null) {
      _products[coffee.id] = Product(
        id: coffee.id,
        orgId: coffee.orgId,
        sku: coffee.sku,
        name: coffee.name,
        baseUom: coffee.baseUom,
        costMinor: coffee.costMinor,
        priceMinor: coffee.priceMinor,
        isActive: coffee.isActive,
        syncSeq: _nextSeq(),
        categoryId: LocalDemoBackend.catBeveragesId,
        reorderPointBase: 24,
        reorderQtyBase: 60,
        trackLots: true,
        description: 'Medium roast whole coffee beans 250g',
      );
    }
    final chips = _products[LocalDemoBackend.prodChipsId];
    if (chips != null) {
      _products[chips.id] = Product(
        id: chips.id,
        orgId: chips.orgId,
        sku: chips.sku,
        name: chips.name,
        baseUom: chips.baseUom,
        costMinor: chips.costMinor,
        priceMinor: chips.priceMinor,
        isActive: chips.isActive,
        syncSeq: _nextSeq(),
        categoryId: LocalDemoBackend.catSnacksId,
        reorderPointBase: 30,
        reorderQtyBase: 80,
        trackLots: false,
        description: 'Kettle cooked sea salt potato chips 100g',
      );
    }
  }
}
