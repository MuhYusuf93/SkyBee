import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5153_refinement_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_BUSINESS_REPORT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated report refinement fixture required');
  }
  testWidgets(
    'native exact group route and covered funds in the two exports',
    (tester) async {
      final result = <String, Object?>{};
      final setup = await tester.runAsync(() async {
        final directory = await Directory(
          '${await databaseFactory.getDatabasesPath()}/business-refinement-$run',
        ).create();
        final path = '${directory.path}/reports.db';
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final database = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'business-refinement-$run',
            platform: platform,
          ),
        );
        var now = DateTime.utc(2026, 12, 23);
        final app = AppServices(
          database,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
          backupPlatform: platform,
        );
        try {
          final ids = await seedReportRefinement(app, (value) => now = value);
          final before = await businessFacts(app);
          await verifyRefinement(app, ids);
          final overview = await app.finance.businessReport(
            BusinessReport.overview,
            businessPeriod,
          );
          for (final format in BusinessReportFormat.values) {
            final file =
                await BusinessReportExporter(
                  app.finance,
                  app.reportGate,
                ).prepare(
                  overview,
                  format,
                  AppLocalizationsId(),
                  ReportExportControl(),
                );
            try {
              result['${format.name}Bytes'] = await file.file.length();
              final bytes = await file.file.readAsBytes();
              if (format == BusinessReportFormat.csv) {
                final csv = utf8.decode(bytes);
                expect(
                  csv,
                  contains(
                    '"funds","Dana tersedia tercatat","partial","1000000000000"',
                  ),
                );
                expect(
                  csv,
                  contains(
                    '"net_movement","Laci kasir · Unknown drawer","recorded","100000000000"',
                  ),
                );
              } else {
                expect(ascii.decode(bytes.take(8).toList()), '%PDF-1.4');
              }
            } finally {
              await file.dispose();
            }
          }
          return (app: app, before: before);
        } catch (_) {
          await database.close();
          rethrow;
        }
      });
      if (setup == null) return;
      final app = setup.app;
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
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: BusinessReportScreen(),
            ),
          ),
        );
        final income = find.byKey(const ValueKey('business-report-income'));
        await _wait(tester, income);
        await tester.tap(income);
        final category = find.byKey(
          const PageStorageKey('business-income-groups'),
        );
        await _scroll(tester, category);
        await tester.tap(category);
        final noAccount = find.text('— · 2\nIDR 2.000');
        await _scroll(tester, noAccount);
        await tester.tap(noAccount);
        await _wait(tester, find.textContaining('Sumber '));
        expect(find.textContaining('Sumber '), findsNWidgets(2));
        expect(find.textContaining('IDR 3.000'), findsOneWidget);
        expect(find.textContaining('IDR 7.000'), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 350));
        final overview = find.byKey(const ValueKey('business-report-overview'));
        await _scroll(tester, overview, delta: -175);
        await tester.tap(overview);
        final overviewList = find.byKey(
          const PageStorageKey('business-report-overview'),
        );
        await _wait(tester, overviewList);
        final dates = find.byTooltip('Pilih periode');
        await _scroll(tester, dates, report: 'overview');
        await tester.tap(dates);
        final yesterday = find.text('Kemarin');
        await _wait(tester, yesterday);
        await tester.tap(yesterday);
        final available = find.text('IDR 1.000.000 · Cakupan sebagian');
        await _scroll(tester, available, report: 'overview');
        final breakdown = find.text('Rincian dana tersedia');
        await _scroll(tester, breakdown, report: 'overview');
        await tester.tap(breakdown);
        final unknown = find.textContaining('Saldo akhir Belum diketahui');
        await _scroll(tester, unknown, report: 'overview');
        expect(
          find.textContaining(
            'Perubahan dana pada periode terpilih IDR 100.000',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(() async {
          expect(await businessFacts(app), setup.before);
        });
        debugPrint(
          'M5153_REFINEMENT_RESULT ${jsonEncode({...result, 'schema': app.database.schemaVersion, 'groupUi': true, 'readOnly': true, 'feeBank': 7000, 'feeUnassigned': 2000, 'feeAll': 9000, 'knownBalance': 1000000, 'periodMovement': 100000, 'drawerClosingUnknown': true})}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(app.database.close);
      }
    },
    timeout: const Timeout(Duration(minutes: 7)),
  );
}

Future<void> _wait(WidgetTester tester, Finder finder) async {
  final timer = Stopwatch()..start();
  while (finder.evaluate().isEmpty &&
      timer.elapsed < const Duration(seconds: 45)) {
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 125)),
    );
  }
  expect(finder, findsWidgets);
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _scroll(
  WidgetTester tester,
  Finder finder, {
  String report = 'income',
  double delta = 175,
}) async {
  final list = find.byKey(PageStorageKey('business-report-$report'));
  await _wait(tester, list);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      delta,
      maxScrolls: 18,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 350));
}
