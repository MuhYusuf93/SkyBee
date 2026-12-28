import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_quick_screen.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5171_physical_cards.dart';
import 'support/m517_employee_suite.dart' show employeeFeature;
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('R21 tapping Verify exposes the permitted card action', (
    tester,
  ) async {
    late AppServices app;
    await tester.runAsync(() async {
      app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
      );
      await app.management.configure('Synthetic verification', '0001', '0001');
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      await app.attendance.configure(
        await app.attendance.configuration(),
        flags: AttendanceFlags.attendance,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      final employee = await app.employees.create(
        const IdGenerator().next(),
        const EmployeeInput(name: 'Fixture Camera'),
      );
      await app.attendance.setCredential(employee.id, pin: physicalFixturePin);
      await app.database.transaction(
        (db) => db.update(
          'attendance_credentials',
          {'card': cameraFixtureCard},
          where: 'employee_id=?',
          whereArgs: [employee.id],
        ),
      );
      app.management.lock();
    });
    try {
      await tester.pumpWidget(
        Provider.value(
          value: app,
          child: const MaterialApp(
            locale: Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: AttendanceQuickScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.first, cameraFixtureCard);
      await tester.enterText(fields.last, physicalFixturePin);
      expect(find.text('Fixture Camera'), findsNothing);
      expect(find.text('Absen masuk'), findsNothing);

      await tester.tap(find.text('Verifikasi identitas'));
      await tester.pump();
      for (var tick = 0; tick < 400; tick++) {
        if (find.byType(LinearProgressIndicator).evaluate().isEmpty) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pump(const Duration(milliseconds: 15));
      }
      expect(find.text('Fixture Camera'), findsOneWidget);
      expect(find.text('Absen masuk'), findsOneWidget);
      expect(app.management.isUnlocked, false);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await drainWidgetDatabase(tester, app.database.close);
    }
  });
}
