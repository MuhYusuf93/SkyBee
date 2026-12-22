import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5152_settlement_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_SETTLEMENT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated settlement fixture required');
  }
  testWidgets(
    'V77 canonical payout, restore and process restart',
    (tester) async {
      await tester.runAsync(() async {
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        final root = await Directory(
          '${parent.path}/finance-settlement-$run',
        ).create();
        final marker = File('${root.path}/restart.json');
        final clock = StoreClock(
          now: () => DateTime.utc(2026, 12, 22, 12),
          elapsedMilliseconds: () => 0,
        );
        DatabaseCoordinator open(String name, {int version = Schema.version}) {
          final path = '${root.path}/$name.db';
          return DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: version,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              keyName: 'finance-settlement-$run-$name',
              platform: platform,
            ),
          );
        }

        AppServices services(DatabaseCoordinator database) =>
            AppServices(database, clock: clock, backupPlatform: platform);
        Future<void> pause(String label, Map<String, Object?> state) async {
          await marker.writeAsString(jsonEncode(state), flush: true);
          debugPrint(label);
          await Completer<void>().future;
        }

        Future<int> verifyMigration() async {
          final old = open('upgrade', version: 76);
          final app = services(old);
          await app.management.configure(
            'Synthetic V76',
            correctionPin,
            correctionPin,
          );
          await app.management.unlock(correctionPin);
          final bank = await correctionAccount(app, 'V76 bank', 'bank');
          await correctionActivate(app, {bank: 17000});
          await enableManual(app);
          final oldFacts =
              (await old.read(DatabaseValidation.fingerprint))['tables'] as Map;
          await old.close();
          final current = open('upgrade');
          try {
            final newFacts =
                (await current.read(DatabaseValidation.fingerprint))['tables']
                    as Map;
            for (final entry in oldFacts.entries) {
              expect(newFacts[entry.key], entry.value, reason: '${entry.key}');
            }
            await current.read(FinanceValidation.validate);
            await current.read(DatabaseValidation.integrity);
            return oldFacts.length;
          } finally {
            await current.close();
          }
        }

        final workspace = open('source');
        final app = services(workspace);
        final finance = app.finance;
        final generation = workspace.generation;
        if (!await marker.exists()) {
          final migrated = await verifyMigration();
          final data = await exerciseSettlement(app);
          await finance.finishSettlement(
            data.prior,
            generation: generation,
            discard: false,
          );
          final request = FinanceSettlementRequest(
            id: correctionId(),
            provider: data.provider,
            revision: 1,
            destination: data.bank,
            at: clock.milliseconds,
            zone: 'Asia/Jakarta',
            declared: 3000,
            net: 3000,
            mdr: 0,
            evidence: 'Synthetic follow-up deposit',
            reference: 'Remaining amount',
            allocations: [
              (entry: data.entry, leg: data.leg, amount: 3000, remaining: 3000),
            ],
          );
          await finance.prepareSettlement(request, generation: generation);
          await workspace.close();
          await pause('M5152_RESTART_BEFORE', {
            'step': 1,
            'id': request.id,
            'provider': data.provider,
            'bank': data.bank,
            'original': data.prior,
            'migrated': migrated,
          });
        }
        final state =
            jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
        await app.management.unlock(correctionPin);
        final id = state['id'] as String,
            provider = state['provider'] as String,
            bank = state['bank'] as String;
        if (state['step'] == 1) {
          expect((await finance.settlementRecovery())?.state, 'pending');
          expect(
            (await finance.pendingReceipts(provider)).rows.single['remaining'],
            3000,
          );
          await finance.submitSettlement(
            id,
            generation: generation,
            proof: await manualProof(app),
          );
          await workspace.close();
          await pause('M5152_RESTART_AFTER', {...state, 'step': 2});
        }
        final targetDb = open('recipient');
        try {
          expect((await finance.settlementRecovery())?.state, 'committed');
          await finance.submitSettlement(
            id,
            generation: generation,
            proof: await manualProof(app),
          );
          expect(
            (await finance.summary()).balance[bank],
            financeMicros(6993000),
          );
          expect((await finance.pendingReceipts(provider)).rows, isEmpty);
          final original = state['original'] as String;
          expect(
            (await finance.settlementFollowups(original)).single['id'],
            id,
          );
          await finance.reviewSettlementDifference(
            id: correctionId(),
            original: original,
            classification: 'partial',
            reason: 'Matched later provider deposit',
            followup: id,
            amount: 3000,
            expectedGap: 3000,
            generation: generation,
            proof: await manualProof(app),
          );
          expect((await finance.settlementDetail(original))['open_gap'], 0);
          expect(
            (await finance.summary()).balance[bank],
            financeMicros(6993000),
          );
          final target = services(targetDb);
          await target.management.configure(
            'Synthetic recipient',
            correctionPin,
            correctionPin,
          );
          await target.management.unlock(correctionPin);
          final code = BackupService.newRecoveryCode();
          await platform.saveSecret(BackupMode.safe.keyName, code);
          final secure = await app.backups.create();
          final secureInspection = await target.backups.inspect(
            secure.file,
            code,
          );
          await secureInspection.dispose();
          await app.backups.selectMode(BackupMode.simple, acknowledged: true);
          final archive = await app.backups.create();
          final inspection = await target.backups.inspect(archive.file, '');
          expect(inspection.manifest.schema, Schema.version);
          await target.management.reauthenticate(correctionPin, 'restore');
          try {
            await target.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
          } finally {
            await inspection.dispose();
          }
          await target.management.unlock(correctionPin);
          expect(await target.finance.settlementRecovery(), isNull);
          expect(
            (await target.finance.settlementDetail(original))['open_gap'],
            0,
          );
          expect(
            (await target.finance.summary()).balance,
            (await finance.summary()).balance,
          );
          final baseline = await targetDb.read(DatabaseValidation.fingerprint);
          await targetDb.read(DatabaseValidation.integrity);
          await targetDb.read(FinanceValidation.validate);
          await workspace.transaction((db) async {
            const trigger = 'finance_settlements_no_update';
            final statement =
                (await db.rawQuery(
                      'SELECT sql FROM sqlite_master WHERE name=?',
                      [trigger],
                    )).single['sql']
                    as String;
            await db.execute('DROP TRIGGER $trigger');
            await db.rawUpdate(
              'UPDATE finance_settlements SET net=net-1 WHERE id=?',
              [id],
            );
            await db.execute(statement);
          });
          final damaged = await app.backups.create();
          await expectLater(
            target.backups.inspect(damaged.file, ''),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'message',
                'backupFinanceInvalid',
              ),
            ),
          );
          expect(await targetDb.read(DatabaseValidation.fingerprint), baseline);
          debugPrint(
            'M5152_RESULT ${jsonEncode({'schema': Schema.version, 'migratedTables': state['migrated'], 'actualRestarts': 2, 'netAfterRestart': 6993000, 'pendingRemaining': 0, 'simpleRestore': true, 'safeInspected': true, 'corruptRejected': true, 'targetPreserved': true, 'integrity': true})}',
          );
        } finally {
          await workspace.close();
          await targetDb.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 25)),
  );
}
