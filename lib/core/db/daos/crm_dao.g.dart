// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crm_dao.dart';

// ignore_for_file: type=lint
mixin _$CrmDaoMixin on DatabaseAccessor<AppDatabase> {
  $CustomersTableTable get customersTable => attachedDatabase.customersTable;
  $CustomerCreditLedgerTableTable get customerCreditLedgerTable =>
      attachedDatabase.customerCreditLedgerTable;
  $CustomerLoyaltyLedgerTableTable get customerLoyaltyLedgerTable =>
      attachedDatabase.customerLoyaltyLedgerTable;
  $ProductTierPricesTableTable get productTierPricesTable =>
      attachedDatabase.productTierPricesTable;
  $PromotionsTableTable get promotionsTable => attachedDatabase.promotionsTable;
  CrmDaoManager get managers => CrmDaoManager(this);
}

class CrmDaoManager {
  final _$CrmDaoMixin _db;
  CrmDaoManager(this._db);
  $$CustomersTableTableTableManager get customersTable =>
      $$CustomersTableTableTableManager(
        _db.attachedDatabase,
        _db.customersTable,
      );
  $$CustomerCreditLedgerTableTableTableManager get customerCreditLedgerTable =>
      $$CustomerCreditLedgerTableTableTableManager(
        _db.attachedDatabase,
        _db.customerCreditLedgerTable,
      );
  $$CustomerLoyaltyLedgerTableTableTableManager
  get customerLoyaltyLedgerTable =>
      $$CustomerLoyaltyLedgerTableTableTableManager(
        _db.attachedDatabase,
        _db.customerLoyaltyLedgerTable,
      );
  $$ProductTierPricesTableTableTableManager get productTierPricesTable =>
      $$ProductTierPricesTableTableTableManager(
        _db.attachedDatabase,
        _db.productTierPricesTable,
      );
  $$PromotionsTableTableTableManager get promotionsTable =>
      $$PromotionsTableTableTableManager(
        _db.attachedDatabase,
        _db.promotionsTable,
      );
}
