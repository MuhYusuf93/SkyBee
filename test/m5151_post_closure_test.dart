import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_recovery_schema.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5151_manual_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  late DatabaseCoordinator db;
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 22, 4),
    elapsedMilliseconds: () => 0,
  );
  DatabaseCoordinator open() => DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${root.path}/finance.db',
  );
  setUp(() async {
    root = await Directory.systemTemp.createTemp('m5151c_');
    db = open();
  });
  tearDown(() async {
    await db.close();
    await root.delete(recursive: true);
  });

  test(
    'correction preview applies original reversal and new funds with unknown and transfer accounts',
    () {
      const from = 'A', to = 'B', changed = 'C';
      final currency = CurrencyPolicy.forCode('IDR');
      final summary = FinanceSummary(
        currency,
        {},
        [
          {'id': from, 'opening_known': 1},
          {'id': to, 'opening_known': 1},
          {'id': changed, 'opening_known': 0},
        ],
        {
          from: financeMicros(750000),
          to: financeMicros(550000),
          changed: financeMicros(20000),
        },
        {},
        0,
        0,
      );
      final replacing = manualInput(
        ManualFinanceKind.expense,
        from,
        amount: 200000,
      );
      final preview = previewManualFinance(summary, replacing, [
        {'account_id': from, 'minor': -250000, 'residual': 0},
      ])[from]!;
      expect(preview.before.recorded + preview.change, financeMicros(800000));
      final transfer = manualInput(
        ManualFinanceKind.transfer,
        to,
        destination: changed,
        amount: 200000,
      );
      final effects = previewManualFinance(summary, transfer, [
        {'account_id': from, 'minor': -250000, 'residual': 0},
        {'account_id': to, 'minor': 250000, 'residual': 0},
      ]);
      expect(effects[from]?.change, financeMicros(250000));
      expect(effects[to]?.change, financeMicros(-450000));
      expect(effects[changed]?.change, financeMicros(200000));
      expect(effects[changed]?.before.known, isFalse);
      for (final kind in ManualFinanceKind.values.where(
        (kind) => kind != ManualFinanceKind.transfer,
      )) {
        final input = manualInput(kind, changed, amount: 100);
        final facts = previewManualFinance(summary, input, [
          {'account_id': from, 'minor': kind.direction * 150, 'residual': 0},
        ]);
        expect(facts[from]?.change, financeMicros(-kind.direction * 150));
        expect(facts[changed]?.change, financeMicros(kind.direction * 100));
      }
    },
  );

  test(
    'pending, failed and committed attempts survive reopen and recheck permission and generation',
    () async {
      Future<AppServices> reopened() async {
        await db.close();
        db = open();
        final app = AppServices(db, clock: clock);
        await app.management.unlock(correctionPin);
        return app;
      }

      var app = AppServices(db, clock: clock);
      await app.management.configure(
        'SYNTHETIC RECOVERY',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      final drawer = await correctionAccount(app, 'Drawer', 'drawer');
      await correctionMap(app, drawer);
      await correctionActivate(app, {drawer: 0});
      await enableManual(app, cashier: 3);
      final input = manualInput(
        ManualFinanceKind.income,
        drawer,
        amount: 17000,
      );
      final op = ManualFinanceAttempt.post(input, cashier: true);
      await app.finance.prepareManualAttempt(op, generation: db.generation);
      final distinct = ManualFinanceAttempt.post(
        manualInput(ManualFinanceKind.income, drawer, amount: 17000),
        cashier: true,
      );
      await expectLater(
        app.finance.prepareManualAttempt(distinct, generation: db.generation),
        throwsA(isA<AppError>()),
      );
      app = await reopened();
      expect((await app.finance.manualRecovery(cashier: true))?.id, op.id);
      await enableManual(app, cashier: 0);
      await expectLater(
        app.finance.submitManualAttempt(
          op.id,
          generation: db.generation,
          cashier: true,
        ),
        throwsA(isA<AppError>()),
      );
      await enableManual(app, cashier: 3);
      await db.transaction(
        (sql) => sql.execute(
          '''CREATE TRIGGER test_abort_manual BEFORE INSERT ON finance_manual_lines
      BEGIN SELECT RAISE(ABORT,'synthetic abort'); END''',
        ),
      );
      await expectLater(
        app.finance.submitManualAttempt(
          op.id,
          generation: db.generation,
          cashier: true,
        ),
        throwsA(anything),
      );
      expect(
        (await app.finance.manualRecovery(cashier: true))?.state,
        ManualFinanceAttemptState.failed,
      );
      expect(
        (await app.finance.journal(
          filter: const FinanceHistoryFilter(manual: true),
        )).entries,
        isEmpty,
      );
      await db.transaction(
        (sql) => sql.execute('DROP TRIGGER test_abort_manual'),
      );
      await app.finance.submitManualAttempt(
        op.id,
        generation: db.generation,
        cashier: true,
      );
      app = await reopened();
      expect(
        (await app.finance.manualRecovery(cashier: true))?.state,
        ManualFinanceAttemptState.committed,
      );
      await app.finance.submitManualAttempt(
        op.id,
        generation: db.generation,
        cashier: true,
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(17000),
      );
      await app.finance.finishManualAttempt(
        op.id,
        generation: db.generation,
        cashier: true,
      );
      await app.finance.prepareManualAttempt(
        distinct,
        generation: db.generation,
      );
      await app.finance.submitManualAttempt(
        distinct.id,
        generation: db.generation,
        cashier: true,
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(34000),
      );
      final pending = ManualFinanceAttempt.post(
        manualInput(ManualFinanceKind.expense, drawer),
      );
      await app.finance.prepareManualAttempt(
        pending,
        generation: db.generation,
      );
      final generation = db.generation;
      await db.maintenance((_) async {});
      await expectLater(
        app.finance.submitManualAttempt(pending.id, generation: generation),
        throwsA(anything),
      );
      await db.transaction(
        (sql) =>
            retireRestoredFinanceAttempts(sql, manualFinanceRecoveryVersion),
      );
      app = AppServices(db, clock: clock);
      await app.management.unlock(correctionPin);
      expect(await app.finance.manualRecovery(), isNull);
      expect(await app.finance.manualRecovery(cashier: true), isNull);
      await db.read(FinanceValidation.validate);
    },
  );
}
