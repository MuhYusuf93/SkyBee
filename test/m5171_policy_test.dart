import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_employee_suite.dart' show employeeFeature;
import 'support/m515_finance_fixture.dart' show financeCart, financeMoney;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'A02 A03 Custom exposes attendance and preset reset respects open sessions',
    () async {
      var now = DateTime.utc(2026, 12, 15, 1);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => now),
      );
      addTearDown(app.database.close);
      final attendance = app.attendance;
      expect(await attendance.shortcutVisible(), isFalse);
      const draft = OnboardingDraft(
        name: 'Synthetic fresh Custom store',
        profileTemplate: StoreProfileTemplate.custom,
      );
      final setup = await app.onboarding.load();
      final identity = await app.onboarding.save(
        draft,
        step: 2,
        revision: setup.revision,
      );
      final pins = await app.management.prepareOnboardingPins(
        revision: identity.revision,
        ownerPin: '0001',
        confirmation: '0001',
      );
      await app.management.acknowledgeOnboardingRecovery(pins.proof);
      final confirmed = await app.onboarding.load();
      final review = await app.onboarding.save(
        draft,
        step: 7,
        revision: confirmed.revision,
      );
      await app.onboarding.finish(review.revision);
      expect(await app.onboarding.needed, isFalse);
      Future<void> apply(StoreProfileTemplate template) async =>
          app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: template),
          );
      expect(await attendance.shortcutVisible(), isTrue);
      await app.management.unlock('0001');
      expect(await app.employees.enabled(), isTrue);
      expect((await attendance.configuration()).flags, AttendanceFlags.all);
      final product = await app.inventory.create(
        ProductInput(
          name: 'Synthetic first item',
          sellingPrice: financeMoney(5000),
        ),
        initialQuantity: 1,
        unitCost: CostAmount.fromMoney(financeMoney(2000)),
      );
      app.management.lock();
      final cart = await financeCart(app, product);
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        CheckoutInput(
          cash: true,
          paid: financeMoney(5000),
          tender: financeMoney(5000),
        ),
      );
      expect(sale.total.amountMinor, 5000);
      await app.database.read((db) async {
        expect(await db.query('employees'), isEmpty);
        expect(await db.query('work_assignment_revisions'), isEmpty);
      });
      await app.management.unlock('0001');
      const ids = IdGenerator();
      final employee = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic preset employee'),
      );
      Future<AttendanceResult> action(AttendanceAction action) =>
          attendance.recordManual(
            employee: employee.id,
            action: action,
            operationKey: ids.next().value,
            actualAt: now.millisecondsSinceEpoch,
            reason: 'Synthetic preset action',
          );
      final arrived = await action(AttendanceAction.arrive);
      final profile = await app.settings.storeProfile();
      final attempt = await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.simple,
      );
      await expectLater(
        app.settings.applyStoreProfile(attempt),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'code',
            'attendanceFinishOpenSessions',
          ),
        ),
      );
      expect((await app.settings.storeProfile()).revision, profile.revision);
      expect(await attendance.shortcutVisible(), isTrue);
      now = DateTime.utc(2026, 12, 15, 9);
      expect(
        (await action(AttendanceAction.leave)).sessionId,
        arrived.sessionId,
      );
      await apply(StoreProfileTemplate.simple);
      expect(await attendance.shortcutVisible(), isFalse);
      final disabled = await app.settings.storeProfile();
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          changes: disabled.values.copyWith(
            employees: true,
            attendanceFlags: AttendanceFlags.attendance,
          ),
        ),
      );
      expect(await attendance.shortcutVisible(), isTrue);
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(reset: true),
      );
      expect(await attendance.shortcutVisible(), isFalse);
      final day = CalendarDate('2026-12-15');
      final historic = (await attendance.report(day, day)).rows.single;
      expect(historic.id, arrived.sessionId);
      expect(historic.totals.net, 8 * 3600000);
    },
  );

  test(
    'A06 A18 failed PIN attempts survive requests and owner reset clears cooldown',
    () async {
      var now = DateTime.utc(2026, 12, 15, 1);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic PIN protection',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final attendance = app.attendance;
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.attendance,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final staff = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic PIN subject'),
      );
      await attendance.setCredential(staff.id, pin: '648329');
      Future<AttendanceResult> enter(String pin, String operation) =>
          attendance.recordSelf(
            identity: staff.code,
            pin: pin,
            action: AttendanceAction.arrive,
            operationKey: operation,
          );
      final denied = throwsA(
        isA<AppError>().having(
          (e) => e.message,
          'message',
          'attendanceCredentialInvalid',
        ),
      );
      for (var i = 0; i < 4; i++) {
        await expectLater(enter('111111', ids.next().value), denied);
      }
      final credential = await app.database.read(
        (db) => db.query('attendance_credentials'),
      );
      expect(credential.single['failures'], 4);
      expect(credential.single['retry_at'], now.millisecondsSinceEpoch + 15000);
      await expectLater(enter('648329', ids.next().value), denied);
      await attendance.setCredential(staff.id, pin: '648320');
      now = now.add(const Duration(seconds: 1));
      await expectLater(enter('648329', ids.next().value), denied);
      final operation = ids.next().value;
      final concurrent = await Future.wait([
        enter('648320', operation),
        enter('648320', operation),
      ]);
      expect(concurrent.first.sessionId, concurrent.last.sessionId);
      expect(
        await app.database.read(
          (db) =>
              db.rawQuery('SELECT count(*) AS count FROM attendance_sessions'),
        ),
        [
          {'count': 1},
        ],
      );
      final grants = await Future.wait([
        for (var review = 0; review < 2; review++)
          attendance.verifyQuick(identity: staff.code, pin: '648320'),
      ]);
      now = now.add(const Duration(hours: 1));
      final contenders = [
        for (final grant in grants)
          attendance
              .commitQuick(grant, AttendanceAction.leave, ids.next().value)
              .then<Object>(
                (result) => result,
                onError: (Object error) => error,
              ),
      ];
      final outcomes = await Future.wait(contenders);
      expect(outcomes.whereType<AppError>().map((error) => error.message), [
        'attendanceChanged',
      ]);
      final history = await attendance.attendanceHistory(
        concurrent.first.sessionId,
      );
      expect(history.map((event) => event['action']), ['arrive', 'leave']);
      expect(
        await app.database.read(
          (db) => db.rawQuery(
            'SELECT count(*) AS count FROM attendance_event_revisions',
          ),
        ),
        [
          {'count': 2},
        ],
      );
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
  test(
    'A14 A16 A17 A22 A26 DST, grace boundaries and actual interruption calculation',
    () {
      final clock = StoreClock();
      expect(
        () => workMinute(
          clock,
          CalendarDate('2026-03-08'),
          'America/New_York',
          150,
        ),
        throwsA(isA<AppError>()),
      );
      expect(
        () => workMinute(
          clock,
          CalendarDate('2026-11-01'),
          'America/New_York',
          90,
        ),
        throwsA(isA<AppError>()),
      );
      final midnight = CalendarDate('2026-12-31');
      final night = const WorkShift(
        label: 'Night',
        startMinute: 1380,
        endMinute: 420,
      ).interval(clock, midnight, 'Asia/Jakarta');
      expect(night.end - night.start, 8 * 3600000);
      expect(
        clock.dateAt(night.end, 'Asia/Jakarta'),
        CalendarDate('2027-01-01'),
      );

      const minutes = 60000;
      for (final late in [8, 10, 12]) {
        final facts = replayAttendance(
          [
            (
              action: AttendanceAction.arrive,
              at: late * minutes,
              clockAlert: false,
            ),
            (
              action: AttendanceAction.leave,
              at: 525 * minutes,
              clockAlert: true,
            ),
          ],
          breakMode: WorkBreak.fixed,
          breakMinutes: 60,
          scheduledStart: 0,
          scheduledEnd: 540 * minutes,
          lateGrace: 10,
          earlyGrace: 5,
          overtime: true,
        );
        expect(facts.late, late * minutes);
        expect(facts.lateBeyondGrace, (late == 12 ? 2 : 0) * minutes);
        expect(facts.early, 15 * minutes);
        expect(facts.earlyBeyondGrace, 10 * minutes);
        expect(facts.breakTime, 60 * minutes);
        expect(facts.net, (465 - late) * minutes);
        expect(facts.anomaly, true);
      }
      final overtime = replayAttendance(
        [
          (action: AttendanceAction.arrive, at: 0, clockAlert: false),
          (
            action: AttendanceAction.breakStart,
            at: 570 * minutes,
            clockAlert: false,
          ),
          (
            action: AttendanceAction.breakEnd,
            at: 600 * minutes,
            clockAlert: false,
          ),
          (
            action: AttendanceAction.leave,
            at: 660 * minutes,
            clockAlert: false,
          ),
        ],
        breakMode: WorkBreak.actual,
        scheduledStart: 0,
        scheduledEnd: 540 * minutes,
        overtime: true,
      );
      expect(overtime.overtimeCandidate, 90 * minutes);
      expect(overtime.net, 630 * minutes);

      AttendanceEvent event(AttendanceAction action, int time) =>
          (action: action, at: time * minutes, clockAlert: false);
      final interrupted = [
        event(AttendanceAction.arrive, 0),
        event(AttendanceAction.breakStart, 120),
        event(AttendanceAction.breakEnd, 150),
        event(AttendanceAction.breakStart, 300),
        event(AttendanceAction.breakEnd, 360),
      ];
      final complete = replayAttendance([
        ...interrupted,
        event(AttendanceAction.leave, 540),
      ], breakMode: WorkBreak.actual);
      expect(complete.breakTime, 90 * minutes);
      expect(complete.net, 450 * minutes);
      expect(
        () => replayAttendance([
          ...interrupted.take(4),
          event(AttendanceAction.breakStart, 330),
        ], breakMode: WorkBreak.actual),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'code',
            'attendanceEventState',
          ),
        ),
      );
      expect(
        () => replayAttendance([
          ...interrupted.take(4),
          event(AttendanceAction.breakEnd, 299),
        ], breakMode: WorkBreak.actual),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'code',
            'attendanceEventOrder',
          ),
        ),
      );
      final resting = replayAttendance(
        interrupted.take(4),
        breakMode: WorkBreak.actual,
      );
      expect(resting.state, AttendanceState.resting);
      expect(resting.net, isNull);
      final long = replayAttendance([
        event(AttendanceAction.arrive, 0),
        event(AttendanceAction.leave, 1441),
      ], breakMode: WorkBreak.none);
      expect(long.anomaly, isTrue);
      expect(long.net, 1441 * minutes);
    },
  );

  test(
    'A05 A27 A30 A31 A42 cashier attribution uses only linked Owner and accepts audited override',
    () async {
      var local = DateTime.utc(2026, 12, 15, 1);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => local, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic drawer attendance',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final attendance = app.attendance;
      expect((await attendance.configuration()).cashierFlags, 0);
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 7,
      );
      const ids = IdGenerator();
      final owner = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic owner'),
      );
      final staff = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic worker'),
      );
      final otherStaff = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic second worker'),
      );
      await app.employees.setOwnerLink(
        owner.id,
        owner.revision,
        linked: true,
        reason: 'Synthetic linked profile',
      );
      final day = CalendarDate('2026-12-15');
      await attendance.recordManual(
        employee: staff.id,
        action: AttendanceAction.arrive,
        operationKey: ids.next().value,
        actualAt: local.millisecondsSinceEpoch,
        reason: 'Synthetic separate arrival',
      );
      expect(await attendance.cashierCheck(), (
        identified: true,
        missing: true,
        flags: 7,
      ));
      app.management.lock();
      expect(await attendance.cashierCheck(), (
        identified: false,
        missing: false,
        flags: 7,
      ));
      await app.management.unlock('0001');
      final expected = await app.cashDrawer.context();
      final rejected = app.cashDrawer.open(
        operationKey: ids.next().value,
        expected: expected,
        reason: 'Synthetic cash session',
      );
      await expectLater(
        rejected,
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            'attendanceCashierRequired',
          ),
        ),
      );
      final operation = ids.next().value;
      final drawer = await app.cashDrawer.open(
        operationKey: operation,
        expected: expected,
        reason: 'Synthetic cash session',
        attendanceOverride: 'Synthetic owner override',
      );
      final proofs = await app.database.read(
        (db) => db.query('attendance_cashier_overrides'),
      );
      expect(proofs.single['operation_key'], operation);
      expect(proofs.single['reason'], 'Synthetic owner override');
      await attendance.recordOwner(
        action: AttendanceAction.arrive,
        operationKey: ids.next().value,
      );
      expect(await attendance.cashierCheck(), (
        identified: true,
        missing: false,
        flags: 7,
      ));
      local = DateTime.utc(2026, 12, 15, 10);
      final out = await attendance.recordOwner(
        action: AttendanceAction.leave,
        operationKey: ids.next().value,
      );
      expect(out.cashierOpen, true);
      expect((await app.cashDrawer.context()).session?.id, drawer);
      final overtime = await attendance.requestOvertime(
        employee: owner.id,
        day: day,
        manualMinutes: 60,
        operation: ids.next().value,
        reason: 'Synthetic manual overtime',
      );
      await attendance.decideOvertime(
        overtime,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic approval',
        minutes: 45,
      );
      final requests = await attendance.requests(
        overtime: true,
        employee: owner.id,
      );
      expect(requests.single['approved_minutes'], 45);
      expect(requests.single['session_id'], isNull);
      final cancellation = ids.next().value;
      for (var replay = 0; replay < 2; replay++) {
        await attendance.decideOvertime(
          overtime,
          2,
          WorkDecision.cancelled,
          cancellation,
          'Synthetic approved request cancellation',
        );
      }
      final reissued = await attendance.requestOvertime(
        employee: owner.id,
        day: day,
        manualInterval: (
          start: DateTime.utc(2026, 12, 15, 9).millisecondsSinceEpoch,
          end: DateTime.utc(2026, 12, 15, 10).millisecondsSinceEpoch,
        ),
        operation: ids.next().value,
        reason: 'Synthetic recorded interval reissue',
      );
      await attendance.decideOvertime(
        reissued,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic reissue accepted',
        minutes: 45,
      );
      expect(
        await attendance.requests(
          overtime: true,
          employee: owner.id,
          decision: WorkDecision.approved,
        ),
        [
          allOf(
            containsPair('id', reissued),
            containsPair('approved_minutes', 45),
          ),
        ],
      );
      final history = await app.database.read(
        (db) => db.query(
          'work_overtime_revisions',
          columns: ['state'],
          where: 'id=?',
          whereArgs: [overtime],
          orderBy: 'revision',
        ),
      );
      expect(history.map((row) => row['state']), [
        'pending',
        'approved',
        'cancelled',
      ]);
      const attendancePin = '246810';
      await attendance.setCredential(staff.id, pin: attendancePin);
      await attendance.setCredential(otherStaff.id, pin: '135790');
      await app.management.reauthenticate('0001', 'security');
      await app.management.setTaskPattern(
        3,
        warehousePin: '1234',
        confirmation: '1234',
      );
      await app.management.unlock('1234', role: ManagementRole.warehouse);
      expect(await attendance.shortcutVisible(), isTrue);
      expect(await attendance.cashierCheck(), (
        identified: false,
        missing: false,
        flags: 7,
      ));
      await expectLater(attendance.configuration(), throwsA(isA<AppError>()));
      await expectLater(
        attendance.verifyQuick(asOwner: true),
        throwsA(isA<AppError>()),
      );
      final staffGrant = await attendance.verifyQuick(
        identity: staff.code,
        pin: attendancePin,
      );
      expect(staffGrant.name, staff.name);
      final staffExit = await attendance.commitQuick(
        staffGrant,
        AttendanceAction.leave,
        ids.next().value,
      );
      expect(staffExit.state, AttendanceState.closed);
      final otherGrant = await attendance.verifyQuick(
        identity: otherStaff.code,
        pin: '135790',
      );
      expect(otherGrant.name, otherStaff.name);
      final otherArrival = await attendance.commitQuick(
        otherGrant,
        AttendanceAction.arrive,
        ids.next().value,
      );
      expect(otherArrival.state, AttendanceState.working);
      expect(otherArrival.sessionId, isNot(staffExit.sessionId));
      expect(app.management.role, ManagementRole.warehouse);
      expect(await attendance.cashierCheck(), (
        identified: false,
        missing: false,
        flags: 7,
      ));
      expect((await app.cashDrawer.context()).session?.id, drawer);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
