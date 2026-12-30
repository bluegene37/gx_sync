// Gene - Dec, 30, 2026: Drift DAO for Customer CRM, store credit ledger, loyalty ledger, tier pricing, and promotions
import 'package:drift/drift.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/crm_tables.dart';
import 'package:genexync/core/models/crm_models.dart';

part 'crm_dao.g.dart';

@DriftAccessor(
  tables: [
    CustomersTable,
    CustomerCreditLedgerTable,
    CustomerLoyaltyLedgerTable,
    ProductTierPricesTable,
    PromotionsTable,
  ],
)
class CrmDao extends DatabaseAccessor<AppDatabase> with _$CrmDaoMixin {
  CrmDao(super.db);

  Stream<List<Customer>> watchCustomers(String orgId) {
    final query = select(customersTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCustomer).toList());
  }

  Stream<List<Customer>> watchAllCustomers(String orgId) {
    final query = select(customersTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    return query.watch().map((rows) => rows.map(_mapCustomer).toList());
  }

  Future<Customer?> getCustomerById(String orgId, String customerId) async {
    final row =
        await (select(customersTable)
              ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
            .getSingleOrNull();
    return row == null ? null : _mapCustomer(row);
  }

  Stream<List<CustomerCreditEntry>> watchCreditLedger(
    String orgId,
    String customerId, {
    int limit = 50,
  }) {
    final query = select(customerCreditLedgerTable)
      ..where((t) => t.orgId.equals(orgId) & t.customerId.equals(customerId))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_mapCreditEntry).toList());
  }

  Stream<List<CustomerLoyaltyEntry>> watchLoyaltyLedger(
    String orgId,
    String customerId, {
    int limit = 50,
  }) {
    final query = select(customerLoyaltyLedgerTable)
      ..where((t) => t.orgId.equals(orgId) & t.customerId.equals(customerId))
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_mapLoyaltyEntry).toList());
  }

  Stream<List<ProductTierPrice>> watchTierPrices(String orgId) {
    final query = select(productTierPricesTable)
      ..where((t) => t.orgId.equals(orgId));
    return query.watch().map((rows) => rows.map(_mapTierPrice).toList());
  }

  Future<int?> getTierPriceMinor({
    required String orgId,
    required String productId,
    required String productUomId,
    required CustomerTier tier,
  }) async {
    final row =
        await (select(productTierPricesTable)..where(
              (t) =>
                  t.orgId.equals(orgId) &
                  t.productId.equals(productId) &
                  t.productUomId.equals(productUomId) &
                  t.tierCode.equals(tier.wire),
            ))
            .getSingleOrNull();
    return row?.priceMinor;
  }

  Stream<List<Promotion>> watchPromotions(String orgId) {
    final query = select(promotionsTable)
      ..where((t) => t.orgId.equals(orgId) & t.isActive.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.code)]);
    return query.watch().map((rows) => rows.map(_mapPromotion).toList());
  }

  Stream<List<Promotion>> watchAllPromotions(String orgId) {
    final query = select(promotionsTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([(t) => OrderingTerm.asc(t.code)]);
    return query.watch().map((rows) => rows.map(_mapPromotion).toList());
  }

  // Gene - Dec, 30, 2026: one-shot readers for deterministic CrmStore refresh after pullNow
  Future<List<Customer>> getAllCustomers(String orgId) async {
    final rows =
        await (select(customersTable)
              ..where((t) => t.orgId.equals(orgId))
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    return rows.map(_mapCustomer).toList();
  }

  Future<List<ProductTierPrice>> getTierPrices(String orgId) async {
    final rows = await (select(
      productTierPricesTable,
    )..where((t) => t.orgId.equals(orgId))).get();
    return rows.map(_mapTierPrice).toList();
  }

  Future<List<Promotion>> getAllPromotions(String orgId) async {
    final rows =
        await (select(promotionsTable)
              ..where((t) => t.orgId.equals(orgId))
              ..orderBy([(t) => OrderingTerm.asc(t.code)]))
            .get();
    return rows.map(_mapPromotion).toList();
  }

  Future<void> applyLocalSaleCrmUpdates({
    required String orgId,
    required String saleId,
    required String customerId,
    required DateTime occurredAt,
    required String receiptNo,
    int storeCreditUsedMinor = 0,
    int loyaltyRedeemed = 0,
    int loyaltyEarned = 0,
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      var nextCredit = row.storeCreditMinor;
      if (storeCreditUsedMinor > 0) {
        nextCredit -= storeCreditUsedMinor;
        await into(customerCreditLedgerTable).insertOnConflictUpdate(
          CustomerCreditLedgerTableCompanion.insert(
            id: 'local-sc-sale-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: CreditLedgerEntryType.saleRedeem.wire,
            deltaMinor: -storeCreditUsedMinor,
            balanceAfterMinor: nextCredit,
            referenceSaleId: Value(saleId),
            note: Value('POS sale $receiptNo'),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      var nextPoints = row.loyaltyPoints;
      if (loyaltyRedeemed > 0) {
        nextPoints = (nextPoints - loyaltyRedeemed).clamp(0, 1 << 50);
        await into(customerLoyaltyLedgerTable).insertOnConflictUpdate(
          CustomerLoyaltyLedgerTableCompanion.insert(
            id: 'local-ly-redeem-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: LoyaltyLedgerEntryType.saleRedeem.wire,
            deltaPoints: -loyaltyRedeemed,
            pointsAfter: nextPoints,
            referenceSaleId: Value(saleId),
            note: Value('POS sale $receiptNo'),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }
      if (loyaltyEarned > 0) {
        nextPoints += loyaltyEarned;
        await into(customerLoyaltyLedgerTable).insertOnConflictUpdate(
          CustomerLoyaltyLedgerTableCompanion.insert(
            id: 'local-ly-earn-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: LoyaltyLedgerEntryType.saleEarn.wire,
            deltaPoints: loyaltyEarned,
            pointsAfter: nextPoints,
            referenceSaleId: Value(saleId),
            note: Value('POS sale $receiptNo'),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      if (nextCredit != row.storeCreditMinor ||
          nextPoints != row.loyaltyPoints) {
        await (update(
          customersTable,
        )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
          CustomersTableCompanion(
            storeCreditMinor: Value(nextCredit),
            loyaltyPoints: Value(nextPoints),
            updatedAt: Value(occurredAt.toUtc()),
          ),
        );
      }
    });
  }

  Future<void> rollbackLocalSaleCrmUpdates({
    required String orgId,
    required String saleId,
    required String customerId,
    int storeCreditUsedMinor = 0,
    int loyaltyRedeemed = 0,
    int loyaltyEarned = 0,
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      final nextCredit = row.storeCreditMinor + storeCreditUsedMinor;
      final nextPoints = (row.loyaltyPoints + loyaltyRedeemed - loyaltyEarned)
          .clamp(0, 1 << 50);

      await (update(
        customersTable,
      )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
        CustomersTableCompanion(
          storeCreditMinor: Value(nextCredit),
          loyaltyPoints: Value(nextPoints),
        ),
      );
      await (delete(
        customerCreditLedgerTable,
      )..where((t) => t.id.equals('local-sc-sale-$saleId'))).go();
      await (delete(customerLoyaltyLedgerTable)..where(
            (t) =>
                t.id.isIn(['local-ly-redeem-$saleId', 'local-ly-earn-$saleId']),
          ))
          .go();
    });
  }

  Future<void> applyLocalReturnCrmUpdates({
    required String orgId,
    required String returnEventKey,
    required String customerId,
    required DateTime occurredAt,
    String? referenceSaleId,
    int storeCreditRefundMinor = 0,
    int loyaltyClawbackPoints = 0,
    String note = '',
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      var nextCredit = row.storeCreditMinor;
      if (storeCreditRefundMinor > 0) {
        nextCredit += storeCreditRefundMinor;
        await into(customerCreditLedgerTable).insertOnConflictUpdate(
          CustomerCreditLedgerTableCompanion.insert(
            id: 'local-sc-ret-$returnEventKey',
            orgId: orgId,
            customerId: customerId,
            entryType: CreditLedgerEntryType.returnRefund.wire,
            deltaMinor: storeCreditRefundMinor,
            balanceAfterMinor: nextCredit,
            referenceSaleId: Value(referenceSaleId),
            note: Value(note),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      var nextPoints = row.loyaltyPoints;
      final clawback = loyaltyClawbackPoints < nextPoints
          ? loyaltyClawbackPoints
          : nextPoints;
      if (clawback > 0) {
        nextPoints -= clawback;
        await into(customerLoyaltyLedgerTable).insertOnConflictUpdate(
          CustomerLoyaltyLedgerTableCompanion.insert(
            id: 'local-ly-ret-$returnEventKey',
            orgId: orgId,
            customerId: customerId,
            entryType: LoyaltyLedgerEntryType.returnClawback.wire,
            deltaPoints: -clawback,
            pointsAfter: nextPoints,
            referenceSaleId: Value(referenceSaleId),
            note: Value(note),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      if (nextCredit != row.storeCreditMinor ||
          nextPoints != row.loyaltyPoints) {
        await (update(
          customersTable,
        )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
          CustomersTableCompanion(
            storeCreditMinor: Value(nextCredit),
            loyaltyPoints: Value(nextPoints),
            updatedAt: Value(occurredAt.toUtc()),
          ),
        );
      }
    });
  }

  Future<void> rollbackLocalReturnCrmUpdates({
    required String orgId,
    required String returnEventKey,
    required String customerId,
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      final scEntry =
          await (select(customerCreditLedgerTable)
                ..where((t) => t.id.equals('local-sc-ret-$returnEventKey')))
              .getSingleOrNull();
      final lyEntry =
          await (select(customerLoyaltyLedgerTable)
                ..where((t) => t.id.equals('local-ly-ret-$returnEventKey')))
              .getSingleOrNull();

      final nextCredit = row.storeCreditMinor - (scEntry?.deltaMinor ?? 0);
      final nextPoints = (row.loyaltyPoints - (lyEntry?.deltaPoints ?? 0))
          .clamp(0, 1 << 50);

      await (update(
        customersTable,
      )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
        CustomersTableCompanion(
          storeCreditMinor: Value(nextCredit),
          loyaltyPoints: Value(nextPoints),
        ),
      );
      if (scEntry != null) {
        await (delete(
          customerCreditLedgerTable,
        )..where((t) => t.id.equals(scEntry.id))).go();
      }
      if (lyEntry != null) {
        await (delete(
          customerLoyaltyLedgerTable,
        )..where((t) => t.id.equals(lyEntry.id))).go();
      }
    });
  }

  Future<void> applyLocalVoidCrmUpdates({
    required String orgId,
    required String saleId,
    required String customerId,
    required DateTime occurredAt,
    int storeCreditRefundMinor = 0,
    int loyaltyRedeemedRestore = 0,
    int loyaltyEarnedClawback = 0,
    String note = '',
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      var nextCredit = row.storeCreditMinor;
      if (storeCreditRefundMinor > 0) {
        nextCredit += storeCreditRefundMinor;
        await into(customerCreditLedgerTable).insertOnConflictUpdate(
          CustomerCreditLedgerTableCompanion.insert(
            id: 'local-sc-void-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: CreditLedgerEntryType.returnRefund.wire,
            deltaMinor: storeCreditRefundMinor,
            balanceAfterMinor: nextCredit,
            referenceSaleId: Value(saleId),
            note: Value(note),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      var nextPoints = row.loyaltyPoints;
      if (loyaltyRedeemedRestore > 0) {
        nextPoints += loyaltyRedeemedRestore;
        await into(customerLoyaltyLedgerTable).insertOnConflictUpdate(
          CustomerLoyaltyLedgerTableCompanion.insert(
            id: 'local-ly-void-restore-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: LoyaltyLedgerEntryType.adjustment.wire,
            deltaPoints: loyaltyRedeemedRestore,
            pointsAfter: nextPoints,
            referenceSaleId: Value(saleId),
            note: Value(note),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }
      final clawback = loyaltyEarnedClawback < nextPoints
          ? loyaltyEarnedClawback
          : nextPoints;
      if (clawback > 0) {
        nextPoints -= clawback;
        await into(customerLoyaltyLedgerTable).insertOnConflictUpdate(
          CustomerLoyaltyLedgerTableCompanion.insert(
            id: 'local-ly-void-claw-$saleId',
            orgId: orgId,
            customerId: customerId,
            entryType: LoyaltyLedgerEntryType.returnClawback.wire,
            deltaPoints: -clawback,
            pointsAfter: nextPoints,
            referenceSaleId: Value(saleId),
            note: Value(note),
            occurredAt: occurredAt.toUtc(),
          ),
        );
      }

      if (nextCredit != row.storeCreditMinor ||
          nextPoints != row.loyaltyPoints) {
        await (update(
          customersTable,
        )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
          CustomersTableCompanion(
            storeCreditMinor: Value(nextCredit),
            loyaltyPoints: Value(nextPoints),
            updatedAt: Value(occurredAt.toUtc()),
          ),
        );
      }
    });
  }

  Future<void> rollbackLocalVoidCrmUpdates({
    required String orgId,
    required String saleId,
    required String customerId,
  }) async {
    await transaction(() async {
      final row =
          await (select(customersTable)
                ..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId)))
              .getSingleOrNull();
      if (row == null) return;

      final scEntry = await (select(
        customerCreditLedgerTable,
      )..where((t) => t.id.equals('local-sc-void-$saleId'))).getSingleOrNull();
      final lyRestore =
          await (select(customerLoyaltyLedgerTable)
                ..where((t) => t.id.equals('local-ly-void-restore-$saleId')))
              .getSingleOrNull();
      final lyClaw =
          await (select(customerLoyaltyLedgerTable)
                ..where((t) => t.id.equals('local-ly-void-claw-$saleId')))
              .getSingleOrNull();

      final nextCredit = row.storeCreditMinor - (scEntry?.deltaMinor ?? 0);
      final nextPoints =
          (row.loyaltyPoints -
                  (lyRestore?.deltaPoints ?? 0) -
                  (lyClaw?.deltaPoints ?? 0))
              .clamp(0, 1 << 50);

      await (update(
        customersTable,
      )..where((t) => t.orgId.equals(orgId) & t.id.equals(customerId))).write(
        CustomersTableCompanion(
          storeCreditMinor: Value(nextCredit),
          loyaltyPoints: Value(nextPoints),
        ),
      );
      await (delete(
        customerCreditLedgerTable,
      )..where((t) => t.id.equals('local-sc-void-$saleId'))).go();
      await (delete(customerLoyaltyLedgerTable)..where(
            (t) => t.id.isIn([
              'local-ly-void-restore-$saleId',
              'local-ly-void-claw-$saleId',
            ]),
          ))
          .go();
    });
  }

  Customer _mapCustomer(CustomerRow row) => Customer(
    id: row.id,
    orgId: row.orgId,
    code: row.code,
    name: row.name,
    email: row.email,
    phone: row.phone,
    tier: CustomerTier.fromWire(row.tierCode),
    storeCreditMinor: row.storeCreditMinor,
    creditLimitMinor: row.creditLimitMinor,
    loyaltyPoints: row.loyaltyPoints,
    notes: row.notes,
    isActive: row.isActive,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    syncSeq: row.syncSeq,
  );

  CustomerCreditEntry _mapCreditEntry(CustomerCreditLedgerRow row) =>
      CustomerCreditEntry(
        id: row.id,
        orgId: row.orgId,
        customerId: row.customerId,
        entryType: CreditLedgerEntryType.fromWire(row.entryType),
        deltaMinor: row.deltaMinor,
        balanceAfterMinor: row.balanceAfterMinor,
        referenceSaleId: row.referenceSaleId,
        note: row.note,
        createdBy: row.createdBy,
        occurredAt: row.occurredAt,
        syncSeq: row.syncSeq,
      );

  CustomerLoyaltyEntry _mapLoyaltyEntry(CustomerLoyaltyLedgerRow row) =>
      CustomerLoyaltyEntry(
        id: row.id,
        orgId: row.orgId,
        customerId: row.customerId,
        entryType: LoyaltyLedgerEntryType.fromWire(row.entryType),
        deltaPoints: row.deltaPoints,
        pointsAfter: row.pointsAfter,
        referenceSaleId: row.referenceSaleId,
        note: row.note,
        occurredAt: row.occurredAt,
        syncSeq: row.syncSeq,
      );

  ProductTierPrice _mapTierPrice(ProductTierPriceRow row) => ProductTierPrice(
    orgId: row.orgId,
    productId: row.productId,
    productUomId: row.productUomId,
    tier: CustomerTier.fromWire(row.tierCode),
    priceMinor: row.priceMinor,
    syncSeq: row.syncSeq,
  );

  Promotion _mapPromotion(PromotionRow row) => Promotion(
    id: row.id,
    orgId: row.orgId,
    code: row.code,
    name: row.name,
    promoType: PromotionType.fromWire(row.promoType),
    valueInt: row.valueInt,
    minSubtotalMinor: row.minSubtotalMinor,
    categoryId: row.categoryId,
    autoApply: row.autoApply,
    startsAt: row.startsAt,
    endsAt: row.endsAt,
    isActive: row.isActive,
    syncSeq: row.syncSeq,
  );
}
