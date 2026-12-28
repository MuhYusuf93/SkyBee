import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/presentation/attendance_quick_screen.dart';
import 'package:kasir_app/features/employees/presentation/employee_date_field.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeFeature;
import 'widget_database_fixture.dart';

void m5171Widgets(DatabaseFactory factory, Future<String> Function() path) {
  testWidgets(
    'A08 A46 attendance scanner Enter and future calendar stay in context',
    (tester) async {
      late AppServices app;
      late ManagementSessionProvider session;
      final date = TextEditingController();
      // Native integration bindings leave the platform text input channel
      // attached to the real IME. This harness explicitly opts into Flutter's
      // synthetic input so enterText/next target the active editable widget.
      final wasRegistered = tester.testTextInput.isRegistered;
      if (!wasRegistered) tester.testTextInput.register();
      await tester.runAsync(() async {
        app = AppServices(
          DatabaseCoordinator(factory: factory, databasePath: await path()),
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 28, 5),
            elapsedMilliseconds: () => 0,
          ),
        );
        await app.management.configure(
          'Synthetic attendance UI',
          '0001',
          '0001',
        );
        session = ManagementSessionProvider(app.management);
        await session.unlock('0001');
        await employeeFeature(app, true);
      });
      Future<void> until(Finder finder) async {
        for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 32));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(Finder finder) async {
        await until(finder.hitTestable());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.ensureVisible(finder);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(finder.hitTestable());
        await tester.pump();
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: MaterialApp(
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Scaffold(
                body: Column(
                  children: [
                    EmployeeDateField(
                      label: 'attendanceFrom',
                      controller: date,
                      lastCalendarDate: DateTime(2028, 12, 31),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tap(find.byType(OutlinedButton));
        final dialog = find.byType(DatePickerDialog);
        await until(dialog);
        await tester.pump(const Duration(milliseconds: 450));
        final local = MaterialLocalizations.of(tester.element(dialog));
        await tap(find.byTooltip(local.inputDateModeButtonLabel));
        await tester.pump(const Duration(milliseconds: 450));
        final field = find.descendant(
          of: dialog,
          matching: find.byType(TextFormField),
        );
        await tester.enterText(
          field,
          local.formatCompactDate(DateTime(2028, 2, 29)),
        );
        await tap(
          find.descendant(of: dialog, matching: find.text(local.okButtonLabel)),
        );
        await until(find.textContaining('2028'));
        expect(date.text, '2028-02-29');
        await tap(find.byType(OutlinedButton));
        await until(dialog);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 450));
        expect(date.text, '2028-02-29');
        await tester.pumpWidget(const SizedBox.shrink());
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
        final input = find.byType(TextField);
        await until(input);
        await tester.enterText(
          input.first,
          'SB-A0123456789abcdef0123456789abcdef01234567',
        );
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();
        expect(find.text('Verifikasi identitas'), findsOneWidget);
        expect(find.text('Absen masuk'), findsNothing);
        expect(tester.widget<TextField>(input.last).focusNode?.hasFocus, true);
        expect(
          await tester.runAsync(
            () => app.database.read(
              (db) => db.rawQuery(
                'SELECT count(*) AS count FROM attendance_event_revisions',
              ),
            ),
          ),
          [
            {'count': 0},
          ],
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        date.dispose();
        session.dispose();
        await drainWidgetDatabase(tester, app.database.close);
        if (!wasRegistered) tester.testTextInput.unregister();
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
