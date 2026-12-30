import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/payroll_finance_schema.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  String id() => const IdGenerator().next().value;

  test(
    'M5173 P03–P06 canonical accrual, payment and allocation correction',
    () async {
      var now = DateTime.utc(2026, 12, 1, 6);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic Payroll Finance',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      final worker = await app.employees.create(
        EntityId(id()),
        const EmployeeInput(name: 'Synthetic payee', startsOn: '2026-12-01'),
      );
      await app.finance.saveAccount(
        generation: app.database.generation,
        name: 'Synthetic bank',
        kind: 'bank',
      );
      final opening = await app.finance.previewOpening();
      final account = opening.accounts.singleWhere(
        (row) => row['name'] == 'Synthetic bank',
      );
      await app.management.reauthenticate('0001', financePurpose);
      await app.finance.activate(opening, {
        for (final row in opening.accounts)
          row['id'] as String: row['id'] == account['id'] ? 10000000 : 0,
      }, proof: app.management.claimFresh(financePurpose));
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      final payroll = app.payroll;
      await payroll.confirmPayrollCutover(
        await payroll.previewPayrollCutover(),
        id(),
        'Synthetic owner-reviewed opening',
        proof,
      );
      final funds = (
        account: account['id'] as String,
        revision: account['revision'] as int,
        session: null,
        pieces: null,
      );
      final advance = await payroll.recordAdvance(
        id(),
        worker.id,
        CalendarDate('2026-12-01'),
        1000000,
        kind: PayrollAdvanceKind.advance,
        method: PayrollMethod.transfer,
        reason: 'Synthetic advance',
        funds: funds,
        proof: proof,
      );
      final day = CalendarDate('2026-12-31');
      await payroll.saveRate(
        worker.id,
        worker.period,
        day,
        const PayrollRate(
          PayrollRateBasis.daily,
          3650000,
          PayrollProration.review,
        ),
        'Daily rate',
        expectedRevision: 0,
      );
      final component = await payroll.saveComponent(
        const PayrollComponent(
          'Third-party deduction',
          PayrollLineKind.deduction,
          PayrollBasis.fixed,
          100000,
          recurring: false,
        ),
        'Synthetic separate liability',
        effectiveDay: day,
      );
      final period = await payroll.createPeriod(
        id(),
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      now = DateTime.utc(2026, 12, 31, 11);
      final draft = await payroll.saveDraft(
        id(),
        period,
        worker.id,
        worker.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: day,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Worked',
            ),
          ],
          components: [
            (id: component, amount: null, reason: 'Third-party deduction'),
          ],
          advances: [(id: advance, amount: 250000)],
        ),
        operation: id(),
        expectedRevision: 0,
      );
      Future<Map<String, int>> balances([int? before]) => app.database.read(
        (db) async => {
          for (final row in await db.rawQuery(
            '''SELECT l.account_key,sum(l.minor) AS minor
        FROM finance_journal_entries e JOIN finance_journal_lines l ON l.entry_id=e.id
        WHERE e.id LIKE 'payroll:%' ${before == null ? '' : 'AND e.source_at<?'} GROUP BY l.account_key''',
            [?before],
          ))
            row['account_key'] as String: row['minor'] as int,
        },
      );
      expect(await balances(), {
        funds.account: -1000000,
        'employeeAdvanceReceivable': 1000000,
      });
      final finalizeOperation = id();
      await expectLater(
        payroll.finalize(draft.id, draft.revision, finalizeOperation, proof),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'payrollFinanceMappingRequired',
          ),
        ),
      );
      expect((await payroll.detail(draft.id)).state, PayrollState.draft);
      await payroll.classifyPayrollComponent(
        component,
        1,
        0,
        PayrollClassification.otherPayable,
        'Separate payable',
        proof,
      );
      const accrualFailure = 'm5173_inject_accrual_failure';
      await app.database.transaction(
        (db) => db.execute('''
        CREATE TRIGGER $accrualFailure BEFORE INSERT ON finance_payroll_posts
        WHEN NEW.kind='payrollAccrual'
        BEGIN SELECT RAISE(ABORT,'injected payroll journal failure'); END
      '''),
      );
      await expectLater(
        payroll.finalize(draft.id, draft.revision, finalizeOperation, proof),
        throwsA(isA<DatabaseException>()),
      );
      expect((await payroll.detail(draft.id)).state, PayrollState.draft);
      expect(await balances(), {
        funds.account: -1000000,
        'employeeAdvanceReceivable': 1000000,
      });
      await app.database.transaction(
        (db) => db.execute('DROP TRIGGER $accrualFailure'),
      );
      final finalizations = await Future.wait([
        for (var attempt = 0; attempt < 2; attempt++)
          payroll.finalize(draft.id, draft.revision, finalizeOperation, proof),
      ]);
      final slip = finalizations.first;
      expect(finalizations.last.revision, slip.revision);
      await payroll.classifyPayrollComponent(
        component,
        1,
        1,
        PayrollClassification.expenseOffset,
        'Synthetic change for future slips',
        proof,
      );
      final january = app.management.clock
          .dayStart(CalendarDate('2027-01-01'), opening.zone)
          .milliseconds;
      expect(await balances(january), {
        funds.account: -1000000,
        'employeeAdvanceReceivable': 750000,
        'operatingExpense': 3650000,
        'payrollPayable': -3300000,
        'payrollOtherPayable': -100000,
      });
      now = DateTime.utc(2027, 1, 5, 11);
      final paymentDay = CalendarDate('2027-01-05');
      final payment = id();
      const paymentFailure = 'm5173_inject_payment_failure';
      await app.database.transaction(
        (db) => db.execute('''
        CREATE TRIGGER $paymentFailure BEFORE INSERT ON finance_payroll_legs
        WHEN NEW.leg='funds'
        BEGIN SELECT RAISE(ABORT,'injected payroll journal failure'); END
      '''),
      );
      await expectLater(
        payroll.pay(
          slip.id,
          slip.revision,
          payment,
          paymentDay,
          1300000,
          method: PayrollMethod.transfer,
          funds: funds,
          proof: proof,
        ),
        throwsA(isA<DatabaseException>()),
      );
      expect((await payroll.detail(slip.id)).paid, 0);
      expect(
        (await payroll.events(slip.id)).any((e) => e['id'] == payment),
        isFalse,
      );
      await app.database.transaction(
        (db) => db.execute('DROP TRIGGER $paymentFailure'),
      );
      await payroll.pay(
        slip.id,
        slip.revision,
        payment,
        paymentDay,
        1300000,
        method: PayrollMethod.transfer,
        funds: funds,
        proof: proof,
      );
      await payroll.pay(
        slip.id,
        slip.revision,
        payment,
        paymentDay,
        1300000,
        method: PayrollMethod.transfer,
        funds: funds,
        proof: proof,
      );
      expect((await payroll.detail(slip.id)).outstanding, 2000000);
      final secondPayment = id();
      await payroll.pay(
        slip.id,
        slip.revision,
        secondPayment,
        paymentDay,
        2000000,
        method: PayrollMethod.transfer,
        funds: funds,
        proof: proof,
      );
      final correction = id();
      final revised = await payroll.correctAllocation(
        slip.id,
        slip.revision,
        correction,
        advanceId: advance,
        amount: 100000,
        reason: 'Synthetic corrected deduction',
        proof: proof,
      );
      expect(revised.totals.gross, 3650000);
      expect(revised.paid, 3300000);
      expect(revised.outstanding, 150000);
      expect(await balances(), {
        funds.account: -4300000,
        'employeeAdvanceReceivable': 900000,
        'operatingExpense': 3650000,
        'payrollPayable': -150000,
        'payrollOtherPayable': -100000,
      });
      final month = (first: CalendarDate('2026-12-01'), last: day);
      final januaryPeriod = (
        first: CalendarDate('2027-01-01'),
        last: paymentDay,
      );
      final decemberReport = await app.finance.businessReport(
        BusinessReport.profit,
        month,
      );
      final januaryReport = await app.finance.businessReport(
        BusinessReport.profit,
        januaryPeriod,
      );
      expect(
        decemberReport.rows
            .singleWhere((row) => row.metric == BusinessMetric.expense)
            .micros,
        BigInt.from(3650000) * BigInt.from(1000000),
      );
      expect(
        januaryReport.rows
            .singleWhere((row) => row.metric == BusinessMetric.expense)
            .micros,
        BigInt.zero,
      );
      final obligations = await app.finance.businessReport(
        BusinessReport.obligations,
        januaryPeriod,
      );
      expect(
        obligations.rows
            .singleWhere((row) => row.metric == BusinessMetric.payrollPayable)
            .micros,
        BigInt.from(150000) * BigInt.from(1000000),
      );
      final december = await payroll.employeeAnalytics(month.first, month.last);
      final januaryAnalytics = await payroll.employeeAnalytics(
        januaryPeriod.first,
        januaryPeriod.last,
      );
      expect(
        (december.gross, december.unpaid, december.paid),
        (BigInt.from(3650000), BigInt.from(3300000), BigInt.zero),
      );
      expect(
        (
          januaryAnalytics.recordedLabor,
          januaryAnalytics.unpaid,
          januaryAnalytics.paid,
        ),
        (BigInt.zero, BigInt.from(150000), BigInt.from(3300000)),
      );
      expect(januaryAnalytics.workMilliseconds, isNull);
      await app.database.read((db) async {
        final sql = (await db.rawQuery(
          'SELECT sql FROM sqlite_master',
        )).map((row) => row['sql']).toSet();
        final expected = <String, String>{};
        for (final statement in [
          ...payrollFinanceMigration,
          ...payrollReconciliationMigration,
        ]) {
          if (!statement.startsWith('CREATE ')) continue;
          final identity = statement
              .replaceFirst('CREATE UNIQUE INDEX ', 'CREATE INDEX ')
              .split(RegExp(r'[\s(]+'))[2];
          expected[identity] = statement;
        }
        for (final statement in expected.values) {
          expect(
            sql.contains(statement),
            isTrue,
            reason: statement.split('\n').first,
          );
        }
        await FinanceValidation.validate(db);
      });
      await expectLater(
        app.database.transaction((db) async {
          const guard = 'finance_payroll_legs_no_update';
          final trigger =
              (await db.query(
                    'sqlite_master',
                    columns: ['sql'],
                    where: 'name=?',
                    whereArgs: [guard],
                  )).single['sql']
                  as String;
          await db.execute('DROP TRIGGER $guard');
          await db.update(
            'finance_payroll_legs',
            {'account_key': 'payrollOtherPayable'},
            where: 'post_id=? AND leg=?',
            whereArgs: [correction, 'salary'],
          );
          await db.execute(trigger);
          final schema = await db.rawQuery('PRAGMA quick_check');
          expect(schema.single.values.single, 'ok');
          await FinanceValidation.validate(db);
        }),
        throwsA(isA<FormatException>()),
      );
      final overpaid = await payroll.adjust(
        revised.id,
        revised.revision,
        id(),
        kind: PayrollLineKind.deduction,
        amount: 200000,
        label: 'Synthetic correction withholding',
        reason: 'Separate liability reviewed',
        proof: proof,
        classification: PayrollClassification.otherPayable,
      );
      expect(overpaid.paid, 3300000);
      expect(overpaid.outstanding, -50000);
      expect((await balances())['payrollOverpaid'], 50000);
      expect((await balances())['payrollPayable'], 0);
      final oldSlip = await payroll.detail(slip.id, revision: slip.revision);
      expect(oldSlip.totals.net, 3300000);
      await app.database.read(FinanceValidation.validate);
      for (final original in [payment, secondPayment]) {
        await payroll.reversePayment(
          slip.id,
          overpaid.revision,
          original,
          id(),
          'Synthetic returned payment',
          proof,
          funds: funds,
        );
      }
      expect((await payroll.detail(slip.id)).paid, 0);
      expect((await balances())[funds.account], -1000000);
      await payroll.reverse(
        slip.id,
        overpaid.revision,
        id(),
        'Synthetic slip reversal',
        proof,
      );
      expect(await balances(), {
        funds.account: -1000000,
        'employeeAdvanceReceivable': 1000000,
        'operatingExpense': 0,
        'payrollPayable': 0,
        'payrollOtherPayable': 0,
        'payrollOverpaid': 0,
      });
      await app.database.read(FinanceValidation.validate);
    },
  );
}
