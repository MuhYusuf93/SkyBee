import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const _selection = 'm5152-settlement-web';
const _pin = '0001';
const _phrase = 'synthetic payout workspace';

void _require(bool value, String invariant) {
  if (!value) throw StateError(invariant);
}

void _report(Map<String, Object?> facts) {
  final result = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m5152-result', result);
  debugPrint('M5152_WEB_RESULT $result');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5152_WEB')) {
    throw StateError('Isolated Web fixture required');
  }
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.15.2 fixture'))));
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  DatabaseCoordinator open(String path) =>
      DatabaseCoordinator(factory: factory, databasePath: path);
  final recipient = open(WorkspaceBackup.activeDatabase(_selection));
  final target = AppServices(recipient);
  final donor = open('m5152-donor.db');
  var stage = 'startup';
  try {
    if (WorkspaceBackup.hasSelection(_selection)) {
      await target.management.unlock(_pin);
      final summary = await target.finance.summary();
      final bank = summary.accounts.singleWhere(
        (a) => a['kind'] == 'bank',
      )['id'];
      final provider =
          summary.accounts.singleWhere((a) => a['kind'] == 'pending')['id']
              as String;
      _require(
        summary.balance[bank] == BigInt.from(990000000000),
        'Bank amount after promotion',
      );
      _require(
        (await target.finance.pendingReceipts(
              provider,
            )).rows.single['remaining'] ==
            3000,
        'Discrepancy retained',
      );
      _require(
        await target.finance.settlementRecovery() == null,
        'Restore retired active recovery slot',
      );
      final payout =
          (await target.finance.settlementHistory(provider)).single['id']
              as String;
      await target.management.reauthenticate(_pin, financePurpose);
      await target.finance.submitSettlement(
        payout,
        generation: recipient.generation,
        proof: target.management.claimFresh(financePurpose),
      );
      _require(
        (await target.finance.summary()).balance[bank] == summary.balance[bank],
        'Retry not duplicated',
      );
      await recipient.read(FinanceValidation.validate);
      _report({
        'restored': true,
        'schema': Schema.version,
        'net': 990000,
        'unexplained': 3000,
        'duplicatePosting': false,
        'corruptArchiveRejected': true,
        'recipientPreserved': true,
      });
      return;
    }
    final source = AppServices(donor);
    await source.management.configure('SYNTHETIC WEB PAYOUT', _pin, _pin);
    await source.management.unlock(_pin);
    await donor.transaction(
      (db) => db.insert('m5_store', {
        'id': 1,
        'store_id': const IdGenerator().next().value,
      }),
    );
    final service = source.finance;
    final generation = donor.generation;
    await service.saveAccount(
      generation: generation,
      name: 'Bank',
      kind: 'bank',
    );
    final summary = await service.summary();
    final bank =
        summary.accounts.singleWhere((a) => a['kind'] == 'bank')['id']
            as String;
    final opening = await service.previewOpening();
    await source.management.reauthenticate(_pin, financePurpose);
    await service.activate(opening, {
      bank: 0,
    }, proof: source.management.claimFresh(financePurpose));
    await source.management.reauthenticate(_pin, financePurpose);
    final funding = const IdGenerator().next().value;
    await service.saveAccount(
      generation: generation,
      name: 'Opening provider',
      kind: 'pending',
      opening: (operation: funding, minor: 1000000),
      proof: source.management.claimFresh(financePurpose),
    );
    final actualProvider =
        (await service.summary()).accounts.singleWhere(
              (a) => a['name'] == 'Opening provider',
            )['id']
            as String;
    await source.management.reauthenticate(_pin, financePurpose);
    await service.saveSettlementFlags(
      127,
      expected: await service.settlementFlags(),
      generation: generation,
      proof: source.management.claimFresh(financePurpose),
    );
    await source.management.reauthenticate(_pin, financePurpose);
    await service.saveSettlementProvider(
      actualProvider,
      bank,
      revision: 0,
      generation: generation,
      proof: source.management.claimFresh(financePurpose),
    );
    final lot = (await service.pendingReceipts(actualProvider)).rows.single;
    final request = FinanceSettlementRequest(
      id: const IdGenerator().next().value,
      provider: actualProvider,
      revision: 1,
      destination: bank,
      at: source.management.clock.milliseconds,
      zone: (await service.manualPolicy()).zone,
      declared: 1000000,
      net: 990000,
      mdr: 7000,
      evidence: 'Synthetic statement',
      allocations: [
        (
          entry: lot['entry_id'] as String,
          leg: lot['leg'] as String,
          amount: 997000,
          remaining: 1000000,
        ),
      ],
    );
    await service.prepareSettlement(request, generation: generation);
    await source.management.reauthenticate(_pin, financePurpose);
    await service.submitSettlement(
      request.id,
      generation: generation,
      proof: source.management.claimFresh(financePurpose),
    );
    final backup = WorkspaceBackup(
      factory,
      source.management,
      selectionKey: _selection,
    );
    stage = 'archive';
    final valid = await backup.create(_phrase);
    await donor.transaction((db) async {
      // Keep the payout and its durable request consistent with each other.
      // The selected source principal still cannot support the extra gross.
      final guards = await db.rawQuery(
        '''SELECT name,sql FROM sqlite_master
        WHERE name IN ('finance_settlements_no_update','finance_settlement_attempt_guard')''',
      );
      for (final guard in guards) {
        await db.execute('DROP TRIGGER ${guard['name']}');
      }
      await db.rawUpdate(
        'UPDATE finance_settlements SET declared=1500000 WHERE id=?',
        [request.id],
      );
      await db.rawUpdate(
        r"UPDATE finance_settlement_attempts SET payload=json_set(payload,'$[6]',1500000) WHERE id=?",
        [request.id],
      );
      for (final guard in guards) {
        await db.execute(guard['sql'] as String);
      }
    });
    final corrupt = await backup.create(_phrase);
    await target.management.configure('SYNTHETIC WEB RECIPIENT', _pin, _pin);
    await target.management.unlock(_pin);
    final restore = WorkspaceBackup(
      factory,
      target.management,
      selectionKey: _selection,
    );
    stage = 'reject corrupt';
    await target.management.reauthenticate(_pin, 'restore');
    final before = jsonEncode(
      await recipient.read(DatabaseValidation.fingerprint),
    );
    try {
      await restore.restore(
        corrupt.bytes,
        _phrase,
        confirm: (_) => throw StateError('Corrupt archive reached promotion'),
      );
      throw StateError('Corrupt archive was accepted');
    } on FormatException catch (e) {
      _require(
        e.message == 'backupFinanceInvalid',
        'Expected semantic rejection',
      );
    }
    _require(
      jsonEncode(await recipient.read(DatabaseValidation.fingerprint)) ==
          before,
      'Recipient changed',
    );
    stage = 'promote valid';
    await target.management.reauthenticate(_pin, 'restore');
    await restore.restore(
      valid.bytes,
      _phrase,
      confirm: (name) async => name == 'SYNTHETIC WEB PAYOUT',
    );
  } catch (error, stack) {
    _report({
      'restored': false,
      'stage': stage,
      'error': '$error',
      'trace': stack.toString().split('\n').take(6).join('\n'),
    });
  } finally {
    await recipient.close();
    await donor.close();
  }
}
