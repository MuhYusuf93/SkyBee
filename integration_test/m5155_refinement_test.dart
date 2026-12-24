import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5155_investor_fixture.dart';
import '../test/support/m5155_refinement_fixture.dart';
import '../test/support/m515_correction_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const nonce = String.fromEnvironment('SKYBEE_REFINEMENT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{10}$').hasMatch(nonce)) {
    throw StateError('Isolated investor refinement fixture required');
  }
  testWidgets('native investor refinement', (tester) async {
    final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
    final root = await Directory(
      '${await databaseFactory.getDatabasesPath()}/investor-refinement-$nonce',
    ).create();
    var now = DateTime.utc(2026, 12, 23, 12);
    final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
    AppServices open(String name) {
      final path = '${root.path}/$name.db';
      return AppServices(
        DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'investor-refinement-$nonce-$name',
            platform: platform,
          ),
        ),
        clock: clock,
        backupPlatform: platform,
      );
    }

    final donor = open('source'), target = open('target');
    final watch = Stopwatch()..start();
    Future<void> show(AppServices app, {ManagementRole? role}) async {
      // Disposing the old provider locks its session. Dispose it before
      // authenticating the role for the next route assertion.
      await tester.pumpWidget(const SizedBox.shrink());
      if (role != null) {
        await tester.runAsync(
          () => app.management.unlock(
            role == ManagementRole.owner
                ? correctionPin
                : refinementWarehousePin,
            role: role,
          ),
        );
        expect(app.management.isUnlocked, isTrue);
        expect(app.management.role, role);
      }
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
    }

    try {
      final fixture = (await tester.runAsync(() async {
        final store = await seedBusinessReports(donor, (value) => now = value);
        final fixture = await exerciseInvestorRefinement(
          donor,
          (value) => now = value,
          store.bank,
        );
        debugPrint('M5155R_STAGE historical settlement');
        await verifyInvestorNonOwner(donor, fixture, store.drawer);
        await verifyInvestorDrawer(donor, store.drawer, fixture.second);
        debugPrint('M5155R_STAGE authorization and drawer');
        await donor.backups.selectMode(BackupMode.simple, acknowledged: true);
        final valid = await donor.backups.create();
        await target.management.configure(
          'Synthetic restore target',
          correctionPin,
          correctionPin,
        );
        await target.management.unlock(correctionPin);
        final inspection = await target.backups.inspect(valid.file, '');
        await target.management.reauthenticate(correctionPin, 'restore');
        await target.backups.restore(inspection, confirmReplaceAndDrafts: true);
        await target.management.unlock(correctionPin);
        final restored = await target.finance.investorReport(
          InvestorReport.individual,
          investorPeriod(24, 28),
          participant: fixture.first,
        );
        expect(restored.amounts['paid'], BigInt.from(750000));
        debugPrint('M5155R_STAGE valid archive restored');
        final before = await businessFacts(target);
        final beforeFingerprint = await target.database.read(
          DatabaseValidation.fingerprint,
        );
        await donor.database.transaction(
          (db) => swapRefinementAmounts(db, fixture.manual),
        );
        final inconsistent = await donor.backups.create();
        await expectLater(
          target.backups.inspect(inconsistent.file, ''),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'reason',
              'backupFinanceInvalid',
            ),
          ),
        );
        expect(await businessFacts(target), before);
        expect(
          await target.database.read(DatabaseValidation.fingerprint),
          beforeFingerprint,
        );
        debugPrint('M5155R_STAGE inconsistent archive rejected');
        final snapshot = await target.finance.investorReport(
          InvestorReport.distributions,
          investorPeriod(24, 28),
          archived: true,
        );
        final exporter = BusinessReportExporter(
          target.finance,
          target.reportGate,
        );
        for (final labels in [AppLocalizationsId(), AppLocalizationsEn()]) {
          for (final format in BusinessReportFormat.values) {
            final file = await exporter.prepareInvestor(
              snapshot,
              format,
              labels,
              ReportExportControl(),
            );
            try {
              if (format == BusinessReportFormat.csv) {
                final csv = await file.file.readAsString();
                expect(csv, contains('6000000000000'));
                expect(csv, contains('all_participants'));
                expect(csv, contains('current_participant_status'));
                expect(csv, contains(labels.investorDetailStatus));
                expect(csv, contains('Synthetic Archived A'));
                expect(csv, isNot(contains('Synthetic Active B')));
              }
              await file.file.copy(
                '${root.path}/archived-${labels.localeName}.${format.name}',
              );
            } finally {
              await file.dispose();
            }
          }
        }
        target.management.lock();
        return fixture;
      }))!;
      await show(target);
      expect(find.byKey(const ValueKey('investor-home')), findsNothing);
      await show(target, role: ManagementRole.warehouse);
      expect(find.byKey(const ValueKey('investor-home')), findsNothing);
      await show(target, role: ManagementRole.owner);
      final home = find.byKey(const ValueKey('investor-home'));
      expect(home, findsOneWidget);
      final reports = find.byKey(const ValueKey('investorReports'));
      await tester.scrollUntilVisible(
        reports,
        180,
        scrollable: find.descendant(
          of: home,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(reports);
      await tester.pumpAndSettle();
      final labels = AppLocalizationsId();
      expect(find.text(labels.investorWholeBusinessTotals), findsOneWidget);
      final archived = find.widgetWithText(
        ChoiceChip,
        labels.investorStatusArchived,
      );
      final scroll = find.byType(Scrollable).last;
      // The report header can be taller than the TV viewport. A built chip
      // can still sit outside the visible area of its scrollable ancestor.
      final reachable = archived.hitTestable();
      for (var step = 0; step < 20 && reachable.evaluate().isEmpty; step++) {
        await tester.drag(scroll, const Offset(0, -110));
        await tester.pumpAndSettle();
      }
      expect(reachable, findsOneWidget);
      await tester.tap(reachable);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(archived).selected, isTrue);
      final detailScope = find.text(
        '${labels.investorDetailStatus} · ${labels.investorStatusArchived}',
      );
      expect(detailScope, findsOneWidget);
      expect(tester.takeException(), isNull);
      debugPrint(
        'M5155R_RESULT ${jsonEncode({'schema': Schema.version, 'historicalMinor': 750000, 'historicalMs': fixture.historicalMs, 'totalMs': watch.elapsedMilliseconds, 'validRestore': true, 'equalTotalRejected': true, 'activePreserved': true, 'drawerOnOff': true, 'nonOwnerDenied': true, 'scope': true})}',
      );
    } finally {
      await donor.database.close();
      await target.database.close();
    }
  }, timeout: const Timeout(Duration(minutes: 17)));
}
