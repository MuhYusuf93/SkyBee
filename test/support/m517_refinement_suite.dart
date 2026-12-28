import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/employees/application/employee_restore_validation.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeError, employeeFeature;
import 'm515_finance_fixture.dart' show financeCart, financeMoney;

/// Construct semantically invalid, structurally sound synthetic history for
/// restore rejection or a record emitted by the older V85 service.
Future<void> appendEmployeeFixtureRevision(
  AppServices app,
  Employee employee,
  String action,
  Map<String, Object?> changes,
) => app.database.transaction((db) async {
  final before = (await db.query(
    'employee_revisions',
    where: 'employee_id=? AND revision=?',
    whereArgs: [employee.id, employee.revision],
  )).single;
  final fields = {...changes, 'revision': employee.revision + 1};
  await db.insert('employee_revisions', {
    ...before,
    ...fields,
    'action': action,
    'reason': 'Synthetic history fixture',
  });
  await db.update('employees', fields, where: 'id=?', whereArgs: [employee.id]);
});

void m517RefinementSuite(
  DatabaseFactory factory,
  Future<String> Function() databasePath,
) {
  group('M5.17 effective employment and restore', () {
    late AppServices app;
    late int day;
    late int month;
    setUp(() async {
      day = 1;
      month = 12;
      app = AppServices(
        DatabaseCoordinator(
          factory: factory,
          databasePath: await databasePath(),
        ),
        clock: StoreClock(
          now: () => DateTime.utc(2026, month, day, 5),
          elapsedMilliseconds: () => 0,
        ),
      );
      await app.management.configure(
        'M517 refinement synthetic',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
    });
    tearDown(() async => app.database.close());

    Future<Employee> create() => app.employees.create(
      const IdGenerator().next(),
      const EmployeeInput(name: 'Synthetic department', job: 'Stock'),
    );

    test(
      'R01 R02 R06 corrected start after a job revision preserves history',
      () async {
        final initial = await create();
        day = 10;
        final job = await app.employees.edit(
          initial.id,
          initial.revision,
          EmployeeInput(
            name: initial.name,
            code: initial.code,
            job: 'Dispatch',
            startsOn: initial.startsOn,
          ),
        );
        day = 20;
        final correction = await app.employees.edit(
          initial.id,
          job.revision,
          EmployeeInput(
            name: initial.name,
            code: initial.code,
            job: 'Dispatch',
            startsOn: '2026-11-25',
            reason: 'Synthetic correction',
          ),
        );
        final earlier = await app.employees.effectiveAt(
          initial.id,
          CalendarDate('2026-11-26'),
        );
        expect(earlier?.startsOn, '2026-11-25');
        expect(earlier?.recordedSnapshot.job, 'Stock');
        expect(
          (await app.employees.effectiveAt(
            initial.id,
            CalendarDate('2026-12-10'),
          ))?.recordedSnapshot.job,
          'Dispatch',
        );
        final later = await app.employees.edit(
          initial.id,
          correction.revision,
          EmployeeInput(
            name: initial.name,
            code: initial.code,
            job: 'Dispatch',
            startsOn: '2026-12-05',
            reason: 'Synthetic correction two',
          ),
        );
        expect(
          await app.employees.effectiveAt(
            initial.id,
            CalendarDate('2026-12-04'),
          ),
          isNull,
        );
        expect(
          (await app.employees.effectiveAt(
            initial.id,
            CalendarDate('2026-12-05'),
          ))?.recordedSnapshot.job,
          'Stock',
        );
        expect(
          (await app.employees.snapshot(initial.id, 1))?.startsOn,
          '2026-12-01',
        );
        expect(
          (await app.employees.snapshot(
            initial.id,
            correction.revision,
          ))?.startsOn,
          '2026-11-25',
        );
        expect(later.id, initial.id);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    for (final (originalEnd, correctedEnd, expected) in [
      (20, 15, EmploymentStatus.ended),
      (15, 20, EmploymentStatus.active),
    ]) {
      test(
        'R03 R04 R05 corrected end $originalEnd to $correctedEnd with an Owner link',
        () async {
          final initial = await create();
          day = 5;
          final linked = await app.employees.setOwnerLink(
            initial.id,
            initial.revision,
            linked: true,
            reason: 'Synthetic link',
          );
          day = originalEnd;
          final ended = await app.employees.lifecycle(
            initial.id,
            linked.revision,
            status: EmploymentStatus.ended,
            reason: 'Synthetic end',
            acknowledgeAccess: true,
          );
          day = 25;
          final corrected = await app.employees.lifecycle(
            initial.id,
            ended.revision,
            status: EmploymentStatus.ended,
            reason: 'Synthetic end correction',
            date: '2026-12-$correctedEnd',
          );
          final middle = await app.employees.effectiveAt(
            initial.id,
            CalendarDate('2026-12-17'),
          );
          expect(middle?.status, expected);
          if (correctedEnd > originalEnd) expect(middle?.ownerLinked, isFalse);
          expect(
            (await app.employees.effectiveAt(
              initial.id,
              CalendarDate('2026-12-$correctedEnd'),
            ))?.status,
            EmploymentStatus.ended,
          );
          expect(
            (await app.employees.snapshot(initial.id, ended.revision))?.endsOn,
            '2026-12-$originalEnd',
          );
          expect(corrected.ownerLinked, isFalse);
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    }

    test(
      'R11 restore rejects ended to active in the same period with valid SQLite integrity',
      () async {
        final profile = await create();
        day = 15;
        final ended = await app.employees.lifecycle(
          profile.id,
          profile.revision,
          status: EmploymentStatus.ended,
          reason: 'Synthetic end',
        );
        await appendEmployeeFixtureRevision(app, ended, 'status', {
          'status': 'active',
          'ends_on': null,
        });
        await app.database.read((db) async {
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
          await expectLater(
            EmployeeRestoreValidation.validate(db),
            throwsFormatException,
          );
        });
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'R05 R07 R08 R10 R13 archive, inactive history, rehire and cross-period correction',
      () async {
        final initial = await create();
        day = 8;
        final inactive = await app.employees.lifecycle(
          initial.id,
          initial.revision,
          status: EmploymentStatus.inactive,
          reason: 'Synthetic inactivity',
        );
        day = 10;
        final active = await app.employees.lifecycle(
          initial.id,
          inactive.revision,
          status: EmploymentStatus.active,
          reason: 'Synthetic reactivation',
        );
        day = 20;
        final ended = await app.employees.lifecycle(
          initial.id,
          active.revision,
          status: EmploymentStatus.ended,
          reason: 'Synthetic end',
        );
        final archived = await app.employees.lifecycle(
          initial.id,
          ended.revision,
          status: EmploymentStatus.ended,
          archive: true,
          reason: 'Synthetic archive',
        );
        day = 23;
        await expectLater(
          app.employees.lifecycle(
            initial.id,
            archived.revision,
            status: EmploymentStatus.active,
            date: '2026-12-20',
            reason: 'Synthetic conflict',
          ),
          throwsA(employeeError('employeeDateInvalid')),
        );
        final rehire = await app.employees.lifecycle(
          initial.id,
          archived.revision,
          status: EmploymentStatus.active,
          date: '2026-12-21',
          reason: 'Synthetic next episode',
        );
        expect(rehire.period, 2);
        final older = await app.employees.effectiveAt(
          initial.id,
          CalendarDate('2026-12-08'),
        );
        expect(older?.period, 1);
        expect(older?.status, EmploymentStatus.inactive);
        expect(older?.eligible, isFalse);
        final boundary = await app.employees.effectiveAt(
          initial.id,
          CalendarDate('2026-12-20'),
        );
        expect(boundary?.status, EmploymentStatus.ended);
        expect(boundary?.archived, isTrue);
        expect(
          (await app.employees.effectiveAt(
            initial.id,
            CalendarDate('2026-12-21'),
          ))?.eligible,
          isTrue,
        );
        final blank = await app.employees.effectiveAt(
          initial.id,
          CalendarDate('2026-11-30'),
        );
        expect(blank, isNull);
        await expectLater(
          app.employees.edit(
            initial.id,
            rehire.revision,
            EmployeeInput(
              name: rehire.name,
              code: rehire.code,
              job: rehire.job!,
              startsOn: '2026-12-20',
              reason: 'Synthetic overlap',
            ),
          ),
          throwsA(employeeError('employeeDateInvalid')),
        );
        await app.database.read(EmployeeRestoreValidation.validate);
        await appendEmployeeFixtureRevision(app, rehire, 'edited', {
          'starts_on': '2026-12-20',
        });
        await expectLater(
          app.database.read(EmployeeRestoreValidation.validate),
          throwsFormatException,
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'R08 R12 restore rejects an account link stored as a status update',
      () async {
        final employee = await create();
        await appendEmployeeFixtureRevision(app, employee, 'status', {
          'account': 'owner',
        });
        await expectLater(
          app.database.read(EmployeeRestoreValidation.validate),
          throwsFormatException,
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'R13 R14 legacy V85 combined correction retains its original snapshot',
      () async {
        final original = await create();
        await appendEmployeeFixtureRevision(app, original, 'edited', {
          'starts_on': '2026-11-25',
          'effective_on': '2026-11-25',
          'job': 'Legacy dispatch',
        });
        await app.database.read(EmployeeRestoreValidation.validate);
        final past = await app.employees.effectiveAt(
          original.id,
          CalendarDate('2026-11-26'),
        );
        expect(past?.recordedSnapshot.job, 'Stock');
        expect(past?.eligible, isTrue);
        expect(
          (await app.employees.effectiveAt(
            original.id,
            CalendarDate('2026-12-01'),
          ))?.recordedSnapshot.job,
          'Legacy dispatch',
        );
        expect(
          (await app.employees.asRecordedAt(
            original.id,
            CalendarDate('2026-11-26'),
          ))?.job,
          'Legacy dispatch',
        );
        expect(
          (await app.employees.snapshot(original.id, 2))?.job,
          'Legacy dispatch',
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'R17 R19 compare bounded corrected and recorded lookups with 102 profiles and cashier smoke',
      () async {
        final employee = await create();
        day = 9;
        for (var i = 0; i < 101; i++) {
          await app.employees.create(
            const IdGenerator().next(),
            EmployeeInput(name: 'Fixture ${i % 23}'),
          );
        }
        var current = employee;
        for (var revision = 0; revision < 30; revision++) {
          current = await app.employees.edit(
            employee.id,
            current.revision,
            EmployeeInput(
              name: current.name,
              code: current.code,
              job: 'Job $revision',
              startsOn: current.startsOn,
            ),
          );
        }
        final first = await app.employees.history(employee.id);
        final second = await app.employees.history(
          employee.id,
          before: first.next,
        );
        expect(first.rows.length, 25);
        expect(
          first.rows.last.previous?.revision,
          second.rows.first.snapshot.revision,
        );
        expect(second.rows.length, 6);
        final asRecorded = <int>[], corrected = <int>[];
        final date = CalendarDate('2026-12-09');
        final timer = Stopwatch()..start();
        for (var i = 0; i <= 20; i++) {
          timer.reset();
          expect(
            (await app.employees.asRecordedAt(employee.id, date))?.job,
            'Job 29',
          );
          asRecorded.add(timer.elapsedMicroseconds);
          timer.reset();
          expect(
            (await app.employees.effectiveAt(
              employee.id,
              date,
            ))?.recordedSnapshot.job,
            'Job 29',
          );
          corrected.add(timer.elapsedMicroseconds);
        }
        List<int> measures(List<int> samples) {
          final warm = samples.skip(1).toList()..sort();
          return [samples.first, warm[9], warm[18]];
        }

        debugPrint(
          'M517_FINAL_METRICS ${jsonEncode({'profiles': 102, 'targetRevisions': 31, 'samplesPerQuery': 21, 'recordedUs': measures(asRecorded), 'correctedUs': measures(corrected)})}',
        );
        final product = await app.inventory.create(
          ProductInput(
            name: 'Synthetic refinement coffee',
            sellingPrice: financeMoney(5000),
            barcode: '5170081',
          ),
          initialQuantity: 3,
          unitCost: CostAmount.fromMoney(financeMoney(2000)),
        );
        await employeeFeature(app, false);
        await expectLater(
          app.employees.effectiveAt(employee.id, date),
          throwsA(employeeError('employeeDisabled')),
        );
        app.management.lock();
        expect((await app.search.scan('5170081')).id, product);
        expect(
          (await app.search.suggest('synthetic refinement')).single.id,
          product,
        );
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
        await app.management.unlock('0001');
        await employeeFeature(app, true);
        await app.database.read(EmployeeRestoreValidation.validate);
        final plan = await app.database.read(
          (db) => db.rawQuery(
            '''
      EXPLAIN QUERY PLAN SELECT revision FROM employee_revisions
        WHERE employee_id=? AND period=? ORDER BY revision DESC LIMIT 1
    ''',
            [employee.id, 1],
          ),
        );
        expect(plan.toString(), contains('employee_period_history'));
      },
      timeout: const Timeout(Duration(minutes: 7)),
    );
  });
}
