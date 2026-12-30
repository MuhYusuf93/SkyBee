import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/presentation/employee_directory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/presentation/payroll_screen.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_fixture.dart';
import 'support/m5172_payroll_widget_suite.dart';
import 'support/widget_database_fixture.dart';

void main() {
  sqfliteFfiInit();
  payrollWidgetSuite(
    databaseFactoryFfi,
    () async => inMemoryDatabasePath,
    exerciseCorrection: true,
    exerciseAnalytics: true,
  );
  testWidgets('P17 employee analytics route at 360px and large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late AppServices app;
    await tester.runAsync(() async {
      app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 30, 11)),
      );
      await app.management.configure('Synthetic analytics', '0001', '0001');
      await app.management.unlock('0001');
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      await seedExactPaidPayroll(app);
    });
    final session = ManagementSessionProvider(app.management);
    final messenger = tester.binding.defaultBinaryMessenger;
    final saved = <String, Uint8List>{};
    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      switch (call.method) {
        case 'protectedScreen':
          return true;
        case 'chooseReportExport':
          final name = call.arguments['displayName'] as String;
          expect(name, startsWith('skybee-employee-analytics-'));
          return name.split('.').last;
        case 'writeReportBytes':
          saved[call.arguments['token'] as String] = Uint8List.fromList(
            call.arguments['bytes'] as Uint8List,
          );
          return true;
        case 'cancelReportExport':
          return true;
        default:
          throw StateError('Unexpected report fixture event ${call.method}');
      }
    });
    try {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider.value(value: app),
            ChangeNotifierProvider.value(value: session),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const EmployeeDirectoryScreen(),
          ),
        ),
      );
      Future<void> see(Finder finder) async {
        for (var i = 0; i < 250 && finder.evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(finder, findsWidgets);
      }

      final analytics = find.byTooltip('Employee analytics');
      await see(analytics);
      await tester.tap(analytics);
      await tester.pump(const Duration(milliseconds: 400));
      await see(find.text('Labor costs'));
      final scroll = find
          .descendant(
            of: find.byType(EmployeeAnalyticsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      Future<void> reveal(Finder finder) async {
        tester.state<ScrollableState>(scroll).position.jumpTo(0);
        await tester.pump();
        await tester.scrollUntilVisible(finder, 120, scrollable: scroll);
        await tester.ensureVisible(finder);
        await tester.pump();
      }

      await reveal(find.text('Active employees · end date'));
      await see(find.text('Active employees · end date'));
      await reveal(find.text('Attendance'));
      await tester.tap(find.text('Attendance'));
      await tester.pump();
      await reveal(find.text('Work days'));
      await see(find.text('Work days'));
      await reveal(find.text('Payments'));
      await tester.tap(find.text('Payments'));
      await tester.pump();
      await reveal(find.text('Actual payments · payment date'));
      await see(find.text('Actual payments · payment date'));
      expect(find.text('IDR 3,300,000'), findsOneWidget);
      for (final (label, extension) in [('PDF', 'pdf'), ('Excel', 'xlsx')]) {
        final button = find.widgetWithText(TextButton, label);
        await reveal(button);
        await tester.tap(button.hitTestable());
        await tester.pump();
        for (var i = 0; i < 500 && !saved.containsKey(extension); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(saved[extension], isNotNull);
        for (
          var i = 0;
          i < 500 && tester.widget<TextButton>(button).onPressed == null;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 12)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      expect(utf8.decode(saved['pdf']!.take(4).toList()), '%PDF');
      final workbook = ZipDecoder().decodeBytes(saved['xlsx']!);
      final worksheet = workbook.findFile('xl/worksheets/sheet1.xml')!;
      expect(utf8.decode(worksheet.content), contains('IDR 3,300,000'));

      final reportPicker = find.byType(
        DropdownButtonFormField<EmployeeAnalyticsReportKind>,
      );
      await reveal(reportPicker);
      await tester.tap(reportPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Employee payroll recap').last.hitTestable());
      await tester.pumpAndSettle();
      final xlsx = find.widgetWithText(TextButton, 'Excel');
      await reveal(xlsx);
      saved.remove('xlsx');
      await tester.tap(xlsx.hitTestable());
      await drainWidgetDatabase(tester, () async {
        while (!saved.containsKey('xlsx')) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      final recap = ZipDecoder()
          .decodeBytes(saved['xlsx']!)
          .findFile('xl/worksheets/sheet1.xml')!;
      final body = utf8.decode(recap.content);
      expect(body, contains('Employee payroll recap'));
      expect(body, contains('Synthetic payee'));
      expect(body, contains('Actual pay for this slip'));
      expect(body, contains('IDR 3,300,000'));
      expect(body, contains('Paid in full'));

      for (final size in [const Size(320, 640), const Size(720, 360)]) {
        tester.view.physicalSize = size;
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      }
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
      session.dispose();
      await drainWidgetDatabase(tester, app.database.close);
    }
  });
}
