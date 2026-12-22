import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_SETTLEMENT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated settlement review fixture required');
  }
  testWidgets(
    'V79 preserves legacy reviews and bounds disabled reconciliation',
    (tester) async {
      await tester.runAsync(() async {
        final path =
            '${await databaseFactory.getDatabasesPath()}/m5152-review-$run.db';
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final clock = StoreClock(
          now: () => DateTime.utc(2026, 12, 22, 12, 0, 37, 411),
          elapsedMilliseconds: () => 0,
        );
        DatabaseCoordinator open(int version) => DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'finance-refinement-review-$run',
            platform: platform,
          ),
        );
        final old = open(77);
        final provider = correctionId();
        late final String bank, original, followup;
        late final Map<String, Object?> legacy;
        final at = clock.milliseconds;
        try {
          final app = AppServices(old, clock: clock, backupPlatform: platform);
          final finance = app.finance;
          await app.management.configure(
            'Synthetic earlier review',
            correctionPin,
            correctionPin,
          );
          await app.management.unlock(correctionPin);
          bank = await correctionAccount(app, 'Fixture bank', 'bank');
          await correctionActivate(app, {bank: 0});
          await finance.saveAccount(
            generation: old.generation,
            name: 'Fixture provider',
            kind: 'pending',
            opening: (operation: provider, minor: 100000),
            proof: await manualProof(app),
          );
          await correctionMap(app, provider, method: 'qris');
          await finance.saveSettlementProvider(
            provider,
            bank,
            revision: 0,
            generation: old.generation,
            proof: await manualProof(app),
          );
          await finance.saveSettlementFlags(
            127,
            expected: 0,
            generation: old.generation,
            proof: await manualProof(app),
          );
          SettlementAllocation allocate(Map<String, Object?> row, int amount) =>
              (
                entry: row['entry_id'] as String,
                leg: row['leg'] as String,
                amount: amount,
                remaining: row['remaining'] as int,
              );
          Future<String> post(
            int gross,
            int net,
            List<SettlementAllocation> rows,
          ) async {
            final id = correctionId();
            await finance.prepareSettlement(
              FinanceSettlementRequest(
                id: id,
                provider: provider,
                revision: 1,
                destination: bank,
                at: at,
                zone: 'Asia/Jakarta',
                declared: gross,
                net: net,
                mdr: 0,
                evidence: 'Synthetic legacy statement',
                allocations: rows,
              ),
              generation: old.generation,
            );
            await finance.submitSettlement(
              id,
              generation: old.generation,
              proof: await manualProof(app),
            );
            await finance.finishSettlement(
              id,
              generation: old.generation,
              discard: false,
            );
            return id;
          }

          final lot = (await finance.pendingReceipts(provider)).rows.single;
          original = await post(150000, 70000, [allocate(lot, 70000)]);
          final product = await correctionProduct(app);
          final cart = await financeCart(app, product);
          final method = (await app.checkout.paymentMethods()).singleWhere(
            (row) => row.id == 'qris',
          );
          final tender = NonCashTender(
            NonCashMethod.qris,
            financeMoney(100000),
            instrumentId: method.id,
            instrumentRevision: method.revision,
          ).confirm(cart.id, cart.revision, 100000, 100000, 0);
          await app.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(
              cash: true,
              tender: financeMoney(0),
              tenderRaw: '0',
              nonCash: tender,
            ),
          );
          final remaining = (await finance.pendingReceipts(provider)).rows;
          followup = await post(100000, 100000, [
            for (final row in remaining)
              allocate(row, row['entry_id'] == lot['entry_id'] ? 30000 : 70000),
          ]);
          await finance.reviewSettlementDifference(
            id: correctionId(),
            original: original,
            classification: 'partial',
            reason: 'The V77 review exceeded the shared source',
            followup: followup,
            amount: 70000,
            expectedGap: 80000,
            generation: old.generation,
            proof: await manualProof(app),
          );
          legacy = (await finance.settlementReviews(original)).single;
          expect(legacy['amount'], 70000);
          await old.read(FinanceValidation.validate);
        } finally {
          await old.close();
        }
        final current = open(Schema.version);
        try {
          final app = AppServices(
            current,
            clock: clock,
            backupPlatform: platform,
          );
          final finance = app.finance, generation = current.generation;
          await app.management.unlock(correctionPin);
          await current.read(FinanceValidation.validate);
          final migrated = await finance.settlementDetail(original);
          expect(migrated['open_gap'], 0);
          expect(migrated['unsupported_gross'], 50000);
          expect((await finance.settlementReviews(original)).single, legacy);
          final reverse = FinanceSettlementRequest.reverse(
            id: correctionId(),
            original: followup,
            evidence: 'Correct the later deposit',
          );
          await finance.prepareSettlement(reverse, generation: generation);
          await finance.submitSettlement(
            reverse.id,
            generation: generation,
            proof: await manualProof(app),
          );
          await finance.finishSettlement(
            reverse.id,
            generation: generation,
            discard: false,
          );
          expect(
            (await finance.settlementDifferences()).amount,
            BigInt.from(30000),
          );
          expect(
            (await finance.settlementDifferences()).unsupportedAmount,
            BigInt.from(50000),
          );
          expect((await finance.summary()).balance[bank], financeMicros(70000));
          final observed = await finance.saveReconciliation(
            correctionId(),
            await finance.previewReconciliation(bank, at),
            actual: 70120,
            proof: await manualProof(app),
          );
          await finance.saveSettlementFlags(
            0,
            expected: 127,
            generation: generation,
            proof: await manualProof(app),
          );
          Future<String> evidence(int value, {int? instant}) async =>
              finance.recordStatementEvidence(
                id: correctionId(),
                account: bank,
                at: instant ?? at,
                amount: value,
                reference: 'Synthetic evidence $value',
                note: 'Existing difference',
                observation: observed,
                generation: generation,
                proof: await manualProof(app),
              );
          await expectLater(evidence(121), throwsA(isA<AppError>()));
          await expectLater(evidence(-1), throwsA(isA<AppError>()));
          await expectLater(
            evidence(100, instant: at - 1),
            throwsA(isA<AppError>()),
          );
          final linked = await evidence(100);
          await expectLater(evidence(21), throwsA(isA<AppError>()));
          await evidence(20);
          final baseline = (await finance.summary()).balance;
          await finance.matchStatement(
            id: correctionId(),
            evidence: linked,
            entry: 'settlement:$original',
            amount: 100,
            reason: 'Existing supported movement',
            generation: generation,
            proof: await manualProof(app),
          );
          expect((await finance.summary()).balance, baseline);
          await current.read(FinanceValidation.validate);
          await current.read(DatabaseValidation.integrity);
          debugPrint(
            'M5152_REVIEW_RESULT ${jsonEncode({'schema': Schema.version, 'legacyReviewRetained': true, 'supportedResidual': 30000, 'unsupportedGross': 50000, 'restrictedStatementEvidence': true, 'historicalCutoff': true, 'integrity': true})}',
          );
        } finally {
          await current.close();
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
