import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/employee_schema.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/employees/application/employee_restore_validation.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/management/application/management_service.dart'
    show LocalOwnerAccess;
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

import 'm515_finance_fixture.dart' show financeCart, financeMoney;

Matcher employeeError(String code) =>
    isA<AppError>().having((error) => error.message, 'code', code);

Future<void> employeeFeature(AppServices app, bool enabled) async {
  final profile = await app.settings.storeProfile();
  final preview = await app.settings.previewStoreProfile(
    changes: profile.values.copyWith(employees: enabled),
  );
  await app.settings.applyStoreProfile(preview, preserveUnrelatedCost: true);
}

/// Identical migration, permissions, constraints and bounded workload on
/// Windows SQLite and isolated Android SQLCipher through the normal services.
void m517EmployeeSuite(DatabaseFactory factory) {
  test(
    'M517 baseline and candidate checkout without employee onboarding',
    () async {
      final root = await Directory.systemTemp.createTemp('skybee_m517_cash_');
      try {
        for (final schema in [84, 85]) {
          final db = DatabaseCoordinator(
            factory: factory,
            databasePath: '${root.path}/m5_regression_$schema.db',
            schemaVersion: schema,
          );
          try {
            final app = AppServices(
              db,
              clock: StoreClock(now: () => DateTime.utc(2026, 12, 29)),
            );
            final setup = await app.onboarding.load();
            final progress = await app.onboarding.save(
              const OnboardingDraft(
                name: 'M517 checkout fixture',
                profileTemplate: StoreProfileTemplate.custom,
              ),
              step: 2,
              revision: setup.revision,
            );
            await app.onboarding.finishWithoutPin(progress.revision);
            expect(await app.onboarding.needed, isFalse);
            await app.management.enterLocalOwner();
            expect(await app.employees.enabled(), schema == 85);
            if (schema == 85) {
              expect((await app.employees.list()).rows, isEmpty);
            }
            final product = await app.inventory.create(
              ProductInput(
                name: 'Fixture kopi',
                sellingPrice: financeMoney(5000),
                barcode: '5170001',
              ),
              initialQuantity: 50,
              unitCost: CostAmount.fromMoney(financeMoney(2000)),
            );
            app.management.lock();
            final scan = <int>[], quick = <int>[], checkout = <int>[];
            final lap = Stopwatch()..start();
            for (var sample = 0; sample <= 20; sample++) {
              lap.reset();
              expect((await app.search.scan('5170001')).id, product);
              scan.add(lap.elapsedMicroseconds);
              lap.reset();
              expect(
                (await app.search.suggest('fixture kopi')).single.id,
                product,
              );
              quick.add(lap.elapsedMicroseconds);
              final cart = await financeCart(app, product);
              lap.reset();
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
              checkout.add(lap.elapsedMicroseconds);
            }
            final audit = await db.read(
              (sql) => sql.rawQuery(
                "SELECT 1 FROM audit_log WHERE action LIKE 'employee_%' LIMIT 1",
              ),
            );
            expect(audit, isEmpty);
            debugPrint(
              'M517_CASHIER V$schema [first,p50,p95] us scan=${_metrics(scan)} quick=${_metrics(quick)} checkout=${_metrics(checkout)}',
            );
          } finally {
            await db.close();
          }
        }
      } finally {
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'M517 V84 upgrade, employment lifecycle, permissions and measured 100-profile directory',
    () async {
      final root = await Directory.systemTemp.createTemp('skybee_m517_');
      var now = DateTime.utc(2026, 12, 28, 17);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final path = '${root.path}/m5_regression_517.db';
      final opened = <DatabaseCoordinator>[];

      AppServices open(int schema) {
        final db = DatabaseCoordinator(
          factory: factory,
          databasePath: path,
          schemaVersion: schema,
        );
        opened.add(db);
        return AppServices(db, clock: clock);
      }

      Future<List<Map<String, Object?>>> facts(AppServices app, String table) =>
          app.database.read((db) => db.query(table));

      try {
        final legacy = open(84);
        await legacy.management.configure(
          'M517 synthetic store',
          '0001',
          '0001',
        );
        await legacy.management.reauthenticate('0001', 'security');
        await legacy.management.setTaskPattern(
          3,
          warehousePin: '0002',
          confirmation: '0002',
        );
        await legacy.management.unlock('0001');
        await legacy.settings.applyStoreProfile(
          await legacy.settings.previewStoreProfile(
            template: StoreProfileTemplate.custom,
          ),
        );
        final credential = await facts(legacy, 'management_credentials');
        final store = await facts(legacy, 'store_settings');
        final cashier = await facts(legacy, 'cashier_credentials');
        await legacy.database.close();
        opened.remove(legacy.database);

        var app = open(employeeManagementVersion);
        await app.management.unlock('0001');
        expect(await app.database.read((db) => db.getVersion()), 85);
        expect(await facts(app, 'store_settings'), store);
        expect(await facts(app, 'cashier_credentials'), cashier);
        expect(await facts(app, 'management_credentials'), credential);
        expect(
          (await app.settings.storeProfile()).origin,
          StoreProfileTemplate.custom,
        );
        expect(await app.employees.enabled(), isFalse);
        await expectLater(
          app.employees.list(),
          throwsA(employeeError('employeeDisabled')),
        );
        expect(
          StoreProfileValues.defaults(StoreProfileTemplate.simple).employees,
          isFalse,
        );
        expect(
          StoreProfileValues.defaults(StoreProfileTemplate.growing).employees,
          isFalse,
        );
        expect(
          StoreProfileValues.defaults(StoreProfileTemplate.advanced).employees,
          isFalse,
        );
        expect(
          StoreProfileValues.defaults(StoreProfileTemplate.custom).employees,
          isTrue,
        );
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(reset: true),
        );
        expect(await app.employees.enabled(), isTrue);
        expect(await app.employees.today(), '2026-12-29');
        app.management.lock();
        await app.management.unlock('0002', role: ManagementRole.warehouse);
        await expectLater(
          Future.sync(() => app.employees.list()),
          throwsA(employeeError('m53OwnerRequired')),
        );
        await expectLater(
          Future.sync(() => app.employees.history('unavailable')),
          throwsA(employeeError('m53OwnerRequired')),
        );
        await expectLater(
          Future.sync(
            () => app.employees.setOwnerLink(
              'unavailable',
              1,
              linked: true,
              reason: 'Denied',
            ),
          ),
          throwsA(employeeError('m53OwnerRequired')),
        );
        app.management.lock();
        await app.management.unlock('0001');

        const ids = IdGenerator();
        await expectLater(
          app.employees.create(ids.next(), const EmployeeInput(name: '  ')),
          throwsA(employeeError('employeeNameInvalid')),
        );
        final operation = ids.next();
        final interrupted = ids.next();
        await app.database.transaction(
          (db) => db.execute('''
          CREATE TEMP TRIGGER reject_employee_fixture_revision
          BEFORE INSERT ON employee_revisions WHEN NEW.code='ROLLBACK-FIXTURE'
          BEGIN SELECT RAISE(ABORT, 'fixture_revision_write'); END'''),
        );
        await expectLater(
          app.employees.create(
            interrupted,
            const EmployeeInput(
              name: 'Rollback fixture',
              code: 'ROLLBACK-FIXTURE',
            ),
          ),
          throwsA(isA<DatabaseException>()),
        );
        expect(await facts(app, 'employees'), isEmpty);
        expect(await facts(app, 'employee_codes'), isEmpty);
        expect(await facts(app, 'employee_revisions'), isEmpty);
        await app.database.transaction(
          (db) => db.execute('DROP TRIGGER reject_employee_fixture_revision'),
        );
        final created = await Future.wait([
          app.employees.create(
            operation,
            const EmployeeInput(name: 'M517 Duplicate'),
          ),
          app.employees.create(
            operation,
            const EmployeeInput(name: 'M517 Duplicate'),
          ),
        ]);
        var employee = created.first;
        expect(created.last.id, employee.id);
        expect(employee.code, startsWith('K-'));
        expect((await app.employees.history(employee.id)).rows.length, 1);
        await expectLater(
          app.employees.create(
            operation,
            const EmployeeInput(name: 'Different'),
          ),
          throwsA(employeeError('employeeChanged')),
        );
        await expectLater(
          app.employees.create(
            ids.next(),
            EmployeeInput(
              name: 'Collision',
              code: ' ${employee.code.toLowerCase()} ',
            ),
          ),
          throwsA(employeeError('employeeCodeDuplicate')),
        );

        final original = employee;
        employee = await app.employees.edit(
          employee.id,
          employee.revision,
          const EmployeeInput(
            name: 'M517 Duplicate',
            code: ' emp-a ',
            startsOn: '2026-12-28',
            job: 'Manajer',
            phone: '0800000000',
            type: EmploymentType.permanent,
            reason: 'Koreksi tanggal pada fixture',
          ),
        );
        expect(employee.code, 'EMP-A');
        expect(employee.startsOn, '2026-12-28');
        expect(
          (await app.employees.effectiveAt(
            employee.id,
            CalendarDate('2026-12-28'),
          ))?.periodSnapshot.revision,
          2,
        );
        await expectLater(
          app.employees.edit(
            employee.id,
            original.revision,
            const EmployeeInput(name: 'Stale'),
          ),
          throwsA(employeeError('employeeChanged')),
        );
        await expectLater(
          app.employees.create(
            ids.next(),
            EmployeeInput(name: 'Old code', code: original.code),
          ),
          throwsA(employeeError('employeeCodeDuplicate')),
        );
        var sameName = await app.employees.create(
          ids.next(),
          const EmployeeInput(
            name: 'M517 Duplicate',
            code: 'emp-b',
            phone: '0800000000',
            type: EmploymentType.contract,
          ),
        );
        expect(sameName.id, isNot(employee.id));

        employee = await app.employees.setOwnerLink(
          employee.id,
          employee.revision,
          linked: true,
          reason: 'Profil pemilik',
        );
        await expectLater(
          app.employees.setOwnerLink(
            sameName.id,
            sameName.revision,
            linked: true,
            reason: 'Uji konflik',
          ),
          throwsA(employeeError('employeeOwnerAlreadyLinked')),
        );
        expect((await app.employees.ownerEmployee())?.id, employee.id);
        expect(
          (await app.employees.accessReview(employee.id)).ownerLinked,
          isTrue,
        );
        final beforeDrawer = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.audit,
          beforeDrawer.policy.revision,
        );
        await app.cashDrawer.open(
          operationKey: 'employee-open-drawer',
          expected: await app.cashDrawer.context(),
          reason: 'Fixture open drawer',
        );
        final drawerFacts = await facts(app, 'cash_drawer_sessions');
        expect(
          (await app.employees.accessReview(employee.id)).drawerOpen,
          isTrue,
        );
        await expectLater(
          app.employees.lifecycle(
            employee.id,
            employee.revision,
            status: EmploymentStatus.inactive,
            reason: 'Uji penghentian',
          ),
          throwsA(employeeError('employeeConfirmAccess')),
        );

        await employeeFeature(app, false);
        await expectLater(
          app.employees.history(employee.id),
          throwsA(employeeError('employeeDisabled')),
        );
        await expectLater(
          app.employees.setOwnerLink(
            employee.id,
            employee.revision,
            linked: false,
            reason: 'Tersembunyi',
          ),
          throwsA(employeeError('employeeDisabled')),
        );
        await employeeFeature(app, true);
        expect((await app.employees.ownerEmployee())?.id, employee.id);

        now = DateTime.utc(2026, 12, 30);
        employee = await app.employees.lifecycle(
          employee.id,
          employee.revision,
          status: EmploymentStatus.ended,
          reason: 'Kontrak berakhir',
          date: '2026-12-30',
          acknowledgeAccess: true,
        );
        expect(employee.ownerLinked, isFalse);
        expect(await app.employees.ownerEmployee(), isNull);
        expect(
          (await app.employees.effectiveAt(
            employee.id,
            CalendarDate('2026-12-29'),
          ))?.ownerLinked,
          isTrue,
        );
        expect(
          (await app.employees.effectiveAt(
            employee.id,
            CalendarDate('2026-12-30'),
          ))?.status,
          EmploymentStatus.ended,
        );
        await expectLater(
          app.employees.lifecycle(
            employee.id,
            employee.revision,
            status: EmploymentStatus.active,
            reason: 'Coba periode tumpang tindih',
            date: '2026-12-30',
          ),
          throwsA(employeeError('employeeDateInvalid')),
        );
        employee = await app.employees.lifecycle(
          employee.id,
          employee.revision,
          status: EmploymentStatus.ended,
          reason: 'Sembunyikan dari daftar operasional',
          archive: true,
        );
        expect(
          (await app.employees.list(
            filter: EmployeeFilter.archived,
          )).rows.single.id,
          employee.id,
        );
        expect(
          (await app.employees.list(filter: EmployeeFilter.ended)).rows,
          isEmpty,
        );

        now = DateTime.utc(2027, 1, 1);
        employee = await app.employees.lifecycle(
          employee.id,
          employee.revision,
          status: EmploymentStatus.active,
          reason: 'Kontrak baru',
          date: '2027-01-01',
        );
        expect(employee.id, original.id);
        expect(employee.period, 2);
        expect(employee.ownerLinked, isFalse);
        sameName = await app.employees.setOwnerLink(
          sameName.id,
          sameName.revision,
          linked: true,
          reason: 'Uji relink',
        );
        expect((await app.employees.ownerEmployee())?.id, sameName.id);
        sameName = await app.employees.setOwnerLink(
          sameName.id,
          sameName.revision,
          linked: false,
          reason: 'Uji unlink',
        );
        expect(sameName.ownerLinked, isFalse);
        expect(await facts(app, 'cashier_credentials'), cashier);
        expect(await facts(app, 'management_credentials'), credential);
        expect(await facts(app, 'sale_transactions'), isEmpty);
        expect(await facts(app, 'cash_drawer_sessions'), drawerFacts);
        expect(await facts(app, 'cash_drawer_closures'), isEmpty);

        final linkAgain = await app.employees.setOwnerLink(
          employee.id,
          employee.revision,
          linked: true,
          reason: 'Identitas Pemilik',
        );
        final audit = await app.employees.history(employee.id);
        expect(audit.rows.map((event) => event.snapshot.revision), [
          7,
          6,
          5,
          4,
          3,
          2,
          1,
        ]);
        expect(audit.rows.first.actor, 'owner');
        expect(audit.rows.first.reason, 'Identitas Pemilik');
        expect(audit.rows.first.recordedAt, now.millisecondsSinceEpoch);
        expect(audit.rows.last.snapshot.code, original.code);
        expect(
          (await app.employees.snapshot(employee.id, 1))?.code,
          original.code,
        );
        expect(audit.rows.last.snapshot.ownerLinked, isFalse);
        expect(
          (await facts(
            app,
            'audit_log',
          )).where((row) => row['entity_id'] == employee.id).length,
          7,
        );

        app.management.lock();
        await expectLater(
          Future.sync(() => app.employees.detail(employee.id)),
          throwsA(employeeError('managementSessionLockedEnterPinAgain')),
        );
        await app.management.unlock('0001');
        final pending = app.employees.detail(employee.id);
        app.management.lock();
        await expectLater(
          pending,
          throwsA(employeeError('managementSessionLockedEnterPinAgain')),
        );
        await app.management.unlock('0001');

        final createTimes = <int>[];
        final loadTimes = <int>[];
        final searchTimes = <int>[];
        final detailTimes = <int>[];
        final editTimes = <int>[];
        final timer = Stopwatch();
        for (var i = 0; i < 100; i++) {
          timer
            ..reset()
            ..start();
          final row = await app.employees.create(
            ids.next(),
            EmployeeInput(
              name: 'Fixture ${i % 31}',
              job: i.isEven ? 'Kasir' : 'Gudang',
              type: EmploymentType.values[i % EmploymentType.values.length],
            ),
          );
          createTimes.add(timer.elapsedMicroseconds);
          if (i % 5 == 0) {
            await app.employees.lifecycle(
              row.id,
              row.revision,
              status: EmploymentStatus.inactive,
              reason: 'Rotasi fixture',
            );
          } else if (i % 5 == 1) {
            await app.employees.lifecycle(
              row.id,
              row.revision,
              status: EmploymentStatus.ended,
              reason: 'Periode fixture',
            );
          } else {
            timer.reset();
            await app.employees.edit(
              row.id,
              row.revision,
              EmployeeInput(
                name: row.name,
                code: row.code,
                startsOn: row.startsOn,
                job: row.job!,
                type: row.type,
                notes: 'Fixture',
              ),
            );
            editTimes.add(timer.elapsedMicroseconds);
          }
        }
        EmployeeCursor? cursor;
        final seen = <String>{};
        do {
          final page = await app.employees.list(
            filter: EmployeeFilter.all,
            after: cursor,
          );
          expect(page.rows.length, lessThanOrEqualTo(25));
          for (final row in page.rows) {
            expect(seen.add(row.id), isTrue);
          }
          cursor = page.next;
        } while (cursor != null);
        expect(seen.length, 102);
        for (var i = 0; i < 21; i++) {
          timer.reset();
          expect((await app.employees.list()).rows.length, 25);
          loadTimes.add(timer.elapsedMicroseconds);
          timer.reset();
          final search = await app.employees.list(
            search: 'fixture 1',
            job: 'Gudang',
            type: EmploymentType.contract,
          );
          expect(search.rows, isNotEmpty);
          expect(
            search.rows.every(
              (row) => row.job == 'Gudang' && row.name.startsWith('Fixture 1'),
            ),
            isTrue,
          );
          searchTimes.add(timer.elapsedMicroseconds);
          timer.reset();
          expect(
            (await app.employees.detail(employee.id)).revision,
            linkAgain.revision,
          );
          expect((await app.employees.history(employee.id)).rows.length, 7);
          detailTimes.add(timer.elapsedMicroseconds);
        }
        debugPrint(
          'M517 microseconds [first,p50,p95] create=${_metrics(createTimes)} edit=${_metrics(editTimes)} list=${_metrics(loadTimes)} search=${_metrics(searchTimes)} detail_history=${_metrics(detailTimes)}',
        );
        await app.database.read(EmployeeRestoreValidation.validate);
        expect(
          await app.database.read(
            (db) => db.rawQuery('PRAGMA foreign_key_check'),
          ),
          isEmpty,
        );
        final plan = await app.database.read(
          (db) => db.rawQuery(
            'EXPLAIN QUERY PLAN SELECT id FROM employees WHERE archived=0 AND status=? AND (name_key,id)>(?,?) ORDER BY name_key,id LIMIT 26',
            ['active', 'fixture 1', original.id],
          ),
        );
        expect(plan.toString(), contains('employee_status_page'));
        final historyBefore = await facts(app, 'employee_revisions');
        await app.database.close();
        opened.remove(app.database);
        app = open(85);
        await app.management.unlock('0001');
        expect(await facts(app, 'employee_revisions'), historyBefore);
        expect((await app.employees.ownerEmployee())?.id, employee.id);
        await app.database.transaction(
          (db) => db.update(
            'employees',
            {'name': 'Invalid restore'},
            where: 'id=?',
            whereArgs: [employee.id],
          ),
        );
        await expectLater(
          app.database.read(EmployeeRestoreValidation.validate),
          throwsFormatException,
        );
      } finally {
        for (final db in opened) {
          await db.close();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}

List<int> _metrics(List<int> times) {
  final warm = times.skip(1).toList()..sort();
  return [
    times.first,
    warm[(warm.length * .5).ceil() - 1],
    warm[(warm.length * .95).ceil() - 1],
  ];
}
