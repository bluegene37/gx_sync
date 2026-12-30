// Gene - Dec, 30, 2026: Milestone 10 TDD core tests for PinHasher, HidScannerService, ThermalPrinterTransport, PrinterProfile, and audit logs
import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/hid_scanner_service.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/services/printer/printer_transport.dart';
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/utils/pin_hasher.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('PinHasher', () {
    test('validates 4-8 digit format and generates 16-byte hex salts', () {
      expect(PinHasher.isValidPinFormat('1234'), isTrue);
      expect(PinHasher.isValidPinFormat('00000000'), isTrue);
      expect(PinHasher.isValidPinFormat('123'), isFalse);
      expect(PinHasher.isValidPinFormat('123456789'), isFalse);
      expect(PinHasher.isValidPinFormat('12a4'), isFalse);
      expect(PinHasher.isValidPinFormat(' 1234'), isFalse);

      final s1 = PinHasher.generateSalt(random: Random(1));
      final s2 = PinHasher.generateSalt(random: Random(2));
      expect(s1, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(s2, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(s1, isNot(s2));
    });

    test('hashes and verifies salted SHA-256 PINs in constant time', () {
      const salt = '00112233445566778899aabbccddeeff';
      final hash = PinHasher.hashPin(pin: '4826', salt: salt);
      expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(
        PinHasher.verifyPin(
          pin: '4826',
          salt: salt,
          expectedHash: hash.toUpperCase(),
        ),
        isTrue,
      );
      expect(
        PinHasher.verifyPin(pin: '9999', salt: salt, expectedHash: hash),
        isFalse,
      );
      expect(
        PinHasher.verifyPin(pin: '4826', salt: 'different', expectedHash: hash),
        isFalse,
      );
      expect(
        PinHasher.verifyPin(pin: '4826', salt: salt, expectedHash: 'short'),
        isFalse,
      );
    });
  });

  group('HidScannerService', () {
    test('captures rapid wedge burst and consumes unfocused Enter', () async {
      final scanner = HidScannerService();
      addTearDown(scanner.dispose);

      final scans = <String>[];
      final sub = scanner.onScan.listen(scans.add);
      addTearDown(sub.cancel);

      var t = DateTime.utc(2026, 12, 30, 12, 0, 0);
      const barcode = '480000100024';

      // Simulate Shift modifier followed by rapid keystrokes (12ms gap)
      expect(
        scanner.handleKeyData(
          key: LogicalKeyboardKey.shiftLeft,
          character: null,
          isKeyDown: true,
          timestamp: t,
          editableTextFocused: false,
        ),
        isFalse,
      );

      for (var i = 0; i < barcode.length; i++) {
        t = t.add(const Duration(milliseconds: 12));
        final ch = barcode[i];
        expect(
          scanner.handleKeyData(
            key: LogicalKeyboardKey(0x30 + i),
            character: ch,
            isKeyDown: true,
            timestamp: t,
            editableTextFocused: false,
          ),
          isFalse,
        );
      }

      t = t.add(const Duration(milliseconds: 15));
      final consumed = scanner.handleKeyData(
        key: LogicalKeyboardKey.enter,
        character: '\n',
        isKeyDown: true,
        timestamp: t,
        editableTextFocused: false,
      );
      expect(consumed, isTrue);

      await Future<void>.delayed(Duration.zero);
      expect(scans, ['480000100024']);
    });

    test('resets buffer on slow human typing in editable text and ignores short input', () async {
      final scanner = HidScannerService();
      addTearDown(scanner.dispose);

      final scans = <String>[];
      final sub = scanner.onScan.listen(scans.add);
      addTearDown(sub.cancel);

      var t = DateTime.utc(2026, 12, 30, 12, 0, 0);
      for (final ch in ['1', '2', '3', '4']) {
        expect(
          scanner.handleKeyData(
            key: LogicalKeyboardKey.digit1,
            character: ch,
            isKeyDown: true,
            timestamp: t,
            editableTextFocused: true,
          ),
          isFalse,
        );
        t = t.add(const Duration(milliseconds: 120));
      }

      final consumed = scanner.handleKeyData(
        key: LogicalKeyboardKey.enter,
        character: '\n',
        isKeyDown: true,
        timestamp: t,
        editableTextFocused: true,
      );
      expect(consumed, isFalse);

      // Short 3-char burst should not emit
      t = t.add(const Duration(milliseconds: 200));
      for (final ch in ['A', 'B', 'C']) {
        scanner.handleKeyData(
          key: LogicalKeyboardKey.keyA,
          character: ch,
          isKeyDown: true,
          timestamp: t,
          editableTextFocused: false,
        );
        t = t.add(const Duration(milliseconds: 10));
      }
      final shortEnter = scanner.handleKeyData(
        key: LogicalKeyboardKey.enter,
        character: '\n',
        isKeyDown: true,
        timestamp: t.add(const Duration(milliseconds: 10)),
        editableTextFocused: false,
      );
      expect(shortEnter, isFalse);

      await Future<void>.delayed(Duration.zero);
      expect(scans, isEmpty);
    });
  });

  group('EscPosEncoder & ThermalPrinterTransport', () {
    test('builds cash drawer kick bytes and optional receipt drawer kick', () {
      expect(EscPosEncoder.cashDrawerKickBytes(pin: 0), [
        0x1B,
        0x70,
        0x00,
        0x19,
        0xFA,
      ]);
      expect(EscPosEncoder.cashDrawerKickBytes(pin: 1), [
        0x1B,
        0x70,
        0x01,
        0x19,
        0xFA,
      ]);

      final sale = PosSale(
        id: 'sale-1',
        orgId: 'org-1',
        posTerminalId: 'term-1',
        locationNodeId: 'loc-1',
        stockNodeId: 'loc-1',
        receiptNo: 'RCP-001',
        totalMinor: 150,
        status: PosSaleStatus.completed,
        idempotencyKey: 'idem-1',
        soldAt: DateTime.utc(2026, 12, 30, 10, 0),
        lines: const [
          PosSaleLine(
            productId: 'p-1',
            inputQty: 1,
            qtyBase: 1,
            unitPriceMinor: 150,
            lineTotalMinor: 150,
          ),
        ],
      );
      final terminal = PosTerminal(
        id: 'term-1',
        orgId: 'org-1',
        locationNodeId: 'loc-1',
        stockNodeId: 'loc-1',
        code: 'POS-01',
        name: 'Front',
        isActive: true,
        syncSeq: 1,
      );
      final prod = Product(
        id: 'p-1',
        orgId: 'org-1',
        sku: 'WATER',
        name: 'Water',
        baseUom: 'pcs',
        costMinor: 80,
        priceMinor: 150,
        isActive: true,
        syncSeq: 1,
      );
      final bytes = EscPosEncoder.encodeReceiptBytes(
        sale: sale,
        terminal: terminal,
        orgSettings: const OrgSettings(orgId: 'org-1'),
        orgName: 'Acme',
        productById: {'p-1': prod},
        appendCashDrawerKick: true,
      );
      expect(bytes.sublist(bytes.length - 5), [0x1B, 0x70, 0x00, 0x19, 0xFA]);
      expect(bytes.sublist(bytes.length - 9, bytes.length - 5), [
        0x1D,
        0x56,
        0x42,
        0x00,
      ]);
    });

    test('persists PrinterProfile in SettingsStore via SettingsDao', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final store1 = SettingsStore(db: db);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(store1.printerProfile.value.mode, PrinterTransportMode.spooler);
      expect(store1.printerProfile.value.port, 9100);
      expect(store1.printerProfile.value.paperWidth, ThermalPaperWidth.mm80);
      expect(store1.printerProfile.value.kickDrawerOnCash, isFalse);

      const updated = PrinterProfile(
        mode: PrinterTransportMode.tcpRaw,
        host: '192.168.10.42',
        port: 9100,
        paperWidth: ThermalPaperWidth.mm58,
        kickDrawerOnCash: true,
      );
      await store1.setPrinterProfile(updated);
      await store1.dispose();

      final store2 = SettingsStore(db: db);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(store2.printerProfile.value.mode, PrinterTransportMode.tcpRaw);
      expect(store2.printerProfile.value.host, '192.168.10.42');
      expect(store2.printerProfile.value.port, 9100);
      expect(store2.printerProfile.value.paperWidth, ThermalPaperWidth.mm58);
      expect(store2.printerProfile.value.kickDrawerOnCash, isTrue);
      await store2.dispose();
    });

    test(
      'sends raw ESC/POS bytes over TCP 9100 to loopback ServerSocket',
      () async {
        final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(server.close);

        final received = <int>[];
        final done = Completer<void>();
        server.listen((socket) {
          socket.listen(
            received.addAll,
            onDone: () {
              if (!done.isCompleted) done.complete();
              socket.destroy();
            },
          );
        });

        final payload = Uint8List.fromList([
          0x1B,
          0x40,
          ...('HELLO THERMAL\n'.codeUnits),
          ...EscPosEncoder.cashDrawerKickBytes(),
        ]);

        final profile = PrinterProfile(
          mode: PrinterTransportMode.tcpRaw,
          host: InternetAddress.loopbackIPv4.address,
          port: server.port,
        );

        await ThermalPrinterTransport.sendBytes(
          profile: profile,
          bytes: payload,
        );
        await done.future.timeout(const Duration(seconds: 3));
        expect(received, payload);

        await expectLater(
          ThermalPrinterTransport.sendBytes(
            profile: const PrinterProfile(
              mode: PrinterTransportMode.tcpRaw,
              host: '',
              port: 9100,
            ),
            bytes: payload,
          ),
          throwsA(isA<PrinterTransportException>()),
        );
      },
    );
  });

  group('Seeded Demo PINs, Override Audits & Shift Variance', () {
    test('LocalDemoBackend seeds manager/cashier PINs and logs override & variance audits', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      addTearDown(session.dispose);

      await session.enterDemoWorkspace();
      final ws = session.activeWorkspace.value!;
      final orgId = ws.org.id;

      final pins = await db.serialKitDao.getOrgMemberPins(orgId);
      expect(pins.length, greaterThanOrEqualTo(2));

      final ownerPin = pins.where((p) => p.role == 'owner').first;
      expect(
        PinHasher.verifyPin(
          pin: '1234',
          salt: ownerPin.pinSalt,
          expectedHash: ownerPin.pinHashSha256,
        ),
        isTrue,
      );

      // Record a manager-authorized POS sale and a shift close with variance
      final pos1 = ws.nodeTreeStore.terminals.value.first;
      final shift = await ws.inventoryRepository.openPosShift(
        orgId: orgId,
        terminalId: pos1.id,
        deviceId: ws.deviceId,
        openingFloatMinor: 10000,
      );
      await ws.inventoryRepository.recordPosSale(
        orgId: orgId,
        terminal: pos1,
        deviceId: ws.deviceId,
        shiftId: shift.id,
        authorizerUserId: ownerPin.userId,
        lines: const [
          PosSaleLineInput(
            productId: LocalDemoBackend.prodWaterId,
            inputQty: 1,
            unitPriceMinorOverride: 100,
          ),
        ],
      );
      await ws.inventoryRepository.closePosShift(
        orgId: orgId,
        shiftId: shift.id,
        deviceId: ws.deviceId,
        countedCashMinor: 9500,
        authorizerUserId: ownerPin.userId,
      );

      final logs = await ws.adminService.listAuditLogs(orgId: orgId);
      expect(logs.any((l) => l.action == 'pos_override_sale'), isTrue);
      expect(logs.any((l) => l.action == 'pos_shift_variance'), isTrue);

      // Local audit insertion is watchable offline too
      await db.serialKitDao.insertLocalAuditLog(
        AuditLogEntry(
          id: 'local-aud-1',
          orgId: orgId,
          actorUserId: ownerPin.userId,
          action: 'register_locked',
          entityType: 'pos_terminal',
          entityId: pos1.id,
          summary: 'Locked POS-01 register',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
      final localLogs = await db.serialKitDao.watchAuditLogs(orgId).first;
      expect(localLogs.any((l) => l.action == 'register_locked'), isTrue);
    });
  });
}
