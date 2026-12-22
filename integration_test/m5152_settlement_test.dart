import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5152_settlement_fixture.dart';
import '../test/support/m5152_audit_fixture.dart';
import '../test/support/m5152_fee_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_SETTLEMENT_FIXTURE');
  const mode = String.fromEnvironment(
    'KASIR_SETTLEMENT_CASE',
    defaultValue: 'all',
  );
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run) ||
      !const ['all', 'finance', 'migration', 'fee', 'batch'].contains(mode)) {
    throw StateError('Isolated settlement fixture required');
  }
  testWidgets(
    'V79 refinement, large payout, restore and process restart',
    (tester) async {
      await tester.runAsync(() async {
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        final root = await Directory(
          '${parent.path}/finance-settlement-$run',
        ).create();
        final marker = File('${root.path}/restart.json');
        var fixtureTime = DateTime.utc(2026, 12, 22, 12);
        final clock = StoreClock(
          now: () => fixtureTime,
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

        Future<int> verifyCandidateMigration(
          int version, {
          required bool partial,
        }) async {
          final path = 'upgrade-v$version-$partial';
          final old = open(path, version: version);
          final app = services(old);
          await app.management.configure(
            'Synthetic V$version settlement',
            correctionPin,
            correctionPin,
          );
          await app.management.unlock(correctionPin);
          final bank = await correctionAccount(app, 'Bank', 'bank');
          await correctionActivate(app, {bank: 0});
          final providerId = correctionId();
          await app.finance.saveAccount(
            generation: old.generation,
            name: 'Provider',
            kind: 'pending',
            opening: (operation: providerId, minor: 100000),
            proof: await manualProof(app),
          );
          await app.finance.saveSettlementProvider(
            providerId,
            bank,
            revision: 0,
            generation: old.generation,
            proof: await manualProof(app),
          );
          await app.finance.saveSettlementFlags(
            127,
            expected: await app.finance.settlementFlags(),
            generation: old.generation,
            proof: await manualProof(app),
          );
          final lot = (await app.finance.pendingReceipts(
            providerId,
          )).rows.single;
          final oldPayout = FinanceSettlementRequest(
            id: correctionId(),
            provider: providerId,
            revision: 1,
            destination: bank,
            at: clock.milliseconds,
            zone: 'Asia/Jakarta',
            declared: version == 78
                ? 100000
                : partial
                ? 150000
                : 1000000,
            net: partial ? 70000 : 100000,
            mdr: 0,
            evidence: 'External statement amount on V77',
            allocations: [
              (
                entry: lot['entry_id'] as String,
                leg: lot['leg'] as String,
                amount: partial ? 70000 : 100000,
                remaining: 100000,
              ),
            ],
          );
          await app.finance.prepareSettlement(
            oldPayout,
            generation: old.generation,
          );
          await app.finance.submitSettlement(
            oldPayout.id,
            generation: old.generation,
            proof: await manualProof(app),
          );
          await app.finance.finishSettlement(
            oldPayout.id,
            generation: old.generation,
            discard: false,
          );
          final before =
              (await old.read(DatabaseValidation.fingerprint))['tables'] as Map;
          await old.close();
          final migrated = open(path);
          try {
            final after =
                (await migrated.read(DatabaseValidation.fingerprint))['tables']
                    as Map;
            for (final entry in before.entries) {
              expect(after[entry.key], entry.value, reason: '${entry.key}');
            }
            await migrated.read(FinanceValidation.validate);
            await migrated.read(DatabaseValidation.integrity);
            final app = services(migrated);
            await app.management.unlock(correctionPin);
            final payout = await app.finance.settlementDetail(oldPayout.id);
            expect(
              payout['unsupported_gross'],
              version == 78
                  ? 0
                  : partial
                  ? 50000
                  : 900000,
            );
            expect(payout['open_gap'], partial ? 30000 : 0);
            if (partial) {
              final service = app.finance, generation = migrated.generation;
              final before = await service.summary();
              expect(before.balance[providerId], financeMicros(30000));
              final differences = await service.settlementDifferences();
              expect(differences.amount, BigInt.from(30000));
              expect(differences.unsupportedAmount, BigInt.from(50000));
              final later = FinanceSettlementRequest(
                id: correctionId(),
                provider: providerId,
                revision: 1,
                destination: bank,
                at: clock.milliseconds,
                zone: 'Asia/Jakarta',
                declared: 30000,
                net: 30000,
                mdr: 0,
                evidence: 'Actual remaining deposit',
                allocations: [
                  (
                    entry: lot['entry_id'] as String,
                    leg: lot['leg'] as String,
                    amount: 30000,
                    remaining: 30000,
                  ),
                ],
              );
              Future<void> post(FinanceSettlementRequest request) async {
                await service.prepareSettlement(
                  request,
                  generation: generation,
                );
                await service.submitSettlement(
                  request.id,
                  generation: generation,
                  proof: await manualProof(app),
                );
                await service.finishSettlement(
                  request.id,
                  generation: generation,
                  discard: false,
                );
              }

              await post(later);
              await service.reviewSettlementDifference(
                id: correctionId(),
                original: oldPayout.id,
                classification: 'partial',
                reason: 'Supported part only',
                followup: later.id,
                amount: 30000,
                expectedGap: 30000,
                generation: generation,
                proof: await manualProof(app),
              );
              expect(
                (await service.settlementDetail(oldPayout.id))['open_gap'],
                0,
              );
              expect(
                (await service.settlementDetail(
                  oldPayout.id,
                ))['unsupported_gross'],
                50000,
              );
              await post(
                FinanceSettlementRequest.reverse(
                  id: correctionId(),
                  original: later.id,
                  evidence: 'Correct later deposit',
                ),
              );
              expect(
                (await service.settlementDetail(oldPayout.id))['open_gap'],
                30000,
              );
              expect((await service.summary()).balance, before.balance);
              await migrated.read(FinanceValidation.validate);
            }
            return before.length;
          } finally {
            await migrated.close();
          }
        }

        final workspace = open('source');
        final app = services(workspace);
        final finance = app.finance;
        final generation = workspace.generation;
        if (!await marker.exists()) {
          final financeProof = <String, Object?>{};
          if (mode != 'batch' && mode != 'fee') {
            final migrated = await verifyCandidateMigration(78, partial: false);
            final migratedCandidate = await verifyCandidateMigration(
              77,
              partial: true,
            );
            await verifyCandidateMigration(77, partial: false);
            final auditDb = open('audit');
            try {
              await exerciseSettlementAudit(
                services(auditDb),
                extraReceipts: 3,
              );
            } finally {
              await auditDb.close();
            }
            financeProof.addAll({
              'migratedV78': migrated,
              'migratedV77': migratedCandidate,
              'legacyResidual': true,
            });
          }
          if (mode != 'batch' && mode != 'migration') {
            final feeDb = open('fee-audit');
            try {
              final fees = services(feeDb);
              await exerciseSettlementFees(fees);
              final feeRecipient = open('fee-recipient');
              try {
                await _verifyFeeArchive(fees, services(feeRecipient));
              } finally {
                await feeRecipient.close();
              }
            } finally {
              await feeDb.close();
            }
            financeProof.addAll({
              'progressiveRefundAndFeeUndo': true,
              'feeRestoreAndOverWithholding': true,
            });
          }
          if (const ['finance', 'migration', 'fee'].contains(mode)) {
            await workspace.close();
            debugPrint(
              'M5152_FINANCE_RESULT ${jsonEncode({'schema': Schema.version, ...financeProof})}',
            );
            return;
          }
          final data = await exerciseSettlement(app);
          await finance.finishSettlement(
            data.prior,
            generation: generation,
            discard: false,
          );
          const receipts = 319, receiptAmount = 10000, batchFee = 700;
          final item = await app.inventory.create(
            ProductInput(
              name: 'Synthetic restart batch',
              sellingPrice: financeMoney(receiptAmount),
            ),
            initialQuantity: receipts + 1,
            unitCost: CostAmount.fromMoney(financeMoney(3000)),
          );
          final method = (await app.checkout.paymentMethods()).singleWhere(
            (m) => m.id == 'qris',
          );
          final instruments = [method];
          if (mode == 'batch') {
            // Normal split-tender checkout seeds the same 320 per-tender
            // settlement facts with less unrelated sale setup on Realme.
            final policy = await app.paymentSettings.readMethods();
            await app.paymentSettings.saveCapabilities(
              custom: true,
              fees: true,
              revision: policy.revision,
            );
            for (var i = 1; i < 8; i++) {
              final name = 'Synthetic payout instrument $i';
              await app.paymentSettings.saveMethod(
                PaymentInstrument(
                  id: '',
                  kind: PaymentKind.debitCard,
                  name: name,
                ),
                generation: generation,
              );
              final saved = (await app.checkout.paymentMethods()).singleWhere(
                (row) => row.name == name,
              );
              await correctionMap(app, data.provider, method: saved.id);
              instruments.add(saved);
            }
          }
          var seededSales = 0;
          for (var i = 0; i <= receipts;) {
            if (i == receipts) {
              fixtureTime = fixtureTime.add(const Duration(days: 1));
            }
            final count = i == receipts
                ? 1
                : (receipts - i).clamp(1, instruments.length);
            final cart = await financeCart(app, item, quantity: count);
            final total = count * receiptAmount;
            final tenders = [
              for (final instrument in instruments.take(count))
                NonCashTender(
                  NonCashMethod.forKind(instrument.kind),
                  financeMoney(receiptAmount),
                  instrumentId: instrument.id,
                  instrumentRevision: instrument.revision,
                ).confirm(cart.id, cart.revision, total, total, 0),
            ];
            await app.checkout.submit(
              cart.id,
              cart.revision,
              CheckoutInput(
                cash: true,
                tender: financeMoney(0),
                tenderRaw: '0',
                nonCash: tenders.first,
                additionalPayments: tenders.skip(1).toList(growable: false),
              ),
            );
            seededSales++;
            i += count;
          }
          final end =
              clock.milliseconds - const Duration(days: 1).inMilliseconds;
          expect(
            (await finance.previewSettlementBatch(
              data.provider,
              end,
              clock.milliseconds,
            )).exceedsLimit,
            isTrue,
          );
          final rangeTimer = Stopwatch()..start();
          final selected = await finance.previewSettlementBatch(
            data.provider,
            end,
            end,
          );
          rangeTimer.stop();
          expect(selected.eligible, hasLength(receipts + 1));
          expect(selected.exceedsLimit, isFalse);
          final firstPage = await finance.pendingReceipts(data.provider);
          final nextPage = await finance.pendingReceipts(
            data.provider,
            after: firstPage.next,
          );
          expect(
            nextPage.rows.first['entry_id'],
            isNot(firstPage.rows.first['entry_id']),
          );
          expect(firstPage.rows.first['sale_id'], isNotNull);
          expect(firstPage.rows.first['method_name'], isNotEmpty);
          final stale = FinanceSettlementRequest(
            id: correctionId(),
            provider: data.provider,
            revision: 1,
            destination: data.bank,
            at: end,
            zone: 'Asia/Jakarta',
            declared: 1,
            net: 1,
            evidence: 'Stale preview fixture',
            allocations: [
              (
                entry: selected.eligible.first['entry_id'] as String,
                leg: selected.eligible.first['leg'] as String,
                amount: 1,
                remaining: (selected.eligible.first['remaining'] as int) + 1,
              ),
            ],
          );
          await finance.prepareSettlement(stale, generation: generation);
          await expectLater(
            finance.submitSettlement(
              stale.id,
              generation: generation,
              proof: await manualProof(app),
            ),
            throwsA(isA<Exception>()),
          );
          await finance.finishSettlement(
            stale.id,
            generation: generation,
            discard: true,
          );
          const principal = receipts * receiptAmount + 3000;
          const batchNet = principal - batchFee;
          final request = FinanceSettlementRequest(
            id: correctionId(),
            provider: data.provider,
            revision: 1,
            destination: data.bank,
            at: end,
            zone: 'Asia/Jakarta',
            declared: principal,
            net: batchNet,
            mdr: batchFee,
            evidence: 'Synthetic follow-up deposit',
            reference: 'Remaining amount',
            allocations: [
              for (final row in selected.eligible)
                (
                  entry: row['entry_id'] as String,
                  leg: row['leg'] as String,
                  amount: row['remaining'] as int,
                  remaining: row['remaining'] as int,
                ),
            ],
          );
          final prepareTimer = Stopwatch()..start();
          await finance.prepareSettlement(request, generation: generation);
          prepareTimer.stop();
          await workspace.close();
          await pause('M5152_RESTART_BEFORE', {
            'step': 1,
            'id': request.id,
            'provider': data.provider,
            'bank': data.bank,
            'original': data.prior,
            'financeProof': financeProof,
            'batchNet': batchNet,
            'batchReceipts': receipts + 1,
            'rangeMs': rangeTimer.elapsedMilliseconds,
            'prepareMs': prepareTimer.elapsedMilliseconds,
            'batchFee': batchFee,
            'seededSales': seededSales,
            'through': end,
          });
        }
        final state =
            jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
        final through = state['through'] as int;
        fixtureTime = DateTime.fromMillisecondsSinceEpoch(
          through,
          isUtc: true,
        ).add(const Duration(days: 1));
        await app.management.unlock(correctionPin);
        final id = state['id'] as String,
            provider = state['provider'] as String,
            bank = state['bank'] as String;
        final expectedBank = 6990000 + (state['batchNet'] as int);
        if (state['step'] == 1) {
          expect((await finance.settlementRecovery())?.state, 'pending');
          expect(
            (await finance.previewSettlementBatch(
              provider,
              through,
              through,
            )).eligible.length,
            state['batchReceipts'],
          );
          final commitTimer = Stopwatch()..start();
          await finance.submitSettlement(
            id,
            generation: generation,
            proof: await manualProof(app),
          );
          commitTimer.stop();
          await workspace.close();
          await pause('M5152_RESTART_AFTER', {
            ...state,
            'step': 2,
            'commitMs': commitTimer.elapsedMilliseconds,
          });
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
            financeMicros(expectedBank),
          );
          final unpaid = (await finance.pendingReceipts(provider)).rows.single;
          expect(unpaid['remaining'], 10000);
          expect(unpaid['source_at'], greaterThan(through));
          expect(
            await workspace.read(
              (db) => db.rawQuery(
                'SELECT 1 FROM finance_settlement_allocations WHERE payout_id=?',
                [id],
              ),
            ),
            hasLength(320),
          );
          expect(
            await workspace.read(
              (db) => db.rawQuery(
                "SELECT 1 FROM finance_journal_lines WHERE entry_id=? AND leg='funds' AND minor=?",
                ['settlement:$id', state['batchNet']],
              ),
            ),
            hasLength(1),
          );
          expect(
            await workspace.read(
              (db) => db.rawQuery(
                "SELECT 1 FROM finance_journal_lines WHERE entry_id=? AND leg='cost' AND minor=?",
                ['settlement:$id', state['batchFee']],
              ),
            ),
            hasLength(1),
          );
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
            financeMicros(expectedBank),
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
            'M5152_RESULT ${jsonEncode({'schema': Schema.version, ...(state['financeProof'] as Map<String, dynamic>), 'restarts': 2, 'allocations': state['batchReceipts'], 'seededSales': state['seededSales'], 'rangeMs': state['rangeMs'], 'prepareMs': state['prepareMs'], 'commitWithAuthMs': state['commitMs'], 'bank': expectedBank, 'fee': state['batchFee'], 'simpleRestore': true, 'safeInspected': true, 'corruptRejected': true, 'targetPreserved': true, 'integrity': true})}',
          );
        } finally {
          await workspace.close();
          await targetDb.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 40)),
  );
}

Future<void> _verifyFeeArchive(AppServices fees, AppServices receiver) async {
  await receiver.management.configure(
    'Synthetic fee recipient',
    correctionPin,
    correctionPin,
  );
  await receiver.management.unlock(correctionPin);
  await fees.backups.selectMode(BackupMode.simple, acknowledged: true);
  final archive = await fees.backups.create();
  final inspection = await receiver.backups.inspect(archive.file, '');
  await receiver.management.reauthenticate(correctionPin, 'restore');
  try {
    await receiver.backups.restore(inspection, confirmReplaceAndDrafts: true);
  } finally {
    await inspection.dispose();
  }
  await receiver.management.unlock(correctionPin);
  expect(
    (await receiver.finance.summary()).balance,
    (await fees.finance.summary()).balance,
  );
  final restored = await receiver.database.read(DatabaseValidation.fingerprint);
  expect(
    await receiver.database.read(
      (db) => db.query('finance_provider_offset_reversals'),
    ),
    hasLength(1),
  );
  await fees.database.transaction((db) async {
    final guards = await db.rawQuery(
      '''SELECT name,sql FROM sqlite_master WHERE name IN
      ('finance_settlements_no_update','finance_settlement_deductions_no_update','finance_settlement_attempt_guard')''',
    );
    for (final guard in guards) {
      await db.execute('DROP TRIGGER ${guard['name']}');
    }
    final payout = (await db.rawQuery('''SELECT p.id FROM finance_settlements p
      JOIN finance_settlement_deductions d ON d.payout_id=p.id
      WHERE d.kind='refund' AND d.amount=300000 AND NOT EXISTS(
        SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)''')).single;
    final id = payout['id'];
    // Keep the payout, journal and durable payload in agreement while making
    // the two active deductions exceed the single source amount by one unit.
    await db.rawUpdate(
      'UPDATE finance_settlements SET net=net-1,prior_refund=prior_refund+1 WHERE id=?',
      [id],
    );
    await db.rawUpdate(
      "UPDATE finance_settlement_deductions SET amount=amount+1 WHERE payout_id=? AND kind='refund'",
      [id],
    );
    await db.rawUpdate(
      r'''UPDATE finance_settlement_attempts SET payload=json_set(payload,
      '$[7]',json_extract(payload,'$[7]')-1,'$[13][0][2]',300001) WHERE id=?''',
      [id],
    );
    for (final guard in guards) {
      await db.execute(guard['sql'] as String);
    }
  });
  final damaged = await fees.backups.create();
  await expectLater(
    receiver.backups.inspect(damaged.file, ''),
    throwsA(
      isA<FormatException>().having(
        (error) => error.message,
        'message',
        'backupFinanceInvalid',
      ),
    ),
  );
  expect(
    await receiver.database.read(DatabaseValidation.fingerprint),
    restored,
  );
}
