import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m515_correction_fixture.dart';

void main() {
  sqfliteFfiInit();
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'RF04 RF05 filled V91 migration keeps evidence and releases for relinking',
    () async {
      final dir = await Directory.systemTemp.createTemp('skybee-refinement-');
      var now = DateTime.utc(2026, 12, 5, 11);
      AppServices open(int version) => AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${dir.path}/synthetic.db',
          schemaVersion: version,
        ),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      var app = open(91);
      addTearDown(() async {
        await app.database.close();
        await dir.delete(recursive: true);
      });
      const pin = '0001';
      await app.management.configure('Synthetic audit links', pin, pin);
      await app.management.unlock(pin);
      final a = (await seedExactPaidPayroll(app)).slip;
      final account = await correctionAccount(
        app,
        'Synthetic expense bank',
        'bank',
      );
      await correctionActivate(app, {account: 10000000});
      await enableManual(app);
      final day = CalendarDate('2026-12-05');
      final b = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Second synthetic payee',
          startsOn: '2026-12-05',
        ),
      );
      await app.payroll.saveRate(
        b.id,
        b.period,
        day,
        const PayrollRate(
          PayrollRateBasis.daily,
          1200000,
          PayrollProration.review,
        ),
        'Synthetic rate',
        expectedRevision: 0,
      );
      final draft = await app.payroll.saveDraft(
        correctionId(),
        a.period,
        b.id,
        b.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: day,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Synthetic work',
            ),
          ],
        ),
        operation: correctionId(),
        expectedRevision: 0,
      );
      await app.management.reauthenticate(pin, 'payroll');
      final initialProof = app.management.claimFresh('payroll');
      final slipB = await app.payroll.finalize(
        draft.id,
        draft.revision,
        correctionId(),
        initialProof,
      );
      final expenses = <String>[];
      for (var index = 0; index < 44; index++) {
        final input = manualInput(
          ManualFinanceKind.expense,
          account,
          amount: 25000 + index,
        );
        await app.finance.postManual(
          input,
          generation: app.database.generation,
        );
        expenses.add(input.operation);
      }
      await app.payroll.confirmPayrollCutover(
        await app.payroll.previewPayrollCutover(),
        correctionId(),
        'Synthetic confirmed cutover',
        initialProof,
      );
      final active = correctionId(),
          released = correctionId(),
          oldRelease = correctionId();
      await app.payroll.reconcileHistoricalPayroll(
        a.id,
        a.revision,
        expenses[0],
        active,
        'Original active link',
        initialProof,
      );
      await app.payroll.reconcileHistoricalPayroll(
        a.id,
        a.revision,
        expenses[1],
        released,
        'Original released link',
        initialProof,
      );
      await app.payroll.releaseHistoricalPayrollExpenseLink(
        released,
        oldRelease,
        'Original release',
        initialProof,
      );
      app.management.releaseClaim(initialProof);
      Future<
        ({
          Object reviews,
          Object releases,
          Object ledger,
          Object opening,
          Object slips,
          Object advances,
          Object investor,
        })
      >
      evidence() => app.database.read(
        (db) async => (
          reviews: await db.query(
            'finance_payroll_legacy_reviews',
            columns: [
              'id',
              'slip_id',
              'slip_revision',
              'manual_id',
              'matched_minor',
              'recorded_at',
              'reason',
              'audit_id',
            ],
            orderBy: 'rowid',
          ),
          releases: await db.query(
            'finance_payroll_legacy_review_reversals',
            orderBy: 'rowid',
          ),
          ledger: await db.query(
            'finance_journal_lines',
            orderBy: 'entry_id,leg',
          ),
          opening: await db.query(
            'finance_payroll_open_positions',
            orderBy: 'source_type,source_id',
          ),
          slips: await db.query('payroll_slips', orderBy: 'rowid'),
          advances: await db.query('payroll_advances', orderBy: 'rowid'),
          investor: await db.query(
            'finance_investor_decisions',
            orderBy: 'rowid',
          ),
        ),
      );
      final before = await evidence();
      final beforeBalance = (await app.finance.summary()).balance[account];
      await app.database.close();
      app = open(Schema.version);
      await app.management.unlock(pin);
      final migrated = await evidence();
      expect(migrated.reviews, before.reviews);
      expect(migrated.releases, before.releases);
      expect(migrated.ledger, before.ledger);
      expect(migrated.slips, before.slips);
      await app.database.read(FinanceValidation.validate);

      final first = await app.payroll.payrollHistoricalExpenseCandidates(
        slipB.id,
        first: day,
        last: day,
      );
      expect(first, hasLength(41));
      final last = first[39];
      final second = await app.payroll.payrollHistoricalExpenseCandidates(
        slipB.id,
        first: day,
        last: day,
        before: (
          date: last['effective_at'] as int,
          sequence: last['sequence'] as int,
        ),
      );
      expect(
        [...first.take(40), ...second].map((row) => row['id']),
        expenses.skip(1).toList().reversed,
      );
      expect(
        (await app.payroll.payrollHistoricalExpenseCandidates(
          slipB.id,
          search: expenses[1],
        )).single['id'],
        expenses[1],
      );
      expect(
        await app.payroll.payrollHistoricalExpenseCandidates(
          slipB.id,
          search: expenses[0],
        ),
        isEmpty,
      );
      expect(
        await app.payroll.payrollHistoricalExpenseCandidates(
          slipB.id,
          first: CalendarDate('2026-12-06'),
        ),
        isEmpty,
      );

      now = DateTime.utc(2026, 12, 6, 11);
      final reversalOp = correctionId();
      Future<void> reverse(FreshActionProof proof) => app.finance.reverseManual(
        id: expenses[0],
        operation: reversalOp,
        reason: 'Synthetic independent reversal',
        generation: app.database.generation,
        proof: proof,
      );
      await expectLater(
        reverse(await manualProof(app)),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'payrollFinanceLegacyReview',
          ),
        ),
      );
      await app.management.reauthenticate(pin, 'payroll');
      final proof = app.management.claimFresh('payroll');
      final releaseOp = correctionId();
      await app.payroll.releaseHistoricalPayrollExpenseLink(
        active,
        releaseOp,
        'Correct attribution',
        proof,
      );
      await app.payroll.releaseHistoricalPayrollExpenseLink(
        active,
        releaseOp,
        'Correct attribution',
        proof,
      );
      final winning = correctionId();
      Future<bool> claim(PayrollSlip slip, String operation) async {
        try {
          await app.payroll.reconcileHistoricalPayroll(
            slip.id,
            slip.revision,
            expenses[0],
            operation,
            'Actual owner evidence',
            proof,
          );
          return true;
        } on AppError {
          return false;
        }
      }

      expect(
        await Future.wait([claim(slipB, winning), claim(a, correctionId())]),
        [true, false],
      );
      expect(await claim(slipB, winning), isTrue);
      final bLink = (await app.payroll.payrollHistoricalExpenseLinks(
        slipB.id,
      )).single;
      expect(
        (bLink['id'], bLink['previous_review_id'], bLink['released']),
        (winning, active, null),
      );
      final after = await evidence();
      expect(after.ledger, before.ledger);
      expect(after.opening, before.opening);
      expect(after.slips, before.slips);
      expect(after.advances, before.advances);
      expect(after.investor, before.investor);
      expect((await app.finance.summary()).balance[account], beforeBalance);
      await app.database.read(FinanceValidation.validate);
      await app.payroll.releaseHistoricalPayrollExpenseLink(
        winning,
        correctionId(),
        'Document release before reversal',
        proof,
      );
      app.management.releaseClaim(proof);
      await reverse(await manualProof(app));
      expect(
        await app.payroll.payrollHistoricalExpenseCandidates(
          slipB.id,
          search: expenses[0],
        ),
        isEmpty,
      );
      await app.database.read((db) async {
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
        await FinanceValidation.validate(db);
      });
    },
  );
}
