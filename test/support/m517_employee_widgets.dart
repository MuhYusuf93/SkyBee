import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/presentation/employee_directory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/features/settings/presentation/settings_destinations.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'widget_database_fixture.dart';

void m517EmployeeWidgets(
  DatabaseFactory factory,
  Future<String> Function() path,
) {
  testWidgets(
    'M517 Owner Settings destination activates directory and commits a name-only employee',
    (tester) async {
      late DatabaseCoordinator db;
      late AppServices app;
      late ManagementSessionProvider session;
      await tester.runAsync(() async {
        db = DatabaseCoordinator(factory: factory, databasePath: await path());
        app = AppServices(db);
        await app.management.configure('M517 UI fixture', '0001', '0001');
        session = ManagementSessionProvider(app.management);
        expect(await session.unlock('0001'), isTrue);
      });

      const availability = (schema: 85, web: false);
      for (final search in ['manajemen karyawan', 'employee management']) {
        final results = SettingsSearchIndex().search(
          search,
          (entry) => entry.available(availability),
        );
        expect(results.first.id, 'store.employees');
        expect(results.first.available((schema: 84, web: false)), isFalse);
      }
      const employeeTitle = 'Manajemen Karyawan';
      Future<void> visible(Finder finder) async {
        await tester.pump();
        for (var step = 0; step < 700 && finder.evaluate().isEmpty; step++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(Finder finder) async {
        await visible(finder);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.ensureVisible(finder);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(finder.hitTestable());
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
                            builder: (_) => settingsDestination(
                              settingsById['store.employees']!,
                              availability,
                            ),
                          ),
                        ),
                        child: const Text('Settings fixture'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmployeeDirectoryScreen(),
                          ),
                        ),
                        child: const Text('Directory fixture'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Directory fixture'));
        await visible(find.textContaining('sedang nonaktif'));
        expect(find.text('Tambah karyawan'), findsNothing);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Settings fixture'));
        await visible(find.byType(SwitchListTile));
        expect(find.text(employeeTitle), findsWidgets);
        await tester.tap(find.byType(SwitchListTile).first);
        await tester.pump();
        // Use the same semantic messages as the production settings action.
        final labels = AppLocalizations.of(
          tester.element(find.byType(SwitchListTile).first),
        )!;
        final previewButton = find.text(labels.m53PolicyPreview);
        await tester.ensureVisible(previewButton);
        await tester.tap(previewButton);
        await visible(find.byType(AlertDialog));
        final buttons = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        );
        expect(buttons, findsOneWidget);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(buttons);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        var enabled = false;
        for (var step = 0; step < 200 && !enabled; step++) {
          enabled = await tester.runAsync(app.employees.enabled) ?? false;
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(enabled, isTrue);
        await visible(
          find.byWidgetPredicate(
            (widget) =>
                widget is SwitchListTile &&
                widget.value &&
                widget.onChanged != null,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await visible(find.text('Directory fixture'));
        await tester.tap(find.text('Directory fixture'));
        await visible(find.text('Tambah karyawan'));
        await tap(find.text('Tambah karyawan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final input = find.byType(TextFormField).first;
        await tester.enterText(input, 'M517 UI Synthetic');
        await tap(find.text(labels.save).last);
        final employeeTile = find.widgetWithText(ListTile, 'M517 UI Synthetic');
        await visible(employeeTile);
        expect(tester.takeException(), isNull);
        await tap(employeeTile);
        await visible(find.text('Riwayat Kepegawaian'));
        await visible(find.textContaining('Profil dibuat'));
        expect(find.text('Tanpa akun terhubung'), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
        await drainWidgetDatabase(tester, db.close);
      }
    },
  );
}
