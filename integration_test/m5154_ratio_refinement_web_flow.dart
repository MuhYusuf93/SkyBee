import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5154_ratio_refinement_fixture.dart';

void report(Map<String, Object?> value) => web.document.documentElement
    ?.setAttribute('data-m5154-ratio-result', jsonEncode(value));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5154_RATIO_WEB')) {
    throw StateError('Isolated Web analytics refinement fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: 'm5154-ratio-refinement'),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: 'ratio-fixture.db',
  );
  var now = DateTime.utc(2026, 12, 23);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  final app = AppServices(db, clock: clock);
  try {
    final data = await exerciseRatioRefinement(app, (value) => now = value);
    final exporter = BusinessReportExporter(app.finance, app.reportGate);
    for (final item in [data.credit, data.expense, data.profit, data.fee]) {
      for (final format in BusinessReportFormat.values) {
        final artifact = await exporter.prepareAnalytics(
          item,
          format,
          AppLocalizationsId(),
          ReportExportControl(),
        );
        try {
          final bytes = artifact.browserCsv!;
          if (format == BusinessReportFormat.csv) {
            verifyRatioExportModel(app, item, utf8.decode(bytes));
          } else if (ascii.decode(bytes.take(8).toList()) != '%PDF-1.4') {
            throw StateError('Browser PDF generation failed');
          }
        } finally {
          await artifact.dispose();
        }
      }
    }
    if (await businessFacts(app) != data.before) {
      throw StateError('Analytics altered synthetic facts');
    }
    runApp(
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
    report({
      'pass': true,
      'schema': db.schemaVersion,
      'creditBps': 10000,
      'mixedCreditBps': 5000,
      'feeBps': 35,
      'confirmedZero': true,
      'unknownUnavailable': true,
      'expenseBps': 2500,
      'pdf': true,
      'csv': true,
      'readOnly': true,
    });
  } catch (error, stack) {
    report({
      'pass': false,
      'error': '$error',
      'trace': stack.toString().split('\n').take(6).join('\n'),
    });
    await db.close();
  }
}
