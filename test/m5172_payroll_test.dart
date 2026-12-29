import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_restore_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const ids = IdGenerator();
  Matcher error(String key) =>
      throwsA(isA<AppError>().having((e) => e.message, 'code', key));

  test(
    'P02 single explicit formula per component with integer source units',
    () {
      const units = PayrollUnits(
        dayThousandths: 1500,
        milliseconds: 5400000,
        shifts: 2,
      );
      final lines = [
        for (final (basis, rate, manual) in [
          (PayrollBasis.fixed, 10000, null),
          (PayrollBasis.days, 20000, null),
          (PayrollBasis.hours, 30000, null),
          (PayrollBasis.shifts, 40000, null),
          (PayrollBasis.basePercent, 250, null),
          (PayrollBasis.salesPercent, 500, 400000),
          (PayrollBasis.manual, 0, 15000),
        ])
          PayrollComponent(
            'Synthetic component',
            PayrollLineKind.income,
            basis,
            rate,
            recurring: false,
          ).calculate(units, 100000, manual, 'Synthetic basis'),
      ];
      expect(lines.map((line) => line.amount), [
        10000,
        30000,
        45000,
        80000,
        2500,
        20000,
        15000,
      ]);
      expect(PayrollTotals(lines).net, 202500);
    },
  );

  test('P03 P10 exact currency arithmetic and inclusive leap periods', () {
    expect(payrollMultiply(1, 1, 2), 1);
    expect(payrollMultiply(payrollLimit, 3000000000, 3000000000), payrollLimit);
    expect(() => payrollMultiply(payrollLimit, 2, 1), throwsA(isA<AppError>()));
    expect(
      PayrollPeriod(
        first: CalendarDate('2028-02-01'),
        last: CalendarDate('2028-02-29'),
        frequency: PayrollFrequency.monthly,
        source: PayrollSource.manual,
      ).days,
      29,
    );
    expect(
      PayrollPeriod(
        first: CalendarDate('2027-12-27'),
        last: CalendarDate('2028-01-09'),
        frequency: PayrollFrequency.fortnightly,
        source: PayrollSource.manual,
      ).days,
      14,
    );
    expect(
      () => PayrollPeriod(
        first: CalendarDate('2028-02-02'),
        last: CalendarDate('2028-02-29'),
        frequency: PayrollFrequency.monthly,
        source: PayrollSource.manual,
      ),
      throwsA(isA<AppError>()),
    );
  });

  test(
    'P02 P08 P11–P19 P24 P25 P29 exact payroll, advances, settlement and staged integrity',
    () async {
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final app = AppServices(
        db,
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 31, 13)),
      );
      await app.management.configure('Synthetic Payroll Store', '0001', '0001');
      await app.management.unlock('0001');
      final payroll = app.payroll;
      expect(await payroll.enabled(), false);
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      expect(await payroll.enabled(), true);
      final policy = await app.settings.storeProfile();
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          changes: policy.values.copyWith(attendanceFlags: 0),
        ),
      );
      final employee = await app.employees.create(
        ids.next(),
        const EmployeeInput(
          name: 'Synthetic Worker',
          job: 'Stock',
          startsOn: '2026-12-01',
        ),
      );
      final day = CalendarDate('2026-12-01');
      final period = await payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: day,
          last: CalendarDate('2026-12-31'),
          frequency: PayrollFrequency.monthly,
          source: PayrollSource.manual,
        ),
      );
      await payroll.saveRate(
        employee.id,
        employee.period,
        day,
        const PayrollRate(
          PayrollRateBasis.monthly,
          3000000,
          PayrollProration.review,
        ),
        'Synthetic contract',
        expectedRevision: 0,
      );
      final finance = await db.read(
        (sql) => sql.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND (name LIKE 'finance_%' OR name LIKE 'cash_drawer_%' OR name LIKE 'investor_%') ORDER BY name",
        ),
      );
      Future<String> financeFacts() => db.read(
        (sql) async => jsonEncode([
          for (final name in finance) await sql.query(name['name'] as String),
        ]),
      );
      var financeBefore = await financeFacts();
      expect((await app.finance.manualPolicy()).flags, isPositive);
      final components = <PayrollComponentInput>[];
      for (final (label, kind, amount) in [
        ('Meals', PayrollLineKind.income, 300000),
        ('Manual overtime', PayrollLineKind.income, 200000),
        ('Bonus', PayrollLineKind.income, 150000),
        ('Correction', PayrollLineKind.deduction, 100000),
      ]) {
        final id = await payroll.saveComponent(
          PayrollComponent(
            label,
            kind,
            PayrollBasis.manual,
            0,
            recurring: false,
          ),
          'Synthetic component',
        );
        components.add((id: id, amount: amount, reason: 'Synthetic source'));
      }
      final advance = await payroll.recordAdvance(
        ids.next().value,
        employee.id,
        day,
        1000000,
        kind: PayrollAdvanceKind.advance,
        method: PayrollMethod.cash,
        reason: 'Synthetic advance',
        installment: 250000,
      );
      final input = PayrollInput(
        components: components,
        advances: [(id: advance, amount: 250000)],
      );
      final slipId = ids.next().value;
      Future<PayrollSlip> draft(int revision) => payroll.saveDraft(
        slipId,
        period,
        employee.id,
        employee.period,
        input,
        operation: ids.next().value,
        expectedRevision: revision,
      );
      final initial = await draft(0);
      expect(
        (initial.totals.gross, initial.totals.deductions, initial.totals.net),
        (3650000, 350000, 3300000),
      );
      expect((await payroll.advances()).single['allocated'], 0);
      final refreshed = await draft(initial.revision);
      expect((await payroll.advances()).single['allocated'], 0);
      await expectLater(
        app.settings.previewStoreProfile(template: StoreProfileTemplate.simple),
        error('payrollUnresolved'),
      );
      final op = ids.next().value;
      await app.management.reauthenticate('0001', 'payroll');
      final claim = app.management.claimFresh('payroll');
      final finalized = await payroll.finalize(
        slipId,
        refreshed.revision,
        op,
        claim,
      );
      expect(
        (await payroll.finalize(
          slipId,
          refreshed.revision,
          op,
          claim,
        )).revision,
        finalized.revision,
      );
      expect((await payroll.advances()).single['allocated'], 250000);
      expect(finalized.paymentState, PayrollPaymentState.unpaid);
      final date = CalendarDate('2026-12-31');
      final payment = ids.next().value;
      final partial = await payroll.pay(
        slipId,
        finalized.revision,
        payment,
        date,
        1500000,
        method: PayrollMethod.cash,
      );
      expect(
        (partial.paid, partial.outstanding, partial.paymentState),
        (1500000, 1800000, PayrollPaymentState.partial),
      );
      expect(
        (await payroll.pay(
          slipId,
          finalized.revision,
          payment,
          date,
          1500000,
          method: PayrollMethod.cash,
        )).paid,
        1500000,
      );
      final paymentCorrection = ids.next().value;
      final removed = await payroll.reversePayment(
        slipId,
        finalized.revision,
        payment,
        paymentCorrection,
        'Synthetic duplicate entry corrected',
        claim,
      );
      expect(removed.paid, 0);
      expect(
        (await payroll.reversePayment(
          slipId,
          finalized.revision,
          payment,
          paymentCorrection,
          'Synthetic duplicate entry corrected',
          claim,
        )).paid,
        0,
      );
      await payroll.pay(
        slipId,
        finalized.revision,
        ids.next().value,
        date,
        1500000,
        method: PayrollMethod.cash,
      );
      await expectLater(
        payroll.pay(
          slipId,
          finalized.revision,
          ids.next().value,
          date,
          1800001,
          method: PayrollMethod.cash,
        ),
        error('payrollPaymentExceeded'),
      );
      expect(await financeFacts(), financeBefore);
      final financePolicy = await app.finance.manualPolicy();
      await app.management.reauthenticate('0001', financePurpose);
      final financeProof = app.management.claimFresh(financePurpose);
      try {
        await app.finance.saveManualPolicy(
          generation: db.generation,
          expected: financePolicy,
          flags: 0,
          cashierFlags: 0,
          proof: financeProof,
        );
      } finally {
        app.management.releaseClaim(financeProof);
      }
      expect((await app.finance.manualPolicy()).flags, 0);
      financeBefore = await financeFacts();
      final race = await Future.wait(
        List.generate(2, (_) async {
          try {
            await payroll.pay(
              slipId,
              finalized.revision,
              ids.next().value,
              date,
              1800000,
              method: PayrollMethod.transfer,
            );
            return true;
          } on AppError catch (e) {
            expect(e.message, 'payrollPaymentExceeded');
            return false;
          }
        }),
      );
      expect(race.where((success) => success), hasLength(1));
      expect(
        (await payroll.detail(slipId)).paymentState,
        PayrollPaymentState.paid,
      );
      final adjusted = await payroll.adjust(
        slipId,
        finalized.revision,
        ids.next().value,
        kind: PayrollLineKind.deduction,
        amount: 25000,
        label: 'Synthetic adjustment',
        reason: 'Synthetic correction after payment',
        proof: claim,
      );
      expect(
        (adjusted.paid, adjusted.outstanding, adjusted.paymentState),
        (3300000, -25000, PayrollPaymentState.overpaid),
      );
      expect(
        (await payroll.detail(slipId, revision: finalized.revision)).totals.net,
        3300000,
      );
      expect(await financeFacts(), financeBefore);
      expect(await db.read((sql) => sql.query('attendance_sessions')), isEmpty);
      await db.read(PayrollRestoreValidation.validate);
      for (final (table, sql) in [
        (
          'payroll_events',
          "UPDATE payroll_events SET amount=9000000000000 WHERE kind='payment'",
        ),
        (
          'payroll_advances',
          'UPDATE payroll_advances SET amount=1,installment=0',
        ),
      ]) {
        await expectLater(
          db.transaction((dbTxn) async {
            await dbTxn.execute('DROP TRIGGER ${table}_immutable_update');
            await dbTxn.execute(sql);
            expect(
              (await dbTxn.rawQuery('PRAGMA quick_check')).single.values.single,
              'ok',
            );
            expect(await dbTxn.rawQuery('PRAGMA foreign_key_check'), isEmpty);
            await PayrollRestoreValidation.validate(dbTxn);
          }),
          throwsA(isA<FormatException>()),
        );
      }
      await expectLater(
        db.transaction((sql) async {
          // Retain FK, positive amounts, revision and row totals while forging the basis.
          await sql.execute('DROP TRIGGER payroll_slips_immutable_update');
          final row = (await sql.query(
            'payroll_slips',
            where: 'id=? AND revision=?',
            whereArgs: [slipId, finalized.revision],
          )).single;
          final snapshot = payrollJson(row['snapshot']);
          (snapshot['lines'] as List).first['denominator'] = 2;
          await sql.update(
            'payroll_slips',
            {'snapshot': jsonEncode(snapshot)},
            where: 'id=? AND revision=?',
            whereArgs: [slipId, finalized.revision],
          );
          expect(
            (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
          await PayrollRestoreValidation.validate(sql);
        }),
        throwsA(isA<FormatException>()),
      );
      await db.read(PayrollRestoreValidation.validate);
      final priorGrant = payroll.grant;
      app.management.lock();
      await expectLater(
        payroll.detail(slipId),
        error('managementSessionLockedEnterPinAgain'),
      );
      await app.management.unlock('0001');
      await expectLater(payroll.recheck(priorGrant), error('payrollChanged'));
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
