import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_restore_validation.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_employee_suite.dart' show employeeFeature;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'A01 A34 A47 V85 upgrades in place and preserves all employee revisions',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'skybee-attendance-migration-',
      );
      addTearDown(() => root.delete(recursive: true));
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 22, 4),
        elapsedMilliseconds: () => 0,
      );
      final baseline = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/store.db',
          schemaVersion: 85,
        ),
        clock: clock,
      );
      await baseline.management.configure(
        'Synthetic migration fixture',
        '0001',
        '0001',
      );
      await baseline.management.unlock('0001');
      await employeeFeature(baseline, true);
      final person = await baseline.employees.create(
        const IdGenerator().next(),
        const EmployeeInput(
          name: 'Synthetic staff',
          startsOn: '2026-12-01',
          job: 'Stock',
        ),
      );
      await baseline.employees.edit(
        person.id,
        person.revision,
        EmployeeInput(
          name: person.name,
          code: person.code,
          startsOn: '2026-11-25',
          job: 'Dispatch',
          reason: 'Synthetic date correction',
        ),
      );
      final prior = await baseline.database.read(
        (db) => db.query('employee_revisions', orderBy: 'employee_id,revision'),
      );
      final priorObjects = await baseline.database.read(
        (db) => db.rawQuery(
          "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
        ),
      );
      await baseline.database.close();

      final candidate = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/store.db',
        ),
        clock: clock,
      );
      addTearDown(candidate.database.close);
      await candidate.management.unlock('0001');
      expect(candidate.management.isUnlocked, true);
      expect((await candidate.attendance.configuration()).flags, 0);
      final next = await candidate.database.read((db) async {
        expect(await db.getVersion(), 87);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
        expect(
          await db.query('employee_revisions', orderBy: 'employee_id,revision'),
          prior,
        );
        await AttendanceRestoreValidation.validate(db);
        return db.rawQuery(
          "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
        );
      });
      expect(next, containsAll(priorObjects));
      expect(
        (await candidate.employees.effectiveAt(
          person.id,
          CalendarDate('2026-11-26'),
        ))?.eligible,
        true,
      );

      final fresh = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/fresh.db',
      );
      addTearDown(fresh.close);
      expect(
        await fresh.read(
          (db) => db.rawQuery(
            "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
          ),
        ),
        next,
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
