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
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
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
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5155_investor_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const nonce = String.fromEnvironment('KASIR_INVESTOR_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{10}$').hasMatch(nonce)) {
    throw StateError('Isolated investor fixture required');
  }
  testWidgets(
    'native investor capital, agreement, payment, migration, restore and picker',
    (tester) async {
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final root = await Directory(
        '${await databaseFactory.getDatabasesPath()}/investor-$nonce',
      ).create();
      DatabaseCoordinator coordinator(
        String name, [
        int version = Schema.version,
      ]) {
        final path = '${root.path}/$name.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'investor-$nonce-$name',
            platform: platform,
          ),
        );
      }

      var now = DateTime.utc(2026, 12, 23, 12);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      AppServices services(DatabaseCoordinator db) =>
          AppServices(db, clock: clock, backupPlatform: platform);
      final beforeUpgrade = coordinator(
        'main',
        Schema.businessAnalyticsVersion,
      );
      var db = coordinator('main');
      final restoredDb = coordinator('restored');
      var app = services(db);
      try {
        final fixture = (await tester.runAsync(() async {
          final baseline = services(beforeUpgrade);
          final store = await seedBusinessReports(
            baseline,
            (value) => now = value,
          );
          final before = await beforeUpgrade.read(SkybeeUpgradeAudit.capture);
          await beforeUpgrade.close();
          final watch = Stopwatch()..start();
          final migrated = await db.read(
            (sql) => SkybeeUpgradeAudit.verify(sql, before),
          );
          expect(migrated['allExistingFactsMatch'], true);
          await app.management.unlock(correctionPin);
          final migrationMs = watch.elapsedMilliseconds;
          final fixture = await exerciseInvestor(
            app,
            (value) => now = value,
            store,
          );
          fixture.timings['migrationMs'] = migrationMs;
          final accepted = await businessFacts(app);
          await db.close();
          db = coordinator('main');
          app = services(db);
          await app.management.unlock(correctionPin);
          expect(await businessFacts(app), accepted);
          final resumed = await app.finance.investorReport(
            InvestorReport.individual,
            investorPeriod(24, 29),
            participant: fixture.first,
          );
          expect(resumed.amounts['unpaid'], BigInt.from(1750000));
          await app.management.unlock(correctionPin);
          expect(app.management.isUnlocked, isTrue);
          debugPrint('M5155_NATIVE_READY');
          return fixture;
        }))!;

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: InvestorScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final route = find.byKey(const ValueKey('investor-home'));
        if (route.evaluate().isEmpty) {
          final gate = find.byType(InvestorScreen, skipOffstage: false);
          final session = tester
              .element(gate)
              .read<ManagementSessionProvider>();
          debugPrint(
            'M5155_UI lifecycle=${binding.lifecycleState?.name} unlocked=${session.unlocked} obscured=${session.obscured} role=${session.service.lastRole.name}',
          );
        }
        expect(route, findsOneWidget);
        expect(find.text('Investor & Kemitraan'), findsOneWidget);
        expect(
          find.text(
            'Entri baru dinonaktifkan. Riwayat dan penyelesaian catatan lama tersedia.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('investorReport_summary')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Modal tercatat neto teratribusi'),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(child: Text('SkyBee isolated investor export')),
            ),
          ),
        );
        await tester.runAsync(() async {
          if (!app.management.isUnlocked) {
            await app.management.unlock(correctionPin);
          }
          final watch = Stopwatch();
          final factsBeforeRestore = await businessFacts(app);
          final individualBeforeRestore = await app.finance.investorReport(
            InvestorReport.individual,
            investorPeriod(24, 29),
            participant: fixture.first,
          );
          final restored = services(restoredDb);
          await restored.management.configure(
            'Synthetic investor restore',
            correctionPin,
            correctionPin,
          );
          await restored.management.unlock(correctionPin);
          watch
            ..reset()
            ..start();
          await app.backups.selectMode(BackupMode.simple, acknowledged: true);
          final archive = await app.backups.create();
          final inspection = await restored.backups.inspect(archive.file, '');
          await restored.management.reauthenticate(correctionPin, 'restore');
          await restored.backups.restore(
            inspection,
            confirmReplaceAndDrafts: true,
          );
          await restored.management.unlock(correctionPin);
          final recovered = await restored.finance.investorReport(
            InvestorReport.individual,
            investorPeriod(24, 29),
            participant: fixture.first,
          );
          expect(recovered.amounts, individualBeforeRestore.amounts);
          expect(await businessFacts(restored), factsBeforeRestore);
          await restoredDb.exclusive(DatabaseValidation.integrity);
          fixture.timings['restoreMs'] = watch.elapsedMilliseconds;
          watch.reset();
          final code = BackupService.newRecoveryCode();
          final safe = await app.backups.create(
            mode: BackupMode.safe,
            code: code,
          );
          final checked = await restored.backups.inspect(safe.file, code);
          await restored.management.reauthenticate(correctionPin, 'restore');
          await restored.backups.restore(
            checked,
            confirmReplaceAndDrafts: true,
          );
          await restored.management.unlock(correctionPin);
          expect(
            (await restored.finance.investorReport(
              InvestorReport.individual,
              investorPeriod(24, 29),
              participant: fixture.first,
            )).amounts,
            individualBeforeRestore.amounts,
          );
          fixture.timings['safeRestoreMs'] = watch.elapsedMilliseconds;
          final facts = await businessFacts(app);
          final individual = await app.finance.investorReport(
            InvestorReport.individual,
            investorPeriod(24, 29),
            participant: fixture.first,
          );
          final summary = await app.finance.investorReport(
            InvestorReport.distributions,
            investorPeriod(24, 29),
          );
          final exporter = BusinessReportExporter(app.finance, app.reportGate);
          final picker = ReportDestinationService(app.management);
          for (final snapshot in [summary, individual]) {
            for (final format in BusinessReportFormat.values) {
              final watch = Stopwatch()..start();
              final artifact = await exporter.prepareInvestor(
                snapshot,
                format,
                AppLocalizationsId(),
                ReportExportControl(),
              );
              final scope = snapshot.scope.name;
              fixture.timings['$scope${format.name}Ms'] =
                  watch.elapsedMilliseconds;
              String? token;
              try {
                if (format == BusinessReportFormat.csv) {
                  final content = await artifact.file.readAsString();
                  if (scope == 'individual') {
                    expect(content, contains('39000000000000'));
                    expect(content, contains('1750000000000'));
                    expect(content, isNot(contains('Synthetic Partner B')));
                    expect(
                      content,
                      isNot(contains('synthetic-b@example.invalid')),
                    );
                    expect(content, isNot(contains('allocation_approved')));
                  } else {
                    expect(content, contains('4200000000000'));
                    expect(content, contains('allocation_retained'));
                  }
                }
                await artifact.file.copy('${root.path}/$scope.${format.name}');
                if (scope != 'individual') continue;
                final name =
                    'skybee-finance-investor-fixture-$nonce.${format.name}';
                debugPrint('M5155_PICKER_READY $name');
                token = await picker
                    .choose(xlsx: false, filename: name, mime: format.mime)
                    .timeout(const Duration(minutes: 4));
                expect(token, isNotNull);
                // The picker result can precede window focus on Android.
                // The report UI waits for the user to confirm after returning.
                final focusDeadline = Stopwatch()..start();
                do {
                  await Future<void>.delayed(const Duration(milliseconds: 100));
                } while (binding.lifecycleState != AppLifecycleState.resumed &&
                    focusDeadline.elapsed < const Duration(seconds: 5));
                expect(binding.lifecycleState, AppLifecycleState.resumed);
                if (!app.management.isUnlocked) {
                  await app.management.unlock(correctionPin);
                }
                await app.finance.requireInvestorReport(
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
          }
          expect(await businessFacts(app), facts);
          app.management.lock();
          await expectLater(
            app.finance.investorPolicy(),
            throwsA(isA<AppError>()),
          );
          debugPrint(
            'M5155_RESULT ${jsonEncode({'schema': Schema.version, 'migration': true, 'restore': true, 'reopen': true, 'ownerOnly': true, 'capital': 109000000, 'distributed': 7000000, 'unpaidIndividual': 1750000, 'paid': 3000000, 'picker': true, 'layout': true, 'readOnly': true, 'timings': fixture.timings})}',
          );
        });
      } finally {
        await beforeUpgrade.close();
        await db.close();
        await restoredDb.close();
      }
    },
    timeout: const Timeout(Duration(minutes: 17)),
  );
}
