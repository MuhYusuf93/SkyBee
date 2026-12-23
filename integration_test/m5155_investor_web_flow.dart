import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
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
import '../test/support/m5155_investor_fixture.dart';

const _workspace = 'm5155-investor-fixture';
void _result(Map<String, Object?> facts) => web.document.documentElement
    ?.setAttribute('data-m5155-result', jsonEncode(facts));

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5155_WEB')) {
    throw StateError('Isolated investor workspace required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _workspace),
  );
  DatabaseCoordinator open(String path, [int version = Schema.version]) =>
      DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        schemaVersion: version,
      );
  var now = DateTime.utc(2026, 12, 29, 4);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  final target = AppServices(
    open(WorkspaceBackup.activeDatabase(_workspace)),
    clock: clock,
  );
  var stage = 'startup';
  try {
    if (!WorkspaceBackup.hasSelection(_workspace)) {
      stage = 'migration';
      final legacy = open('investors.db', Schema.businessAnalyticsVersion);
      final baseline = AppServices(legacy, clock: clock);
      final store = await seedBusinessReports(baseline, (value) => now = value);
      final before = await legacy.read(SkybeeUpgradeAudit.capture);
      await legacy.close();
      final donor = AppServices(open('investors.db'), clock: clock);
      try {
        final migration = await donor.database.read(
          (db) => SkybeeUpgradeAudit.verify(db, before),
        );
        verifyInvestor(true, migration['allExistingFactsMatch']);
        await donor.management.unlock(correctionPin);
        stage = 'investor fixture';
        await exerciseInvestor(donor, (value) => now = value, store);
        stage = 'archive create';
        const phrase = 'isolated synthetic investor archive';
        final archive = await WorkspaceBackup(
          factory,
          donor.management,
          selectionKey: _workspace,
        ).create(phrase);
        await target.management.configure(
          'Synthetic investor target',
          correctionPin,
          correctionPin,
        );
        await target.management.unlock(correctionPin);
        await target.management.reauthenticate(correctionPin, 'restore');
        stage = 'archive restore';
        await WorkspaceBackup(
          factory,
          target.management,
          selectionKey: _workspace,
        ).restore(archive.bytes, phrase, confirm: (_) async => true);
      } finally {
        await donor.database.close();
      }
      return;
    }
    stage = 'restored facts';
    await target.management.unlock(correctionPin);
    final person =
        (await target.finance.investorParticipants(
              search: 'partner a',
            )).rows.single['participant']
            as String;
    final snapshot = await target.finance.investorReport(
      InvestorReport.individual,
      investorPeriod(24, 29),
      participant: person,
    );
    verifyInvestor(BigInt.from(39000000), snapshot.amounts['capital']);
    verifyInvestor(BigInt.from(1750000), snapshot.amounts['unpaid']);
    final facts = await businessFacts(target);
    final exporter = BusinessReportExporter(target.finance, target.reportGate);
    stage = 'export';
    for (final format in BusinessReportFormat.values) {
      final artifact = await exporter.prepareInvestor(
        snapshot,
        format,
        AppLocalizationsEn(),
        ReportExportControl(),
      );
      try {
        final bytes = artifact.browserCsv!;
        if (format == BusinessReportFormat.csv) {
          final content = utf8.decode(bytes);
          if (!content.contains('39000000000000') ||
              content.contains('Synthetic Partner B') ||
              content.contains('synthetic-b@example.invalid')) {
            throw StateError('Individual export scope or figures differ');
          }
        } else {
          verifyInvestor('%PDF-1.4', ascii.decode(bytes.take(8).toList()));
        }
      } finally {
        await artifact.dispose();
      }
    }
    verifyInvestor(facts, await businessFacts(target));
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
          home: InvestorScreen(),
        ),
      ),
    );
    _result({
      'pass': true,
      'schema': Schema.version,
      'migration': true,
      'restored': true,
      'individualCapital': 39000000,
      'individualUnpaid': 1750000,
      'privacy': true,
      'pdf': true,
      'csv': true,
      'readOnly': true,
    });
  } catch (error, stack) {
    _result({
      'pass': false,
      'stage': stage,
      'error': '$error',
      'stack': stack.toString().split('\n').take(6).join('\n'),
    });
  }
}
