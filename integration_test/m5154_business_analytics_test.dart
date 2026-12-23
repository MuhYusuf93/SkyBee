import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_text.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_destination_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5154_analytics_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const run = String.fromEnvironment('KASIR_ANALYTICS_FIXTURE');
  const skipPicker = bool.fromEnvironment('KASIR_ANALYTICS_SKIP_PICKER');
  const layoutOnly = bool.fromEnvironment('KASIR_ANALYTICS_LAYOUT_ONLY');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated analytics fixture required');
  }
  testWidgets(
    'native analytics, V80 migration, restore and export read-back',
    (tester) async {
      final result = <String, Object?>{};
      late AppServices app;
      late DatabaseCoordinator database;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
      var now = DateTime.utc(2026, 12, 23);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      late Directory root;
      DatabaseCoordinator open(String name, [int version = Schema.version]) {
        final path = '${root.path}/$name.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'analytics-$run-$name',
            platform: platform,
          ),
        );
      }

      AppServices services(DatabaseCoordinator db) =>
          AppServices(db, clock: clock, backupPlatform: platform);
      final restarted = await tester.runAsync(() async {
        root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/analytics-$run',
        ).create();
        final record = File('${root.path}/restart.json');
        if (!await record.exists()) return false;
        final db = open('main');
        try {
          now = DateTime.utc(2026, 12, 27, 2);
          final reopened = services(db);
          await reopened.management.unlock(correctionPin);
          final goals = await reopened.finance.analytics(AnalyticsView.targets);
          expect(
            goals.targets[AnalyticsTarget.sales]?.target,
            BigInt.from(15000000000000),
          );
          final saved =
              jsonDecode(await record.readAsString()) as Map<String, dynamic>;
          expect(await businessFacts(reopened), saved.remove('businessFacts'));
          await db.exclusive(DatabaseValidation.integrity);
          debugPrint(
            'M5154_ANALYTICS_RESULT ${jsonEncode({...saved, 'restart': true})}',
          );
          return true;
        } finally {
          await db.close();
        }
      });
      if (restarted == true) return;
      await tester.runAsync(() async {
        root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/analytics-$run',
        ).create();
        if (layoutOnly) {
          database = open('main');
          app = services(database);
          await seedBusinessReports(app, (next) => now = next);
          await enableFixtureAnalytics(app);
          now = DateTime.utc(2026, 12, 26, 2);
          return;
        }
        final legacy = open('legacy', 80);
        try {
          final old = services(legacy);
          await old.management.configure(
            'V80 analytics fixture',
            correctionPin,
            correctionPin,
          );
          await old.management.unlock(correctionPin);
          final account = await correctionAccount(old, 'V80 bank', 'bank');
          await correctionActivate(old, {account: 12345});
          await old.finance.saveBusinessReportPolicy(
            7,
            expected: await old.finance.businessReportPolicy(),
            generation: legacy.generation,
            proof: await manualProof(old),
          );
        } finally {
          await legacy.close();
        }
        final upgraded = open('legacy');
        try {
          final migrated = services(upgraded);
          await migrated.management.unlock(correctionPin);
          expect((await migrated.finance.businessReportPolicy()).override, 7);
          expect((await migrated.finance.analyticsPolicy()).override, isNull);
          await upgraded.exclusive(DatabaseValidation.integrity);
          result['v80Migration'] = true;
        } finally {
          await upgraded.close();
        }
        database = open('main');
        app = services(database);
        final tested = await verifyAnalyticsCore(app, (next) => now = next);
        result.addAll(tested.results);
        final before = await businessFacts(app);
        final targets = await app.finance.analytics(AnalyticsView.targets);
        await app.finance.saveAnalyticsTarget(
          snapshot: targets,
          metric: AnalyticsTarget.sales,
          minor: 15000000,
          proof: await manualProof(app),
        );
        expect(await businessFacts(app), before);
        await database.close();
        database = open('main');
        app = services(database);
        await app.management.unlock(correctionPin);
        expect(
          (await app.finance.analytics(
            AnalyticsView.targets,
          )).targets[AnalyticsTarget.sales]?.target,
          BigInt.from(15000000000000),
        );
        result['reopen'] = true;
        final target = open('restored');
        try {
          final restored = services(target);
          await restored.management.configure(
            'Analytics restore fixture',
            correctionPin,
            correctionPin,
          );
          await restored.management.unlock(correctionPin);
          await app.backups.selectMode(BackupMode.simple, acknowledged: true);
          final archive = await app.backups.create();
          final inspected = await restored.backups.inspect(archive.file, '');
          await restored.management.reauthenticate(correctionPin, 'restore');
          await restored.backups.restore(
            inspected,
            confirmReplaceAndDrafts: true,
          );
          await restored.management.unlock(correctionPin);
          expect(
            (await restored.finance.analytics(
              AnalyticsView.targets,
            )).targets[AnalyticsTarget.sales]?.target,
            BigInt.from(15000000000000),
          );
          expect(await businessFacts(restored), before);
          await target.exclusive(DatabaseValidation.integrity);
          result['restore'] = true;
        } finally {
          await target.close();
        }
        final load = open('load');
        final testedAt = now;
        try {
          final workload = services(load);
          await seedBusinessReports(workload, (next) => now = next);
          await enableFixtureAnalytics(workload);
          final seed = await seedBusinessReportLoad(workload, 5000);
          now = testedAt;
          final selected = (
            account: seed['account_id'] as String,
            category: seed['category_id'] as String,
            kind: 'income',
            status: 'active',
          );
          final time = Stopwatch()..start();
          final overview = await workload.finance.analytics(
            AnalyticsView.overview,
          );
          result['loadOverviewMs'] = time.elapsedMilliseconds;
          expect(overview.trend, isNotEmpty);
          time.reset();
          final expense = await workload.finance.analytics(
            AnalyticsView.expenses,
            date: AnalyticsDate.custom,
            custom: businessPeriod,
            filter: selected,
          );
          result['loadFilterMs'] = time.elapsedMilliseconds;
          expect(
            expense.current.groups.single.micros,
            BigInt.from(20000 * 5001) * BigInt.from(1000000),
          );
          time.reset();
          final page = await workload.finance.businessDetails(
            expense.current,
            BusinessMetric.income,
            group: expense.current.groups.single,
          );
          expect(page.rows, hasLength(25));
          expect(page.next, isNotNull);
          result['loadDrillMs'] = time.elapsedMilliseconds;
          result['loadPostingLegs'] = 10000;
        } finally {
          now = testedAt;
          await load.close();
        }
      });
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: Locale('id'),
              home: BusinessAnalyticsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('analytics-view-overview')),
          findsOneWidget,
        );
        if (layoutOnly) {
          final notes = find.text('Cakupan dan sumber angka');
          expect(
            find.textContaining('Jurnal mulai dicatat pada'),
            findsNothing,
          );
          await tester.scrollUntilVisible(
            notes,
            260,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(notes);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Jurnal mulai dicatat pada'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          debugPrint(
            'M5154_LAYOUT_RESULT ${jsonEncode({'schema': Schema.version, 'progressiveDisclosure': true, 'width': tester.view.physicalSize.width, 'height': tester.view.physicalSize.height})}',
          );
          return;
        }
        await tester.tap(find.byKey(const ValueKey('analytics-view-cash')));
        await tester.pumpAndSettle();
        expect(find.text('Arus kas'), findsOneWidget);
        expect(tester.takeException(), isNull);
        result['layout'] = [
          '${tester.view.physicalSize.width.toInt()}x${tester.view.physicalSize.height.toInt()}',
        ];
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(child: Text('SkyBee analytics export fixture')),
            ),
          ),
        );
        await tester.runAsync(() async {
          if (!app.management.isUnlocked) {
            await app.management.unlock(correctionPin);
          }
          final before = await businessFacts(app);
          final snapshot = await analyticsFixtureDay(
            app,
            AnalyticsView.overview,
            26,
          );
          final labels = AppLocalizationsId();
          final text = AnalyticsText(labels, clock, snapshot);
          expect(
            BusinessReportExporter.analyticsPdfLines(
              text,
            ).map((line) => line.text).join('\n'),
            contains('IDR 12.000.000'),
          );
          final picker = ReportDestinationService(app.management);
          for (final format in BusinessReportFormat.values) {
            final elapsed = Stopwatch()..start();
            final artifact = await BusinessReportExporter(
              app.finance,
              app.reportGate,
            ).prepareAnalytics(snapshot, format, labels, ReportExportControl());
            String? token;
            try {
              result['${format.name}PrepareMs'] = elapsed.elapsedMilliseconds;
              result['${format.name}Bytes'] = await artifact.file.length();
              if (format == BusinessReportFormat.csv) {
                expect(
                  await artifact.file.readAsString(),
                  contains('12000000000000'),
                );
              } else {
                expect(
                  await artifact.file.openRead(0, 8).first,
                  '%PDF-1.4'.codeUnits,
                );
              }
              if (skipPicker) continue;
              final filename =
                  'skybee-finance-analytics-fixture-$run.${format.name}';
              debugPrint('M5154_PICKER_READY $filename');
              token = await picker
                  .choose(xlsx: false, filename: filename, mime: format.mime)
                  .timeout(const Duration(minutes: 4));
              expect(token, isNotNull);
              if (!app.management.isUnlocked) {
                await app.management.unlock(correctionPin);
              }
              await app.finance.requireAnalyticsSnapshot(
                snapshot,
                exporting: true,
                staged: true,
              );
              await picker.write(token!, artifact);
              token = null;
            } finally {
              if (token != null) await picker.cancel(token);
              await artifact.dispose();
            }
          }
          expect(await businessFacts(app), before);
          app.management.lock();
          await expectLater(
            app.finance.analytics(AnalyticsView.overview),
            throwsA(isA<AppError>()),
          );
          final record = File('${root.path}/restart.json');
          await record.writeAsString(
            jsonEncode({
              ...result,
              'businessFacts': before,
              'schema': Schema.version,
              'picker': !skipPicker,
              'ownerOnly': true,
            }),
            flush: true,
          );
          await database.close();
          debugPrint('M5154_ANALYTICS_RESTART');
          await Completer<void>().future;
        });
      } finally {
        await database.close();
      }
    },
    timeout: const Timeout(Duration(minutes: 22)),
  );
}
