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
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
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
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5154_ratio_refinement_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const run = String.fromEnvironment('KASIR_ANALYTICS_REFINEMENT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{10,20}$').hasMatch(run)) {
    throw StateError('Isolated analytics refinement fixture required');
  }
  testWidgets(
    'native matched ratios, owner review and summary exports',
    (tester) async {
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
      final root = await Directory(
        '${await databaseFactory.getDatabasesPath()}/analytics-refinement-$run',
      ).create();
      final path = '${root.path}/fixture.db';
      var now = DateTime.utc(2026, 12, 23);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          path,
          keyName: 'analytics-refinement-$run',
          platform: platform,
        ),
      );
      final app = AppServices(db, clock: clock, backupPlatform: platform);
      try {
        final data = (await tester.runAsync(
          () => exerciseRatioRefinement(app, (value) => now = value),
        ))!;
        final finalTime = now;
        now = DateTime.utc(2026, 12, 26, 2);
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
              home: BusinessAnalyticsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final date = find.byWidgetPredicate(
          (widget) => widget is DropdownButton<AnalyticsDate>,
        );
        await tester.tap(date);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kemarin').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('analytics-view-expenses')));
        await tester.pumpAndSettle();
        final expense = find.textContaining('+25,00%');
        await tester.scrollUntilVisible(
          expense,
          230,
          scrollable: find.byType(Scrollable).first,
        );
        expect(expense, findsOneWidget);
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('analytics-view-cash')));
        await tester.pumpAndSettle();
        final credit = find.text('100,00%');
        await tester.scrollUntilVisible(
          credit,
          230,
          scrollable: find.byType(Scrollable).first,
        );
        expect(credit, findsOneWidget);
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        now = DateTime.utc(2026, 12, 31, 2);
        await tester.tap(date);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Minggu ini').last);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('analytics-view-obligations')),
        );
        await tester.pumpAndSettle();
        final provider = find.byKey(
          PageStorageKey(('analytics-provider', data.fee.providers.single.key)),
        );
        await tester.scrollUntilVisible(
          provider,
          230,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(provider);
        await tester.pumpAndSettle();
        final providerRatio = find.descendant(
          of: provider,
          matching: find.textContaining('0,35%'),
        );
        await tester.scrollUntilVisible(
          providerRatio,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(providerRatio, findsOneWidget);
        expect(tester.takeException(), isNull);
        now = finalTime;
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(child: Text('SkyBee analytics refinement export')),
            ),
          ),
        );

        await tester.runAsync(() async {
          if (!app.management.isUnlocked) {
            await app.management.unlock(correctionPin);
          }
          final exporter = BusinessReportExporter(app.finance, app.reportGate);
          final labels = AppLocalizationsId();
          final picker = ReportDestinationService(app.management);
          final summaries = await Directory('${root.path}/summaries').create();
          final timings = <String, int>{...data.timings};
          for (final selected in [
            data.credit,
            data.expense,
            data.profit,
            data.fee,
          ]) {
            final item = await app.finance.analytics(
              selected.view,
              date: AnalyticsDate.custom,
              custom: selected.current.period,
              grouping: selected.grouping,
              rank: selected.rank,
              search: selected.search,
              unit: selected.unit,
            );
            for (final format in BusinessReportFormat.values) {
              final watch = Stopwatch()..start();
              final artifact = await exporter.prepareAnalytics(
                item,
                format,
                labels,
                ReportExportControl(),
              );
              String? token;
              try {
                timings['${item.view.name}${format.name}Ms'] =
                    watch.elapsedMilliseconds;
                if (format == BusinessReportFormat.csv) {
                  verifyRatioExportModel(
                    app,
                    item,
                    await artifact.file.readAsString(),
                  );
                } else {
                  expect(
                    await artifact.file.openRead(0, 8).first,
                    '%PDF-1.4'.codeUnits,
                  );
                }
                await artifact.file.copy(
                  '${summaries.path}/${item.view.name}.${format.name}',
                );
                if (item.view != AnalyticsView.obligations) continue;
                final filename =
                    'skybee-finance-refinement-$run.${format.name}';
                debugPrint('M5154_REFINE_PICKER_READY $filename');
                token = await picker
                    .choose(xlsx: false, filename: filename, mime: format.mime)
                    .timeout(const Duration(minutes: 4));
                expect(token, isNotNull);
                await app.finance.requireAnalyticsSnapshot(
                  item,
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
          expect(await businessFacts(app), data.before);
          app.management.lock();
          await expectLater(
            app.finance.analytics(AnalyticsView.obligations),
            throwsA(isA<AppError>()),
          );
          await expectLater(
            app.finance.requireAnalyticsSnapshot(data.fee, exporting: true),
            throwsA(isA<AppError>()),
          );
          debugPrint(
            'M5154_REFINE_RESULT ${jsonEncode({'schema': Schema.version, 'creditBps': 10000, 'mixedCreditBps': 5000, 'feeBps': 35, 'zeroFeeBps': 0, 'unknownFee': true, 'expenseBps': 2500, 'expenseDeltaMinor': 25000, 'picker': true, 'ui': true, 'readOnly': true, 'ownerOnly': true, 'timings': timings})}',
          );
        });
      } finally {
        await db.close();
      }
    },
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
