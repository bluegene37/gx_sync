// Gene - Dec, 25, 2026: Milestone 2 unit and integration tests for CSV codec, synced OrgSettings, categories, UOM/barcode tombstones, and team invites
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/utils/csv_codec.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('CSV Codec & Catalog CSV Validator', () {
    test('encodes and decodes quoted commas, quotes, newlines, and BOM', () {
      final csv = CsvCodec.encode([
        ['sku', 'name', 'note'],
        ['SKU-1', 'Coffee, "Dark Roast"', 'Line1\nLine2'],
      ]);
      final decoded = CsvCodec.decode('\uFEFF$csv');
      expect(decoded.length, 2);
      expect(decoded[1][0], 'SKU-1');
      expect(decoded[1][1], 'Coffee, "Dark Roast"');
      expect(decoded[1][2], 'Line1\nLine2');
    });

    test('validates catalog CSV rows and catches duplicate SKUs & bad prices', () {
      const raw =
          'sku,name,base_uom,cost,price,barcode,category_code,reorder_point,reorder_qty,track_lots,opening_qty\n'
          'TEA-01,Iced Tea 500ml,pcs,0.80,1.50,480099900001,BEV,12,48,true,24\n'
          'WATER-500,Duplicate Existing,pcs,0.80,1.50,,BEV,0,0,false,0\n'
          'BAD-PRICE,Bad Price Item,pcs,1.00,abc,,SNK,0,0,false,0';
      final result = CatalogCsvHelper.parseCatalogCsv(
        raw,
        existingSkus: {'WATER-500'},
      );
      expect(result.validRows.length, 1);
      expect(result.validRows.first.sku, 'TEA-01');
      expect(result.validRows.first.costMinor, 80);
      expect(result.validRows.first.priceMinor, 150);
      expect(result.validRows.first.trackLots, isTrue);
      expect(result.validRows.first.openingQtyBase, 24);
      expect(result.errors.length, 2);
    });
  });

  group('Milestone 2 Sync, Categories, OrgSettings, UOM/Barcode & Invitations', () {
    test('syncs OrgSettings, categories, UOM/barcode tombstones, and invites', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final backend = LocalDemoBackend();
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );

      await session.enterDemoWorkspace(backend: backend);
      final ws = session.activeWorkspace.value!;
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Seeded org settings & categories pulled into Drift.
      expect(ws.orgSettingsStore.settings.value.defaultTaxRateBps, 800);
      expect(ws.catalogStore.categories.value.length, 2);

      // Update org settings via admin action and verify reactive store updates.
      await ws.runAdminAction(
        (admin) => admin.upsertOrgSettings(
          OrgSettings(
            orgId: ws.org.id,
            currencyCode: 'PHP',
            currencySymbol: '₱',
            defaultTaxRateBps: 1200,
            taxInclusive: true,
            receiptHeader: 'Manila Flagship',
            receiptFooter: 'Salamat!',
            lowStockDefaultThreshold: 20,
            skuPrefix: 'MNL',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(ws.orgSettingsStore.settings.value.currencySymbol, '₱');
      expect(ws.orgSettingsStore.settings.value.defaultTaxRateBps, 1200);
      expect(ws.orgSettingsStore.settings.value.taxInclusive, isTrue);

      // Create & delete a category and confirm tombstone removes it locally.
      final cat = await ws.runAdminAction(
        (admin) => admin.createProductCategory(
          orgId: ws.org.id,
          code: 'DAIRY',
          name: 'Chilled Dairy',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(
        ws.catalogStore.categories.value.any((c) => c.id == cat.id),
        isTrue,
      );
      await ws.runAdminAction(
        (admin) =>
            admin.deleteProductCategory(orgId: ws.org.id, categoryId: cat.id),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(
        ws.catalogStore.categories.value.any((c) => c.id == cat.id),
        isFalse,
      );

      // Update UOM and delete barcode with tombstone sync.
      final uom = await ws.runAdminAction(
        (admin) => admin.addProductUom(
          orgId: ws.org.id,
          productId: LocalDemoBackend.prodChipsId,
          uomCode: 'pack4',
          name: '4-Pack Chips',
          multiplierToBase: 4,
          sellPriceMinor: 800,
          barcode: '480099911111',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final updatedUom = await ws.runAdminAction(
        (admin) => admin.updateProductUom(
          orgId: ws.org.id,
          uomId: uom.id,
          name: 'Value 4-Pack',
          sellPriceMinor: 780,
          isDefaultReceive: false,
          isDefaultSell: false,
        ),
      );
      expect(updatedUom.sellPriceMinor, 780);

      final bc = ws.catalogStore.allBarcodes.value.firstWhere(
        (b) => b.barcode == '480099911111',
      );
      await ws.runAdminAction(
        (admin) =>
            admin.deleteProductBarcode(orgId: ws.org.id, barcodeId: bc.id),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(
        ws.catalogStore.allBarcodes.value.any((b) => b.id == bc.id),
        isFalse,
      );

      await ws.runAdminAction(
        (admin) => admin.deleteProductUom(orgId: ws.org.id, uomId: uom.id),
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(ws.catalogStore.allUoms.value.any((u) => u.id == uom.id), isFalse);

      // Team invitation lifecycle: create -> accept, create -> revoke.
      final inv1 = await ws.runAdminAction(
        (admin) => admin.createOrgInvitation(
          orgId: ws.org.id,
          email: 'cashier1@example.com',
          role: 'cashier',
          scopedNodeId: LocalDemoBackend.branch1Id,
        ),
      );
      expect(inv1.inviteCode, startsWith('GX-'));
      expect(inv1.isPending, isTrue);

      final joined = await backend.acceptOrgInvitation(
        inviteCode: inv1.inviteCode,
      );
      expect(joined.role, 'cashier');
      expect(joined.scopedNodeId, LocalDemoBackend.branch1Id);

      final inv2 = await ws.runAdminAction(
        (admin) => admin.createOrgInvitation(
          orgId: ws.org.id,
          email: 'temp@example.com',
          role: 'warehouse_manager',
        ),
      );
      final revoked = await ws.runAdminAction(
        (admin) =>
            admin.revokeOrgInvitation(orgId: ws.org.id, invitationId: inv2.id),
      );
      expect(revoked.status, OrgInvitationStatus.revoked);

      await session.dispose();
      await db.close();
    });
  });
}
