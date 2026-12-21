import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/data/database/manual_finance_recovery_schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const _recovery = bool.fromEnvironment('KASIR_M5151_RECOVERY_WEB');
const _schema = _recovery ? manualFinanceRecoveryVersion : manualFinanceVersion;
const _selection = _recovery ? 'm5151-correction-web' : 'm5151-isolated-web';
const _phrase = 'synthetic manual finance archive';
const _pin = '0001';

void _require(bool condition, String invariant) {
  if (!condition) throw StateError(invariant);
}

void _report(Map<String, Object?> facts) {
  final result = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m515-result', result);
  debugPrint('M5151_WEB_RESULT $result');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5151_WEB')) {
    throw StateError('Isolated Web finance fixture required');
  }
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.15.1 fixture'))));
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  DatabaseCoordinator open(String path) => DatabaseCoordinator(
    factory: factory,
    databasePath: path,
    schemaVersion: _schema,
  );
  final current = open(WorkspaceBackup.activeDatabase(_selection));
  final target = AppServices(current);
  var stage = 'startup';
  try {
    if (WorkspaceBackup.hasSelection(_selection)) {
      stage = 'reopen';
      await target.management.unlock(_pin);
      final summary = await target.finance.summary();
      _require(
        summary.balance[summary.accounts.single['id']] ==
            BigInt.from(17000000000),
        'Posted amount after reload',
      );
      _require(
        (await target.finance.manualCategories()).length == 17,
        'Seed identity preservation',
      );
      _require(
        (await target.finance.journal(
              filter: const FinanceHistoryFilter(manual: true),
            )).entries.length ==
            1,
        'Journal identity',
      );
      if (_recovery) {
        _require(
          await target.finance.manualRecovery() == null,
          'Pending attempt revived',
        );
        final ledger = await target.finance.journal(
          filter: const FinanceHistoryFilter(manual: true),
        );
        final id = ledger.entries.single['source_id'] as String;
        await target.finance.submitManualAttempt(
          id,
          generation: current.generation,
        );
        _require(
          (await target.finance.journal(
                filter: const FinanceHistoryFilter(manual: true),
              )).entries.length ==
              1,
          'Restored operation posted again',
        );
      }
      _report({
        'restored': true,
        'schema': _schema,
        if (_recovery) 'restoredAttemptWasNotReposted': true,
        'recordedMinor': 17000,
        'seedCategories': 17,
        'corruptArchiveRejected': true,
        'recipientPreserved': true,
      });
      return;
    }

    final donor = open('m5151-donor.db');
    try {
      final source = AppServices(donor);
      await source.management.configure('SYNTHETIC WEB SOURCE', _pin, _pin);
      await source.management.unlock(_pin);
      // The abbreviated fixture setup bypasses onboarding's store identity.
      await donor.transaction(
        (db) => db.insert('m5_store', {
          'id': 1,
          'store_id': const IdGenerator().next().value,
        }),
      );
      await source.finance.saveAccount(
        generation: donor.generation,
        name: 'Wallet',
        kind: 'wallet',
      );
      final account =
          (await source.finance.summary()).accounts.single['id'] as String;
      final preview = await source.finance.previewOpening();
      await source.management.reauthenticate(_pin, financePurpose);
      await source.finance.activate(preview, {
        account: 0,
      }, proof: source.management.claimFresh(financePurpose));
      final policy = await source.finance.manualPolicy();
      await source.management.reauthenticate(_pin, financePurpose);
      await source.finance.saveManualPolicy(
        generation: donor.generation,
        expected: policy,
        flags: ManualFinanceKind.income.flag,
        cashierFlags: 0,
        proof: source.management.claimFresh(financePurpose),
      );
      final input = ManualFinanceInput(
        operation: const IdGenerator().next().value,
        kind: ManualFinanceKind.income,
        account: account,
        money: Money(17000, 'IDR', 0),
        zone: policy.zone,
        category: 'seed:services',
      );
      if (_recovery) {
        await source.finance.prepareManualAttempt(
          ManualFinanceAttempt.post(input),
          generation: donor.generation,
        );
        await source.finance.submitManualAttempt(
          input.operation,
          generation: donor.generation,
        );
        await source.finance.finishManualAttempt(
          input.operation,
          generation: donor.generation,
        );
        final pending = ManualFinanceInput(
          operation: const IdGenerator().next().value,
          kind: input.kind,
          account: input.account,
          money: input.money,
          zone: input.zone,
          category: input.category,
        );
        await source.finance.prepareManualAttempt(
          ManualFinanceAttempt.post(pending),
          generation: donor.generation,
        );
      } else {
        await source.finance.postManual(input, generation: donor.generation);
        await source.finance.postManual(input, generation: donor.generation);
      }
      final archive = WorkspaceBackup(
        factory,
        source.management,
        selectionKey: _selection,
      );
      final valid = await archive.create(_phrase);
      await donor.transaction((db) async {
        final sql =
            (await db.rawQuery(
                  "SELECT sql FROM sqlite_master WHERE name='finance_manual_lines_no_update'",
                )).single.values.single
                as String;
        await db.execute('DROP TRIGGER finance_manual_lines_no_update');
        await db.rawUpdate('UPDATE finance_manual_lines SET minor=minor+minor');
        await db.execute(sql);
      });
      final corrupt = await archive.create(_phrase);
      await target.management.configure('SYNTHETIC WEB RECIPIENT', _pin, _pin);
      await target.management.unlock(_pin);
      final restore = WorkspaceBackup(
        factory,
        target.management,
        selectionKey: _selection,
      );
      stage = 'corrupt archive';
      await target.management.reauthenticate(_pin, 'restore');
      final before = jsonEncode(
        await current.read(DatabaseValidation.fingerprint),
      );
      try {
        await restore.restore(
          corrupt.bytes,
          _phrase,
          confirm: (_) => throw StateError('Invalid archive reached promotion'),
        );
        throw StateError('Invalid archive accepted');
      } on FormatException catch (error) {
        _require(
          error.message == 'backupFinanceInvalid',
          'Expected finance restore rejection',
        );
      }
      _require(
        jsonEncode(await current.read(DatabaseValidation.fingerprint)) ==
            before,
        'Recipient fingerprint changed',
      );
      stage = 'valid archive';
      await target.management.reauthenticate(_pin, 'restore');
      await restore.restore(
        valid.bytes,
        _phrase,
        confirm: (name) async => name == 'SYNTHETIC WEB SOURCE',
      );
    } finally {
      await donor.close();
    }
  } catch (error, stack) {
    _report({
      'restored': false,
      'stage': stage,
      'failure': error.toString(),
      'trace': stack.toString().split('\n').take(8).join('\n'),
    });
  } finally {
    await current.close();
  }
}
