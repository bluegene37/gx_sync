// Gene - Dec, 30, 2026: Drift v11 DAO for supplier invoices, lines, payments, and AP aging
import 'package:drift/drift.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/tables/ap_tables.dart';
import 'package:genexync/core/models/ap_audit_models.dart';

part 'ap_audit_dao.g.dart';

@DriftAccessor(
  tables: [
    SupplierInvoicesTable,
    SupplierInvoiceLinesTable,
    SupplierPaymentsTable,
  ],
)
class ApAuditDao extends DatabaseAccessor<AppDatabase> with _$ApAuditDaoMixin {
  ApAuditDao(super.db);

  Stream<List<SupplierInvoice>> watchInvoices(String orgId) {
    final query = select(supplierInvoicesTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([
        (t) => OrderingTerm.desc(t.issuedAt),
        (t) => OrderingTerm.desc(t.syncSeq),
      ]);
    return query.watch().map((rows) => rows.map(_mapInvoice).toList());
  }

  Stream<List<SupplierInvoiceLine>> watchInvoiceLines(String orgId) {
    final query = select(supplierInvoiceLinesTable)
      ..where((t) => t.orgId.equals(orgId));
    return query.watch().map((rows) => rows.map(_mapLine).toList());
  }

  Stream<List<SupplierPayment>> watchPayments(String orgId) {
    final query = select(supplierPaymentsTable)
      ..where((t) => t.orgId.equals(orgId))
      ..orderBy([
        (t) => OrderingTerm.desc(t.paidAt),
        (t) => OrderingTerm.desc(t.syncSeq),
      ]);
    return query.watch().map((rows) => rows.map(_mapPayment).toList());
  }

  Future<List<SupplierInvoice>> getInvoices(String orgId) async {
    final rows =
        await (select(supplierInvoicesTable)
              ..where((t) => t.orgId.equals(orgId))
              ..orderBy([
                (t) => OrderingTerm.desc(t.issuedAt),
                (t) => OrderingTerm.desc(t.syncSeq),
              ]))
            .get();
    return rows.map(_mapInvoice).toList();
  }

  static ApAgingSummary computeApAging(
    List<SupplierInvoice> invoices, {
    DateTime? now,
  }) {
    final ref = (now ?? DateTime.now()).toUtc();
    var currentMinor = 0;
    var days1To30Minor = 0;
    var days31To60Minor = 0;
    var days60PlusMinor = 0;
    var openCount = 0;
    var disputedCount = 0;

    for (final inv in invoices) {
      if (inv.status == SupplierInvoiceStatus.disputed) {
        disputedCount++;
      }
      if (!inv.isPayable) continue;
      openCount++;

      final due = inv.dueAt?.toUtc();
      if (due == null || !due.isBefore(ref)) {
        currentMinor += inv.balanceDueMinor;
      } else {
        final overdueDays = ref.difference(due).inDays;
        if (overdueDays <= 0) {
          currentMinor += inv.balanceDueMinor;
        } else if (overdueDays <= 30) {
          days1To30Minor += inv.balanceDueMinor;
        } else if (overdueDays <= 60) {
          days31To60Minor += inv.balanceDueMinor;
        } else {
          days60PlusMinor += inv.balanceDueMinor;
        }
      }
    }

    return ApAgingSummary(
      currentMinor: currentMinor,
      days1To30Minor: days1To30Minor,
      days31To60Minor: days31To60Minor,
      days60PlusMinor: days60PlusMinor,
      openCount: openCount,
      disputedCount: disputedCount,
    );
  }

  SupplierInvoice _mapInvoice(SupplierInvoiceRow row) => SupplierInvoice(
    id: row.id,
    orgId: row.orgId,
    supplierId: row.supplierId,
    poId: row.poId,
    invoiceNo: row.invoiceNo,
    status: SupplierInvoiceStatus.fromWire(row.status),
    subtotalMinor: row.subtotalMinor,
    taxMinor: row.taxMinor,
    totalMinor: row.totalMinor,
    paidMinor: row.paidMinor,
    matchVarianceMinor: row.matchVarianceMinor,
    issuedAt: row.issuedAt,
    dueAt: row.dueAt,
    notes: row.notes,
    createdAt: row.createdAt,
    syncSeq: row.syncSeq,
  );

  SupplierInvoiceLine _mapLine(SupplierInvoiceLineRow row) =>
      SupplierInvoiceLine(
        id: row.id,
        orgId: row.orgId,
        invoiceId: row.invoiceId,
        productId: row.productId,
        billedQtyBase: row.billedQtyBase,
        unitCostMinor: row.unitCostMinor,
        lineTotalMinor: row.lineTotalMinor,
        qtyVarianceBase: row.qtyVarianceBase,
        costVarianceMinor: row.costVarianceMinor,
        syncSeq: row.syncSeq,
      );

  SupplierPayment _mapPayment(SupplierPaymentRow row) => SupplierPayment(
    id: row.id,
    orgId: row.orgId,
    invoiceId: row.invoiceId,
    amountMinor: row.amountMinor,
    paymentMethod: row.paymentMethod,
    referenceNo: row.referenceNo,
    paidAt: row.paidAt,
    notes: row.notes,
    createdBy: row.createdBy,
    syncSeq: row.syncSeq,
  );
}
