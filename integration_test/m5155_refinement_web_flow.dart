import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5155_investor_fixture.dart';
import '../test/support/m5155_refinement_fixture.dart';
import '../test/support/m515_correction_fixture.dart';

const workspace = 'm5155-investor-refinement-fixture';
const phrase = 'synthetic investor refinement archive';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_REFINEMENT_WEB')) {
    throw StateError('Isolated investor refinement workspace required');
  }
  void result(Map<String, Object?> facts) => web.document.documentElement
      ?.setAttribute('data-m5155r-result', jsonEncode(facts));
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: workspace),
  );
  var now = DateTime.utc(2026, 12, 28, 4);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  AppServices open(String path) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: path),
    clock: clock,
  );
  final target = open(WorkspaceBackup.activeDatabase(workspace));
  var stage = 'startup';
  try {
    if (!WorkspaceBackup.hasSelection(workspace)) {
      final donor = open('refinement-source.db');
      try {
        stage = 'historical determination';
        final store = await seedBusinessReports(donor, (value) => now = value);
        final fixture = await exerciseInvestorRefinement(
          donor,
          (value) => now = value,
          store.bank,
        );
        final outgoing = WorkspaceBackup(
          factory,
          donor.management,
          selectionKey: workspace,
        );
        final incoming = WorkspaceBackup(
          factory,
          target.management,
          selectionKey: workspace,
        );
        final valid = await outgoing.create(phrase);
        await target.management.configure(
          'Synthetic restore target',
          correctionPin,
          correctionPin,
        );
        await target.management.unlock(correctionPin);
        final before = await businessFacts(target);
        stage = 'rejected equal-total archive';
        await donor.database.transaction(
          (db) => swapRefinementAmounts(db, fixture.manual),
        );
        final inconsistent = await outgoing.create(phrase);
        await target.management.reauthenticate(correctionPin, 'restore');
        try {
          await incoming.restore(
            inconsistent.bytes,
            phrase,
            confirm: (_) async => true,
          );
          throw StateError('Inconsistent archive promoted');
        } on FormatException catch (error) {
          verifyInvestor('backupFinanceInvalid', error.message);
        }
        verifyInvestor(before, await businessFacts(target));
        stage = 'valid historical archive';
        await target.management.reauthenticate(correctionPin, 'restore');
        await incoming.restore(valid.bytes, phrase, confirm: (_) async => true);
      } finally {
        await donor.database.close();
      }
      return;
    }
    stage = 'restored report and exports';
    await target.management.unlock(correctionPin);
    final snapshot = await target.finance.investorReport(
      InvestorReport.distributions,
      investorPeriod(24, 28),
      archived: true,
    );
    verifyInvestor(BigInt.from(6000000), snapshot.amounts['determined']);
    final artifact =
        await BusinessReportExporter(
          target.finance,
          target.reportGate,
        ).prepareInvestor(
          snapshot,
          BusinessReportFormat.csv,
          AppLocalizationsEn(),
          ReportExportControl(),
        );
    try {
      final csv = utf8.decode(artifact.browserCsv!);
      if (!csv.contains('all_participants') ||
          !csv.contains('current_participant_status') ||
          !csv.contains('Synthetic Archived A') ||
          csv.contains('Synthetic Active B')) {
        throw StateError('Filtered statement scope differs');
      }
    } finally {
      await artifact.dispose();
    }
    result({
      'pass': true,
      'schema': 82,
      'historical': true,
      'equalTotalRejected': true,
      'activePreserved': true,
      'restored': true,
      'filteredCsv': true,
    });
  } catch (error) {
    result({'pass': false, 'stage': stage, 'error': error.toString()});
  } finally {
    await target.database.close();
  }
}
