import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_management_screen.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_employee_suite.dart' show employeeFeature;
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets(
    'R20 app replacement closes the open attendance route',
    (tester) async {
      late AppServices app;
      late Directory folder;
      await tester.runAsync(() async {
        folder = await Directory.systemTemp.createTemp('attendance-route-');
        app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${folder.path}/fixture.db',
          ),
        );
        await app.management.configure(
          'Synthetic attendance route',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await employeeFeature(app, true);
        await app.attendance.configure(
          await app.attendance.configuration(),
          flags: AttendanceFlags.all,
          mode: WorkMode.free,
          cardPin: true,
          cashierFlags: 0,
        );
      });
      Future<void> until(Finder target) async {
        for (
          var attempt = 0;
          attempt < 800 && target.evaluate().isEmpty;
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(target, findsWidgets);
      }

      try {
        await tester.pumpWidget(KasirApp(services: app));
        final cashier = find.byKey(const ValueKey('cashier-more'));
        await until(cashier);
        final initial = Navigator.of(tester.element(cashier));
        unawaited(
          initial.push<void>(
            MaterialPageRoute(
              builder: (_) => const AttendanceManagementScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final attendanceRoute = find.byType(AttendanceManagementScreen);
        await until(attendanceRoute);

        final before = app.database.generation;
        // The native archive fixtures exercise actual promotion. Drive its
        // replacement notification here to test the normal application's routes.
        await drainWidgetDatabase(
          tester,
          () => app.database.maintenance((_) async {}),
        );
        await tester.pump();
        await until(cashier);
        expect(app.database.generation, before + 1);
        expect(app.management.isUnlocked, false);
        expect(attendanceRoute, findsNothing);
        expect(Navigator.of(tester.element(cashier)), isNot(same(initial)));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await folder.delete(recursive: true);
        });
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'R19 R20 paginate requests and templates, then refresh changed data',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1050, 1200);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      late AppServices app;
      late ManagementSessionProvider session;
      final byId = <String, String>{};
      final templates = <String, String>{};
      await tester.runAsync(() async {
        var now = DateTime.utc(2026, 1, 1);
        app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: inMemoryDatabasePath,
          ),
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
        );
        await app.management.configure('Synthetic paging', '0001', '0001');
        session = ManagementSessionProvider(app.management);
        await session.unlock('0001');
        await employeeFeature(app, true);
        await app.attendance.configure(
          await app.attendance.configuration(),
          flags: AttendanceFlags.all,
          mode: WorkMode.free,
          cardPin: true,
          cashierFlags: 0,
        );
        const ids = IdGenerator();
        final worker = await app.employees.create(
          ids.next(),
          const EmployeeInput(name: 'Synthetic staff'),
        );
        now = DateTime.utc(2026, 6, 1);
        for (var index = 0; index < 102; index++) {
          final reason = 'Synthetic request $index';
          final id = await app.attendance.requestOvertime(
            employee: worker.id,
            day: moveWorkDay(CalendarDate('2026-01-01'), index),
            manualMinutes: 45,
            operation: ids.next().value,
            reason: reason,
          );
          byId[id] = reason;
        }
        for (var index = 0; index < 53; index++) {
          final label =
              'Synthetic template ${index.toString().padLeft(2, '0')}';
          final id = await app.attendance.saveShift(
            WorkShift(label: label, startMinute: 480, endMinute: 960),
          );
          templates[id] = label;
        }
      });
      final declared = byId.keys.toList()..sort();
      final last = declared.last;

      Future<void> waitFor(Finder finder) async {
        for (var i = 0; i < 800 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(finder, findsWidgets);
      }

      Finder scrollView() => find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;

      Future<void> waitForIdle() async {
        final busy = find.byType(LinearProgressIndicator);
        for (var i = 0; i < 800 && busy.evaluate().isNotEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(busy, findsNothing);
      }

      Future<void> tapText(String label) async {
        final target = find.text(label);
        await tester.scrollUntilVisible(
          target,
          180,
          scrollable: scrollView(),
          maxScrolls: 60,
        );
        await tester.tap(target.hitTestable().first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await waitForIdle();
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: AttendanceManagementScreen(),
            ),
          ),
        );
        final menu = find.byType(PopupMenuButton<String>);
        await waitFor(menu);
        await waitForIdle();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Overtime'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final filter = find.byType(DropdownButtonFormField<WorkDecision?>);
        await waitFor(filter.hitTestable());
        await waitFor(find.text('Load more').hitTestable());
        await tester.tap(filter);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Pending approval').hitTestable().last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await waitFor(find.text('Load more').hitTestable());
        await tapText('Load more');
        await waitFor(find.text('Previous page'));
        await tapText('Previous page');
        await waitFor(find.text('Load more'));
        await tapText('Load more');
        await waitFor(find.text(byId[declared[50]]!));
        await waitFor(find.text('Load more'));
        await tapText('Load more');
        await waitFor(find.text(byId[declared[100]]!));
        await tapText(byId[last]!);
        final reasonField = find.byWidgetPredicate(
          (widget) => widget is TextField && widget.maxLength == 500,
        );
        await tester.scrollUntilVisible(
          reasonField,
          -180,
          scrollable: scrollView(),
        );
        await tester.enterText(reasonField, 'Synthetic reviewed decision');
        await tapText('Rejected');
        await waitFor(find.text('Load more'));

        final decision = await tester.runAsync(
          () => app.database.read(
            (db) => db.query(
              'work_overtime_revisions',
              where: 'id=?',
              whereArgs: [last],
              orderBy: 'revision',
            ),
          ),
        );
        expect(decision!.map((row) => row['state']), ['pending', 'rejected']);
        expect(find.text(byId[last]!), findsNothing);

        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await waitForIdle();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Work schedules'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await waitFor(find.text('Load more').hitTestable());
        await tapText('Load more');
        final templateIds = templates.keys.toList()..sort();
        final chosen = templateIds.last;
        final label = templates[chosen]!;
        final selector = find.byType(DropdownButton<String>);
        await tester.tap(selector.hitTestable());
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).hitTestable().last);
        await tester.pumpAndSettle();
        expect(tester.widget<DropdownButton<String>>(selector).value, chosen);

        await tapText('Previous page');
        expect(tester.widget<DropdownButton<String>>(selector).value, chosen);
        await tester.runAsync(
          () => app.attendance.saveShift(
            WorkShift(
              label: label,
              startMinute: 480,
              endMinute: 960,
              archived: true,
            ),
            id: chosen,
            expectedRevision: 1,
            reason: 'Synthetic concurrent archive',
          ),
        );
        final search = find.widgetWithText(TextField, 'Find a shift template');
        await tester.enterText(search, label);
        await tester.tap(find.byTooltip('Refresh results'));
        await tester.pump();
        await waitForIdle();
        final refreshed = tester.widget<DropdownButton<String>>(selector);
        expect(refreshed.value, isNull);
        expect(refreshed.items, isEmpty);
        final shiftList = find.widgetWithText(ExpansionTile, 'Work shifts');
        await tester.ensureVisible(shiftList);
        await tester.tap(shiftList);
        await tester.pumpAndSettle();
        expect(find.text('Archived'), findsOneWidget);
        session.lock();
        await tester.pump();
        expect(find.byKey(const ValueKey('management-locked')), findsOneWidget);
        expect(find.text('Archived'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
        await drainWidgetDatabase(tester, app.database.close);
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
