// Gene - Dec, 25, 2026: Drift table for synced organization settings
import 'package:drift/drift.dart';

@DataClassName('OrgSettingsRow')
class OrgSettingsTable extends Table {
  @override
  String get tableName => 'org_settings';

  TextColumn get orgId => text()();
  TextColumn get currencyCode => text().withDefault(const Constant('USD'))();
  TextColumn get currencySymbol => text().withDefault(const Constant(r'$'))();
  IntColumn get defaultTaxRateBps => integer().withDefault(const Constant(0))();
  BoolColumn get taxInclusive => boolean().withDefault(const Constant(false))();
  TextColumn get receiptHeader => text().withDefault(const Constant(''))();
  TextColumn get receiptFooter =>
      text().withDefault(const Constant('Thank you for your business.'))();
  IntColumn get lowStockDefaultThreshold =>
      integer().withDefault(const Constant(10))();
  TextColumn get skuPrefix => text().withDefault(const Constant('SKU'))();
  // Gene - Dec, 30, 2026: add loyalty earn rate and point value columns in Drift v9
  IntColumn get loyaltyEarnPtsPerMajor =>
      integer().withDefault(const Constant(1))();
  IntColumn get loyaltyPointValueMinor =>
      integer().withDefault(const Constant(1))();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {orgId};
}
