import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_management_screen.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_settings_screen.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/presentation/cash_drawer_form_screen.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeFeature;
import 'widget_database_fixture.dart';

void m5171AttendanceRoutes(
  DatabaseFactory factory,
  Future<String> Function() path,
) {
  testWidgets(
    'A38 R20 app replacement closes attendance and Settings search reopens its route',
    (tester) async {
      final wasRegistered = tester.testTextInput.isRegistered;
      if (!wasRegistered) tester.testTextInput.register();
      late AppServices app;
      await tester.runAsync(() async {
        app = AppServices(
          DatabaseCoordinator(factory: factory, databasePath: await path()),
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
          cashierFlags: 7,
        );
        final employee = await app.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'Synthetic linked Owner'),
        );
        await app.employees.setOwnerLink(
          employee.id,
          employee.revision,
          linked: true,
          reason: 'Synthetic Owner link',
        );
        await app.management.reauthenticate('0001', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '1234',
          confirmation: '1234',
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
        final root = tester.element(cashier);
        final navigator = Navigator.of(root);
        expect(navigator, isNot(same(initial)));
        final owner = root.read<ManagementSessionProvider>();
        var unlocked = false;
        await drainWidgetDatabase(tester, () async {
          unlocked = await owner.unlock('0001');
        });
        expect(unlocked, isTrue);
        unawaited(
          navigator.push<void>(
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final search = find.byKey(const ValueKey('settings-search'));
        await until(search);
        final input = find.descendant(
          of: search,
          matching: find.byWidgetPredicate(
            (widget) => widget is TextField && widget.enabled == true,
          ),
        );
        await until(input);
        await tester.enterText(input, 'jadwal kerja');
        await tester.pump();
        final result = find.byKey(
          const ValueKey('settings-result-store.attendance'),
        );
        await until(result);
        await tester.ensureVisible(result);
        await tester.tap(result.hitTestable());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await until(find.byType(AttendanceSettingsScreen));

        final activeServices = root.read<AppServices>();
        Future<void> verifyDrawer({required bool linkedOwner}) async {
          late CashDrawerContext drawer;
          await drainWidgetDatabase(
            tester,
            () async => drawer = await activeServices.cashDrawer.context(),
          );
          unawaited(
            navigator.push<void>(
              MaterialPageRoute(
                builder: (_) => CashDrawerFormScreen(
                  initial: drawer,
                  kind: CashDrawerFormKind.opening,
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          final cashForm = find.byType(CashDrawerFormScreen);
          await until(cashForm);
          String label(String key) => tr(tester.element(cashForm), key);
          final warning = find.text(label('attendanceCashierMissing'));
          final shared = find.text(label('attendanceSharedRole'));
          await until(linkedOwner ? warning : shared);
          expect(linkedOwner ? shared : warning, findsNothing);
          final shortcut = find.text(label('attendanceTitle'));
          final verifyLabel = label('attendanceVerify');
          final ownerLabel = label('attendanceAsOwner');
          await until(shortcut);
          await tester.tap(shortcut.hitTestable());
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          final quick = find.text(verifyLabel);
          await until(quick);
          final ownerSwitch = find.byWidgetPredicate(
            (widget) =>
                widget is SwitchListTile &&
                widget.title is Text &&
                (widget.title as Text).data == ownerLabel,
          );
          expect(ownerSwitch, linkedOwner ? findsOneWidget : findsNothing);
          navigator.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          navigator.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
        }

        await verifyDrawer(linkedOwner: true);
        await drainWidgetDatabase(tester, () async {
          unlocked = await owner.unlock('1234', role: ManagementRole.warehouse);
        });
        expect(unlocked, isTrue);
        await verifyDrawer(linkedOwner: false);
        unawaited(
          navigator.push<void>(
            MaterialPageRoute(
              builder: (_) => const AttendanceManagementScreen(history: true),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await until(find.byKey(const ValueKey('management-locked')));
        expect(find.text('PDF'), findsNothing);
        expect(find.text('XLSX'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
        });
        if (!wasRegistered) tester.testTextInput.unregister();
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
