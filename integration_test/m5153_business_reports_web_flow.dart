import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/platform/browser_tools.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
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
import '../test/support/m5153_business_report_fixture.dart';

const _selection = 'm5153-business-reports';

void _report(Map<String, Object?> result) {
  web.document.documentElement?.setAttribute(
    'data-m5153-result',
    jsonEncode(result),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5153_WEB')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  DatabaseCoordinator open(String path) =>
      DatabaseCoordinator(factory: factory, databasePath: path);
  final targetDb = open(WorkspaceBackup.activeDatabase(_selection));
  final donorDb = open('m5153-donor.db');
  var now = DateTime.utc(2026, 12, 23, 17, 1);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  final target = AppServices(targetDb, clock: clock);
  final donor = AppServices(donorDb, clock: clock);
  var stage = 'startup';
  try {
    if (!WorkspaceBackup.hasSelection(_selection)) {
      stage = 'seed';
      await seedBusinessReports(donor, (time) => now = time);
      await verifyBusinessAmounts(donor);
      stage = 'backup and restore';
      const phrase = 'isolated business reports fixture';
      final archive = await WorkspaceBackup(
        factory,
        donor.management,
        selectionKey: _selection,
      ).create(phrase);
      await target.management.configure(
        'Synthetic Web target',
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
    await target.management.unlock(correctionPin);
    stage = 'report after reload';
    final before = await businessFacts(target);
    await verifyBusinessAmounts(target);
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
          home: BusinessReportScreen(),
        ),
      ),
    );
    final snapshot = await target.finance.businessReport(
      BusinessReport.overview,
      businessPeriod,
    );
    stage = 'export';
    for (final format in BusinessReportFormat.values) {
      final artifact = await BusinessReportExporter(
        target.finance,
        target.reportGate,
      ).prepare(snapshot, format, AppLocalizationsEn(), ReportExportControl());
      final bytes = artifact.browserCsv!;
      if (format == BusinessReportFormat.csv) {
        final csv = utf8.decode(bytes);
        if (!csv.contains(
              '"result","Business Result After Recorded Costs","recorded","313000000000"',
            ) ||
            !csv.contains("'=SYNTHETIC FINANCE")) {
          throw StateError('CSV parity');
        }
      } else if (ascii.decode(bytes.take(8).toList()) != '%PDF-1.4') {
        throw StateError('PDF parity');
      }
      downloadBrowserFile(
        'synthetic-finance.${format.name}',
        format.mime,
        bytes,
      );
    }
    if (before != await businessFacts(target)) {
      throw StateError('Reports altered business facts');
    }
    _report({
      'restored': true,
      'pdf': true,
      'csv': true,
      'readOnly': true,
      'schema': targetDb.schemaVersion,
      'gross': 400000,
      'result': 313000,
      'operatingCash': 613000,
    });
  } catch (e, trace) {
    _report({
      'restored': false,
      'stage': stage,
      'error': '$e',
      'trace': trace.toString().split('\n').take(7).join('\n'),
    });
  } finally {
    await donorDb.close();
  }
}
