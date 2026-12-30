// Gene - Dec, 30, 2026: Milestone 8 unit and integration tests for Customer CRM, store credit ledger, loyalty, tiers, and promotions
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/crm_models.dart';
import 'package:genexync/core/models/org_settings.dart';
import 'package:genexync/core/models/pos_sale.dart';
import 'package:genexync/core/models/pos_shift.dart';
import 'package:genexync/core/models/sync_event.dart';
import 'package:genexync/core/repositories/inventory_repository.dart';
import 'package:genexync/core/services/local_demo_backend.dart';
import 'package:genexync/core/state/workspace_session_store.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group(
    'Milestone 8 Customer CRM, Store Credit, Loyalty, Tiers & Promotions',
    () {
      test('CRM models, OrgSettings loyalty fields, PosSale, and SyncEvent serialize cleanly', () {
        final now = DateTime.utc(2026, 12, 30, 12, 0);

        final customer = Customer.fromJson({
          'id': 'cust-1',
          'org_id': 'org-1',
          'code': 'CUST-VIP1',
          'name': 'Alice VIP',
          'email': 'alice@example.com',
          'phone': '555-0199',
          'tier_code': 'vip',
          'store_credit_minor': 2500,
          'credit_limit_minor': 1000,
          'loyalty_points': 120,
          'notes': 'Preferred buyer',
          'is_active': true,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
          'sync_seq': 42,
        });
        expect(customer.tier, CustomerTier.vip);
        expect(customer.availableCreditMinor, 3500);
        expect(customer.loyaltyPoints, 120);

        final settings = OrgSettings.fromJson({
          'org_id': 'org-1',
          'loyalty_earn_pts_per_major': 2,
          'loyalty_point_value_minor': 5,
        });
        expect(settings.loyaltyEarnPtsPerMajor, 2);
        expect(settings.loyaltyPointValueMinor, 5);

        final promo = Promotion.fromJson({
          'id': 'promo-1',
          'org_id': 'org-1',
          'code': 'VIP10',
          'name': '10% Off Orders',
          'promo_type': 'percent_bps',
          'value_int': 1000,
          'min_subtotal_minor': 500,
          'auto_apply': false,
          'is_active': true,
          'sync_seq': 50,
        });
        expect(promo.promoType, PromotionType.percentBps);
        expect(promo.computeDiscountMinor(eligibleSubtotalMinor: 1000), 100);

        final saleEvent = PosSaleEvent(
          idempotencyKey: 'k-sale',
          orgId: 'org-1',
          deviceId: 'dev-1',
          occurredAt: now,
          saleId: 'sale-1',
          posTerminalId: 'pos-1',
          locationNodeId: 'loc-1',
          stockNodeId: 'loc-1',
          receiptNo: 'RCP-1',
          totalMinor: 900,
          customerId: 'cust-1',
          promoCode: 'VIP10',
          loyaltyPointsRedeemed: 20,
          loyaltyPointsEarned: 18,
          lines: const [
            PosSaleLine(
              productId: 'prod-1',
              inputQty: 1,
              qtyBase: 1,
              unitPriceMinor: 1000,
              lineTotalMinor: 1000,
            ),
          ],
        );
        final rpcPayload = saleEvent.toPayloadJson();
        expect(rpcPayload['customer_id'], 'cust-1');
        expect(rpcPayload['promo_code'], 'VIP10');
        expect(rpcPayload['loyalty_points_redeemed'], 20);

        final pull = SyncPullResponse.fromJson({
          'next_cursor': 55,
          'has_more': false,
          'changes': {
            'customers': [customer.toJson()],
            'customer_credit_ledger': [
              {
                'id': 'cl-1',
                'org_id': 'org-1',
                'customer_id': 'cust-1',
                'entry_type': 'manual_topup',
                'delta_minor': 2500,
                'balance_after_minor': 2500,
                'note': 'Initial deposit',
                'occurred_at': now.toIso8601String(),
                'sync_seq': 43,
              },
            ],
            'customer_loyalty_ledger': [
              {
                'id': 'll-1',
                'org_id': 'org-1',
                'customer_id': 'cust-1',
                'entry_type': 'sale_earn',
                'delta_points': 18,
                'points_after': 138,
                'occurred_at': now.toIso8601String(),
                'sync_seq': 44,
              },
            ],
            'product_tier_prices': [
              {
                'org_id': 'org-1',
                'product_id': 'prod-1',
                'product_uom_id': 'uom-1',
                'tier_code': 'vip',
                'price_minor': 120,
                'sync_seq': 45,
              },
            ],
            'promotions': [promo.toJson()],
          },
        });
        expect(pull.customers, hasLength(1));
        expect(pull.customerCreditLedger, hasLength(1));
        expect(pull.customerLoyaltyLedger, hasLength(1));
        expect(pull.productTierPrices, hasLength(1));
        expect(pull.promotions, hasLength(1));
      });

      test('tier pricing, promotions, loyalty earn/redeem, store credit tender, return refund, and void sync end-to-end', () async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final backend = LocalDemoBackend();
        final connectivity = DemoConnectivityMonitor(initialOnline: true);
        final session = WorkspaceSessionStore(
          db: db,
          isSupabaseConfigured: false,
        );
        addTearDown(() async {
          await session.dispose();
          await db.close();
        });

        await session.enterDemoWorkspace(
          backend: backend,
          demoConnectivity: connectivity,
        );
        final ws = session.activeWorkspace.value!;

        // Create VIP customer, top up store credit, add loyalty points, set VIP tier price, and create an auto-apply promo
        final vip = await ws.runAdminAction(
          (admin) => admin.upsertCustomer(
            orgId: ws.org.id,
            code: 'VIP-M8',
            name: 'Maya VIP',
            email: 'maya@example.com',
            tier: CustomerTier.vip,
            creditLimitMinor: 500,
          ),
        );
        await ws.runAdminAction(
          (admin) => admin.adjustCustomerStoreCredit(
            orgId: ws.org.id,
            customerId: vip.id,
            deltaMinor: 2000,
            note: 'Prepaid credit',
          ),
        );
        await ws.runAdminAction(
          (admin) => admin.adjustCustomerLoyalty(
            orgId: ws.org.id,
            customerId: vip.id,
            deltaPoints: 50,
            note: 'Welcome bonus',
          ),
        );
        await ws.runAdminAction(
          (admin) => admin.upsertProductTierPrice(
            orgId: ws.org.id,
            productId: LocalDemoBackend.prodWaterId,
            productUomId: LocalDemoBackend.uomWaterPcsId,
            tier: CustomerTier.vip,
            priceMinor: 120,
          ),
        );
        await ws.runAdminAction(
          (admin) => admin.upsertPromotion(
            orgId: ws.org.id,
            code: 'SAVE10',
            name: '10% Off Promo',
            promoType: PromotionType.percentBps,
            valueInt: 1000,
            minSubtotalMinor: 500,
            autoApply: false,
          ),
        );

        // Verify Drift CrmStore hydrated everything
        final cachedVip = ws.crmStore.customerById(vip.id);
        expect(cachedVip, isNotNull);
        expect(cachedVip!.storeCreditMinor, 2000);
        expect(cachedVip.loyaltyPoints, 50);

        // Select VIP customer and add 5x Bottled Water -> VIP price 120 * 5 = 600 minor
        final water = ws.catalogStore.products.value.firstWhere(
          (p) => p.id == LocalDemoBackend.prodWaterId,
        );
        final waterUom = ws.catalogStore.allUoms.value.firstWhere(
          (u) => u.id == LocalDemoBackend.uomWaterPcsId,
        );
        ws.posCartStore.selectCustomer(cachedVip);
        ws.posCartStore.addProduct(water, uom: waterUom);
        ws.posCartStore.setLineQty(0, 5);

        expect(ws.posCartStore.cartLines.value.first.unitPriceMinor, 120);
        expect(ws.posCartStore.subtotalMinor.value, 600);

        // Apply promo SAVE10 (10% of 600 = 60) + redeem 40 loyalty points (40 * 1 = 40)
        ws.posCartStore.applyPromoCode('SAVE10');
        ws.posCartStore.setRedeemedLoyaltyPoints(40);
        // Net before tax = 600 - 100 = 500; tax 8% of 500 = 40 -> total = 540
        expect(ws.posCartStore.discountMinor.value, 100);
        expect(ws.posCartStore.taxMinor.value, 40);
        expect(ws.posCartStore.grandTotalMinor.value, 540);

        // Go offline and verify store_credit validation blocks over-limit payment (> 2000 + 500 = 2500)
        await ws.settingsStore.setOfflineModeEnabled(true);
        connectivity.setOnline(false);

        await expectLater(
          ws.posCartStore.checkout(
            deviceId: ws.deviceId,
            payments: const [
              PosSalePayment(
                method: PosPaymentMethod.storeCredit,
                amountMinor: 3000,
              ),
            ],
          ),
          throwsStateError,
        );

        // Checkout offline with store credit (540 minor)
        final sale1 = await ws.posCartStore.checkout(
          deviceId: ws.deviceId,
          payments: const [
            PosSalePayment(
              method: PosPaymentMethod.storeCredit,
              amountMinor: 540,
            ),
          ],
        );
        expect(sale1.customerId, vip.id);
        expect(sale1.promoCode, 'SAVE10');
        expect(sale1.loyaltyPointsRedeemed, 40);
        // Earned = floor(540 / 100) * 1 = 5
        expect(sale1.loyaltyPointsEarned, 5);

        final vipAfterSale = await db.crmDao.getCustomerById(ws.org.id, vip.id);
        // Store credit: 2000 - 540 = 1460
        expect(vipAfterSale?.storeCreditMinor, 1460);
        // Loyalty: 50 - 40 + 5 = 15
        expect(vipAfterSale?.loyaltyPoints, 15);

        // Return 2 of 5 units to store_credit offline
        await ws.posCartStore.submitReturn(
          deviceId: ws.deviceId,
          terminal: ws.posCartStore.boundTerminal.value!,
          originalSaleId: sale1.id,
          refundMethod: 'store_credit',
          lines: const [
            PosReturnLineInput(
              productId: LocalDemoBackend.prodWaterId,
              productUomId: LocalDemoBackend.uomWaterPcsId,
              inputQty: 2,
            ),
          ],
        );

        final vipAfterReturn = await db.crmDao.getCustomerById(
          ws.org.id,
          vip.id,
        );
        // Refund = round(540 * 2 / 5) = 216 -> 1460 + 216 = 1676
        expect(vipAfterReturn?.storeCreditMinor, 1676);
        // Clawback = round(5 * 2 / 5) = 2 -> 15 - 2 = 13
        expect(vipAfterReturn?.loyaltyPoints, 13);

        // Sync online and confirm LocalDemoBackend matches Drift state
        connectivity.setOnline(true);
        await ws.syncEngine.syncNow(forceFlushOutbox: true);
        await ws.syncEngine.pullNow();
        await ws.crmStore.refresh();

        final syncedVip = ws.crmStore.customerById(vip.id);
        expect(syncedVip?.storeCreditMinor, 1676);
        expect(syncedVip?.loyaltyPoints, 13);

        // Test auto-apply promotion & void reversal
        await ws.runAdminAction(
          (admin) => admin.upsertPromotion(
            orgId: ws.org.id,
            code: 'AUTO50',
            name: 'Auto 50c Off',
            promoType: PromotionType.fixedMinor,
            valueInt: 50,
            minSubtotalMinor: 100,
            autoApply: true,
          ),
        );
        ws.posCartStore.selectCustomer(syncedVip);
        ws.posCartStore.addProduct(water, uom: waterUom);
        expect(ws.posCartStore.appliedPromotion.value?.code, 'AUTO50');

        final sale2 = await ws.posCartStore.checkout(
          deviceId: ws.deviceId,
          payments: const [
            PosSalePayment(
              method: PosPaymentMethod.storeCredit,
              amountMinor: 76,
            ),
          ],
        );
        await ws.posCartStore.voidSale(
          deviceId: ws.deviceId,
          sale: sale2,
          reason: 'Void test',
        );
        await ws.syncEngine.syncNow(forceFlushOutbox: true);
        await ws.syncEngine.pullNow();
        await ws.crmStore.refresh();

        final vipAfterVoid = ws.crmStore.customerById(vip.id);
        expect(vipAfterVoid?.storeCreditMinor, 1676);
        expect(vipAfterVoid?.loyaltyPoints, 13);
      });
    },
  );
}
