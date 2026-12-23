import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/platform/browser_tools.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5153_refinement_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5153_REFINEMENT_WEB')) {
    throw StateError('Isolated Web refinement fixture required');
  }
  runApp(
    const Directionality(
      textDirection: TextDirection.ltr,
      child: Text('Synthetic report fixture'),
    ),
  );
  final database = DatabaseCoordinator(
    factory: createDatabaseFactoryFfiWeb(
      options: SqfliteFfiWebOptions(indexedDbName: 'm5153-refinement'),
    ),
    databasePath: 'm5153-refinement.db',
  );
  var now = DateTime.utc(2026, 12, 23);
  final app = AppServices(
    database,
    clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
  );
  final result = <String, Object?>{};
  try {
    final ids = await seedReportRefinement(app, (value) => now = value);
    final before = await businessFacts(app);
    await verifyRefinement(app, ids);
    final snapshot = await app.finance.businessReport(
      BusinessReport.overview,
      businessPeriod,
    );
    for (final format in BusinessReportFormat.values) {
      final artifact = await BusinessReportExporter(
        app.finance,
        app.reportGate,
      ).prepare(snapshot, format, AppLocalizationsEn(), ReportExportControl());
      final bytes = artifact.browserCsv!;
      if (format == BusinessReportFormat.csv) {
        final csv = utf8.decode(bytes);
        checkReport(
          csv.contains(
            '"funds","Recorded available funds","partial","1000000000000"',
          ),
          true,
          'Partial subtotal in CSV',
        );
        checkReport(
          csv.contains(
            '"net_movement","Cash drawer · Unknown drawer","recorded","100000000000"',
          ),
          true,
          'Period movement in CSV',
        );
      } else {
        checkReport(
          ascii.decode(bytes.take(8).toList()),
          '%PDF-1.4',
          'PDF header',
        );
      }
      downloadBrowserFile(
        'synthetic-refinement.${format.name}',
        format.mime,
        bytes,
      );
      result[format.name] = bytes.length;
    }
    checkReport(await businessFacts(app), before, 'Read-only journal');
    result.addAll({
      'pass': true,
      'schema': database.schemaVersion,
      'feeAll': 9000,
      'feeUnassigned': 2000,
      'knownBalance': 1000000,
      'periodMovement': 100000,
      'readOnly': true,
    });
  } catch (error, trace) {
    result.addAll({
      'pass': false,
      'error': '$error',
      'trace': trace.toString().split('\n').take(6).join('\n'),
    });
  } finally {
    await database.close();
  }
  web.document.documentElement?.setAttribute(
    'data-m5153-refinement',
    jsonEncode(result),
  );
}
