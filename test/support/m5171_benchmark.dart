import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:sqflite/sqflite.dart';

import 'm515_finance_fixture.dart' show financeCart, financeMoney;
import 'm517_employee_suite.dart' show employeeFeature;

void m5171Benchmark(
  DatabaseFactory factory,
  Future<String> Function() path, {
  bool mixed = false,
  bool dense = false,
}) {
  test(
    'A35 A49 bounded attendance reads with 100 employees and three years of events',
    () async {
      var now = DateTime.utc(2024, 1, 1, 1);
      final app = AppServices(
        DatabaseCoordinator(factory: factory, databasePath: await path()),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic attendance benchmark',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final service = app.attendance;
      await service.configure(
        await service.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.fixed,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final workers = <Employee>[];
      for (var index = 0; index < 100; index++) {
        workers.add(
          await app.employees.create(
            ids.next(),
            EmployeeInput(
              name: 'Synthetic worker $index',
              job: index.isEven ? 'Stock' : 'Service',
            ),
          ),
        );
      }
      final day = CalendarDate('2026-12-15'),
          first = CalendarDate('2026-12-01'),
          last = CalendarDate('2026-12-31');
      final empty = await _timed(() async {
        await service.dayOverview(day);
      });
      now = DateTime.utc(2026, 12, 31, 12);
      await app.database.transaction((db) async {
        // A deterministic calendar and employee rowid are fixture-local. Keep
        // the live service's referential and projection checks enabled.
        await db.execute('''
        WITH RECURSIVE dates(day) AS (
          SELECT '2024-01-01'
          UNION ALL SELECT date(day,'+1 day') FROM dates WHERE day<'2026-12-31'
        ), facts AS (
          SELECT e.*,d.day,CAST(strftime('%s',d.day)*1000 AS INTEGER) AS midnight,
            (e.rowid+CAST(strftime('%j',d.day) AS INTEGER)) % 11 AS kind
          FROM dates d CROSS JOIN employees e
          WHERE strftime('%w',d.day) NOT IN ('0','6')
        )
        INSERT INTO attendance_sessions(
          id,employee_id,work_day,zone,period,recorded_revision,period_revision,
          recorded_status,mode,break_mode,break_minutes,late_grace,early_grace,overtime,
          first_at,last_at,state,revision)
        SELECT id||day,id,day,'Asia/Jakarta',period,revision,revision,'active','free',
          CASE WHEN kind=0 THEN 'actual' WHEN kind=1 THEN 'fixed' ELSE 'none' END,
          CASE WHEN kind=1 THEN 45 ELSE 0 END,0,0,0,
          midnight+3600000+kind*60000,midnight+36000000,'closed',
          CASE WHEN kind=0 THEN 4 WHEN kind=2 THEN 3 ELSE 2 END
        FROM facts
      ''');
        await db.execute('''
        WITH event_numbers(n) AS (VALUES (1),(2),(3),(4)),
        event_data AS (
          SELECT s.*,n,CASE
              WHEN n=1 AND s.revision=3 THEN s.first_at+600000
              WHEN n=1 THEN s.first_at
              WHEN s.revision=4 AND n=2 THEN s.first_at+14400000
              WHEN s.revision=4 AND n=3 THEN s.first_at+18000000
              WHEN n=3 AND s.revision=3 THEN s.first_at
              ELSE s.last_at END AS instant
          FROM attendance_sessions s CROSS JOIN event_numbers WHERE n<=s.revision
        )
        INSERT INTO attendance_event_revisions(
          session_id,event_no,version,session_revision,operation_key,action,actual_at,recorded_at,
          offset_minutes,method,actor,reason,clock_alert)
        SELECT id,CASE WHEN n=3 AND revision=3 THEN 1 ELSE n END,
          CASE WHEN n=3 AND revision=3 THEN 2 ELSE 1 END,n,id||'-'||n,
          CASE WHEN n=1 OR (n=3 AND revision=3) THEN 'arrive'
            WHEN revision=4 AND n=2 THEN 'breakStart'
            WHEN revision=4 AND n=3 THEN 'breakEnd' ELSE 'leave' END,
          instant,last_at,420,'manual','owner','Synthetic benchmark',
          CASE WHEN (n=3 AND revision=3) THEN 1 ELSE 0 END
        FROM event_data
      ''');
      });
      final sizes = await app.database.read(
        (db) => db.rawQuery('''
      SELECT (SELECT count(*) FROM employees) AS employees,
             (SELECT count(*) FROM attendance_sessions) AS sessions,
             (SELECT count(*) FROM attendance_event_revisions) AS events
    '''),
      );
      expect(sizes.single['employees'], 100);
      expect(sizes.single['events'] as int, greaterThan(150000));
      if (mixed) {
        now = DateTime.utc(2026, 12, 15, 1);
        await _mixedFacts(
          app,
          workers,
          day,
          ids,
          dense: dense,
          advance: () {
            now = DateTime.utc(2026, 12, 31, 12);
          },
        );
      }
      final daily = await _timed(() async {
        final result = await service.dayOverview(day);
        expect(result.rows.length, 25);
        expect(result.next, isNotNull);
      });
      final monthly = await _timed(() async {
        final result = mixed
            ? await service.reportWithAdministration(first, last, limit: 4000)
            : (
                sessions: await service.reportSelection(
                  first,
                  last,
                  limit: 4000,
                ),
                administrative: <AttendanceAdministrativeRow>[],
                days: <AttendanceDayRow>[],
              );
        expect(result.sessions.length, 2300);
        expect(result.sessions.every((r) => r.totals.presence != null), true);
        if (mixed) {
          expect(result.administrative.length, dense ? 300 : 11);
          expect(result.sessions.any((r) => r.conflict), true);
          expect(result.administrative.map((r) => r.kind).toSet(), {
            'leave',
            'overtime',
          });
        }
      });
      final extra = mixed ? await _mixedMeasurements(app, first, last) : null;
      debugPrint(
        'M5171_BENCHMARK ${jsonEncode({
          ...sizes.single,
          'dashboardEmptyUs': empty,
          'dashboardSeededUs': daily,
          'monthlySeededUs': monthly,
          ...?extra,
          'order': ['first', 'p50', 'p95'],
          'samples': 7,
        })}',
      );
    },
    timeout: const Timeout(Duration(minutes: 14)),
  );
}

Future<void> _mixedFacts(
  AppServices app,
  List<Employee> workers,
  CalendarDate day,
  IdGenerator ids, {
  required bool dense,
  required void Function() advance,
}) async {
  final service = app.attendance;
  final morning = await service.saveShift(
    const WorkShift(label: 'Synthetic AM', startMinute: 480, endMinute: 720),
  );
  final evening = await service.saveShift(
    const WorkShift(label: 'Synthetic PM', startMinute: 960, endMinute: 1200),
  );
  await service.assign([
    for (final worker in workers.take(10))
      for (final shift in [morning, evening])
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
  advance();
  final type = await service.saveLeaveType(
    label: 'Synthetic leave',
    category: LeaveCategory.leave,
    paid: true,
    limited: false,
  );
  for (final worker in workers.skip(10).take(10)) {
    final leave = await service.requestLeave(
      employee: worker.id,
      type: type,
      start: day,
      end: day,
      portion: LeavePortion.morning,
      operation: ids.next().value,
      reason: 'Synthetic leave request',
    );
    await service.decideLeave(
      leave,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic approval',
    );
  }
  if (dense) {
    for (var index = 0; index < 289; index++) {
      final extraDay = CalendarDate('2026-12-0${1 + index ~/ workers.length}');
      final leave = await service.requestLeave(
        employee: workers[index % workers.length].id,
        type: type,
        start: extraDay,
        end: extraDay,
        portion: index.isEven ? LeavePortion.full : LeavePortion.morning,
        operation: ids.next().value,
        reason: 'Synthetic additional leave',
      );
      await service.decideLeave(
        leave,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic additional approval',
      );
    }
  }
  final ended = await app.employees.lifecycle(
    workers[20].id,
    workers[20].revision,
    status: EmploymentStatus.ended,
    date: '2026-12-15',
    reason: 'Synthetic end',
  );
  await app.employees.lifecycle(
    ended.id,
    ended.revision,
    status: EmploymentStatus.active,
    date: '2026-12-28',
    reason: 'Synthetic rehire',
  );
  final overtime = await service.requestOvertime(
    employee: workers[21].id,
    day: day,
    manualMinutes: 120,
    operation: ids.next().value,
    reason: 'Synthetic manual overtime request',
  );
  await service.decideOvertime(
    overtime,
    1,
    WorkDecision.approved,
    ids.next().value,
    'Synthetic approval',
    minutes: 90,
  );
}

Future<Map<String, Object>> _mixedMeasurements(
  AppServices app,
  CalendarDate first,
  CalendarDate last,
) async {
  final result = await app.attendance.reportWithAdministration(
    first,
    last,
    limit: 4000,
  );
  final workbook = await _timed(() async {
    final bytes = await attendanceExport(
      result.sessions,
      first,
      last,
      language: 'id',
      pdf: false,
      administrative: result.administrative,
    );
    expect(bytes.length, greaterThan(1000));
  });
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic benchmark coffee',
      sellingPrice: financeMoney(5000),
      barcode: '5171001',
    ),
    initialQuantity: 20,
    unitCost: CostAmount.fromMoney(financeMoney(2000)),
  );
  app.management.lock();
  final scan = await _timed(() async {
    expect((await app.search.scan('5171001')).id, product);
  });
  final suggest = await _timed(() async {
    expect(
      (await app.search.suggest('synthetic benchmark')).single.id,
      product,
    );
  });
  late CartSnapshot cart;
  final checkout = await _timed(
    () async {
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
    },
    prepare: () async {
      cart = await financeCart(app, product);
    },
  );
  return {
    'administrativeDecisions': result.administrative.length,
    'xlsxUs': workbook,
    'cashierScanUs': scan,
    'cashierSuggestUs': suggest,
    'cashierCheckoutUs': checkout,
  };
}

Future<List<int>> _timed(
  Future<void> Function() query, {
  Future<void> Function()? prepare,
}) async {
  final samples = <int>[];
  for (var i = 0; i < 7; i++) {
    await prepare?.call();
    final watch = Stopwatch()..start();
    await query();
    samples.add(watch.elapsedMicroseconds);
  }
  final warm = samples.skip(1).toList()..sort();
  return [samples.first, warm[2], warm.last];
}
