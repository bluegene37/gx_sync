// Gene - Dec, 30, 2026: Milestone 11 reactive store for supplier invoices, payments, and AP aging
import 'dart:async';

import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/db/daos/ap_audit_dao.dart';
import 'package:genexync/core/models/ap_audit_models.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ApAuditStore {
  ApAuditStore({required this._db, required this._orgId}) {
    invoices = signal<List<SupplierInvoice>>(const []);
    invoiceLines = signal<List<SupplierInvoiceLine>>(const []);
    payments = signal<List<SupplierPayment>>(const []);

    linesByInvoiceId = computed(() {
      final map = <String, List<SupplierInvoiceLine>>{};
      for (final l in invoiceLines.value) {
        map.putIfAbsent(l.invoiceId, () => <SupplierInvoiceLine>[]).add(l);
      }
      return map;
    });

    paymentsByInvoiceId = computed(() {
      final map = <String, List<SupplierPayment>>{};
      for (final p in payments.value) {
        map.putIfAbsent(p.invoiceId, () => <SupplierPayment>[]).add(p);
      }
      return map;
    });

    agingSummary = computed(() => ApAuditDao.computeApAging(invoices.value));

    openInvoicesCount = computed(
      () => invoices.value.where((i) => i.isPayable).length,
    );

    disputedInvoicesCount = computed(
      () => invoices.value
          .where((i) => i.status == SupplierInvoiceStatus.disputed)
          .length,
    );

    final dao = _db.apAuditDao;
    _subs.addAll([
      dao.watchInvoices(_orgId).listen((v) => invoices.value = v),
      dao.watchInvoiceLines(_orgId).listen((v) => invoiceLines.value = v),
      dao.watchPayments(_orgId).listen((v) => payments.value = v),
    ]);
  }

  final AppDatabase _db;
  final String _orgId;
  final List<StreamSubscription<Object?>> _subs = [];

  late final Signal<List<SupplierInvoice>> invoices;
  late final Signal<List<SupplierInvoiceLine>> invoiceLines;
  late final Signal<List<SupplierPayment>> payments;

  late final Computed<Map<String, List<SupplierInvoiceLine>>> linesByInvoiceId;
  late final Computed<Map<String, List<SupplierPayment>>> paymentsByInvoiceId;
  late final Computed<ApAgingSummary> agingSummary;
  late final Computed<int> openInvoicesCount;
  late final Computed<int> disputedInvoicesCount;

  Future<void> dispose() async {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
  }
}
