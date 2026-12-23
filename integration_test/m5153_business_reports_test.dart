import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/presentation/reports_screen.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_BUSINESS_REPORT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated business report fixture required');
  }
  testWidgets(
    'financial reports, isolated restore, reopen and native layout',
    (tester) async {
      late Directory root;
      late File marker;
      late DatabaseCoordinator database;
      late AppServices app;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
      var now = DateTime.utc(2026, 12, 23, 17, 1);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      DatabaseCoordinator open(String name, int version) {
        final path = '${root.path}/$name.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'business-report-$run-$name',
            platform: platform,
          ),
        );
      }

      AppServices services(DatabaseCoordinator db) =>
          AppServices(db, clock: clock, backupPlatform: platform);
      var restarted = false;
      final evidence = <String, Object?>{};
      await tester.runAsync(() async {
        root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/business-report-$run',
        ).create();
        marker = File('${root.path}/restart.json');
        if (await marker.exists()) {
          evidence.addAll(
            jsonDecode(await marker.readAsString()) as Map<String, dynamic>,
          );
          restarted = true;
        } else {
          final legacy = open('source', 79);
          String prior;
          try {
            final original = services(legacy);
            await original.management.configure(
              'V79 synthetic report store',
              correctionPin,
              correctionPin,
            );
            await original.management.unlock(correctionPin);
            final bank = await correctionAccount(original, 'V79 bank', 'bank');
            await correctionActivate(original, {bank: 12345});
            prior = await legacy.read(
              (db) async => jsonEncode(
                await db.query(
                  'finance_journal_lines',
                  orderBy: 'entry_id,leg',
                ),
              ),
            );
          } finally {
            await legacy.close();
          }
          final migrated = open('source', Schema.version);
          try {
            final selected = services(migrated);
            await selected.management.unlock(correctionPin);
            expect(
              await migrated.read(
                (db) async => jsonEncode(
                  await db.query(
                    'finance_journal_lines',
                    orderBy: 'entry_id,leg',
                  ),
                ),
              ),
              prior,
            );
            expect(
              (await selected.finance.businessReportPolicy()).override,
              isNull,
            );
            expect(
              await migrated.read((db) => db.getVersion()),
              Schema.version,
            );
            evidence['v79Migration'] = true;
          } finally {
            await migrated.close();
          }
        }
        database = open('business', Schema.version);
        app = services(database);
        if (!restarted) {
          await seedBusinessReports(app, (time) => now = time);
        } else {
          await app.management.unlock(correctionPin);
          expect(await businessFacts(app), evidence['facts']);
        }
        await verifyBusinessAmounts(app);
      });
      if (!restarted) {
        await tester.runAsync(() async {
          final before = await businessFacts(app);
          final restoreDb = open('restore', Schema.version);
          try {
            final restored = services(restoreDb);
            await restored.management.configure(
              'Isolated restore',
              correctionPin,
              correctionPin,
            );
            await restored.management.unlock(correctionPin);
            await app.backups.selectMode(BackupMode.simple, acknowledged: true);
            final archive = await app.backups.create();
            final inspection = await restored.backups.inspect(archive.file, '');
            try {
              await restored.management.reauthenticate(
                correctionPin,
                'restore',
              );
              await restored.backups.restore(
                inspection,
                confirmReplaceAndDrafts: true,
              );
              await restored.management.unlock(correctionPin);
              await verifyBusinessAmounts(restored);
              expect((await restored.finance.businessReportPolicy()).flags, 7);
            } finally {
              await inspection.dispose();
            }
            evidence['restore'] = true;
          } finally {
            await restoreDb.close();
          }
          await _measure(
            open('load', Schema.version),
            services,
            (time) => now = time,
            evidence,
          );
          expect(await businessFacts(app), before);
          await database.close();
          await marker.writeAsString(
            jsonEncode({...evidence, 'facts': before}),
            flush: true,
          );
          debugPrint('M5153_REPORT_RESTART');
          await Completer<void>().future;
        });
        return;
      }

      final previousError = FlutterError.onError;
      FlutterError.onError = (details) {
        debugPrint('M5153_WIDGET_ERROR ${details.exception}\n${details.stack}');
        previousError?.call(details);
      };
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const ReportsScreen(),
            ),
          ),
        );
        final route = find.byKey(const ValueKey('reports-open-business'));
        await _wait(tester, route);
        await tester.ensureVisible(route);
        await tester.tap(route);
        final optional = find.byKey(const ValueKey('business-report-profit'));
        await _wait(tester, optional);
        await tester.tap(optional);
        final sales = find.byKey(const ValueKey('business-metric-sales'));
        await _wait(tester, sales);
        expect(find.textContaining('IDR 1.000.000'), findsWidgets);
        await tester.tap(find.byTooltip('Pilih periode'));
        await _wait(tester, find.text('Hari ini'));
        await tester.tap(find.text('Hari ini'));
        await _wait(tester, sales);
        await tester.ensureVisible(sales);
        await tester.tap(sales);
        await _wait(tester, find.textContaining('Sumber '));
        expect(tester.takeException(), isNull);
        evidence['uiAndDrill'] = true;
        evidence['width'] =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        evidence['height'] =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() async {
          await app.management.unlock(correctionPin);
          final snapshot = await app.finance.businessReport(
            BusinessReport.overview,
            businessPeriod,
          );
          await _verifyExports(app, snapshot, evidence);
          expect(await businessFacts(app), evidence.remove('facts'));
          app.management.lock();
          await expectLater(
            app.finance.businessDetails(snapshot, BusinessMetric.sales),
            throwsA(isA<AppError>()),
          );
          await expectLater(
            BusinessReportExporter(app.finance, app.reportGate).prepare(
              snapshot,
              BusinessReportFormat.csv,
              AppLocalizationsId(),
              ReportExportControl(),
            ),
            throwsA(isA<AppError>()),
          );
          evidence['ownerOnly'] = true;
          debugPrint(
            'M5153_REPORT_RESULT ${jsonEncode({...evidence, 'schema': Schema.version, 'restart': restarted, 'readOnly': true, 'netSales': 1000000, 'result': 313000, 'cashNet': 763000, 'closing': 2263000})}',
          );
        });
      } finally {
        FlutterError.onError = previousError;
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(database.close);
      }
    },
    timeout: const Timeout(Duration(minutes: 25)),
  );
}

Future<void> _wait(WidgetTester tester, Finder finder) async {
  final limit = Stopwatch()..start();
  while (finder.evaluate().isEmpty &&
      limit.elapsed < const Duration(seconds: 60)) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
  }
  expect(finder, findsWidgets);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _verifyExports(
  AppServices app,
  BusinessReportSnapshot snapshot,
  Map<String, Object?> evidence,
) async {
  for (final format in BusinessReportFormat.values) {
    final watch = Stopwatch()..start();
    final artifact = await BusinessReportExporter(
      app.finance,
      app.reportGate,
    ).prepare(snapshot, format, AppLocalizationsId(), ReportExportControl());
    try {
      if (format == BusinessReportFormat.csv) {
        final csv = await artifact.file.readAsString();
        expect(
          csv,
          contains(
            '"result","Hasil Usaha Setelah Biaya Tercatat","recorded","313000000000"',
          ),
        );
        expect(csv, contains("'=SYNTHETIC FINANCE"));
      } else {
        expect(await artifact.file.openRead(0, 8).first, '%PDF-1.4'.codeUnits);
        expect(await artifact.file.length(), greaterThan(1000));
      }
      evidence['${format.name}Ms'] = watch.elapsedMilliseconds;
    } finally {
      await artifact.dispose();
    }
  }
}

Future<void> _measure(
  DatabaseCoordinator db,
  AppServices Function(DatabaseCoordinator) services,
  void Function(DateTime) time,
  Map<String, Object?> evidence,
) async {
  final app = services(db);
  try {
    await seedBusinessReports(app, time);
    const facts = 5000;
    final seed = await db.read(
      (sql) async => (await sql.query(
        'finance_manual_transactions',
        where: "kind='income'",
      )).single,
    );
    await db.transaction((sql) async {
      final row = Map<String, Object?>.from(seed)..remove('sequence');
      final batch = sql.batch();
      for (var n = 0; n < facts; n++) {
        final id = '51530000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
        batch.insert('finance_manual_transactions', {...row, 'id': id});
        batch.rawInsert(
          'INSERT INTO finance_manual_lines SELECT * FROM $manualFinanceLegs WHERE id=?',
          [id],
        );
        batch.insert('finance_manual_postings', {
          'id': id,
          'time_zone': 'Asia/Jakarta',
        });
      }
      await batch.apply(noResult: true);
    });
    final timeLoad = Stopwatch()..start();
    final report = await app.finance.businessReport(
      BusinessReport.income,
      businessPeriod,
    );
    evidence['loadMs'] = timeLoad.elapsedMilliseconds;
    expect(
      businessValue(report, BusinessMetric.income),
      BigInt.from(20000 * (facts + 1)) * BigInt.from(CostAmount.scale),
    );
    timeLoad.reset();
    final filtered = await app.finance.businessReport(
      BusinessReport.income,
      businessPeriod,
      filter: (
        account: seed['account_id'] as String,
        category: seed['category_id'] as String,
        kind: 'income',
        status: 'active',
      ),
    );
    evidence['filterMs'] = timeLoad.elapsedMilliseconds;
    timeLoad.reset();
    final page = await app.finance.businessDetails(
      filtered,
      BusinessMetric.income,
    );
    expect(page.rows, hasLength(25));
    expect(page.next, isNotNull);
    evidence['drillMs'] = timeLoad.elapsedMilliseconds;
    timeLoad.reset();
    final control = ReportExportControl();
    final artifact = await BusinessReportExporter(app.finance, app.reportGate)
        .prepare(
          filtered,
          BusinessReportFormat.csv,
          AppLocalizationsId(),
          control,
        );
    try {
      expect(control.rows, facts + 1);
      evidence['bulkCsvMs'] = timeLoad.elapsedMilliseconds;
      evidence['workloadPostingLegs'] = facts * 2;
    } finally {
      await artifact.dispose();
    }
  } finally {
    await db.close();
  }
}
