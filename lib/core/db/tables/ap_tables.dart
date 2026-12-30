// Gene - Dec, 30, 2026: Drift v11 tables for Accounts Payable supplier invoices, lines, and payments
import 'package:drift/drift.dart';

@DataClassName('SupplierInvoiceRow')
class SupplierInvoicesTable extends Table {
  @override
  String get tableName => 'supplier_invoices';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get supplierId => text()();
  TextColumn get poId => text().nullable()();
  TextColumn get invoiceNo => text()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  IntColumn get subtotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get taxMinor => integer().withDefault(const Constant(0))();
  IntColumn get totalMinor => integer().withDefault(const Constant(0))();
  IntColumn get paidMinor => integer().withDefault(const Constant(0))();
  IntColumn get matchVarianceMinor =>
      integer().withDefault(const Constant(0))();
  DateTimeColumn get issuedAt => dateTime()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SupplierInvoiceLineRow')
class SupplierInvoiceLinesTable extends Table {
  @override
  String get tableName => 'supplier_invoice_lines';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get invoiceId => text()();
  TextColumn get productId => text()();
  IntColumn get billedQtyBase => integer()();
  IntColumn get unitCostMinor => integer()();
  IntColumn get lineTotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get qtyVarianceBase => integer().withDefault(const Constant(0))();
  IntColumn get costVarianceMinor => integer().withDefault(const Constant(0))();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SupplierPaymentRow')
class SupplierPaymentsTable extends Table {
  @override
  String get tableName => 'supplier_payments';

  TextColumn get id => text()();
  TextColumn get orgId => text()();
  TextColumn get invoiceId => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get paymentMethod =>
      text().withDefault(const Constant('bank_transfer'))();
  TextColumn get referenceNo => text().withDefault(const Constant(''))();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get createdBy => text().nullable()();
  IntColumn get syncSeq => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
