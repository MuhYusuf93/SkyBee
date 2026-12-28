import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m517_employee_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const token = String.fromEnvironment('KASIR_M517_RESTART_TOKEN');
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,16}$').hasMatch(token)) {
    throw StateError('Isolated Android restart fixture required');
  }
  test(
    'M517 history survives a native process restart',
    () async {
      final root = await databaseFactory.getDatabasesPath();
      final path = '$root/m5_regression_517_$token.db';
      final marker = File('$root/m517-employee-restart-$token.txt');
      final factory = EncryptedFixtureFactory();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      final app = AppServices(
        db,
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 28, 5)),
      );
      if (!await marker.exists()) {
        await app.management.configure('M517 restart fixture', '0001', '0001');
        await app.management.unlock('0001');
        await employeeFeature(app, true);
        final employee = await app.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(
            name: 'M517 restart synthetic',
            startsOn: '2026-12-01',
          ),
        );
        final linked = await app.employees.setOwnerLink(
          employee.id,
          employee.revision,
          linked: true,
          reason: 'Synthetic restart reference',
        );
        await app.employees.edit(
          employee.id,
          linked.revision,
          EmployeeInput(
            name: employee.name,
            code: employee.code,
            startsOn: '2026-11-25',
            reason: 'Synthetic date correction',
          ),
        );
        await db.close();
        await marker.writeAsString(employee.id, flush: true);
        debugPrint('M517_RESTART_READY');
        await Future<void>.delayed(const Duration(minutes: 3));
        fail('The isolated runner did not restart the activity process');
      }
      try {
        final id = EntityId((await marker.readAsString()).trim()).value;
        await app.management.unlock('0001');
        final employee = await app.employees.detail(id);
        final history = await app.employees.history(id);
        expect(employee.revision, 3);
        expect(employee.ownerLinked, isTrue);
        expect(history.rows.map((entry) => entry.action), [
          EmployeeAction.edited,
          EmployeeAction.link,
          EmployeeAction.created,
        ]);
        expect(history.rows.first.reason, 'Synthetic date correction');
        expect(history.rows.last.snapshot.ownerLinked, isFalse);
        expect(
          (await app.employees.effectiveAt(
            id,
            CalendarDate('2026-11-26'),
          ))?.eligible,
          isTrue,
        );
        expect((await app.employees.snapshot(id, 1))?.startsOn, '2026-12-01');
        expect(
          await db.read((sql) => sql.rawQuery('PRAGMA foreign_key_check')),
          isEmpty,
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
        await marker.delete();
      }
      debugPrint(
        'M517_RESTART_RESULT {"historyRevisions":3,"ownerLinkPreserved":true,"correctedLookup":true}',
      );
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
