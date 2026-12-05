import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog/presentation/product_selection_dialog.dart';
import 'package:kasir_app/l10n/app_localizations.dart';

void main() {
  Future<Map<String, dynamic>> masters(
    String kind,
    String query,
    Map<String, dynamic>? after, {
    String? selectedId,
  }) async => {'items': <Map<String, dynamic>>[], 'after': null};
  Future<void> open(
    WidgetTester tester, {
    ProductSelectionFilter initial = ProductSelectionFilter.none,
    required void Function(ProductSelectionFilter?) result,
    String language = 'en',
    double scale = 1,
    double keyboard = 0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result(
                  await showProductSelectionDialog(
                    context,
                    current: initial,
                    currency: CurrencyPolicy.forCode('IDR'),
                    loadMasters: masters,
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder field(String prefix) => find.byWidgetPredicate(
    (w) =>
        w is TextField && w.decoration?.labelText?.startsWith(prefix) == true,
  );
  testWidgets(
    'cancel preserves the active filter; reset only becomes active after Apply',
    (tester) async {
      final initial = ProductSelectionFilter(
        minimumPriceMinor: 12000,
        currencyCode: 'IDR',
      );
      ProductSelectionFilter? returned;
      var completed = false;
      await open(
        tester,
        initial: initial,
        result: (value) {
          returned = value;
          completed = true;
        },
      );
      await tester.ensureVisible(find.text('Reset filter draft'));
      await tester.tap(find.text('Reset filter draft'));
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(returned, isNull);
      expect(initial.minimumPriceMinor, 12000);
      await open(tester, initial: initial, result: (value) => returned = value);
      await tester.tap(find.text('Reset filter draft'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(returned, ProductSelectionFilter.none);
    },
  );
  testWidgets(
    'invalid negative input is a field error and reversed prices cannot be applied',
    (tester) async {
      ProductSelectionFilter? returned;
      await open(tester, result: (value) => returned = value);
      await tester.enterText(field('Minimum price'), '-5');
      await tester.tap(find.text('Apply'));
      await tester.pump();
      expect(find.textContaining('Enter a valid nonnegative'), findsOneWidget);
      expect(returned, isNull);
      await tester.enterText(field('Minimum price'), '20');
      await tester.enterText(field('Maximum price'), '10');
      await tester.tap(find.text('Apply'));
      await tester.pump();
      expect(
        find.text('The minimum must not exceed the maximum.'),
        findsOneWidget,
      );
      expect(returned, isNull);
      await tester.enterText(field('Maximum price'), '20');
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(returned!.minimumPriceMinor, 20);
      expect(returned!.maximumPriceMinor, 20);
    },
  );
  for (final language in ['id', 'en']) {
    testWidgets(
      'filter remains reachable on small screen, keyboard and large system font $language',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        ProductSelectionFilter? returned;
        await open(
          tester,
          result: (value) => returned = value,
          language: language,
          scale: 2,
          keyboard: 200,
        );
        final apply = find.text(language == 'id' ? 'Terapkan' : 'Apply');
        await tester.ensureVisible(apply);
        await tester.tap(apply);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(returned, ProductSelectionFilter.none);
      },
    );
  }
}
