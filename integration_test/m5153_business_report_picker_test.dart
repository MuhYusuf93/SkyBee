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
import 'package:kasir_app/features/finance/application/business_report_text.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/application/report_destination_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5153_refinement_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const run = String.fromEnvironment('KASIR_BUSINESS_REPORT_FIXTURE');
  const refinement = bool.fromEnvironment('KASIR_M5153_REFINEMENT');
  const assisted = bool.fromEnvironment('KASIR_M5153_ASSISTED_PICKER');
  const pickerTimeout = Duration(minutes: assisted ? 3 : 1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated document picker fixture required');
  }
  testWidgets(
    'PDF and CSV use the real system document writer after owner authorization',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('SkyBee test export'))),
        ),
      );
      await tester.runAsync(() async {
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/business-picker-$run',
        ).create();
        final path = '${root.path}/picker.db';
        final db = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'business-picker-$run',
            platform: platform,
          ),
        );
        var now = DateTime.utc(2026, 12, 23);
        final app = AppServices(
          db,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
          backupPlatform: platform,
        );
        final session = ManagementSessionProvider(app.management);
        final picker = ReportDestinationService(app.management);
        final output = <String, Object?>{};
        try {
          if (refinement) {
            final ids = await seedReportRefinement(app, (value) => now = value);
            await verifyRefinement(app, ids);
          } else {
            await seedBusinessReports(app, (value) => now = value);
          }
          final before = await businessFacts(app);
          for (final format in BusinessReportFormat.values) {
            final snapshot = await app.finance.businessReport(
              BusinessReport.overview,
              businessPeriod,
            );
            final artifact =
                await BusinessReportExporter(
                  app.finance,
                  app.reportGate,
                ).prepare(
                  snapshot,
                  format,
                  AppLocalizationsId(),
                  ReportExportControl(),
                );
            String? token;
            try {
              final name = 'skybee-finance-fixture-$run.${format.name}';
              if (refinement) {
                final text = BusinessReportText(
                  AppLocalizationsId(),
                  app.management.clock,
                  snapshot,
                );
                final total = snapshot.rows.singleWhere(
                  (r) => r.metric == BusinessMetric.funds,
                );
                expect(text.row(total), 'IDR 1.000.000 · Cakupan sebagian');
                if (format == BusinessReportFormat.csv) {
                  final csv = await artifact.file.readAsString();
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
                  expect(
                    await artifact.file.openRead(0, 8).first,
                    '%PDF-1.4'.codeUnits,
                  );
                }
              }
              debugPrint('M5153_PICKER_READY $name');
              token = await picker
                  .choose(xlsx: false, filename: name, mime: format.mime)
                  .timeout(pickerTimeout);
              expect(token, isNotNull);
              if (!app.management.isUnlocked) {
                await app.management.unlock(correctionPin);
              }
              await app.finance.authorizeBusinessExportRelease(snapshot);
              await picker.write(token!, artifact);
              output[format.name] = await artifact.file.length();
              token = null;
            } finally {
              if (token != null) await picker.cancel(token);
              await artifact.dispose();
            }
          }
          expect(await businessFacts(app), before);
          debugPrint(
            'M5153_PICKER_RESULT ${jsonEncode({...output, 'readOnly': true, 'refinement': refinement})}',
          );
        } finally {
          session.dispose();
          await db.close();
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
