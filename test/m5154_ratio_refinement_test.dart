@Timeout(Duration(minutes: 4))
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_text.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5153_business_report_fixture.dart';
import 'support/m5154_ratio_refinement_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'matched credit and confirmed payout cohorts agree with full summary exports',
    () async {
      final dir = await Directory.systemTemp.createTemp('m5154-ratios');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/fixture.db',
      );
      var now = DateTime.utc(2026, 12, 23);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final app = AppServices(db, clock: clock);
      try {
        final data = await exerciseRatioRefinement(app, (value) => now = value);
        final labels = AppLocalizationsId();
        final exporter = BusinessReportExporter(app.finance, app.reportGate);
        for (final snapshot in [
          data.credit,
          data.fee,
          data.expense,
          data.profit,
        ]) {
          final model = AnalyticsText(labels, clock, snapshot);
          final lines = BusinessReportExporter.analyticsPdfLines(
            model,
          ).map((row) => row.text).join('\n');
          expect(
            lines,
            contains(switch (snapshot.view) {
              AnalyticsView.cash => '100,00%',
              AnalyticsView.obligations =>
                'QRIS · Rasio biaya terkonfirmasi atas pencairan yang didukung   0,35%',
              AnalyticsView.expenses => '+25,00%',
              AnalyticsView.profitability => 'Total mencakup seluruh periode',
              _ => throw StateError('Invalid view'),
            }),
          );
          for (final format in BusinessReportFormat.values) {
            final export = await exporter.prepareAnalytics(
              snapshot,
              format,
              labels,
              ReportExportControl(),
            );
            try {
              if (format == BusinessReportFormat.csv) {
                verifyRatioExportModel(
                  app,
                  snapshot,
                  await export.file.readAsString(),
                );
              } else {
                expect(
                  await export.file.openRead(0, 8).first,
                  '%PDF-1.4'.codeUnits,
                );
                if (Platform.environment['SKYBEE_M5154_RATIO_PDF_DIR']
                    case final path?) {
                  await export.file.copy(
                    '${Directory(path).path}/${snapshot.view.name}.pdf',
                  );
                }
              }
            } finally {
              await export.dispose();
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
          exporter.prepareAnalytics(
            data.fee,
            BusinessReportFormat.csv,
            labels,
            ReportExportControl(),
          ),
          throwsA(isA<AppError>()),
        );
      } finally {
        await db.close();
        await dir.delete(recursive: true);
      }
    },
  );
}
