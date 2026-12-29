import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_management_screen.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_settings_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5171_pagination_widget.dart';
import 'support/m517_employee_suite.dart' show employeeFeature;
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets(
    'A38 R20 app replacement closes attendance and Settings search reopens its route',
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
        final root = tester.element(cashier);
        final navigator = Navigator.of(root);
        expect(navigator, isNot(same(initial)));
        final owner = root.read<ManagementSessionProvider>();
        await drainWidgetDatabase(tester, () async {
          expect(await owner.unlock('0001'), isTrue);
        });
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

  m5171PaginationWidget(databaseFactoryFfi, () async => inMemoryDatabasePath);
}
