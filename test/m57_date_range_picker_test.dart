import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/reports/presentation/report_date_range_picker.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  Finder day(int month, int date) =>
      find.byKey(ValueKey(('range-day', DateTime(2026, month, date))));
  const open = ValueKey('open-range');

  Future<Future<DateTimeRange?> Function()> setup(WidgetTester tester) async {
    late Future<DateTimeRange?> selection;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('id'),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: open,
              onPressed: () => selection = Navigator.push<DateTimeRange>(
                context,
                MaterialPageRoute(
                  builder: (_) => ReportDateRangePicker(
                    first: DateTime(2026),
                    last: DateTime(2026, 12, 31),
                    initial: DateTimeRange(
                      start: DateTime(2026, 11, 9),
                      end: DateTime(2026, 11, 12),
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(open));
    await tester.pumpAndSettle();
    return () => selection;
  }

  bool highlighted(WidgetTester tester, int month, int date) =>
      (tester.widget<DecoratedBox>(day(month, date)).decoration
              as BoxDecoration)
          .color !=
      null;

  testWidgets(
    'M57 range highlights every day across calendar weeks and months',
    (tester) async {
      final result = await setup(tester);
      await tester.tap(day(11, 26));
      final local = MaterialLocalizations.of(tester.element(day(11, 26)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(local.nextMonthTooltip));
      await tester.pumpAndSettle();
      await tester.tap(day(12, 6));
      await tester.pumpAndSettle();
      expect(highlighted(tester, 12, 1), isTrue);
      expect(highlighted(tester, 12, 5), isTrue);
      expect(highlighted(tester, 12, 7), isFalse);
      await tester.tap(find.byTooltip(local.previousMonthTooltip));
      await tester.pumpAndSettle();
      expect(highlighted(tester, 11, 25), isFalse);
      expect(highlighted(tester, 11, 29), isTrue);
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(
        await result(),
        DateTimeRange(
          start: DateTime(2026, 11, 26),
          end: DateTime(2026, 12, 6),
        ),
      );
    },
  );

  testWidgets(
    'M57 hold previews reverse range while swipe and cancel remain usable',
    (tester) async {
      final result = await setup(tester);
      final gesture = await tester.startGesture(tester.getCenter(day(11, 21)));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 30));
      await gesture.moveTo(tester.getCenter(day(11, 6)));
      await tester.pump();
      expect(highlighted(tester, 11, 14), isTrue);
      expect(highlighted(tester, 11, 4), isFalse);
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.drag(find.byType(PageView), const Offset(-460, 0));
      await tester.pumpAndSettle();
      expect(day(12, 1), findsOneWidget);
      final local = MaterialLocalizations.of(tester.element(day(12, 1)));
      await tester.tap(find.byTooltip(local.cancelButtonLabel));
      await tester.pumpAndSettle();
      expect(await result(), isNull);
    },
  );
}
