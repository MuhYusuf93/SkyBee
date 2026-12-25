@Timeout(Duration(minutes: 8))
library;

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/investor_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/finance/application/investor_validation.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart' show localizedMessage;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m5155_investor_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'V82 installs the archive contract for every investor table, trigger and view',
    () async {
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
        schemaVersion: investorVersion,
      );
      try {
        expect(
          localizedMessage(AppLocalizationsId(), 'investorTitle'),
          'Investor & Kemitraan',
        );
        expect(
          localizedMessage(AppLocalizationsEn(), 'investorReport_individual'),
          'Individual investor statement',
        );
        expect(
          localizedMessage(
            AppLocalizationsEn(),
            'businessReportMetric_investorDistributionPayable',
          ),
          'Profit distribution payable',
        );
        expect(
          [
            for (final profile in ['simple', 'growing', 'advanced', 'custom'])
              investorDefaultEnabled(profile),
          ],
          [false, false, true, true],
        );
        await db.read((sql) async {
          final installed = {
            for (final row in await sql.rawQuery(
              'SELECT name,sql FROM sqlite_master',
            ))
              row['name']: row['sql'],
          };
          for (final statement in investorSchema) {
            final name = statement.split(RegExp(r'[ (]+'))[2];
            expect(installed[name], statement, reason: name);
          }
        });
      } finally {
        await db.close();
      }
    },
  );
  test(
    'V81 migration and investor postings, exact history, report privacy and archive validation',
    () async {
      final folder = await Directory.systemTemp.createTemp('skybee_investor_');
      final path = '${folder.path}/finance.db';
      var now = DateTime.utc(2026, 12, 23, 12);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final prior = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: Schema.businessAnalyticsVersion,
      );
      final current = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final oldApp = AppServices(prior, clock: clock);
        final store = await seedBusinessReports(oldApp, (time) => now = time);
        final oldFacts = await prior.read(SkybeeUpgradeAudit.capture);
        await prior.close();
        final app = AppServices(current, clock: clock);
        final migrated = await current.read(
          (db) => SkybeeUpgradeAudit.verify(db, oldFacts),
        );
        expect(migrated['allExistingFactsMatch'], true);
        await app.management.unlock(correctionPin);
        expect(await current.read((db) => db.getVersion()), Schema.version);
        final entry = SettingsSearchIndex()
            .search(
              'profit sharing',
              (e) => e.available((schema: 82, web: false)),
            )
            .singleWhere((hit) => hit.id == 'finance.investors');
        expect(entry.id, 'finance.investors');
        expect(
          SettingsSearchIndex().search(
            'kemitraan',
            (e) => e.available((schema: 81, web: false)),
          ),
          isEmpty,
        );
        final result = await exerciseInvestor(app, (time) => now = time, store);
        final summary = await app.finance.investorReport(
          InvestorReport.summary,
          investorPeriod(24, 29),
        );
        final charts = await app.finance.investorSummaryShares(summary);
        expect(
          charts[InvestorAgreementKind.ownership]!.map((r) => r.basisPoints),
          [4500, 3500, 2000],
        );
        expect(
          charts[InvestorAgreementKind.profit]!.map((r) => r.basisPoints),
          [7000, 2000, 1000],
        );
        final archived = await app.finance.investorReport(
          InvestorReport.summary,
          investorPeriod(24, 29),
          archived: true,
        );
        final archivedPage = await app.finance.investorReportPage(archived);
        expect(archivedPage.rows.map((r) => r['participant']).toSet(), {
          result.first,
        });
        final snapshot = await app.finance.investorReport(
          InvestorReport.individual,
          investorPeriod(24, 29),
          participant: result.first,
        );
        final font = FontLoader('Roboto')
          ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
        await font.load();
        final exporter = BusinessReportExporter(app.finance, app.reportGate);
        final facts = await businessFacts(app);
        for (final labels in [AppLocalizationsId(), AppLocalizationsEn()]) {
          for (final format in BusinessReportFormat.values) {
            final report = await exporter.prepareInvestor(
              snapshot,
              format,
              labels,
              ReportExportControl(),
            );
            try {
              if (format == BusinessReportFormat.csv) {
                final csv = await report.file.readAsString();
                expect(csv, contains('"\'=Synthetic Partner A"'));
                expect(csv, contains('"39000000000000"'));
                expect(csv, contains('"1750000000000"'));
                expect(csv, contains('"source_first_day"'));
                expect(
                  csv,
                  contains(
                    localizedMessage(labels, 'investorRow_determination'),
                  ),
                );
                expect(csv, isNot(contains('Synthetic Partner B')));
                expect(csv, isNot(contains('synthetic-b@example.invalid')));
                expect(csv, isNot(contains('Synthetic private note')));
                expect(csv, isNot(contains('"allocation_approved"')));
                expect(csv, isNot(contains('"allocation_retained"')));
              } else {
                expect(
                  await report.file.openRead(0, 8).first,
                  '%PDF-1.4'.codeUnits,
                );
              }
              if (Platform.environment['SKYBEE_M5155_OUTPUT']
                  case final target?) {
                await report.file.copy(
                  '$target/individual-${labels.localeName}.${format.name}',
                );
              }
            } finally {
              await report.dispose();
            }
          }
        }
        expect(await businessFacts(app), facts);
        await app.finance.saveInvestorPolicy(
          await app.finance.investorWrite(),
          true,
          await manualProof(app),
        );
        InvestorDecision historical(InvestorBasis basis) => InvestorDecision(
          period: investorPeriod(22, 23),
          day: investorDay(29),
          basis: basis,
          method: InvestorAllocationMethod.manual,
          approved: financeMoney(100),
          retained: financeMoney(0),
          source: 'Synthetic earlier period',
          evidence: 'Synthetic external approval evidence',
          manual: {result.owner: 100},
        );
        await expectLater(
          app.finance.previewInvestorDecision(
            historical(InvestorBasis.recorded),
          ),
          throwsA(isA<AppError>()),
        );
        final external = await app.finance.previewInvestorDecision(
          historical(InvestorBasis.external),
        );
        expect(external.suggestedMinor, isNull);
        expect(external.allocations[result.owner], 100);
        app.management.lock();
        await expectLater(
          app.finance.investorPolicy(),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          exporter.prepareInvestor(
            snapshot,
            BusinessReportFormat.csv,
            AppLocalizationsId(),
            ReportExportControl(),
          ),
          throwsA(isA<AppError>()),
        );
        await current.close();
        final restarted = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
        );
        try {
          final reopened = AppServices(restarted, clock: clock);
          await reopened.management.unlock(correctionPin);
          expect(
            (await reopened.finance.investorReport(
              InvestorReport.individual,
              investorPeriod(24, 29),
              participant: result.first,
            )).amounts['unpaid'],
            BigInt.from(1750000),
          );
          await restarted.read(InvestorValidation.validate);
        } finally {
          await restarted.close();
        }
        final staged = '${folder.path}/invalid.db';
        await File(path).copy(staged);
        final tampered = await databaseFactoryFfi.openDatabase(staged);
        try {
          await tampered.execute(
            'DROP TRIGGER finance_investor_allocations_no_update',
          );
          await tampered.execute(
            'UPDATE finance_investor_allocations SET amount=amount+1',
          );
          await expectLater(
            InvestorValidation.validate(tampered),
            throwsFormatException,
          );
        } finally {
          await tampered.close();
        }
      } finally {
        await prior.close();
        await current.close();
        await folder.delete(recursive: true);
      }
    },
  );
}
