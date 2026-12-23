import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/platform/browser_tools.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_text.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5154_analytics_fixture.dart';

const _selection = 'm5154-analytics';

void _report(Map<String, Object?> result) => web.document.documentElement
    ?.setAttribute('data-m5154-result', jsonEncode(result));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5154_WEB')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  DatabaseCoordinator open(String path) =>
      DatabaseCoordinator(factory: factory, databasePath: path);
  final targetDb = open(WorkspaceBackup.activeDatabase(_selection)),
      donorDb = open('m5154-donor.db');
  var now = DateTime.utc(2026, 12, 27, 2);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  final target = AppServices(targetDb, clock: clock),
      donor = AppServices(donorDb, clock: clock);
  var stage = 'startup';
  try {
    if (!WorkspaceBackup.hasSelection(_selection)) {
      stage = 'fixture';
      await verifyAnalyticsCore(donor, (time) => now = time);
      final goals = await donor.finance.analytics(AnalyticsView.targets);
      await donor.finance.saveAnalyticsTarget(
        snapshot: goals,
        metric: AnalyticsTarget.sales,
        minor: 15000000,
        proof: await manualProof(donor),
      );
      stage = 'archive';
      const phrase = 'isolated analytics workspace fixture';
      final archive = await WorkspaceBackup(
        factory,
        donor.management,
        selectionKey: _selection,
      ).create(phrase);
      await target.management.configure(
        'Analytics restore workspace',
        correctionPin,
        correctionPin,
      );
      await target.management.unlock(correctionPin);
      await target.management.reauthenticate(correctionPin, 'restore');
      await WorkspaceBackup(
        factory,
        target.management,
        selectionKey: _selection,
      ).restore(archive.bytes, phrase, confirm: (_) async => true);
      return;
    }
    stage = 'reopen';
    await target.management.unlock(correctionPin);
    final facts = await businessFacts(target);
    final goals = await target.finance.analytics(AnalyticsView.targets);
    if (goals.targets[AnalyticsTarget.sales]?.target !=
        BigInt.from(15000000000000)) {
      throw StateError('Missing restored target');
    }
    final snapshot = await analyticsFixtureDay(
      target,
      AnalyticsView.overview,
      26,
    );
    if (snapshot.marginChange != BigInt.from(-300) ||
        snapshot.insights.first != AnalyticsInsight.risingSalesFallingResult) {
      throw StateError('Comparison differs');
    }
    runApp(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: target),
          ChangeNotifierProvider(
            create: (_) => ManagementSessionProvider(target.management),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BusinessAnalyticsScreen(),
        ),
      ),
    );
    stage = 'export';
    final labels = AppLocalizationsEn();
    if (!BusinessReportExporter.analyticsPdfLines(
      AnalyticsText(labels, clock, snapshot),
    ).any((line) => line.text.contains('IDR 12,000,000'))) {
      throw StateError('Unexpected PDF model');
    }
    for (final format in BusinessReportFormat.values) {
      final artifact = await BusinessReportExporter(
        target.finance,
        target.reportGate,
      ).prepareAnalytics(snapshot, format, labels, ReportExportControl());
      try {
        final bytes = artifact.browserCsv!;
        if (format == BusinessReportFormat.csv) {
          if (!utf8.decode(bytes).contains('12000000000000')) {
            throw StateError('CSV amount differs');
          }
        } else if (ascii.decode(bytes.take(8).toList()) != '%PDF-1.4') {
          throw StateError('PDF header differs');
        }
        downloadBrowserFile(
          'synthetic-analytics.${format.name}',
          format.mime,
          bytes,
        );
      } finally {
        await artifact.dispose();
      }
    }
    if (facts != await businessFacts(target)) {
      throw StateError('Analytics modified business facts');
    }
    _report({
      'pass': true,
      'schema': targetDb.schemaVersion,
      'restored': true,
      'pdf': true,
      'csv': true,
      'readOnly': true,
      'marginChangeBasisPoints': -300,
    });
  } catch (error, trace) {
    _report({
      'pass': false,
      'stage': stage,
      'error': '$error',
      'trace': trace.toString().split('\n').take(7).join('\n'),
    });
  } finally {
    await donorDb.close();
  }
}
