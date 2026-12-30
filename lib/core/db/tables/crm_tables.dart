// Gene - Dec, 30, 2026: Drift tables for Milestone 8 Customer CRM, credit/loyalty ledgers, tier pricing, and promotions
import 'package:drift/drift.dart';

@DataClassName('CustomerRow')
class CustomersTable extends Table {
  @override
  String get tableName => 'customers';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get email => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get tierCode => text().withDefault(const Constant('retail'))();
  IntColumn get storeCreditMinor => integer().withDefault(const Constant(0))();
  IntColumn get creditLimitMinor => integer().withDefault(const Constant(0))();
  IntColumn get loyaltyPoints => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CustomerCreditLedgerRow')
class CustomerCreditLedgerTable extends Table {
  @override
  String get tableName => 'customer_credit_ledger';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get customerId => text()();
  TextColumn get entryType => text()();
  IntColumn get deltaMinor => integer()();
  IntColumn get balanceAfterMinor => integer()();
  TextColumn get referenceSaleId => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CustomerLoyaltyLedgerRow')
class CustomerLoyaltyLedgerTable extends Table {
  @override
  String get tableName => 'customer_loyalty_ledger';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get customerId => text()();
  TextColumn get entryType => text()();
  IntColumn get deltaPoints => integer()();
  IntColumn get pointsAfter => integer()();
  TextColumn get referenceSaleId => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ProductTierPriceRow')
class ProductTierPricesTable extends Table {
  @override
  String get tableName => 'product_tier_prices';

  TextColumn get orgId => text()();
  TextColumn get productId => text()();
  TextColumn get productUomId => text()();
  TextColumn get tierCode => text()();
  IntColumn get priceMinor => integer()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId, productId, productUomId, tierCode};
}

@DataClassName('PromotionRow')
class PromotionsTable extends Table {
  @override
  String get tableName => 'promotions';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get promoType => text()();
  IntColumn get valueInt => integer()();
  IntColumn get minSubtotalMinor => integer().withDefault(const Constant(0))();
  TextColumn get categoryId => text().nullable()();
  BoolColumn get autoApply => boolean().withDefault(const Constant(false))();
  DateTimeColumn get startsAt => dateTime().nullable()();
  DateTimeColumn get endsAt => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
