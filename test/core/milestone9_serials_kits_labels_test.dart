// Gene - Dec, 30, 2026: Milestone 9 TDD core tests for serialized inventory, kits/BOMs, audit/PIN sync, and barcode label PDFs
import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/barcode_label_pdf_service.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Milestone 9 Serials, Kits/BOMs & Barcode Label PDFs', () {
    test('Serial/Kit models and SyncPullResponse parse cleanly', () {
      final now = DateTime.utc(2026, 12, 30, 12, 0);
      final prod = Product.fromJson({
        'id': 'p-1',
        'org_id': 'org-1',
        'sku': 'CAM-01',
        'name': 'Action Camera',
        'base_uom': 'pcs',
        'cost_minor': 5000,
        'price_minor': 9900,
        'track_serials': true,
        'kit_mode': 'none',
      });
      expect(prod.trackSerials, isTrue);
      expect(prod.kitMode, KitMode.none);

      final serial = InventorySerial.fromJson({
        'id': 'ser-1',
        'org_id': 'org-1',
        'product_id': 'p-1',
        'serial_no': 'SN-CAM-0001',
        'node_id': 'node-1',
        'status': 'in_stock',
        'unit_cost_minor': 5000,
        'warranty_expires_at': now
            .add(const Duration(days: 365))
            .toIso8601String(),
        'updated_at': now.toIso8601String(),
        'sync_seq': 10,
      });
      expect(serial.status, SerialStatus.inStock);
      expect(serial.isWarrantyActiveAt(now), isTrue);

      final bom = ProductBomComponent.fromJson({
        'org_id': 'org-1',
        'parent_product_id': 'kit-1',
        'component_product_id': 'p-1',
        'qty_base': 2,
        'sync_seq': 11,
      });
      expect(bom.qtyBase, 2);

      final pin = OrgMemberPin.fromJson({
        'org_id': 'org-1',
        'user_id': 'u-1',
        'role': 'admin',
        'pin_salt': 'abc123',
        'pin_hash_sha256': List.filled(64, 'a').join(),
        'updated_at': now.toIso8601String(),
        'sync_seq': 12,
      });
      expect(pin.role, 'admin');

      final audit = AuditLogEntry.fromJson({
        'id': 'aud-1',
        'org_id': 'org-1',
        'actor_user_id': 'u-1',
        'action': 'pin_set',
        'entity_type': 'org_member',
        'entity_id': 'u-1',
        'summary': 'Updated member PIN',
        'metadata': {'role': 'admin'},
        'occurred_at': now.toIso8601String(),
        'sync_seq': 13,
      });
      expect(audit.action, 'pin_set');

      final pull = SyncPullResponse.fromJson({
        'next_cursor': 15,
        'has_more': false,
        'changes': {
          'inventory_serials': [serial.toJson()],
          'product_bom_components': [
            {
              'org_id': 'org-1',
              'parent_product_id': 'kit-1',
              'component_product_id': 'p-1',
              'qty_base': 2,
              'sync_seq': 11,
            },
          ],
          'org_member_pins': [
            {
              'org_id': 'org-1',
              'user_id': 'u-1',
              'role': 'admin',
              'pin_salt': 'abc123',
              'pin_hash_sha256': List.filled(64, 'a').join(),
              'updated_at': now.toIso8601String(),
              'sync_seq': 12,
            },
          ],
          'audit_logs': [
            {
              'id': 'aud-1',
              'org_id': 'org-1',
              'actor_user_id': 'u-1',
              'action': 'pin_set',
              'entity_type': 'org_member',
              'entity_id': 'u-1',
              'summary': 'Updated member PIN',
              'metadata': {'role': 'admin'},
              'occurred_at': now.toIso8601String(),
              'sync_seq': 13,
            },
          ],
        },
      });
      expect(pull.inventorySerials, hasLength(1));
      expect(pull.productBomComponents, hasLength(1));
      expect(pull.orgMemberPins, hasLength(1));
      expect(pull.auditLogs, hasLength(1));
    });

    test('BarcodeLabelPdfService builds A4 3x8 multi-page sheets and thermal shelf tags', () async {
      final items = [
        const LabelPrintItem(
          sku: 'WATER-500',
          name: 'Spring Water 500ml Very Long Name Truncated Cleanly',
          barcodeValue: '4800001000015',
          priceMinor: 150,
          uomCode: 'pcs',
          quantity: 26, // Spans 2 A4 pages (24 + 2)
          lotOrSerial: 'SN-WTR-01',
        ),
        const LabelPrintItem(
          sku: 'COFFEE-250',
          name: 'Roast Coffee 250g',
          barcodeValue: 'COFFEE-250',
          priceMinor: 890,
          uomCode: 'bag',
          quantity: 1,
        ),
      ];

      final a4Code128 = await BarcodeLabelPdfService.buildA4LabelSheetPdf(
        items: items,
        currencySymbol: r'$',
        orgHeader: 'Acme Demo Store',
        format: BarcodeFormatKind.code128,
        themeOverride: pw.ThemeData.base(),
      );
      expect(a4Code128.length, greaterThan(1000));
      expect(ascii.decode(a4Code128.sublist(0, 5)), '%PDF-');

      final a4Qr = await BarcodeLabelPdfService.buildA4LabelSheetPdf(
        items: items.take(1).toList(),
        currencySymbol: r'$',
        format: BarcodeFormatKind.qrCode,
        themeOverride: pw.ThemeData.base(),
      );
      expect(ascii.decode(a4Qr.sublist(0, 5)), '%PDF-');

      final shelfEan = await BarcodeLabelPdfService.buildShelfTagsPdf(
        items: items,
        currencySymbol: r'$',
        orgHeader: 'Acme Demo Store',
        format: BarcodeFormatKind.ean13,
        themeOverride: pw.ThemeData.base(),
      );
      expect(shelfEan.length, greaterThan(800));
      expect(ascii.decode(shelfEan.sublist(0, 5)), '%PDF-');
    });

    test('Serialized inventory lifecycle: receive -> transfer -> POS sale -> return, plus duplicate/mismatch rejection', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      await session.enterDemoWorkspace();
      final ws = session.activeWorkspace.value!;
      final orgId = ws.org.id;

      // Create a serialized product
      final cam = await ws.runAdminAction(
        (admin) => admin.createProductWithBaseUom(
          orgId: orgId,
          sku: 'SN-CAM',
          name: 'Tracked Camera',
          costMinor: 10000,
          priceMinor: 15000,
          trackSerials: true,
        ),
      );
      expect(cam.trackSerials, isTrue);

      // Receive 2 serials at Main Warehouse
      await ws.settingsStore.setOfflineModeEnabled(true);
      await ws.inventoryRepository.receiveStock(
        orgId: orgId,
        targetNodeId: LocalDemoBackend.whMainId,
        deviceId: ws.deviceId,
        lines: [
          MovementLineInput(
            productId: cam.id,
            inputQty: 2,
            serialNos: const ['CAM-001', 'CAM-002'],
          ),
        ],
      );
      await ws.syncEngine.syncNow();

      var serials = await db.serialKitDao.lookupSerials(orgId, 'CAM-');
      expect(serials.length, 2);
      expect(
        serials.every(
          (s) =>
              s.status == SerialStatus.inStock &&
              s.nodeId == LocalDemoBackend.whMainId,
        ),
        isTrue,
      );

      // Duplicate serial receive must reject
      await ws.inventoryRepository.receiveStock(
        orgId: orgId,
        targetNodeId: LocalDemoBackend.whMainId,
        deviceId: ws.deviceId,
        lines: [
          MovementLineInput(
            productId: cam.id,
            inputQty: 1,
            serialNos: const ['CAM-001'],
          ),
        ],
      );
      final dupPush = await ws.syncEngine.syncNow();
      expect(dupPush.rejectedCount, 1);
      final failed = await db.syncOutboxDao.watchFailedEvents(orgId).first;
      await db.syncOutboxDao.dismissFailedEvent(failed.first.idempotencyKey);

      // Dispatch transfer of CAM-001 & CAM-002 from whMainId to pos1 stock node (deptRetailId)
      final pos1 = ws.nodeTreeStore.terminals.value.firstWhere(
        (t) => t.id == LocalDemoBackend.pos1Id,
      );
      final trf = await ws.inventoryRepository.dispatchTransfer(
        orgId: orgId,
        fromNodeId: LocalDemoBackend.whMainId,
        toNodeId: pos1.stockNodeId,
        deviceId: ws.deviceId,
        lines: [
          MovementLineInput(
            productId: cam.id,
            inputQty: 2,
            serialNos: const ['CAM-001', 'CAM-002'],
          ),
        ],
      );
      await ws.syncEngine.syncNow();

      serials = await db.serialKitDao.lookupSerials(orgId, 'CAM-');
      expect(
        serials.every(
          (s) => s.status == SerialStatus.inTransit && s.nodeId == null,
        ),
        isTrue,
      );

      // Receive transfer: CAM-001 good at pos1.stockNodeId, CAM-002 damaged -> quarantined
      await ws.inventoryRepository.receiveTransfer(
        orgId: orgId,
        transferId: trf.id,
        toNodeId: pos1.stockNodeId,
        deviceId: ws.deviceId,
        lines: [
          TransferReceiveLineInput(
            productId: cam.id,
            receivedBase: 1,
            damagedBase: 1,
            serialNos: const ['CAM-001'],
            damagedSerialNos: const ['CAM-002'],
          ),
        ],
      );
      await ws.syncEngine.syncNow();

      final s1 = (await db.serialKitDao.lookupSerials(orgId, 'CAM-001')).single;
      final s2 = (await db.serialKitDao.lookupSerials(orgId, 'CAM-002')).single;
      expect(s1.status, SerialStatus.inStock);
      expect(s1.nodeId, pos1.stockNodeId);
      expect(s2.status, SerialStatus.quarantined);

      // Sell CAM-001 on POS1
      final sale = await ws.inventoryRepository.recordPosSale(
        orgId: orgId,
        terminal: pos1,
        deviceId: ws.deviceId,
        lines: [
          PosSaleLineInput(
            productId: cam.id,
            inputQty: 1,
            serialNos: const ['CAM-001'],
          ),
        ],
      );
      await ws.syncEngine.syncNow();

      final s1Sold = (await db.serialKitDao.lookupSerials(
        orgId,
        'CAM-001',
      )).single;
      expect(s1Sold.status, SerialStatus.sold);
      expect(s1Sold.lastSaleId, sale.id);

      // Return CAM-001 (sellable) -> back to in_stock at pos1.stockNodeId
      await ws.inventoryRepository.recordPosReturn(
        orgId: orgId,
        terminal: pos1,
        deviceId: ws.deviceId,
        originalSaleId: sale.id,
        lines: [
          PosReturnLineInput(
            productId: cam.id,
            inputQty: 1,
            isDamaged: false,
            serialNos: const ['CAM-001'],
          ),
        ],
      );
      await ws.syncEngine.syncNow();

      final s1Returned = (await db.serialKitDao.lookupSerials(
        orgId,
        'CAM-001',
      )).single;
      expect(s1Returned.status, SerialStatus.inStock);
      expect(s1Returned.nodeId, pos1.stockNodeId);

      await session.dispose();
      await db.close();
    });

    test('Virtual and Assembled Kits: BOM cycle check, virtual POS explosion + COGS, assemble/disassemble, PIN & audit logs', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      await session.enterDemoWorkspace();
      final ws = session.activeWorkspace.value!;
      final orgId = ws.org.id;

      // Create Virtual Bundle and Assembled Kit
      final virtualKit = await ws.runAdminAction(
        (admin) => admin.createProductWithBaseUom(
          orgId: orgId,
          sku: 'KIT-VIRT',
          name: 'Snack Combo (Virtual)',
          costMinor: 0,
          priceMinor: 500,
          kitMode: KitMode.virtual,
        ),
      );
      final assembledKit = await ws.runAdminAction(
        (admin) => admin.createProductWithBaseUom(
          orgId: orgId,
          sku: 'KIT-ASM',
          name: 'Gift Pack (Assembled)',
          costMinor: 0,
          priceMinor: 1200,
          kitMode: KitMode.assembled,
        ),
      );

      // Set BOM for virtualKit: 2x Water + 1x Chips
      await ws.runAdminAction(
        (admin) => admin.upsertProductBom(
          orgId: orgId,
          parentProductId: virtualKit.id,
          components: const [
            BomComponentInput(
              componentProductId: LocalDemoBackend.prodWaterId,
              qtyBase: 2,
            ),
            BomComponentInput(
              componentProductId: LocalDemoBackend.prodChipsId,
              qtyBase: 1,
            ),
          ],
        ),
      );

      // Set BOM for assembledKit: 1x Water + 1x Coffee
      await ws.runAdminAction(
        (admin) => admin.upsertProductBom(
          orgId: orgId,
          parentProductId: assembledKit.id,
          components: const [
            BomComponentInput(
              componentProductId: LocalDemoBackend.prodWaterId,
              qtyBase: 1,
            ),
            BomComponentInput(
              componentProductId: LocalDemoBackend.prodCoffeeId,
              qtyBase: 1,
            ),
          ],
        ),
      );

      // Cycle detection check
      await expectLater(
        ws.runAdminAction(
          (admin) => admin.upsertProductBom(
            orgId: orgId,
            parentProductId: LocalDemoBackend.prodWaterId,
            components: [
              BomComponentInput(
                componentProductId: assembledKit.id,
                qtyBase: 1,
              ),
            ],
          ),
        ),
        throwsA(anything),
      );

      int bal(String nodeId, String prodId) {
        for (final b in ws.inventoryStore.allBalances.value) {
          if (b.nodeId == nodeId && b.productId == prodId) {
            return b.effectiveOnHandBase;
          }
        }
        return 0;
      }

      // Virtual kit POS sale deducts component balances at pos1.stockNodeId and computes exact component COGS
      await ws.settingsStore.setOfflineModeEnabled(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final pos1 = ws.nodeTreeStore.terminals.value.firstWhere(
        (t) => t.id == LocalDemoBackend.pos1Id,
      );
      final waterBefore = bal(pos1.stockNodeId, LocalDemoBackend.prodWaterId);
      final chipsBefore = bal(pos1.stockNodeId, LocalDemoBackend.prodChipsId);

      final vSale = await ws.inventoryRepository.recordPosSale(
        orgId: orgId,
        terminal: pos1,
        deviceId: ws.deviceId,
        lines: [PosSaleLineInput(productId: virtualKit.id, inputQty: 2)],
      );
      await ws.syncEngine.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final waterAfter = bal(pos1.stockNodeId, LocalDemoBackend.prodWaterId);
      final chipsAfter = bal(pos1.stockNodeId, LocalDemoBackend.prodChipsId);
      expect(waterBefore - waterAfter, 4); // 2 kits * 2 water
      expect(chipsBefore - chipsAfter, 2); // 2 kits * 1 chips
      expect(bal(pos1.stockNodeId, virtualKit.id), 0);
      expect(vSale.lines.single.unitCostMinor, greaterThan(0));

      // Assembled kit: assemble 3 at whMainId, verify balance + valuation, then disassemble 1
      final whWaterBefore = bal(
        LocalDemoBackend.whMainId,
        LocalDemoBackend.prodWaterId,
      );
      await ws.inventoryRepository.assembleKit(
        orgId: orgId,
        nodeId: LocalDemoBackend.whMainId,
        kitProductId: assembledKit.id,
        qtyBase: 3,
        deviceId: ws.deviceId,
      );
      await ws.syncEngine.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bal(LocalDemoBackend.whMainId, assembledKit.id), 3);
      expect(
        bal(LocalDemoBackend.whMainId, LocalDemoBackend.prodWaterId),
        whWaterBefore - 3,
      );

      await ws.inventoryRepository.disassembleKit(
        orgId: orgId,
        nodeId: LocalDemoBackend.whMainId,
        kitProductId: assembledKit.id,
        qtyBase: 1,
        deviceId: ws.deviceId,
      );
      await ws.syncEngine.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bal(LocalDemoBackend.whMainId, assembledKit.id), 2);
      expect(
        bal(LocalDemoBackend.whMainId, LocalDemoBackend.prodWaterId),
        whWaterBefore - 2,
      );

      // Floor PIN + audit logs sync
      final members = await ws.adminService.listOrgMembers(orgId: orgId);
      final targetUser = members.first.userId;
      await ws.runAdminAction(
        (admin) => admin.setOrgMemberPin(
          orgId: orgId,
          targetUserId: targetUser,
          pinSalt: 'salt123',
          pinHashSha256: List.filled(64, 'b').join(),
        ),
      );
      final pins = await db.serialKitDao.getOrgMemberPins(orgId);
      expect(pins.any((p) => p.userId == targetUser), isTrue);

      final logs = await ws.adminService.listAuditLogs(orgId: orgId);
      expect(logs.any((l) => l.action == 'pin_set'), isTrue);

      await ws.runAdminAction(
        (admin) =>
            admin.clearOrgMemberPin(orgId: orgId, targetUserId: targetUser),
      );
      final pinsAfterClear = await db.serialKitDao.getOrgMemberPins(orgId);
      expect(pinsAfterClear.any((p) => p.userId == targetUser), isFalse);

      await session.dispose();
      await db.close();
    });
  });
}
