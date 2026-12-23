import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m5153_business_report_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test('report settings search uses the actual bilingual destinations', () {
    final index = SettingsSearchIndex();
    for (final (query, id) in [
      ('laporan keuangan', 'finance.businessReports'),
      ('financial reports', 'finance.businessReports'),
      ('laba rugi', 'finance.businessReports.details'),
      ('cash flow', 'finance.businessReports.details'),
      ('posisi keuangan', 'finance.businessReports.position'),
      ('export reports', 'finance.businessReports.export'),
    ]) {
      expect(
        index
            .search(query, (e) => e.available((schema: 80, web: true)))
            .map((e) => e.id),
        contains(id),
      );
    }
  });
  test(
    'canonical report numbers, fractions, escalation guard and exports',
    () async {
      final dir = await Directory.systemTemp.createTemp('m5153-business-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/shop.db',
      );
      var now = DateTime.utc(2026, 12, 23);
      try {
        final app = AppServices(
          db,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
        );
        final accounts = await seedBusinessReports(app, (time) => now = time);
        final before = await businessFacts(app);
        await verifyBusinessAmounts(app);
        final finance = app.finance;
        final prior = CalendarDate('2026-12-23');
        final previous = await finance.businessReport(BusinessReport.position, (
          first: prior,
          last: prior,
        ));
        expect(
          businessValue(previous, BusinessMetric.funds),
          BigInt.from(1500000000000),
        );
        expect(businessValue(previous, BusinessMetric.receivable), BigInt.zero);
        final selected = await finance.businessReport(BusinessReport.overview, (
          first: prior,
          last: businessDay,
        ));
        expect(selected.crossesCutover, true);
        expect(
          businessValue(selected, BusinessMetric.operationalSales),
          BigInt.from(1000000000000),
        );
        final income = await finance.businessReport(
          BusinessReport.income,
          businessPeriod,
          filter: (
            account: accounts.bank,
            category: null,
            kind: 'expense',
            status: 'active',
          ),
        );
        expect(income.groups.single.count, 1);
        expect(income.groups.single.metric, BusinessMetric.expense);
        final export = BusinessReportExporter(
          finance,
          const DirectDatabaseGate(),
        );
        for (final format in BusinessReportFormat.values) {
          final artifact = await export.prepare(
            selected,
            format,
            AppLocalizationsId(),
            ReportExportControl(),
          );
          try {
            if (format == BusinessReportFormat.pdf) {
              expect(
                await artifact.file.openRead(0, 8).first,
                '%PDF-1.4'.codeUnits,
              );
              expect(await artifact.file.length(), greaterThan(1000));
            } else {
              final csv = await artifact.file.readAsString();
              expect(
                csv,
                contains(
                  '"result","Hasil Usaha Setelah Biaya Tercatat","partial","313000000000"',
                ),
              );
              expect(csv, contains("'=SYNTHETIC FINANCE"));
              expect(csv, contains('"detail","fee","","","7000000000"'));
            }
          } finally {
            await artifact.dispose();
          }
        }
        expect(await businessFacts(app), before);
        for (final preset in StoreProfileTemplate.values) {
          final profile = await app.settings.previewStoreProfile(
            template: preset,
          );
          await app.settings.applyStoreProfile(profile);
          expect((await finance.businessReportPolicy()).flags, 7);
        }
        await expectLater(
          finance.businessDetails(selected, BusinessMetric.sales),
          throwsA(isA<AppError>()),
        );
        app.management.lock();
        await expectLater(
          finance.businessReport(BusinessReport.overview, businessPeriod),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          export.prepare(
            selected,
            BusinessReportFormat.csv,
            AppLocalizationsId(),
            ReportExportControl(),
          ),
          throwsA(isA<AppError>()),
        );
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );
  test(
    'partial HPP, recorded zero, later returns and matched transfers',
    () async {
      final dir = await Directory.systemTemp.createTemp('m5153-coverage-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/shop.db',
      );
      var now = DateTime.utc(2026, 12, 23);
      try {
        final app = AppServices(
          db,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
        );
        final accounts = await seedBusinessReports(app, (date) => now = date);
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(cost: false),
        );
        DateTime date(int day) => DateTime.utc(2026, 12, day - 1, 17);
        BusinessPeriod period(int day) {
          final d = CalendarDate('2026-12-$day');
          return (first: d, last: d);
        }

        Future<SaleReceipt> sale(int price, int? cost) async {
          final item = await app.inventory.create(
            ProductInput(
              name: 'Coverage $price',
              sellingPrice: financeMoney(price),
            ),
            stockTracking: cost != null,
            initialQuantity: cost == null ? 0 : 1,
            unitCost: cost == null
                ? null
                : CostAmount.fromMoney(financeMoney(cost)),
            confirmedFree: cost == 0,
            suppressLowPriceWarning: true,
          );
          final cart = await financeCart(app, item);
          return app.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(
              cash: true,
              tender: financeMoney(price),
              tenderRaw: '$price',
            ),
          );
        }

        now = date(25);
        final known = await sale(8000000, 6000000);
        await sale(2000000, null);
        final partial = await app.finance.businessReport(
          BusinessReport.profit,
          period(25),
        );
        expect(
          businessValue(partial, BusinessMetric.sales),
          financeMicros(10000000),
        );
        expect(
          businessValue(partial, BusinessMetric.knownSales),
          financeMicros(8000000),
        );
        expect(
          businessValue(partial, BusinessMetric.unknownSales),
          financeMicros(2000000),
        );
        expect(
          businessValue(partial, BusinessMetric.gross),
          financeMicros(2000000),
        );
        expect(partial.coverage?.coverageTenths, 800);
        expect(
          partial.rows
              .singleWhere((r) => r.metric == BusinessMetric.gross)
              .state,
          BusinessValueState.partial,
        );

        now = date(26);
        await app.corrections.cancelSale(
          known.id,
          operationKey: correctionId(),
          reason: 'Synthetic correction on the next local date',
          goodsReturned: true,
          moneyHandled: true,
          cash: drawerCash,
        );
        final later = await app.finance.businessReport(
          BusinessReport.profit,
          period(26),
        );
        expect(
          businessValue(later, BusinessMetric.sales),
          financeMicros(-8000000),
        );
        expect(
          businessValue(later, BusinessMetric.gross),
          financeMicros(-2000000),
        );
        expect(
          (await app.finance.businessDetails(
            later,
            BusinessMetric.sales,
          )).rows.single.related,
          known.id.value,
        );
        expect(
          businessValue(
            await app.finance.businessReport(BusinessReport.profit, period(25)),
            BusinessMetric.sales,
          ),
          financeMicros(10000000),
        );

        now = date(27);
        await sale(50000, 0);
        await app.finance.postManual(
          manualInput(
            ManualFinanceKind.transfer,
            accounts.bank,
            destination: accounts.drawer,
            amount: 12000,
          ),
          generation: db.generation,
          proof: await manualProof(app),
        );
        final zero = await app.finance.businessReport(
          BusinessReport.profit,
          period(27),
        );
        expect(businessValue(zero, BusinessMetric.cost), BigInt.zero);
        expect(
          zero.rows.singleWhere((r) => r.metric == BusinessMetric.cost).state,
          BusinessValueState.recorded,
        );
        final cash = await app.finance.businessReport(
          BusinessReport.cash,
          period(27),
        );
        expect(
          businessValue(cash, BusinessMetric.netMovement),
          financeMicros(50000),
        );
        expect(businessValue(cash, BusinessMetric.transfer), BigInt.zero);
        expect(cash.matchedTransfers, financeMicros(12000));
        final legs = await app.finance.businessDetails(
          cash,
          BusinessMetric.transfer,
        );
        expect(
          legs.rows.map((r) => r.account),
          unorderedEquals([accounts.bank, accounts.drawer]),
        );

        final supplier = await app.inventory.saveMaster(
          MasterKind.supplier,
          'Report supplier',
        );
        await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
        final stock = await app.inventory.create(
          ProductInput(
            name: 'Unconsumed stock',
            sellingPrice: financeMoney(10000),
          ),
          initialQuantity: 0,
        );
        final receipt = await app.inventory.receive(
          stock,
          10,
          CostAmount.fromMoney(financeMoney(9000)),
          supplierId: supplier,
          operationKey: correctionId(),
        );
        final invoice = await app.suppliers.createInvoice(
          receipt,
          SupplierInvoiceInput(
            invoiceDate: period(27).first,
            dueDate: period(30).first,
            terms: SupplierInvoiceTerms.credit,
          ),
          operationKey: correctionId(),
        );
        now = date(28);
        await app.receivables.record(
          await app.receivables.preview(accounts.member, financeMoney(100000)),
          cash: drawerCash,
        );
        await app.suppliers.payInvoice(
          invoice.id,
          invoice.revision,
          SupplierPaymentInput(
            amount: financeMoney(30000),
            date: period(28).first,
            source: SupplierPaymentSource.bank,
          ),
          operationKey: correctionId(),
        );
        final debt = await app.finance.businessReport(
          BusinessReport.obligations,
          period(28),
        );
        expect(
          businessValue(debt, BusinessMetric.receivable),
          financeMicros(200000),
        );
        expect(
          businessValue(debt, BusinessMetric.supplierPayable),
          financeMicros(60000),
        );
        expect(
          debt.balances.singleWhere((b) => b.key == 'supplierPayable').opening,
          financeMicros(90000),
        );
        expect(
          debt.balances.singleWhere((b) => b.key == 'supplierPayable').outflow,
          financeMicros(30000),
        );
        final collected = await app.finance.businessReport(
          BusinessReport.cash,
          period(28),
        );
        expect(
          businessValue(collected, BusinessMetric.operating),
          financeMicros(100000),
        );
        expect(
          businessValue(collected, BusinessMetric.unassigned),
          financeMicros(-30000),
        );
        final dayResult = await app.finance.businessReport(
          BusinessReport.profit,
          period(28),
        );
        expect(businessValue(dayResult, BusinessMetric.sales), BigInt.zero);
        expect(businessValue(dayResult, BusinessMetric.expense), BigInt.zero);
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
