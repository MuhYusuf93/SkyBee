@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_text.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m5153_refinement_fixture.dart';
import 'support/m5154_analytics_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'calendar comparisons align elapsed days and preserve local midnight',
    () {
      final december = analyticsPeriods(
        CalendarDate('2026-12-21'),
        AnalyticsDate.month,
      );
      expect(december.current, analyticsFixturePeriod(1, 20));
      expect(december.prior, (
        first: CalendarDate('2026-11-01'),
        last: CalendarDate('2026-11-20'),
      ));
      expect(december.excludedToday, true);
      final leap = analyticsPeriods(
        CalendarDate('2024-03-31'),
        AnalyticsDate.month,
      );
      expect(leap.current.last.iso, '2024-03-29');
      expect(leap.prior!.last.iso, '2024-02-29');
      expect(
        analyticsPeriods(CalendarDate('2026-12-08'), AnalyticsDate.today).prior,
        isNull,
      );
      expect(
        analyticsPeriods(
          CalendarDate('2026-12-02'),
          AnalyticsDate.previousMonth,
        ).unequalCalendarPeriods,
        true,
      );
      final clock = StoreClock();
      final day = CalendarDate('2026-03-08');
      expect(
        clock.dayStart(day, 'America/New_York', nextDay: true).milliseconds -
            clock.dayStart(day, 'America/New_York').milliseconds,
        const Duration(hours: 23).inMilliseconds,
      );
      final buckets = analyticsBuckets((
        first: CalendarDate('2024-01-20'),
        last: CalendarDate('2026-12-28'),
      ));
      expect(buckets.length, lessThanOrEqualTo(24));
      expect(buckets.last.last.iso, '2026-12-28');
    },
  );

  test('ratio, projection, due date, and preset guards', () {
    BusinessMetricRow row(int value, {bool partial = false}) => (
      metric: BusinessMetric.gross,
      micros: BigInt.from(value),
      count: 1,
      state: partial ? BusinessValueState.partial : BusinessValueState.recorded,
    );
    expect(
      analyticsChange(row(10), row(0)).state,
      AnalyticsChangeState.zeroBase,
    );
    expect(analyticsChange(row(10), row(-5)).basisPoints, isNull);
    expect(analyticsChange(row(10, partial: true), row(5)).absolute, isNull);
    expect(
      analyticsPercent(BigInt.from(7000), BigInt.from(1000000)),
      BigInt.from(70),
    );
    final current = (
      first: CalendarDate('2026-11-01'),
      last: CalendarDate('2026-11-20'),
    );
    final projection = analyticsProjection(
      sales: financeMicros(12000000),
      today: CalendarDate('2026-11-21'),
      completed: current,
      covered: true,
    );
    expect(projection?.micros, financeMicros(18000000));
    expect(
      analyticsProjection(
        sales: financeMicros(100),
        today: CalendarDate('2026-11-21'),
        completed: current,
        covered: false,
      ),
      isNull,
    );
    final now = CalendarDate('2026-12-31');
    for (final (date, bucket) in [
      ('2026-12-31', AnalyticsAging.dueToday),
      ('2026-12-24', AnalyticsAging.lateWeek),
      ('2026-12-23', AnalyticsAging.lateMonth),
      ('2026-11-30', AnalyticsAging.lateOlder),
    ]) {
      expect(analyticsAge(now, CalendarDate(date)), bucket);
    }
    expect(analyticsAge(now, null), AnalyticsAging.missing);
    expect(AnalyticsOption.defaults('simple'), 0);
    expect(AnalyticsOption.defaults('growing'), 1);
    expect(AnalyticsOption.defaults('advanced'), 7);
    for (final query in [
      'analitik keuangan',
      'financial analytics',
      'profitability',
      'proyeksi penjualan',
    ]) {
      expect(
        SettingsSearchIndex()
            .search(query, (e) => e.available((schema: 81, web: true)))
            .map((e) => e.id),
        contains('finance.businessAnalytics'),
      );
    }
  });

  test(
    'canonical analytics, aging history and summary exports on one revision',
    () async {
      await _fixture((app, time) async {
        final verified = await verifyAnalyticsCore(app, time);
        final snapshot = verified.data;
        final text = AnalyticsText(
          AppLocalizationsId(),
          app.management.clock,
          snapshot,
        );
        final lines = BusinessReportExporter.analyticsPdfLines(
          text,
        ).map((line) => line.text).join('\n');
        expect(lines, contains('IDR 12.000.000'));
        expect(lines, contains('IDR 1.500.000'));
        expect(lines, contains('2026-12-25'));
        final exporter = BusinessReportExporter(app.finance, app.reportGate);
        for (final format in BusinessReportFormat.values) {
          final artifact = await exporter.prepareAnalytics(
            snapshot,
            format,
            AppLocalizationsId(),
            ReportExportControl(),
          );
          try {
            if (format == BusinessReportFormat.csv) {
              final source = await artifact.file.readAsString();
              expect(
                source,
                contains(
                  '"period_total","sales","Penjualan bersih tercatat","recorded","12000000000000"',
                ),
              );
              expect(source, contains('"percentage_points","marginPoints"'));
            } else {
              expect(
                await artifact.file.openRead(0, 8).first,
                '%PDF-1.4'.codeUnits,
              );
            }
          } finally {
            await artifact.dispose();
          }
        }
        await seedAnalyticsSupplier(app, time);
        final original = await analyticsFixtureDay(
          app,
          AnalyticsView.obligations,
          27,
        );
        final paid = await analyticsFixtureDay(
          app,
          AnalyticsView.obligations,
          28,
        );
        final due = await analyticsFixtureDay(
          app,
          AnalyticsView.obligations,
          30,
        );
        final overdue = await app.finance.analytics(
          AnalyticsView.obligations,
          date: AnalyticsDate.custom,
          custom: (
            first: CalendarDate('2027-01-31'),
            last: CalendarDate('2027-01-31'),
          ),
        );
        expect(
          original.aging[AnalyticsAging.dueWithinWeek],
          financeMicros(90000),
        );
        expect(paid.aging[AnalyticsAging.dueWithinWeek], financeMicros(60000));
        expect(due.aging[AnalyticsAging.dueToday], financeMicros(60000));
        expect(overdue.aging[AnalyticsAging.lateOlder], financeMicros(60000));
        await expectLater(
          app.finance.requireAnalyticsSnapshot(snapshot),
          throwsA(isA<AppError>()),
        );
        app.management.lock();
        await expectLater(
          app.finance.analytics(AnalyticsView.overview),
          throwsA(isA<AppError>()),
        );
      });
    },
  );

  test(
    'mixed-opening funds and scoped target writes survive a reopen',
    () async {
      await _fixture((app, time) async {
        await seedReportRefinement(app, time);
        await enableFixtureAnalytics(app);
        time(DateTime.utc(2026, 12, 25, 2));
        final mixed = await analyticsFixtureDay(app, AnalyticsView.cash, 24);
        expect(
          mixed.row(BusinessMetric.funds)?.state,
          BusinessValueState.partial,
        );
        expect(mixed.row(BusinessMetric.funds)?.micros, financeMicros(1000000));
        expect(mixed.row(BusinessMetric.pending)?.micros, financeMicros(50000));
        final before = await businessFacts(app);
        final targets = await app.finance.analytics(AnalyticsView.targets);
        expect(targets.targets, isEmpty);
        await app.finance.saveAnalyticsTarget(
          snapshot: targets,
          metric: AnalyticsTarget.sales,
          minor: 15000000,
          proof: await manualProof(app),
        );
        final fresh = await app.finance.analytics(AnalyticsView.targets);
        await app.finance.saveAnalyticsTarget(
          snapshot: fresh,
          metric: AnalyticsTarget.expenses,
          minor: 0,
          proof: await manualProof(app),
        );
        expect(await businessFacts(app), before);
        await app.database.close();
        final reopened = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: app.database.databasePath,
        );
        try {
          final restored = AppServices(reopened, clock: app.management.clock);
          await restored.management.unlock(correctionPin);
          final after = await restored.finance.analytics(AnalyticsView.targets);
          expect(
            after.targets[AnalyticsTarget.sales]?.target,
            financeMicros(15000000),
          );
          expect(after.targets[AnalyticsTarget.expenses]?.target, BigInt.zero);
          expect(after.targets[AnalyticsTarget.expenses]?.basisPoints, isNull);
        } finally {
          await reopened.close();
        }
      });
    },
  );

  test(
    'matching HPP cohort and monthly goal progress use eligible exact amounts',
    () async {
      await _fixture((app, time) async {
        await seedBusinessReports(app, time);
        await enableFixtureAnalytics(app);
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(cost: false),
        );
        time(DateTime.utc(2027, 1, 5, 3));
        await seedAnalyticsSale(app, 'Known January item', 8000000, 6000000);
        await seedAnalyticsSale(app, 'Unknown January item', 2000000, null);
        time(DateTime.utc(2027, 1, 6, 3));
        final period = (
          first: CalendarDate('2027-01-05'),
          last: CalendarDate('2027-01-05'),
        );
        final group = await app.finance.analytics(
          AnalyticsView.profitability,
          date: AnalyticsDate.custom,
          custom: period,
          grouping: AnalyticsGrouping.category,
        );
        final row = group.profit!.rows.single;
        expect(row.sales, financeMicros(10000000));
        expect(row.gross, financeMicros(2000000));
        expect(row.coverageTenths, 800);
        expect(row.margin, BigInt.from(2500));
        expect(row.partial, true);
        time(DateTime.utc(2027, 1, 15, 3));
        await seedAnalyticsSale(
          app,
          'January confirmed zero-cost item',
          2000000,
          0,
        );
        time(DateTime.utc(2027, 1, 21, 3));
        final target = await app.finance.analytics(AnalyticsView.targets);
        await app.finance.saveAnalyticsTarget(
          snapshot: target,
          metric: AnalyticsTarget.sales,
          minor: 15000000,
          proof: await manualProof(app),
        );
        final data = await app.finance.analytics(AnalyticsView.targets);
        final sales = data.targets[AnalyticsTarget.sales]!;
        expect(sales.basisPoints, BigInt.from(8000));
        expect(sales.remaining, financeMicros(3000000));
        expect(data.projection?.micros, financeMicros(18600000));
        await app.finance.saveAnalyticsTarget(
          snapshot: data,
          metric: AnalyticsTarget.gross,
          minor: 5000000,
          proof: await manualProof(app),
        );
        final gross = (await app.finance.analytics(
          AnalyticsView.targets,
        )).targets[AnalyticsTarget.gross]!;
        expect(gross.state, BusinessValueState.partial);
        expect(gross.remaining, isNull);
      });
    },
  );

  test(
    'V80 additively upgrades without changing report flags or existing facts',
    () async {
      final dir = await Directory.systemTemp.createTemp('m5154-upgrade-');
      final path = '${dir.path}/upgrade.db';
      final previous = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: 80,
      );
      final upgraded = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: 81,
      );
      var now = DateTime.utc(2026, 12, 23);
      AppServices services(DatabaseCoordinator db) => AppServices(
        db,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      try {
        final legacy = services(previous);
        await seedBusinessReports(legacy, (time) => now = time);
        final before = await previous.exclusive(DatabaseValidation.fingerprint);
        await previous.close();
        final app = services(upgraded);
        final after = await upgraded.exclusive(DatabaseValidation.fingerprint);
        for (final entry in (before['tables'] as Map<String, String>).entries) {
          if (entry.key != 'store_feature_policy') {
            expect(
              (after['tables'] as Map<String, String>)[entry.key],
              entry.value,
              reason: entry.key,
            );
          }
        }
        await app.management.unlock(correctionPin);
        expect(upgraded.schemaVersion, 81);
        expect((await app.finance.businessReportPolicy()).override, 7);
        expect((await app.finance.analyticsPolicy()).override, isNull);
        await upgraded.exclusive(DatabaseValidation.integrity);
      } finally {
        await previous.close();
        await upgraded.close();
        await dir.delete(recursive: true);
      }
    },
  );
}

Future<void> _fixture(
  Future<void> Function(AppServices, void Function(DateTime)) test,
) async {
  final dir = await Directory.systemTemp.createTemp('m5154-analytics-');
  final database = DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${dir.path}/shop.db',
  );
  var now = DateTime.utc(2026, 12, 23);
  try {
    await test(
      AppServices(
        database,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      ),
      (time) => now = time,
    );
  } finally {
    await database.close();
    await dir.delete(recursive: true);
  }
}
