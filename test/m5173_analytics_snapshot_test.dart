import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/presentation/employee_date_field.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/presentation/payroll_screen.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  sqfliteFfiInit();
  testWidgets('RF01 pending and out-of-order queries cannot expose old scope', (
    tester,
  ) async {
    late AppServices app;
    late EmployeeAnalytics paid, empty;
    await tester.runAsync(() async {
      app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 30, 11)),
      );
      await app.management.configure('Synthetic snapshot', '0001', '0001');
      await app.management.unlock('0001');
      await seedExactPaidPayroll(app);
      paid = await app.payroll.employeeAnalytics(
        CalendarDate('2026-12-01'),
        CalendarDate('2026-12-30'),
      );
      empty = await app.payroll.employeeAnalytics(
        CalendarDate('2026-12-06'),
        CalendarDate('2026-12-30'),
      );
      expect(paid.paid, BigInt.from(3300000));
      expect(empty.paid, BigInt.zero);
    });
    final session = ManagementSessionProvider(app.management);
    final pending = <String, Completer<EmployeeAnalyticsResult>>{};
    final messenger = tester.binding.defaultBinaryMessenger;
    final filenames = <String>[];
    final saved = <String, Uint8List>{};
    var cancelled = 0;
    var lockAtPicker = false;
    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      switch (call.method) {
        case 'chooseReportExport':
          final name = call.arguments['displayName'] as String;
          filenames.add(name);
          if (lockAtPicker) session.lock();
          return name;
        case 'writeReportBytes':
          saved[call.arguments['token'] as String] = Uint8List.fromList(
            call.arguments['bytes'] as Uint8List,
          );
          return true;
        case 'cancelReportExport':
          cancelled++;
          return true;
        case 'protectedScreen':
          return true;
        default:
          throw StateError('Unexpected method ${call.method}');
      }
    });
    Future<void> until(bool Function() predicate) async {
      final elapsed = Stopwatch()..start();
      while (!predicate() && elapsed.elapsed < const Duration(seconds: 15)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(predicate(), isTrue);
    }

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
            home: EmployeeAnalyticsScreen.withLoader((query) {
              return (pending[query.first.iso] = Completer()).future;
            }),
          ),
        ),
      );

      Future<void> choose(String from) async {
        pending.remove(from);
        await tester.tap(find.byTooltip('Filter'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        tester
                .widget<EmployeeDateField>(find.byType(EmployeeDateField).first)
                .controller
                .text =
            from;
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pump(const Duration(milliseconds: 350));
        await until(() => pending.containsKey(from));
      }

      const noRatios = (sales: null, gross: null);
      const a = '2026-12-01', b = '2026-12-06', c = '2026-12-05';
      await until(() => pending.containsKey(a));
      pending[a]!.complete((paid, noRatios));
      await tester.pump();
      await tester.tap(find.text('Payments'));
      await tester.pump();
      final amount = find.text('IDR 3,300,000');
      final pdf = find.widgetWithText(TextButton, 'PDF');
      expect(amount, findsOneWidget);

      await choose(b);
      expect(
        amount,
        findsNothing,
        reason: 'December 6 cannot show December 5 payments',
      );
      expect(
        pdf,
        findsNothing,
        reason: 'A waiting query cannot export old data',
      );
      expect(filenames, isEmpty);
      await choose(c);
      pending[c]!.complete((paid, noRatios));
      await tester.pump();
      expect(amount, findsOneWidget);
      expect(find.text('$c / 2026-12-30'), findsOneWidget);
      pending[b]!.complete((empty, noRatios));
      await tester.pump();
      expect(amount, findsOneWidget);
      expect(find.text('$c / 2026-12-30'), findsOneWidget);

      final xlsx = find.widgetWithText(TextButton, 'Excel');
      await tester.ensureVisible(xlsx);
      await tester.tap(xlsx);
      await tester.pump();
      const workbookName =
          'skybee-employee-analytics-summary-$c-2026-12-30.xlsx';
      await until(() => saved.containsKey(workbookName));
      final sheet = ZipDecoder()
          .decodeBytes(saved[workbookName]!)
          .findFile('xl/worksheets/sheet1.xml')!;
      final xml = utf8.decode(sheet.content);
      expect(xml, contains('$c / 2026-12-30'));
      expect(xml, contains('Actual payments · payment date'));
      expect(xml, contains('IDR 3,300,000'));
      expect(xml, isNot(contains('$b / 2026-12-30')));

      await until(() => tester.widget<TextButton>(pdf).onPressed != null);
      await tester.tap(pdf);
      await tester.pump();
      await choose(b);
      pending[b]!.complete((empty, noRatios));
      await tester.pump();
      const pdfName = 'skybee-employee-analytics-summary-$c-2026-12-30.pdf';
      await until(() => saved.containsKey(pdfName));
      expect(find.text('$b / 2026-12-30'), findsOneWidget);
      expect(amount, findsNothing);
      final pages = _pdfImages(saved[pdfName]!);
      final expected = await tester.runAsync(
        () async => [
          for (final text in [
            '$c / 2026-12-30',
            'Actual payments · payment date  IDR 3,300,000',
          ])
            _pdfImages(
              await renderDocumentPdf(
                [ReceiptLine(text)],
                width: 595,
                height: 842,
                margin: 38,
              ),
            ).single,
        ],
      );
      for (final raster in expected!) {
        expect(pages.any((page) => _containsPdfRow(page, raster)), isTrue);
      }

      await choose(b);
      pending[b]!.completeError(const AppError('payrollInvalid'));
      await tester.pump();
      expect(amount, findsNothing);
      expect(pdf, findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pump();
      pending[b]!.complete((empty, noRatios));
      await tester.pump();
      expect(find.text('$b / 2026-12-30'), findsOneWidget);
      lockAtPicker = true;
      await tester.ensureVisible(xlsx);
      await tester.tap(xlsx);
      await tester.pump();
      await until(() => cancelled > 0);
      expect(saved.keys, unorderedEquals([pdfName, workbookName]));
      expect(find.text('$b / 2026-12-30'), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
      session.dispose();
      await drainWidgetDatabase(tester, app.database.close);
    }
  });
}

List<List<int>> _pdfImages(Uint8List bytes) => [
  for (final part in RegExp(
    r'/Subtype /Image[^\n]+/Length (\d+) >>\nstream\n',
  ).allMatches(latin1.decode(bytes)))
    ZLibDecoder().decodeBytes(
      bytes.sublist(part.end, part.end + int.parse(part.group(1)!)),
    ),
];

/// PDF report pages are grayscale rasters. Verify the visible glyph shapes of
/// independent literal expectations, allowing subpixel vertical positioning.
bool _containsPdfRow(List<int> page, List<int> exemplar) {
  const width = 595;
  List<List<bool>> rows(List<int> raster) => [
    for (var y = 0; y < raster.length ~/ width; y++)
      [for (var x = 0; x < width; x++) raster[y * width + x] < 128],
  ];
  final sample = rows(exemplar);
  final start = sample.indexWhere((line) => line.contains(true));
  final end = sample.lastIndexWhere((line) => line.contains(true));
  final expected = sample.sublist(start, end + 1);
  final actual = rows(page);
  for (var y = 0; y + expected.length <= actual.length; y++) {
    if ((y > 0 && actual[y - 1].contains(true)) || !actual[y].contains(true)) {
      continue;
    }
    var errors = 0, pixels = 0;
    for (var row = 0; row < expected.length; row++) {
      for (var x = 0; x < width; x++) {
        if (expected[row][x]) pixels++;
        if (expected[row][x] != actual[y + row][x]) errors++;
      }
    }
    if (pixels > 0 && errors * 100 < pixels * 12) return true;
  }
  return false;
}
