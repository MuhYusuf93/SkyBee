import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/employees/presentation/employee_date_field.dart';
import 'package:kasir_app/features/employees/presentation/employee_detail_screen.dart';
import 'package:kasir_app/features/employees/presentation/employee_form_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeFeature;
import 'widget_database_fixture.dart';

void m517RefinementWidgets(
  DatabaseFactory factory,
  Future<String> Function() path,
) {
  testWidgets(
    'R15 R16 localized dates in add, edit, end, correction and rehire routes',
    (tester) async {
      late AppServices app;
      late ManagementSessionProvider session;
      late Employee employee;
      await tester.runAsync(() async {
        app = AppServices(
          DatabaseCoordinator(factory: factory, databasePath: await path()),
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 28, 10),
            elapsedMilliseconds: () => 0,
          ),
        );
        await app.management.configure(
          'M517 synthetic calendar',
          '0001',
          '0001',
        );
        session = ManagementSessionProvider(app.management);
        expect(await session.unlock('0001'), isTrue);
        await employeeFeature(app, true);
        employee = await app.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'Synthetic worker', startsOn: '2024-01-01'),
        );
      });

      Future<void> until(Finder finder) async {
        for (var step = 0; step < 600 && finder.evaluate().isEmpty; step++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(Finder finder) async {
        await until(finder);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.ensureVisible(finder);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(finder.hitTestable());
        await tester.pump();
      }

      Finder field(String key) => find.byWidgetPredicate(
        (w) => w is EmployeeDateField && w.label == key,
      );
      Finder fieldButton(String key) => find.descendant(
        of: field(key),
        matching: find.byType(OutlinedButton),
      );
      String value(String key) =>
          tester.widget<EmployeeDateField>(field(key)).controller.text;

      Future<void> openPicker(String key) async {
        await tap(fieldButton(key));
        await until(find.byType(DatePickerDialog));
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> manual(DateTime date, {bool invalid = false}) async {
        final picker = find.byType(DatePickerDialog);
        final context = tester.element(picker);
        final material = MaterialLocalizations.of(context);
        final inputToggle = find.descendant(
          of: picker,
          matching: find.byTooltip(material.inputDateModeButtonLabel),
        );
        await tap(inputToggle);
        final input = find.descendant(
          of: picker,
          matching: find.byType(TextFormField),
        );
        final formatted = material.formatCompactDate(date);
        await tester.enterText(
          input,
          invalid ? formatted.replaceFirst('29', '30') : formatted,
        );
        await tap(
          find.descendant(
            of: picker,
            matching: find.text(material.okButtonLabel),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> cancelPicker() async {
        final picker = find.byType(DatePickerDialog);
        final labels = MaterialLocalizations.of(tester.element(picker));
        await tap(
          find.descendant(
            of: picker,
            matching: find.text(labels.cancelButtonLabel),
          ),
        );
        await tester.pump(const Duration(milliseconds: 450));
      }

      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
      }

      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              locale: const Locale('id'),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmployeeFormScreen(),
                          ),
                        ),
                        child: const Text('Synthetic add'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                EmployeeDetailScreen(employeeId: employee.id),
                          ),
                        ),
                        child: const Text('Synthetic detail'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tap(find.text('Synthetic add'));
        await until(find.byType(TextFormField));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.enterText(
          find.byType(TextFormField).first,
          'Name kept on cancel',
        );
        await tap(find.text('Detail opsional'));
        await openPicker('employeeStartDate');
        await manual(DateTime(2024, 2, 29), invalid: true);
        expect(find.byType(DatePickerDialog), findsOneWidget);
        final pickerInput = find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextFormField),
        );
        final pickerContext = tester.element(find.byType(DatePickerDialog));
        final material = MaterialLocalizations.of(pickerContext);
        await tester.enterText(
          pickerInput,
          material.formatCompactDate(DateTime(2024, 2, 29)),
        );
        await tap(
          find.descendant(
            of: find.byType(DatePickerDialog),
            matching: find.text(material.okButtonLabel),
          ),
        );
        await tester.pump(const Duration(milliseconds: 450));
        expect(value('employeeStartDate'), '2024-02-29');
        await openPicker('employeeStartDate');
        await cancelPicker();
        expect(value('employeeStartDate'), '2024-02-29');
        await tester.drag(find.byType(ListView).first, const Offset(0, 700));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text('Name kept on cancel'), findsOneWidget);
        await back();

        await tap(find.text('Synthetic detail'));
        await tap(find.widgetWithText(OutlinedButton, 'Ubah profil'));
        await openPicker('employeeProfileEffectiveDate');
        await manual(DateTime(2026, 12, 20));
        expect(value('employeeProfileEffectiveDate'), '2026-12-20');
        await openPicker('employeeStartDate');
        await cancelPicker();
        expect(value('employeeStartDate'), '2024-01-01');
        await back();

        final end = find.widgetWithText(OutlinedButton, 'Catat berakhir kerja');
        await tap(end);
        await openPicker('employeeEndDate');
        await manual(DateTime(2026, 12, 20));
        expect(value('employeeEndDate'), '2026-12-20');
        await tester.enterText(find.byType(TextField).last, 'Synthetic end');
        await tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(FilledButton),
          ),
        );
        final correct = find.widgetWithText(
          OutlinedButton,
          'Koreksi tanggal berakhir kerja',
        );
        await tap(correct);
        await openPicker('employeeEndDate');
        await manual(DateTime(2026, 12, 15));
        await tester.enterText(
          find.byType(TextField).last,
          'Synthetic correction',
        );
        await tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(FilledButton),
          ),
        );
        final revision = find.textContaining(
          '3 · Koreksi tanggal berakhir kerja',
        );
        await tap(revision);
        expect(find.textContaining('Synthetic correction'), findsOneWidget);
        expect(find.textContaining('→'), findsOneWidget);
        await tap(find.widgetWithText(OutlinedButton, 'Pekerjakan kembali'));
        await openPicker('employeeStartDate');
        await cancelPicker();
        expect(value('employeeStartDate'), '2026-12-28');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
        await drainWidgetDatabase(tester, app.database.close);
      }
    },
  );
}
