import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5131_settings_ui_fixture.dart';
import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5152_fee_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_SETTLEMENT_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated settlement overview fixture required');
  }
  testWidgets('settlement summary, real destinations and directional focus', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 1000);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final (app, timings) = (await tester.runAsync(() async {
      await _reviewUnsupportedLegacyClaim(run);
      await _verifyCurrentFees(run);
      final root = await Directory(
        '${await databaseFactory.getDatabasesPath()}/m5152-ui-$run',
      ).create();
      final path = '${root.path}/source.db';
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          path,
          keyName: 'm5152-ui-$run',
          platform: platform,
        ),
      );
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 22, 12),
        elapsedMilliseconds: () => 0,
      );
      final app = AppServices(db, clock: clock, backupPlatform: platform);
      final finance = app.finance;
      await app.management.configure(
        'Synthetic overview',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final pending = await correctionAccount(
        app,
        'Fixture provider',
        'pending',
      );
      final bank = await correctionAccount(app, 'Default destination', 'bank');
      final wallet = await correctionAccount(app, 'Actual wallet', 'wallet');
      await correctionActivate(app, {pending: 1000000, bank: 0, wallet: 7000});
      await finance.saveSettlementProvider(
        pending,
        bank,
        revision: 0,
        generation: db.generation,
        proof: await manualProof(app),
      );
      final lot = (await finance.pendingReceipts(pending)).rows.single;
      final at = clock.milliseconds;
      final payout = FinanceSettlementRequest(
        id: correctionId(),
        provider: pending,
        revision: 1,
        destination: wallet,
        at: at,
        zone: 'Asia/Jakarta',
        declared: 1000000,
        net: 990000,
        mdr: 7000,
        evidence: 'Synthetic wallet statement',
        reference: 'Provider payout and charge',
        allocations: [
          (
            entry: lot['entry_id'] as String,
            leg: lot['leg'] as String,
            amount: 997000,
            remaining: 1000000,
          ),
        ],
      );
      await enableManual(app);
      await finance.saveSettlementFlags(
        FinanceSettlementCapability.matching.bit,
        expected: 0,
        generation: db.generation,
        proof: await manualProof(app),
      );
      final expense = manualInput(
        ManualFinanceKind.expense,
        wallet,
        amount: 7000,
      );
      await finance.postManual(expense, generation: db.generation);
      final charge = correctionId(), match = correctionId();
      await finance.recordStatementEvidence(
        id: charge,
        account: wallet,
        at: at,
        amount: -7000,
        reference: 'Provider payout and charge',
        note: 'Manual fee recorded before payout',
        generation: db.generation,
        proof: await manualProof(app),
      );
      await finance.matchStatement(
        id: match,
        evidence: charge,
        entry: 'manual:${expense.operation}',
        amount: 7000,
        reason: 'Same provider charge',
        generation: db.generation,
        proof: await manualProof(app),
      );
      await finance.prepareSettlement(payout, generation: db.generation);
      await expectLater(
        finance.submitSettlement(
          payout.id,
          generation: db.generation,
          proof: await manualProof(app),
        ),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'financePayoutPriorMatched',
          ),
        ),
      );
      await finance.reopenStatementMatch(
        match,
        reason: 'Correct the duplicate fee',
        generation: db.generation,
        proof: await manualProof(app),
      );
      final reversal = ManualFinanceAttempt.reverse(
        correctionId(),
        expense.operation,
        'Correct the fee in payout',
      );
      await finance.prepareManualAttempt(reversal, generation: db.generation);
      await finance.submitManualAttempt(
        reversal.id,
        generation: db.generation,
        proof: await manualProof(app),
      );
      await finance.finishManualAttempt(reversal.id, generation: db.generation);
      await finance.postManual(
        manualInput(ManualFinanceKind.expense, wallet, amount: 7000),
        generation: db.generation,
      );
      await finance.submitSettlement(
        payout.id,
        generation: db.generation,
        proof: await manualProof(app),
      );
      await finance.finishSettlement(
        payout.id,
        generation: db.generation,
        discard: false,
      );
      expect(
        (await finance.summary()).balance['providerCost'],
        financeMicros(7000),
      );
      FinanceSettlementRequest overlapRequest() => FinanceSettlementRequest(
        id: correctionId(),
        provider: pending,
        revision: 1,
        destination: wallet,
        at: at,
        zone: 'Asia/Jakarta',
        declared: 3000,
        net: 1000,
        mdr: 0,
        evidence: 'Duplicate claim against the same remaining lot',
        allocations: [
          (
            entry: lot['entry_id'] as String,
            leg: lot['leg'] as String,
            amount: 1000,
            remaining: 3000,
          ),
        ],
      );
      final overlap = overlapRequest();
      await finance.prepareSettlement(overlap, generation: db.generation);
      await expectLater(
        finance.submitSettlement(
          overlap.id,
          generation: db.generation,
          proof: await manualProof(app),
        ),
        throwsA(
          isA<DatabaseException>().having(
            (error) => error.toString(),
            'guard',
            contains('finance_settlement_invalid'),
          ),
        ),
      );
      await finance.finishSettlement(
        overlap.id,
        generation: db.generation,
        discard: true,
      );
      await db.read(FinanceValidation.validate);
      final evidence = correctionId();
      await finance.recordStatementEvidence(
        id: evidence,
        account: wallet,
        at: at,
        amount: 990000,
        reference: 'Fixture deposit',
        note: 'Statement only',
        generation: db.generation,
        proof: await manualProof(app),
      );
      final timer = Stopwatch()..start();
      final differences = await finance.settlementDifferences();
      final summaryMicros = timer.elapsedMicroseconds;
      expect(differences, (
        count: 1,
        amount: BigInt.from(3000),
        unsupported: 0,
        unsupportedAmount: BigInt.zero,
      ));
      expect(
        await finance.settlementDifferences(provider: pending),
        differences,
      );
      timer.reset();
      expect(
        (await finance.settlementHistory(pending)).single['destination_name'],
        'Actual wallet',
      );
      final historyMicros = timer.elapsedMicroseconds;
      timer.reset();
      final candidates = await finance.statementCandidates(
        evidence,
        from: at,
        through: at,
      );
      expect(
        candidates.map((row) => row['id']),
        contains('settlement:${payout.id}'),
      );
      final matchingMicros = timer.elapsedMicroseconds;
      timer.stop();
      final targetPath = '${root.path}/recipient.db';
      final recipientDb = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: targetPath,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          targetPath,
          keyName: 'm5152-ui-target-$run',
          platform: platform,
        ),
      );
      final recipient = AppServices(
        recipientDb,
        clock: clock,
        backupPlatform: platform,
      );
      await recipient.management.configure(
        'Synthetic recipient',
        correctionPin,
        correctionPin,
      );
      await recipient.management.unlock(correctionPin);
      await app.backups.selectMode(BackupMode.simple, acknowledged: true);
      final archive = await app.backups.create();
      final inspection = await recipient.backups.inspect(archive.file, '');
      await recipient.management.reauthenticate(correctionPin, 'restore');
      try {
        await recipient.backups.restore(
          inspection,
          confirmReplaceAndDrafts: true,
        );
      } finally {
        await inspection.dispose();
      }
      await recipient.management.unlock(correctionPin);
      expect(await recipient.finance.settlementDifferences(), differences);
      await recipientDb.read(DatabaseValidation.integrity);
      final baseline = await recipientDb.read(DatabaseValidation.fingerprint);

      // Build a balanced overlapping claim in the isolated donor and restore
      // the guard before backing it up. The recipient must never promote it.
      final corrupt = overlapRequest();
      final guard = await db.transaction((sql) async {
        final source =
            (await sql.rawQuery(
                  "SELECT sql FROM sqlite_master WHERE name='finance_settlement_guard'",
                )).single['sql']
                as String;
        await sql.execute('DROP TRIGGER finance_settlement_guard');
        return source;
      });
      try {
        await finance.prepareSettlement(corrupt, generation: db.generation);
        await finance.submitSettlement(
          corrupt.id,
          generation: db.generation,
          proof: await manualProof(app),
        );
      } finally {
        await db.transaction((sql) => sql.execute(guard));
      }
      final damaged = await app.backups.create();
      await expectLater(
        recipient.backups.inspect(damaged.file, ''),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            'backupFinanceInvalid',
          ),
        ),
      );
      expect(await recipientDb.read(DatabaseValidation.fingerprint), baseline);
      await db.close();
      return (
        recipient,
        {
          'summaryMicros': summaryMicros,
          'historyMicros': historyMicros,
          'matchingMicros': matchingMicros,
        },
      );
    }))!;
    try {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(app.management),
            ),
          ],
          child: MaterialApp(
            navigatorKey: navigator,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const FinanceScreen(),
          ),
        ),
      );
      final difference = find.text('Outstanding difference');
      Future<void> visible(Finder finder, String label) async {
        await waitSettings(tester, () => finder.evaluate().isNotEmpty, label);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(), findsOneWidget);
      }

      await visible(difference, 'finance overview');
      expect(find.textContaining('3,000'), findsWidgets);
      await tester.tap(difference.hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      await visible(difference, 'payout overview');
      await visible(find.text('Fixture provider'), 'provider row');
      await tester.tap(find.text('Fixture provider').hitTestable());
      await tester.pump(const Duration(milliseconds: 400));
      await visible(
        find.textContaining('Actual wallet'),
        'actual payout destination in history',
      );
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const FinanceScreen(section: FinanceSection.reconciliation),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await visible(difference, 'reconciliation overview');
      final followingTile = find.widgetWithText(
        ListTile,
        'Payout and reconciliation settings',
      );
      await visible(followingTile, 'reconciliation settings');
      final focus = tester
          .widgetList<Focus>(
            find.descendant(of: followingTile, matching: find.byType(Focus)),
          )
          .single;
      final focusContext = tester.element(find.byWidget(focus.child));
      Focus.of(focusContext).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(
        LogicalKeyboardKey.arrowUp,
        physicalKey: PhysicalKeyboardKey.arrowUp,
      );
      await tester.pump();
      await tester.sendKeyEvent(
        LogicalKeyboardKey.select,
        physicalKey: PhysicalKeyboardKey.select,
      );
      await tester.pump(const Duration(milliseconds: 400));
      await visible(
        find.text('Payouts'),
        'directional selection opens payouts',
      );
      expect(tester.takeException(), isNull);
      debugPrint(
        'M5152_OVERVIEW_RESULT ${jsonEncode({'summaryRoutes': 3, 'openGap': 3000, 'directionalSelection': true, 'actualDestination': true, 'unsupportedLegacyReview': true, 'matchedFeeProtected': true, 'overlappingClaimRejected': true, 'overlapArchiveRejected': true, 'recipientPreserved': true, 'feeZeroAndWithdrawal': true, ...timings})}',
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(app.database.close);
    }
  });
}

Future<void> _verifyCurrentFees(String run) async {
  final path = '${await databaseFactory.getDatabasesPath()}/m5152-fees-$run.db';
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
  final db = DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: path,
    gate: const AndroidDatabaseGate(),
    encryption: EncryptedDatabase(
      path,
      keyName: 'm5152-fees-$run',
      platform: platform,
    ),
  );
  try {
    await exerciseSettlementFees(
      AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 22, 12),
          elapsedMilliseconds: () => 0,
        ),
        backupPlatform: platform,
      ),
    );
  } finally {
    await db.close();
  }
}

Future<void> _reviewUnsupportedLegacyClaim(String run) async {
  final path =
      '${await databaseFactory.getDatabasesPath()}/m5152-review-$run.db';
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 22, 12),
    elapsedMilliseconds: () => 0,
  );
  DatabaseCoordinator open(int version) => DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: path,
    schemaVersion: version,
    gate: const AndroidDatabaseGate(),
    encryption: EncryptedDatabase(
      path,
      keyName: 'm5152-review-$run',
      platform: platform,
    ),
  );
  final old = open(77);
  final id = correctionId();
  try {
    final app = AppServices(old, clock: clock, backupPlatform: platform);
    await app.management.configure(
      'Synthetic legacy review',
      correctionPin,
      correctionPin,
    );
    await app.management.unlock(correctionPin);
    final bank = await correctionAccount(app, 'Legacy bank', 'bank');
    await correctionActivate(app, {bank: 0});
    final pending = correctionId();
    await app.finance.saveAccount(
      generation: old.generation,
      name: 'Legacy provider',
      kind: 'pending',
      opening: (operation: pending, minor: 100000),
      proof: await manualProof(app),
    );
    await app.finance.saveSettlementProvider(
      pending,
      bank,
      revision: 0,
      generation: old.generation,
      proof: await manualProof(app),
    );
    await app.finance.saveSettlementFlags(
      FinanceSettlementCapability.settlement.bit,
      expected: 0,
      generation: old.generation,
      proof: await manualProof(app),
    );
    final lot = (await app.finance.pendingReceipts(pending)).rows.single;
    await app.finance.prepareSettlement(
      FinanceSettlementRequest(
        id: id,
        provider: pending,
        revision: 1,
        destination: bank,
        at: clock.milliseconds,
        zone: 'Asia/Jakarta',
        declared: 1000000,
        net: 100000,
        mdr: 0,
        evidence: 'Legacy external gross',
        allocations: [
          (
            entry: lot['entry_id'] as String,
            leg: lot['leg'] as String,
            amount: 100000,
            remaining: 100000,
          ),
        ],
      ),
      generation: old.generation,
    );
    await app.finance.submitSettlement(
      id,
      generation: old.generation,
      proof: await manualProof(app),
    );
  } finally {
    await old.close();
  }
  final db = open(Schema.version);
  try {
    final app = AppServices(db, clock: clock, backupPlatform: platform);
    await app.management.unlock(correctionPin);
    final original = await app.finance.settlementDetail(id);
    expect(original['unsupported_gross'], 900000);
    expect(original['open_gap'], 0);
    final balance = (await app.finance.summary()).balance;
    final review = correctionId();
    Future<void> save({String? followup, int? amount}) async {
      await app.finance.reviewSettlementDifference(
        id: review,
        original: id,
        classification: 'entry',
        reason: 'Statement gross is unsupported by the selected lot',
        expectedGap: 0,
        followup: followup,
        amount: amount,
        generation: db.generation,
        proof: await manualProof(app),
      );
    }

    await expectLater(
      save(followup: correctionId(), amount: 1),
      throwsA(isA<AppError>()),
    );
    await save();
    await save();
    expect(
      (await app.finance.settlementReviews(id)).single['classification'],
      'entry',
    );
    expect(await app.finance.settlementDetail(id), original);
    expect((await app.finance.summary()).balance, balance);
    await db.read(FinanceValidation.validate);
  } finally {
    await db.close();
  }
}
