import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart' show financeMicros;
import 'support/m5151_manual_fixture.dart' show manualProof;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'P08 P09 P19 drawer rollback and retry of a partially recorded batch',
    () async {
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final app = AppServices(
        database,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 31, 11),
          elapsedMilliseconds: () => 0,
        ),
      );
      await app.management.configure(
        'Synthetic payroll funds',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      final drawer = await correctionAccount(app, 'Synthetic drawer', 'drawer');
      final bank = await correctionAccount(app, 'Synthetic bank', 'bank');
      final wallet = await correctionAccount(app, 'Synthetic wallet', 'wallet');
      final unconfirmed = await correctionAccount(
        app,
        'Unconfirmed reserve',
        'reserve',
      );
      await correctionActivate(app, {
        drawer: 1000000,
        bank: 1000000,
        wallet: 200000,
        unconfirmed: null,
      });
      await correctionMap(app, drawer);
      final context = await app.cashDrawer.context();
      await app.management.reauthenticate(correctionPin, 'security');
      await app.cashDrawer.configure(
        CashDrawerMode.audit,
        context.storePolicy.revision,
      );
      final currency = CurrencyPolicy.forCode('IDR');
      await app.cashDrawer.open(
        operationKey: correctionId(),
        opening: CashPieces(currency, {10000: 100}),
        expected: await app.cashDrawer.context(),
        reason: '',
      );
      final session = (await app.cashDrawer.context()).session!.id.value;
      final payroll = app.payroll;
      await app.management.reauthenticate(correctionPin, 'payroll');
      final proof = app.management.claimFresh('payroll');
      await payroll.confirmPayrollCutover(
        await payroll.previewPayrollCutover(),
        correctionId(),
        'Reviewed balances',
        proof,
      );
      final day = CalendarDate('2026-12-31');
      final period = await payroll.createPeriod(
        correctionId(),
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      Future<PayrollSlip> slip(String name) async {
        final person = await app.employees.create(
          EntityId(correctionId()),
          EmployeeInput(name: name, startsOn: day.iso),
        );
        await payroll.saveRate(
          person.id,
          person.period,
          day,
          const PayrollRate(
            PayrollRateBasis.daily,
            100000,
            PayrollProration.review,
          ),
          'Synthetic rate',
          expectedRevision: 0,
        );
        final draft = await payroll.saveDraft(
          correctionId(),
          period,
          person.id,
          person.period,
          PayrollInput(
            unitsConfirmed: true,
            days: [
              (
                day: day,
                units: const PayrollUnits(dayThousandths: 1000),
                reason: 'Worked',
              ),
            ],
          ),
          operation: correctionId(),
          expectedRevision: 0,
        );
        return payroll.finalize(
          draft.id,
          draft.revision,
          correctionId(),
          proof,
        );
      }

      final cashSlip = await slip('Synthetic cash payee');
      final first = await slip('Synthetic bank payee A');
      final second = await slip('Synthetic bank payee B');
      final accounts = await payroll.payrollFundAccounts();
      int rev(String id) =>
          accounts.singleWhere((row) => row['id'] == id)['revision'] as int;
      final drawerFunds = (
        account: drawer,
        revision: rev(drawer),
        session: session,
        pieces: CashPieces(currency, {10000: 10}),
      );
      final cashPayment = correctionId();
      Future<PayrollSlip> recordCash(PayrollFunds funds) => payroll.pay(
        cashSlip.id,
        cashSlip.revision,
        cashPayment,
        day,
        100000,
        method: PayrollMethod.cash,
        funds: funds,
        proof: proof,
      );
      await expectLater(
        recordCash((
          account: drawer,
          revision: rev(drawer),
          session: correctionId(),
          pieces: drawerFunds.pieces,
        )),
        throwsA(isA<AppError>()),
      );
      const failure = 'm5173_drawer_seal_failure';
      await database.transaction(
        (db) => db.execute('''
      CREATE TRIGGER $failure BEFORE INSERT ON finance_payroll_posts
      WHEN NEW.id='$cashPayment' BEGIN SELECT RAISE(ABORT,'synthetic drawer posting failure'); END
    '''),
      );
      await expectLater(
        recordCash(drawerFunds),
        throwsA(isA<DatabaseException>()),
      );
      expect((await payroll.detail(cashSlip.id)).paid, 0);
      expect(
        await database.read((db) => db.query('cash_drawer_events')),
        isEmpty,
      );
      await database.transaction((db) => db.execute('DROP TRIGGER $failure'));
      await recordCash(drawerFunds);
      await recordCash(drawerFunds);
      expect(
        await database.read((db) => db.query('cash_drawer_events')),
        hasLength(1),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(900000),
      );
      expect(
        (await app.finance.journal(
          filter: const FinanceHistoryFilter(kind: 'drawer'),
        )).entries,
        isEmpty,
      );

      final batch = correctionId();
      final bankFunds = (
        account: bank,
        revision: rev(bank),
        session: null,
        pieces: null,
      );
      await payroll.preparePayrollPayments(
        period,
        batch,
        [
          for (final item in [first, second])
            (slip: item.id, revision: item.revision, amount: 100000),
        ],
        day,
        bankFunds,
        PayrollMethod.transfer,
        'Synthetic transfer',
        proof,
      );
      final failed = await database.read(
        (db) => db.query(
          'finance_payroll_batch_items',
          where: 'batch_id=? AND slip_id=?',
          whereArgs: [batch, second.id],
        ),
      );
      final failedOperation = failed.single['operation_id'];
      await database.transaction(
        (db) => db.execute('''
      CREATE TRIGGER $failure BEFORE INSERT ON finance_payroll_posts
      WHEN NEW.id='$failedOperation' BEGIN SELECT RAISE(ABORT,'synthetic payment failure'); END
    '''),
      );
      final partial = await payroll.recordPayrollPayments(batch, proof);
      expect(
        partial.singleWhere((item) => item.slip == first.id).error,
        isNull,
      );
      expect(
        partial.singleWhere((item) => item.slip == second.id).error,
        isNotNull,
      );
      expect((await payroll.detail(first.id)).paid, 100000);
      expect((await payroll.detail(second.id)).paid, 0);
      await database.transaction((db) => db.execute('DROP TRIGGER $failure'));
      final resumed = await payroll.recordPayrollPayments(batch, proof);
      expect(resumed.every((item) => item.error == null), isTrue);
      expect(
        (await app.finance.summary()).balance[bank],
        financeMicros(800000),
      );
      expect(
        await database.read((db) => db.query('cash_drawer_events')),
        hasLength(1),
      );
      expect(await payroll.payrollPayableSlips(period), isEmpty);
      final replacement = await slip('Synthetic replacement payee');
      final removed = correctionId();
      final item = (
        slip: replacement.id,
        revision: replacement.revision,
        amount: 100000,
      );
      await payroll.preparePayrollPayments(
        period,
        removed,
        [item],
        day,
        bankFunds,
        PayrollMethod.transfer,
        'Synthetic unmade transfer',
        proof,
      );
      await payroll.cancelRemainingPayrollPayments(
        removed,
        'Physical transfer was not made',
        proof,
      );
      expect(
        (await payroll.recordPayrollPayments(removed, proof)).single.error,
        'payrollFinanceBatchCancelled',
      );
      expect((await payroll.detail(replacement.id)).paid, 0);
      expect(
        (await payroll.payrollPayableSlips(period)).single.id,
        replacement.id,
      );
      final confirmed = correctionId();
      await payroll.preparePayrollPayments(
        period,
        confirmed,
        [item],
        day,
        bankFunds,
        PayrollMethod.transfer,
        'Synthetic replacement transfer',
        proof,
      );
      expect(
        (await payroll.recordPayrollPayments(confirmed, proof)).single.error,
        isNull,
      );
      expect(
        (await app.finance.summary()).balance[bank],
        financeMicros(700000),
      );
      final walletSlip = await slip('Synthetic wallet payee');
      final walletPayment = correctionId();
      Future<PayrollSlip> recordWallet(String account, int revision) =>
          payroll.pay(
            walletSlip.id,
            walletSlip.revision,
            walletPayment,
            day,
            100000,
            method: PayrollMethod.transfer,
            funds: (
              account: account,
              revision: revision,
              session: null,
              pieces: null,
            ),
            proof: proof,
          );
      await expectLater(
        recordWallet(unconfirmed, rev(unconfirmed)),
        throwsA(isA<AppError>()),
      );
      await expectLater(
        recordWallet(wallet, rev(wallet) + 1),
        throwsA(isA<AppError>()),
      );
      expect((await payroll.detail(walletSlip.id)).paid, 0);
      await recordWallet(wallet, rev(wallet));
      expect(
        (await app.finance.summary()).balance[wallet],
        financeMicros(100000),
      );
      expect(
        (await app.finance.summary()).balance[drawer],
        financeMicros(900000),
      );
      final finance = app.finance;
      await finance.saveSettlementFlags(
        127,
        expected: await finance.settlementFlags(),
        generation: database.generation,
        proof: await manualProof(app),
      );
      final comparison = await finance.previewReconciliation(
        wallet,
        app.management.clock.milliseconds,
      );
      expect(comparison.recorded, financeMicros(100000));
      final count = await database.read(
        (db) => db.query('finance_payroll_posts'),
      );
      await finance.saveReconciliation(
        correctionId(),
        comparison,
        actual: 100000,
        reference: 'Synthetic wallet statement',
        proof: await manualProof(app),
      );
      expect(
        await database.read((db) => db.query('finance_payroll_posts')),
        count,
      );
      expect((await finance.summary()).balance[wallet], financeMicros(100000));
      await database.read(FinanceValidation.validate);
    },
  );
}
