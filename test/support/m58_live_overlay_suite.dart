import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/catalog/application/live_search_schedule.dart';
import 'package:kasir_app/features/catalog/presentation/live_product_overlay.dart';

void m58LiveOverlaySuite() {
  test('M58 search backs off under pressure and recovers gradually', () {
    final performance = SearchPerformance();
    const slowRead = Duration(milliseconds: 180);
    const fastRead = Duration(milliseconds: 20);
    for (var read = 0; read < 3; read++) {
      performance.observe(slowRead);
    }
    expect(performance.profile, SearchProfile.lite);
    expect(performance.typoLimit, 100);
    expect(performance.debounce, const Duration(milliseconds: 300));
    for (var read = 0; read < 19; read++) {
      performance.observe(fastRead);
    }
    expect(performance.profile, SearchProfile.lite);
    performance.observe(fastRead);
    expect(performance.profile, SearchProfile.balanced);
    performance.pressure();
    expect(performance.profile, SearchProfile.lite);
  });

  testWidgets(
    'M58 overlay leaves the list in place and dismisses stale focus',
    (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var session = '';
      var selected = 0;
      late StateSetter change;
      const below = ValueKey('below-search');
      const result = ValueKey('floating-result');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (_, setState) {
                change = setState;
                return Column(
                  children: [
                    LiveProductOverlay(
                      focus: focus,
                      active: session.isNotEmpty,
                      loading: false,
                      session: session,
                      anchor: TextField(
                        focusNode: focus,
                        onChanged: (text) => change(() => session = text),
                        onTapOutside: (_) => focus.unfocus(),
                      ),
                      panel: ListTile(
                        key: result,
                        title: const Text('Fixture result'),
                        onTap: () {
                          selected++;
                          focus.unfocus();
                        },
                      ),
                    ),
                    const SizedBox(key: below, height: 48),
                  ],
                );
              },
            ),
          ),
        ),
      );
      final anchor = find.byType(TextField);
      final before = tester.getRect(find.byKey(below));
      await tester.enterText(anchor, 'first');
      await tester.pumpAndSettle();
      expectSync(find.byKey(result), findsOneWidget);
      expectSync(tester.getRect(find.byKey(below)), before);
      await tester.tap(find.byKey(result));
      await tester.pumpAndSettle();
      expectSync(selected, 1);
      expectSync(find.byKey(result), findsNothing);
      await tester.tap(anchor);
      await tester.pumpAndSettle();
      expectSync(find.byKey(result), findsNothing);
      await tester.enterText(anchor, 'second');
      await tester.pumpAndSettle();
      expectSync(find.byKey(result), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
