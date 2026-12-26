import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m5161_integrity_fixture.dart';
import '../test/support/m5161_refinement_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_INTEGRITY_WEB')) {
    throw StateError('Isolated Web fixture required');
  }
  const key = 'm5161-business-integrity-fixture';
  const phrase = 'synthetic v83 fixture phrase';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: key),
  );
  var now = DateTime.utc(2026, 12, 23);
  final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
  AppServices open(String name) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: name),
    clock: clock,
  );
  final donor = open('m5161-source.db'),
      target = open(WorkspaceBackup.activeDatabase(key));
  final duration = Stopwatch()..start();
  var stage = 'functional';
  void result(Map<String, Object?> data) => web.document.documentElement
      ?.setAttribute('data-m5161-result', jsonEncode(data));
  try {
    if (!WorkspaceBackup.hasSelection(key)) {
      stage = 'temporal and collective tax';
      final refined = open('m5161-refinement-tax.db');
      try {
        await exerciseTaxRefinement(
          refined,
          (value) => now = value,
          measureLoad: true,
        );
      } finally {
        await refined.database.close();
      }
      final close = await exerciseBusinessIntegrity(
        donor,
        (value) => now = value,
        checkpoint: (name) => stage = name,
      );
      final batch = await postTaxArchiveFixture(donor);
      stage = 'restore';
      web.window.sessionStorage.setItem('$key-close', close);
      web.window.sessionStorage.setItem('$key-batch', batch);
      final archive = await WorkspaceBackup(
        factory,
        donor.management,
        selectionKey: key,
      ).create(phrase);
      await target.management.configure(
        'Synthetic V83 browser target',
        correctionPin,
        correctionPin,
      );
      await target.management.unlock(correctionPin);
      await target.management.reauthenticate(correctionPin, 'restore');
      await WorkspaceBackup(
        factory,
        target.management,
        selectionKey: key,
      ).restore(archive.bytes, phrase, confirm: (_) async => true);
      return;
    }
    stage = 'frozen report';
    now = DateTime.utc(2026, 12, 25, 3);
    final close = web.window.sessionStorage.getItem('$key-close');
    await target.management.unlock(correctionPin);
    final current = await target.finance.businessReport(
      BusinessReport.overview,
      businessPeriod,
    );
    final frozen = await target.finance.closedBusinessPeriod(current);
    if (frozen?.closeId != close) {
      throw StateError('Frozen report not restored');
    }
    await verifyTaxArchiveFixture(
      target,
      web.window.sessionStorage.getItem('$key-batch')!,
    );
    result({
      'pass': true,
      'schema': target.database.schemaVersion,
      'restore': true,
      'taxRefinement': true,
      'taxBatchRestored': true,
      'elapsedMs': duration.elapsedMilliseconds,
    });
  } catch (e, trace) {
    result({
      'pass': false,
      'stage': stage,
      'error': e.toString(),
      'trace': trace.toString().split('\n').take(6).join('\n'),
    });
  } finally {
    await donor.database.close();
    await target.database.close();
  }
}
