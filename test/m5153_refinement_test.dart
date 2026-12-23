import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/business_report_text.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5151_manual_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m5153_refinement_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'group membership across pages and known funds agree with exact CSV',
    () async {
      final folder = await Directory.systemTemp.createTemp('skybee_refine_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
      );
      var now = DateTime.utc(2026, 12, 23);
      final app = AppServices(
        db,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      try {
        final ids = await seedReportRefinement(
          app,
          (value) => now = value,
          paginate: true,
        );
        final before = await businessFacts(app);
        await verifyRefinement(app, ids);
        final finance = app.finance;
        final export = BusinessReportExporter(
          finance,
          const DirectDatabaseGate(),
        );
        for (final report in [
          BusinessReport.overview,
          BusinessReport.cash,
          BusinessReport.income,
        ]) {
          final snapshot = await finance.businessReport(
            report,
            report == BusinessReport.income ? refinementPeriod : businessPeriod,
          );
          final artifact = await export.prepare(
            snapshot,
            BusinessReportFormat.csv,
            AppLocalizationsId(),
            ReportExportControl(),
          );
          try {
            final csv = await artifact.file.readAsString();
            if (report == BusinessReport.income) {
              expect(csv, contains('"group","fee","","","7000000000","1"'));
              expect(csv, contains('"group","fee","","","2000000000","2"'));
              expect(csv, contains('"detail","fee","","","-1000000000"'));
              expect(
                csv,
                contains('"group","income","","","25000000000","27"'),
              );
            } else {
              expect(
                csv,
                contains(
                  '"funds","Dana tersedia tercatat","partial","1000000000000"',
                ),
              );
              expect(csv, contains('"net_movement",'));
              expect(csv, isNot(contains('1100000000000')));
              expect(csv, contains('"unknown",""'));
            }
          } finally {
            await artifact.dispose();
          }
        }
        expect(await businessFacts(app), before);
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'legacy archived residual stays eligible once on either side of archiving',
    () async {
      final folder = await Directory.systemTemp.createTemp('skybee_residual_');
      var now = DateTime.utc(2026, 12, 23, 12);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      DatabaseCoordinator open(int version) => DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
        schemaVersion: version,
      );
      var db = open(73);
      try {
        final legacy = AppServices(db, clock: clock);
        await legacy.management.configure(
          'SYNTHETIC LEGACY RESIDUAL',
          correctionPin,
          correctionPin,
        );
        await legacy.management.unlock(correctionPin);
        final archived = await correctionAccount(
          legacy,
          'First drawer',
          'drawer',
        );
        final active = await correctionAccount(
          legacy,
          'Second drawer',
          'drawer',
        );
        await correctionMap(legacy, archived);
        await correctionActivate(legacy, {archived: 0, active: 0});
        await correctionSale(legacy, await correctionProduct(legacy));
        now = DateTime.utc(2026, 12, 23, 17, 1);
        await correctionMap(legacy, active);
        await legacy.finance.archive(
          generation: db.generation,
          id: archived,
          revision: 1,
          proof: await manualProof(legacy),
        );
        await db.close();
        db = open(80);
        final app = AppServices(db, clock: clock);
        await app.management.unlock(correctionPin);
        final prior = CalendarDate('2026-12-23');
        for (final (period, archivedAtCutoff) in [
          ((first: prior, last: prior), false),
          (businessPeriod, true),
        ]) {
          final snapshot = await app.finance.businessReport(
            BusinessReport.overview,
            period,
          );
          final text = BusinessReportText(
            AppLocalizationsId(),
            clock,
            snapshot,
          );
          expect(
            businessValue(snapshot, BusinessMetric.funds),
            financeMicros(100000),
          );
          final b = text.shownBalances.singleWhere((b) => b.key == archived);
          expect(b.archived, archivedAtCutoff);
          expect(b.closing, financeMicros(100000));
        }
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
