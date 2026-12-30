// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ap_audit_dao.dart';

// ignore_for_file: type=lint
mixin _$ApAuditDaoMixin on DatabaseAccessor<AppDatabase> {
  $SupplierInvoicesTableTable get supplierInvoicesTable =>
      attachedDatabase.supplierInvoicesTable;
  $SupplierInvoiceLinesTableTable get supplierInvoiceLinesTable =>
      attachedDatabase.supplierInvoiceLinesTable;
  $SupplierPaymentsTableTable get supplierPaymentsTable =>
      attachedDatabase.supplierPaymentsTable;
  ApAuditDaoManager get managers => ApAuditDaoManager(this);
}

class ApAuditDaoManager {
  final _$ApAuditDaoMixin _db;
  ApAuditDaoManager(this._db);
  $$SupplierInvoicesTableTableTableManager get supplierInvoicesTable =>
      $$SupplierInvoicesTableTableTableManager(
        _db.attachedDatabase,
        _db.supplierInvoicesTable,
      );
  $$SupplierInvoiceLinesTableTableTableManager get supplierInvoiceLinesTable =>
      $$SupplierInvoiceLinesTableTableTableManager(
        _db.attachedDatabase,
        _db.supplierInvoiceLinesTable,
      );
  $$SupplierPaymentsTableTableTableManager get supplierPaymentsTable =>
      $$SupplierPaymentsTableTableTableManager(
        _db.attachedDatabase,
        _db.supplierPaymentsTable,
      );
}
