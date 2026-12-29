import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/money/money_codec.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_restore_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  String id() => const IdGenerator().next().value;
  late DateTime now;
  late Directory root;
  late AppServices app;
  AppServices open([int? schema]) => AppServices(
    DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${root.path}/synthetic.db',
      schemaVersion: schema ?? 90,
    ),
    clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
  );
  Future<void> owner() async {
    await app.management.configure('Synthetic refinement', '0001', '0001');
    await app.management.unlock('0001');
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
      ),
    );
  }

  setUp(() async {
    root = await Directory.systemTemp.createTemp('payroll-refinement-');
    now = DateTime.utc(2026, 12, 30, 11);
    app = open();
  });
  tearDown(() async {
    await app.database.close();
    await root.delete(recursive: true);
  });

  test(
    'PR01 PR02 PR11 V89 preserves its rows and detects a consistently omitted component after V90 migration',
    () async {
      await app.database.close();
      app = open(89);
      await owner();
      final fixture = await seedPayrollFixture(app);
      final before = await app.payroll.detail(fixture.slip);
      await app.database.close();
      app = open();
      await app.management.unlock('0001');
      expect(
        (await app.payroll.detail(fixture.slip)).snapshot,
        before.snapshot,
      );
      await app.database.read(PayrollRestoreValidation.validate);
      await expectLater(
        app.database.transaction((db) async {
          await db.execute('DROP TRIGGER payroll_slips_immutable_update');
          final drafts = await db.query(
            'payroll_slips',
            where: 'id=?',
            whereArgs: [fixture.draft],
          );
          for (final row in drafts) {
            final snapshot = payrollJson(row['snapshot']);
            final lines = (snapshot['lines'] as List)
                .cast<Map<String, Object?>>()
                .where(
                  (line) =>
                      !(line['source'] as String).startsWith('component:'),
                )
                .toList();
            final totals = PayrollTotals(lines.map(PayrollLine.fromJson));
            final values = {
              'gross': totals.gross,
              'deductions': totals.deductions,
              'net': totals.net,
            };
            await db.update(
              'payroll_slips',
              {
                ...values,
                'snapshot': jsonEncode({
                  ...snapshot,
                  ...values,
                  'lines': lines,
                  'components': [],
                }),
              },
              where: 'id=? AND revision=?',
              whereArgs: [fixture.draft, row['revision']],
            );
          }
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          await PayrollRestoreValidation.validate(db);
        }),
        throwsA(isA<FormatException>()),
      );
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test(
    'PR03 PR06 PR09 component dates, explicit units and concurrent batch resume',
    () async {
      await owner();
      final payroll = app.payroll;
      final worker = await app.employees.create(
        EntityId(id()),
        const EmployeeInput(name: 'Synthetic payee', startsOn: '2026-01-01'),
      );
      CalendarDate day(String date) => CalendarDate(date);
      const january = PayrollComponent(
        'Meal',
        PayrollLineKind.income,
        PayrollBasis.fixed,
        300000,
        recurring: true,
      );
      const february = PayrollComponent(
        'Meal',
        PayrollLineKind.income,
        PayrollBasis.fixed,
        350000,
        recurring: true,
      );
      final component = await payroll.saveComponent(
        january,
        'January terms',
        effectiveDay: day('2026-01-01'),
      );
      await payroll.saveComponent(
        february,
        'February terms',
        id: component,
        expectedRevision: 1,
        effectiveDay: day('2026-02-01'),
      );
      await payroll.saveRate(
        worker.id,
        1,
        day('2026-01-01'),
        const PayrollRate(
          PayrollRateBasis.daily,
          100000,
          PayrollProration.review,
        ),
        'Daily terms',
        expectedRevision: 0,
      );
      Future<String> period(String first, String last) => payroll.createPeriod(
        id(),
        PayrollPeriod(
          first: day(first),
          last: day(last),
          frequency: PayrollFrequency.custom,
          source: PayrollSource.manual,
        ),
      );
      final jan = await period('2026-01-01', '2026-01-31');
      final feb = await period('2026-02-01', '2026-02-28');
      final span = await period('2026-01-25', '2026-02-07');
      Future<PayrollSlip> draft(
        String cycle,
        String work, {
        bool confirmed = false,
        int? version,
      }) => payroll.saveDraft(
        id(),
        cycle,
        worker.id,
        1,
        PayrollInput(
          days: [
            (
              day: day(work),
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Synthetic hours',
            ),
          ],
          components: [(id: component, amount: null, reason: 'Meal')],
          unitsConfirmed: confirmed,
          componentRevisions: {component: ?version},
        ),
        operation: id(),
        expectedRevision: 0,
      );
      final janSlip = await draft(jan, '2026-01-01');
      expect(janSlip.review, contains('payrollConfirmUnitsReview'));
      expect(janSlip.totals.gross, 400000);
      final januaryReady = await draft(jan, '2026-01-01', confirmed: true);
      await app.management.reauthenticate('0001', 'payroll');
      final januaryProof = app.management.claimFresh('payroll');
      final januaryFinal = await payroll.finalize(
        januaryReady.id,
        januaryReady.revision,
        id(),
        januaryProof,
      );
      app.management.releaseClaim(januaryProof);
      expect(
        (await draft(feb, '2026-02-01', confirmed: true)).totals.gross,
        450000,
      );
      expect(
        (await draft(span, '2026-01-25', confirmed: true)).review,
        contains('payrollComponentEffectiveReview'),
      );
      expect(
        (await draft(
          span,
          '2026-01-25',
          confirmed: true,
          version: 2,
        )).totals.gross,
        450000,
      );
      now = now.add(const Duration(seconds: 1));
      await payroll.saveComponent(
        february,
        'Later correction of the January terms',
        id: component,
        expectedRevision: 2,
        effectiveDay: day('2026-01-01'),
      );
      expect((await payroll.detail(januaryFinal.id)).totals.gross, 400000);
      await app.database.read(PayrollRestoreValidation.validate);
      final march = await period('2026-03-01', '2026-03-31');
      final resumedPeriod = await payroll.createPeriod(
        id(),
        PayrollPeriod(
          first: day('2026-03-01'),
          last: day('2026-03-31'),
          frequency: PayrollFrequency.custom,
          source: PayrollSource.manual,
        ),
        reuseEquivalent: true,
      );
      expect(resumedPeriod, march);
      final opened = <String>[];
      Future<void> batch() async {
        final input = (
          id: id(),
          employmentPeriod: 1,
          input: const PayrollInput(unitsConfirmed: true),
        );
        expect(
          await payroll.createDrafts(
            march,
            {worker.id: input},
            onProgress: (_, slip, done, total) {
              opened.add(slip!);
              expect((done, total), (1, 1));
            },
          ),
          {worker.id: null},
        );
      }

      await Future.wait([batch(), batch()]);
      expect(opened.toSet(), hasLength(1));
      expect((await payroll.detail(opened.first)).totals.net, 0);
      expect((await payroll.detail(opened.first)).review, isEmpty);
      await app.database.close();
      app = open();
      await app.management.unlock('0001');
      final reopened = <String>[];
      await app.payroll.createDrafts(march, {
        worker.id: (id: id(), employmentPeriod: 1, input: const PayrollInput()),
      }, onProgress: (_, slip, _, _) => reopened.add(slip!));
      expect(reopened, [opened.first]);
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test(
    'PR04 PR05 PR07 allocation correction preserves paid cash across rollback and restart',
    () async {
      await owner();
      final fixture = await seedPayrollFixture(app);
      var payroll = app.payroll;
      final slip = await payroll.detail(fixture.slip);
      final advance = (await payroll.advances()).single['id'] as String;
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      final operation = id();
      Future<PayrollSlip> correct(int revision, String key, int amount) =>
          payroll.correctAllocation(
            slip.id,
            revision,
            key,
            advanceId: advance,
            amount: amount,
            reason: 'Synthetic installment correction',
            proof: proof,
          );
      await app.database.transaction(
        (db) => db.execute(
          '''CREATE TRIGGER reject_synthetic_correction BEFORE INSERT ON payroll_allocation_corrections
      BEGIN SELECT RAISE(ABORT,'synthetic failure'); END''',
        ),
      );
      await expectLater(
        correct(slip.revision, operation, 100000),
        throwsA(isA<DatabaseException>()),
      );
      expect((await payroll.detail(slip.id)).revision, slip.revision);
      expect((await payroll.advances()).single['allocated'], 250000);
      await app.database.transaction(
        (db) => db.execute('DROP TRIGGER reject_synthetic_correction'),
      );
      final corrected = await correct(slip.revision, operation, 100000);
      expect(corrected.totals.gross, slip.totals.gross);
      expect(corrected.totals.net - slip.totals.net, 150000);
      expect(corrected.paid, slip.paid);
      expect((await payroll.advances()).single['allocated'], 100000);
      expect(
        (await correct(slip.revision, operation, 100000)).revision,
        corrected.revision,
      );
      final released = await correct(corrected.revision, id(), 0);
      expect((await payroll.advances()).single['allocated'], 0);
      expect(released.paid, slip.paid);
      await app.database.close();
      app = open();
      await app.management.unlock('0001');
      payroll = app.payroll;
      for (var revision = 1; revision <= released.revision; revision++) {
        final historic = await payroll.detail(slip.id, revision: revision);
        expect(historic.historical, true);
        expect(historic.outstanding, isNull);
      }
      expect((await payroll.detail(slip.id)).paid, slip.paid);
      expect(await payroll.allocationHistory(slip.id), hasLength(2));
      await app.database.read(PayrollRestoreValidation.validate);
      await expectLater(
        app.database.transaction((db) async {
          await db.execute(
            'DROP TRIGGER payroll_allocation_corrections_immutable_UPDATE',
          );
          await db.update(
            'payroll_allocation_corrections',
            {'previous_amount': 1},
            where: 'slip_id=? AND slip_revision=?',
            whereArgs: [slip.id, corrected.revision],
          );
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          await PayrollRestoreValidation.validate(db);
        }),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'PR04 exact paid slip, concurrent correction, over-limit and reversal',
    () async {
      await owner();
      final payroll = app.payroll;
      Future<String> financeFacts() => app.database.read((db) async {
        final tables = await db.rawQuery('''SELECT name FROM sqlite_master
          WHERE type='table' AND (name LIKE 'finance_%' OR name LIKE 'cash_drawer_%'
            OR name LIKE 'investor_%') ORDER BY name''');
        return jsonEncode([
          for (final table in tables) await db.query(table['name'] as String),
        ]);
      });
      final beforeFinance = await financeFacts();
      const day = '2026-12-05';
      final worker = await app.employees.create(
        EntityId(id()),
        const EmployeeInput(name: 'Synthetic payee', startsOn: '2026-12-01'),
      );
      await payroll.saveRate(
        worker.id,
        worker.period,
        CalendarDate(day),
        const PayrollRate(
          PayrollRateBasis.daily,
          3650000,
          PayrollProration.review,
        ),
        'Synthetic day rate',
        expectedRevision: 0,
      );
      final period = await payroll.createPeriod(
        id(),
        PayrollPeriod(
          first: CalendarDate(day),
          last: CalendarDate(day),
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final advance = await payroll.recordAdvance(
        id(),
        worker.id,
        CalendarDate(day),
        1000000,
        kind: PayrollAdvanceKind.advance,
        method: PayrollMethod.cash,
        reason: 'Synthetic advance',
      );
      final deduction = await payroll.saveComponent(
        const PayrollComponent(
          'Deduction',
          PayrollLineKind.deduction,
          PayrollBasis.fixed,
          100000,
          recurring: false,
        ),
        'Synthetic deduction',
        effectiveDay: CalendarDate(day),
      );
      final draft = await payroll.saveDraft(
        id(),
        period,
        worker.id,
        worker.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: CalendarDate(day),
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Worked',
            ),
          ],
          components: [
            (
              id: deduction,
              amount: null,
              reason: 'Synthetic deduction reference',
            ),
          ],
          advances: [(id: advance, amount: 250000)],
        ),
        operation: id(),
        expectedRevision: 0,
      );
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      final slip = await payroll.finalize(
        draft.id,
        draft.revision,
        id(),
        proof,
      );
      expect(slip.totals.net, 3300000);
      expect(slip.paymentState, PayrollPaymentState.unpaid);
      final paid = await payroll.pay(
        slip.id,
        slip.revision,
        id(),
        CalendarDate(day),
        3300000,
        method: PayrollMethod.transfer,
      );
      expect(paid.paymentState, PayrollPaymentState.paid);
      Future<PayrollSlip> correct(int revision, int amount) =>
          payroll.correctAllocation(
            slip.id,
            revision,
            id(),
            advanceId: advance,
            amount: amount,
            reason: 'Synthetic correction',
            proof: proof,
          );
      final results = await Future.wait([
        correct(
          slip.revision,
          100000,
        ).then<Object>((value) => value, onError: (Object error) => error),
        correct(
          slip.revision,
          100000,
        ).then<Object>((value) => value, onError: (Object error) => error),
      ]);
      final corrected = results.whereType<PayrollSlip>().single;
      expect(results.whereType<AppError>().single.message, 'payrollChanged');
      expect(corrected.totals.gross, 3650000);
      expect(corrected.totals.net, 3450000);
      expect(corrected.paid, 3300000);
      expect(corrected.outstanding, 150000);
      expect((await payroll.advances()).single['allocated'], 100000);
      await expectLater(
        correct(corrected.revision, 1000001),
        throwsA(isA<AppError>()),
      );
      final overpaid = await correct(corrected.revision, 400000);
      expect(overpaid.paymentState, PayrollPaymentState.overpaid);
      final payment = (await payroll.events(
        slip.id,
      )).singleWhere((event) => event['kind'] == 'payment');
      await payroll.reversePayment(
        slip.id,
        overpaid.revision,
        payment['id'] as String,
        id(),
        'Synthetic payment reversal',
        proof,
      );
      final reversed = await payroll.reverse(
        slip.id,
        overpaid.revision,
        id(),
        'Synthetic void',
        proof,
      );
      expect(reversed.state, PayrollState.reversed);
      expect((await payroll.advances()).single['allocated'], 0);
      expect(await payroll.allocationHistory(slip.id), hasLength(3));
      expect(await financeFacts(), beforeFinance);
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test('PR10 exact locale quantity and fractional currency parsing', () {
    expect(parsePayrollDecimal('0,5', 3, ','), 500);
    expect(parsePayrollDecimal('5', 2, '.'), 500);
    expect(parsePayrollDecimal('8', 0, '.') * 60, 480);
    expect(
      const MoneyCodec(
        CurrencyPolicy('USD', 2, 'US Dollar'),
        'en_US',
      ).parse('3.50').amountMinor,
      350,
    );
    expect(
      () => parsePayrollDecimal('1.0001', 3, '.'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => parsePayrollDecimal('9999999999999', 3, '.'),
      throwsA(isA<AppError>()),
    );
  });
}
