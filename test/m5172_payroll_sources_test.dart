import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_restore_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const ids = IdGenerator();
  late AppServices app;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2028, 2, 1);
    app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      ),
      clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
    );
    addTearDown(app.database.close);
    await app.management.configure('Synthetic payroll sources', '0001', '0001');
    await app.management.unlock('0001');
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
      ),
    );
  });

  Future<Employee> employee(String name) => app.employees.create(
    ids.next(),
    EmployeeInput(name: name, startsOn: '2028-02-01'),
  );

  test(
    'P19 payroll Settings Search supports both languages and schema gates',
    () {
      final index = SettingsSearchIndex();
      for (final term in ['penggajian', 'slip gaji', 'payroll', 'payslip']) {
        expect(
          index
              .search(term, (entry) => entry.available((schema: 89, web: true)))
              .first
              .id,
          'store.payroll',
        );
        expect(
          index
              .search(
                term,
                (entry) => entry.available((schema: 88, web: false)),
              )
              .map((entry) => entry.id),
          isNot(contains('store.payroll')),
        );
      }
      for (final (term, id) in [
        ('integrasi keuangan gaji', 'store.payrollFinance'),
        ('payroll finance', 'store.payrollFinance'),
        ('analitik karyawan', 'store.employeeAnalytics'),
        ('employee analytics', 'store.employeeAnalytics'),
      ]) {
        expect(
          index
              .search(term, (entry) => entry.available((schema: 91, web: true)))
              .map((e) => e.id),
          contains(id),
        );
        expect(
          index
              .search(
                term,
                (entry) => entry.available((schema: 90, web: false)),
              )
              .map((e) => e.id),
          isNot(contains(id)),
        );
      }
    },
  );

  test(
    'P05 historical pay survives termination and a new period requires its own rate',
    () async {
      final worker = await employee('Synthetic rehire');
      final payroll = app.payroll;
      final first = CalendarDate('2028-02-01');
      await payroll.saveRate(
        worker.id,
        1,
        first,
        const PayrollRate(
          PayrollRateBasis.daily,
          125000,
          PayrollProration.review,
        ),
        'Original synthetic terms',
        expectedRevision: 0,
      );
      Future<String> period(CalendarDate day) => payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final day = CalendarDate('2028-02-15');
      final original = await period(day);
      final input = PayrollInput(
        unitsConfirmed: true,
        days: [
          (
            day: day,
            units: const PayrollUnits(dayThousandths: 1000),
            reason: 'Synthetic actual work',
          ),
        ],
      );
      now = DateTime.utc(2028, 2, 19);
      final ended = await app.employees.lifecycle(
        worker.id,
        worker.revision,
        status: EmploymentStatus.ended,
        date: '2028-02-19',
        reason: 'Synthetic offboarding',
      );
      final endedWithCorrection = await app.employees.lifecycle(
        worker.id,
        ended.revision,
        status: EmploymentStatus.ended,
        date: '2028-02-17',
        reason: 'Synthetic boundary correction',
      );
      now = DateTime.utc(2028, 2, 23);
      final rehired = await app.employees.lifecycle(
        worker.id,
        endedWithCorrection.revision,
        status: EmploymentStatus.active,
        date: '2028-02-23',
        reason: 'Synthetic rehire',
      );
      expect(rehired.period, 2);
      final historical = await payroll.saveDraft(
        ids.next().value,
        original,
        worker.id,
        1,
        input,
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(historical.totals.net, 125000);
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      final obligation = await payroll.finalize(
        historical.id,
        historical.revision,
        ids.next().value,
        proof,
      );
      expect(obligation.effective, true);
      final gap = await period(CalendarDate('2028-02-20'));
      await expectLater(
        payroll.saveDraft(
          ids.next().value,
          gap,
          worker.id,
          1,
          const PayrollInput(),
          operation: ids.next().value,
          expectedRevision: 0,
        ),
        throwsA(isA<AppError>()),
      );
      final newWork = await period(CalendarDate('2028-02-23'));
      final missing = await payroll.saveDraft(
        ids.next().value,
        newWork,
        worker.id,
        2,
        const PayrollInput(),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(missing.review, contains('payrollRateMissing'));
      expect(missing.lines, isEmpty);
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test('P01 P06 split shifts and explicit paid half-day unit policy', () async {
    final worker = await employee('Synthetic split shift worker');
    final first = CalendarDate('2028-02-01');
    final day = CalendarDate('2028-02-02');
    await app.attendance.configure(
      await app.attendance.configuration(),
      flags: AttendanceFlags.all,
      mode: WorkMode.shift,
      cardPin: true,
      cashierFlags: 0,
    );
    final morning = await app.attendance.saveShift(
      const WorkShift(label: 'Morning', startMinute: 480, endMinute: 720),
    );
    final afternoon = await app.attendance.saveShift(
      const WorkShift(label: 'Afternoon', startMinute: 780, endMinute: 1020),
    );
    await app.attendance.assign([
      for (final shift in [morning, afternoon])
        (
          employee: worker.id,
          shiftId: shift,
          shiftRevision: 1,
          start: day,
          end: day,
          weekdays: workWeekdayBit(day),
          kind: WorkAssignmentKind.extra,
        ),
    ], reason: 'Synthetic split shift');
    final leaveType = await app.attendance.saveLeaveType(
      label: 'Synthetic paid leave',
      category: LeaveCategory.leave,
      paid: true,
      limited: false,
    );
    final leave = await app.attendance.requestLeave(
      employee: worker.id,
      type: leaveType,
      start: day,
      end: day,
      portion: LeavePortion.morning,
      operation: ids.next().value,
      reason: 'Synthetic approved first half',
    );
    await app.attendance.decideLeave(
      leave,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic administrative decision',
    );
    now = DateTime.utc(2028, 2, 2, 13);
    for (final (action, hour) in [
      (AttendanceAction.arrive, 6),
      (AttendanceAction.leave, 10),
    ]) {
      await app.attendance.recordManual(
        employee: worker.id,
        action: action,
        actualAt: DateTime.utc(2028, 2, 2, hour).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic afternoon work',
      );
    }
    await app.payroll.saveRate(
      worker.id,
      1,
      first,
      const PayrollRate(
        PayrollRateBasis.daily,
        100000,
        PayrollProration.review,
      ),
      'Synthetic daily rate',
      expectedRevision: 0,
    );
    Future<PayrollSlip> record(bool creditLeave) async {
      final period = await app.payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.attendance,
          paidLeaveDays: creditLeave,
        ),
      );
      return app.payroll.saveDraft(
        ids.next().value,
        period,
        worker.id,
        1,
        const PayrollInput(),
        operation: ids.next().value,
        expectedRevision: 0,
      );
    }

    final actual = await record(false);
    final credited = await record(true);
    expect(actual.review, isEmpty);
    expect(actual.totals.net, 50000);
    expect(credited.totals.net, 100000);
    expect(credited.snapshot['units'], {
      'days': 1000,
      'milliseconds': 4 * 3600000,
      'shifts': 1,
    });
    expect(
      (credited.snapshot['sources'] as List).any((row) => row['id'] == leave),
      isTrue,
    );
    // Half a worked day plus half a paid leave day is numerically identical
    // to counting a full worked day after the leave fact has been omitted.
    await expectLater(
      app.database.transaction((db) async {
        await db.execute('DROP TRIGGER payroll_slips_immutable_update');
        await db.update(
          'payroll_slips',
          {
            'snapshot': jsonEncode({
              ...credited.snapshot,
              'sources': [
                for (final row in credited.snapshot['sources'] as List)
                  if (row['id'] != leave) row,
              ],
            }),
          },
          where: 'id=? AND revision=?',
          whereArgs: [credited.id, credited.revision],
        );
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        await PayrollRestoreValidation.validate(db);
        throw StateError(
          'Payroll replay accepted a missing approved leave decision',
        );
      }),
      throwsA(
        isA<FormatException>().having(
          (value) => value.message,
          'message',
          'backupPayrollInvalid',
        ),
      ),
    );
    await app.payroll.saveRate(
      worker.id,
      1,
      day,
      const PayrollRate(PayrollRateBasis.shift, 70000, PayrollProration.review),
      'Synthetic shift rate',
      expectedRevision: 1,
    );
    expect((await record(true)).totals.net, 70000);
    final analytics = await app.payroll.employeeAnalytics(
      day,
      day,
      employee: worker.id,
    );
    expect(analytics.activeEmployees, 1);
    expect(analytics.workedDays, 1);
    expect(analytics.workMilliseconds, 4 * 3600000);
    expect((analytics.presentScheduled, analytics.scheduledDays), (1, 1));
    expect(analytics.scheduledMilliseconds, 4 * 3600000);
    expect(analytics.approvedLeave, [(category: 'leave', halfDays: 1)]);
    expect(analytics.recordedLabor, isNull);
    final manual = await app.payroll.employeeAnalytics(
      day,
      day,
      employee: worker.id,
      source: PayrollSource.manual,
    );
    expect(manual.workMilliseconds, isNull);
    expect(manual.approvedLeave, isEmpty);
    now = DateTime.utc(2028, 2, 3, 13);
    await app.attendance.decideLeave(
      leave,
      2,
      WorkDecision.cancelled,
      ids.next().value,
      'Synthetic subsequent administrative cancellation',
    );
    final historical = await app.payroll.employeeAnalytics(
      day,
      day,
      employee: worker.id,
    );
    expect(historical.approvedLeave, analytics.approvedLeave);
    expect((historical.presentScheduled, historical.scheduledDays), (1, 1));
    expect(historical.scheduledMilliseconds, 4 * 3600000);
    expect(historical.workMilliseconds, 4 * 3600000);
    final archivedFact = await app.payroll.employeeAnalyticsDetails(
      (
        first: day,
        last: day,
        employee: worker.id,
        employeeName: null,
        job: null,
        source: null,
      ),
      historical,
      EmployeeAnalyticsReportKind.attendance,
      app.payroll.grant,
    );
    expect(archivedFact.single.note, 'Morning · Afternoon');
    expect(archivedFact.single.amounts.map((row) => row.amount), [
      BigInt.from(240),
      BigInt.from(240),
    ]);
    await app.database.read(PayrollRestoreValidation.validate);
  });

  test(
    'P10 P12 P13 P17 P18 stale snapshots and partial batch outcomes',
    () async {
      final worker = await employee('Synthetic worker for obligation checks');
      final payroll = app.payroll;
      final first = CalendarDate('2028-02-01');
      final last = CalendarDate('2028-02-29');
      final cycle = await payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: first,
          last: last,
          frequency: PayrollFrequency.monthly,
          source: PayrollSource.manual,
        ),
      );
      Future<void> rate(int amount, int revision) => payroll.saveRate(
        worker.id,
        1,
        first,
        PayrollRate(PayrollRateBasis.monthly, amount, PayrollProration.review),
        'Synthetic negotiated rate',
        expectedRevision: revision,
      );
      await rate(100000, 0);
      final id = ids.next().value;
      final missing = ids.next().value;
      expect(
        await payroll.createDrafts(cycle, {
          worker.id: (id: id, employmentPeriod: 1, input: const PayrollInput()),
          missing: (
            id: ids.next().value,
            employmentPeriod: 1,
            input: const PayrollInput(),
          ),
        }),
        {worker.id: null, missing: 'payrollInvalid'},
      );
      await rate(150000, 1);
      now = DateTime.utc(2028, 3, 1);
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      Matcher blocked(String code) => throwsA(
        isA<AppError>().having((error) => error.message, 'code', code),
      );
      await expectLater(
        payroll.finalize(id, 1, ids.next().value, proof),
        blocked('payrollChanged'),
      );
      final adjustment = await payroll.saveComponent(
        const PayrollComponent(
          'Synthetic adjustment',
          PayrollLineKind.deduction,
          PayrollBasis.manual,
          0,
          recurring: false,
        ),
        'Synthetic adjustment policy',
      );
      Future<PayrollSlip> draft(int amount, int revision) => payroll.saveDraft(
        id,
        cycle,
        worker.id,
        1,
        PayrollInput(
          components: [
            (id: adjustment, amount: amount, reason: 'Synthetic offset'),
          ],
        ),
        operation: ids.next().value,
        expectedRevision: revision,
      );
      final invalid = await draft(150001, 1);
      expect(invalid.review, contains('payrollNegative'));
      await expectLater(
        payroll.finalize(id, invalid.revision, ids.next().value, proof),
        blocked('payrollReviewRequired'),
      );
      final zero = await draft(150000, invalid.revision);
      final finalSlip = await payroll.finalize(
        id,
        zero.revision,
        ids.next().value,
        proof,
      );
      expect(finalSlip.paymentState, PayrollPaymentState.paid);
      expect(await payroll.events(id), isEmpty);
      final nextCycle = await payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: CalendarDate('2028-03-01'),
          last: CalendarDate('2028-03-31'),
          frequency: PayrollFrequency.monthly,
          source: PayrollSource.manual,
        ),
      );
      final reusedSource = await payroll.saveDraft(
        ids.next().value,
        nextCycle,
        worker.id,
        1,
        PayrollInput(
          components: [
            (id: adjustment, amount: 1000, reason: 'synthetic offset'),
          ],
        ),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      now = DateTime.utc(2028, 4, 1);
      await expectLater(
        payroll.finalize(
          reusedSource.id,
          reusedSource.revision,
          ids.next().value,
          proof,
        ),
        blocked('payrollOverlap'),
      );
      final afterRejected = await payroll.detail(reusedSource.id);
      expect(afterRejected.state, PayrollState.draft);
      expect(afterRejected.revision, reusedSource.revision);
      final alternative = await payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: first,
          last: last,
          frequency: PayrollFrequency.custom,
          source: PayrollSource.manual,
        ),
      );
      final overlapping = await payroll.saveDraft(
        ids.next().value,
        alternative,
        worker.id,
        1,
        const PayrollInput(),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      await expectLater(
        payroll.finalize(
          overlapping.id,
          overlapping.revision,
          ids.next().value,
          proof,
        ),
        blocked('payrollOverlap'),
      );
      final cancelled = await payroll.cancelDraft(
        overlapping.id,
        overlapping.revision,
        ids.next().value,
        'Synthetic duplicate draft cancelled',
      );
      expect(cancelled.state, PayrollState.cancelled);
      final reversed = await payroll.reverse(
        id,
        finalSlip.revision,
        ids.next().value,
        'Synthetic reissue',
        proof,
      );
      expect(reversed.state, PayrollState.reversed);
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test(
    'P01 P03 P04 P10 leap-month rate changes and explicit commission basis',
    () async {
      final staff = await employee('Synthetic monthly staff');
      final commission = await employee('Synthetic commission staff');
      final first = CalendarDate('2028-02-01');
      final change = CalendarDate('2028-02-15');
      final end = CalendarDate('2028-02-29');
      await app.payroll.saveRate(
        staff.id,
        staff.period,
        first,
        const PayrollRate(
          PayrollRateBasis.monthly,
          2900000,
          PayrollProration.calendar,
        ),
        'First synthetic rate',
        expectedRevision: 0,
      );
      await app.payroll.saveRate(
        staff.id,
        staff.period,
        change,
        const PayrollRate(
          PayrollRateBasis.monthly,
          5800000,
          PayrollProration.calendar,
        ),
        'Second synthetic rate',
        expectedRevision: 1,
      );
      await app.payroll.saveRate(
        commission.id,
        commission.period,
        first,
        const PayrollRate(
          PayrollRateBasis.commission,
          0,
          PayrollProration.review,
        ),
        'Synthetic commission agreement',
        expectedRevision: 0,
      );
      final cycle = await app.payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: first,
          last: end,
          frequency: PayrollFrequency.monthly,
          source: PayrollSource.manual,
        ),
      );
      final monthly = await app.payroll.saveDraft(
        ids.next().value,
        cycle,
        staff.id,
        staff.period,
        const PayrollInput(),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(monthly.lines.map((row) => row.amount), [1400000, 3000000]);
      expect(monthly.totals.net, 4400000);
      final rule = await app.payroll.saveComponent(
        const PayrollComponent(
          'Synthetic five percent',
          PayrollLineKind.income,
          PayrollBasis.salesPercent,
          500,
          recurring: false,
        ),
        'Approved synthetic sales policy',
      );
      final sales = await app.payroll.saveDraft(
        ids.next().value,
        cycle,
        commission.id,
        commission.period,
        PayrollInput(
          components: [
            (
              id: rule,
              amount: 1234567,
              reason: 'Verified synthetic ledger total',
            ),
          ],
        ),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(sales.totals.net, 61728);
      expect(sales.lines, hasLength(1));
      await app.database.read(PayrollRestoreValidation.validate);
    },
  );

  test(
    'P06 P07 P09 payroll reuses net night work, payroll approval and stale source rejection',
    () async {
      final worker = await employee('Synthetic night staff');
      final first = CalendarDate('2028-02-01');
      final day = CalendarDate('2028-02-02');
      await app.attendance.configure(
        await app.attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.fixed,
        cardPin: true,
        cashierFlags: 0,
      );
      await app.payroll.saveRate(
        worker.id,
        worker.period,
        first,
        const PayrollRate(
          PayrollRateBasis.hourly,
          10000,
          PayrollProration.review,
        ),
        'Synthetic hourly pay',
        expectedRevision: 0,
      );
      final shift = await app.attendance.saveShift(
        const WorkShift(
          label: 'Night',
          startMinute: 1380,
          endMinute: 420,
          breakMode: WorkBreak.actual,
          overtime: true,
        ),
      );
      await app.attendance.assign([
        (
          employee: worker.id,
          shiftId: shift,
          shiftRevision: 1,
          start: day,
          end: day,
          weekdays: workWeekdayBit(day),
          kind: WorkAssignmentKind.extra,
        ),
      ], reason: 'Synthetic night shift');
      final cycle = await app.payroll.createPeriod(
        ids.next().value,
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.attendance,
        ),
      );
      now = DateTime.utc(2028, 2, 3, 7);
      Future<AttendanceResult> event(
        AttendanceAction action,
        int date,
        int hour, [
        int minute = 0,
      ]) => app.attendance.recordManual(
        employee: worker.id,
        action: action,
        actualAt: DateTime.utc(
          2028,
          2,
          date,
          hour,
          minute,
        ).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic actual event',
      );
      final arrived = await event(AttendanceAction.arrive, 2, 16);
      final id = ids.next().value;
      Future<PayrollSlip> save(PayrollInput input, int expected) =>
          app.payroll.saveDraft(
            id,
            cycle,
            worker.id,
            worker.period,
            input,
            operation: ids.next().value,
            expectedRevision: expected,
          );
      final incomplete = await save(const PayrollInput(), 0);
      expect(incomplete.review, isNotEmpty);
      await event(AttendanceAction.breakStart, 2, 20);
      await event(AttendanceAction.breakEnd, 2, 20, 30);
      await event(AttendanceAction.breakStart, 2, 22);
      await event(AttendanceAction.breakEnd, 2, 22, 30);
      await event(AttendanceAction.leave, 3, 1);
      final overtime = await app.attendance.requestOvertime(
        employee: worker.id,
        day: day,
        sessionId: arrived.sessionId,
        operation: ids.next().value,
        reason: 'Synthetic candidate',
      );
      final onlyBase = await save(const PayrollInput(), incomplete.revision);
      expect(onlyBase.totals.net, 80000);
      expect(onlyBase.lines, hasLength(1));
      await app.attendance.decideOvertime(
        overtime,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic premium approval',
        minutes: 60,
      );
      final input = PayrollInput(
        overtime: [
          (id: overtime, rate: 5000, reason: 'Premium on already paid time'),
        ],
      );
      final withPremium = await save(input, onlyBase.revision);
      expect(withPremium.lines.map((line) => line.amount), [80000, 5000]);
      expect(withPremium.review, isEmpty);
      final override = await app.payroll.saveDraft(
        ids.next().value,
        cycle,
        worker.id,
        worker.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: day,
              units: const PayrollUnits(
                dayThousandths: 1000,
                milliseconds: 8 * 3600000,
                shifts: 1,
              ),
              reason: 'Confirmed synthetic hours',
            ),
          ],
        ),
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(override.totals.net, 80000);
      await app.database.read(PayrollRestoreValidation.validate);
      // The manual override preserves payroll totals even if the archived
      // session's eligibility marker is falsified.
      await expectLater(
        app.database.transaction((db) async {
          final sources = (override.snapshot['sources'] as List)
              .cast<Map<String, Object?>>();
          expect(
            sources.singleWhere((s) => s['type'] == 'session')['usable'],
            true,
          );
          await db.execute('DROP TRIGGER payroll_slips_immutable_update');
          await db.update(
            'payroll_slips',
            {
              'snapshot': jsonEncode({
                ...override.snapshot,
                'sources': [
                  for (final source in sources)
                    if (source['type'] == 'session')
                      {...source, 'usable': false}
                    else
                      source,
                ],
              }),
            },
            where: 'id=? AND revision=?',
            whereArgs: [override.id, override.revision],
          );
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          await PayrollRestoreValidation.validate(db);
          throw StateError('Payroll accepted an incorrect usability marker');
        }),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            'backupPayrollInvalid',
          ),
        ),
      );
      await app.management.reauthenticate('0001', 'payroll');
      final proof = app.management.claimFresh('payroll');
      final saved = await app.payroll.finalize(
        id,
        withPremium.revision,
        ids.next().value,
        proof,
      );
      await app.attendance.correctEvent(
        sessionId: arrived.sessionId,
        expectedRevision: 6,
        eventNo: 6,
        actualAt: DateTime.utc(2028, 2, 3, 0, 45).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic corrected departure',
      );
      final stale = await app.payroll.saveDraft(
        ids.next().value,
        cycle,
        worker.id,
        worker.period,
        input,
        operation: ids.next().value,
        expectedRevision: 0,
      );
      expect(stale.review, contains('payrollOvertimeReview'));
      expect((await app.payroll.detail(saved.id)).totals.net, 85000);
      await app.database.read(PayrollRestoreValidation.validate);
      const pin = '246810';
      final card = await app.attendance.setCredential(
        worker.id,
        pin: pin,
        rotateCard: true,
      );
      expect(card, isNotNull);
      app.management.lock();
      for (final identity in [worker.code, card!]) {
        final attendanceGrant = await app.attendance.verifyQuick(
          identity: identity,
          pin: pin,
        );
        expect(attendanceGrant.name, worker.name);
        expect(app.management.isUnlocked, false);
        await expectLater(
          app.payroll.detail(saved.id),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          app.payroll.exportPeriod(cycle, expected: app.payroll.grant),
          throwsA(isA<AppError>()),
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
