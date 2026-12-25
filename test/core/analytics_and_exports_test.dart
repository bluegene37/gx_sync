import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/services/report_export_service.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Milestone 6 Analytics, Valuation & Executive Exports', () {
    test('computes seeded valuation, COGS gross margin, top SKUs, CSV, and Executive PDF', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final session = WorkspaceSessionStore(
        db: db,
        isSupabaseConfigured: false,
      );
      await session.enterDemoWorkspace();
      final ws = session.activeWorkspace.value!;

      await ws.analyticsStore.refresh();

      final val = ws.analyticsStore.valuation.value!;
      final sales = ws.analyticsStore.salesReport.value!;
      final top = ws.analyticsStore.topProducts.value;
      final shrink = ws.analyticsStore.shrinkage.value!;

      expect(val.totalUnitsBase, greaterThan(0));
      expect(val.totalCostValueMinor, greaterThan(0));
      expect(val.totalRetailValueMinor, greaterThan(val.totalCostValueMinor));
      expect(val.byCategory, isNotEmpty);
      expect(val.byNode, isNotEmpty);

      expect(sales.orderCount, greaterThanOrEqualTo(7));
      expect(sales.revenueMinor, greaterThan(0));
      expect(sales.cogsMinor, greaterThan(0));
      expect(sales.grossProfitMinor, greaterThan(0));
      expect(sales.grossMarginBps, greaterThan(2000));
      expect(sales.daily.length, greaterThanOrEqualTo(7));
      expect(sales.byNode, isNotEmpty);
      expect(sales.byPaymentMethod, isNotEmpty);

      expect(top, isNotEmpty);
      expect(top.first.revenueMinor, greaterThan(0));
      expect(shrink.eventCount, greaterThanOrEqualTo(1));

      final valCsv = ReportExportService.exportValuationCsv(
        val,
        currencySymbol: r'$',
      );
      expect(valCsv, contains('Section,Name,Code,Units (Base),Cost Value'));
      expect(valCsv, contains('Main Warehouse'));

      final topCsv = ReportExportService.exportTopProductsCsv(
        top,
        currencySymbol: r'$',
      );
      expect(topCsv, contains('SKU,Product,Units Sold,Revenue,COGS'));

      final pdf = await ReportExportService.buildExecutiveReportPdf(
        orgName: ws.org.name,
        currencySymbol: r'$',
        periodDays: 30,
        valuation: val,
        sales: sales,
        topProducts: top,
        shrinkage: shrink,
        themeOverride: pw.ThemeData.base(),
      );
      expect(pdf.length, greaterThan(800));
      expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');

      await session.dispose();
      await db.close();
    });
  });
}
