import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/cashier/presentation/product_search_provider.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog/presentation/catalog_facet_picker.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'database_contract_suite.dart' show fixtureId, productRow;
import 'widget_database_fixture.dart';

/// Runs the cashier's real routes against a disposable host or SQLCipher store.
void m572SearchSuite(
  Future<AppServices> Function() fixture,
  Future<void> Function(AppServices) cleanup, {
  void Function(Map<String, Object?>)? report,
}) {
  final input = find.descendant(
    of: find.byKey(const ValueKey('cashier-product-search')),
    matching: find.byType(TextField),
  );
  final row = find.byKey(const ValueKey('cashier-search-row'));
  final camera = find.byKey(const ValueKey('cashier-camera'));
  final filterButton = find.byKey(const ValueKey('cashier-filter'));
  final global = find.byKey(const ValueKey('cashier-deep-search'));
  final deepQuery = find.byKey(const ValueKey('cashier-deep-query'));
  final deep = find.byType(DeepCashierSearchScreen);
  final cheap = EntityId(fixtureId(9001)), large = EntityId(fixtureId(9002));
  final group = EntityId(fixtureId(9010));
  final filter = ProductSelectionFilter(
    maximumPriceMinor: 15000,
    currencyCode: 'IDR',
  );
  Finder tile(EntityId id) => find.byWidgetPredicate(
    (widget) => widget is ListTile && widget.key == ValueKey(id),
  );

  Future<void> wait(
    WidgetTester tester,
    bool Function() ready,
    String reason,
  ) async {
    final elapsed = Stopwatch()..start();
    do {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 32));
    } while (!ready() && elapsed.elapsed < const Duration(seconds: 18));
    expectSync(ready(), isTrue, reason: reason);
  }

  Future<void> seed(AppServices app) => app.database.transaction((sql) async {
    await sql.insert('product_groups', {
      'id': group.value,
      'name': 'Kopi Rute',
    });
    for (final (number, name, price, size, barcode) in [
      (9001, 'Kopi Rute 400', 8000, 400000, '000009001'),
      (9002, 'Kopi Rute 800', 22000, 800000, '000009002'),
    ]) {
      final id = fixtureId(number);
      await sql.insert('products', {
        ...productRow(number, name, barcode: barcode),
        'selling_price_rupiah': price,
        'product_group_id': group.value,
        'size_milli': size,
        'size_unit': 'g',
        'stock_quantity': 10,
      });
      await sql.insert('stock_batches', {
        'id': fixtureId(number + 10),
        'product_id': id,
        'received_quantity': 10,
        'remaining_quantity': 10,
        'received_at': 1,
      });
    }
  }, inventoryChanged: true);

  void scenario(
    String name,
    Future<void> Function(WidgetTester, AppServices, GlobalKey<NavigatorState>)
    run,
  ) {
    testWidgets(name, (tester) async {
      tester.testTextInput.register();
      final app = (await tester.runAsync(fixture))!;
      final navigator = GlobalKey<NavigatorState>();
      final observer = RouteObserver<ModalRoute<dynamic>>();
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: observer,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              navigatorKey: navigator,
              navigatorObservers: [observer],
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const CashierScreen(),
            ),
          ),
        );
        await wait(tester, () {
          if (input.evaluate().isEmpty) return false;
          final context = tester.element(input);
          return context.read<CartProvider>().snapshot != null &&
              tester.widget<TextField>(input).focusNode!.hasFocus;
        }, 'Cashier and keyboard focus ready');
        await run(tester, app, navigator);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, () => cleanup(app));
      }
    });
  }

  scenario('D-05/D-06 revalidation, focus geometry and pointer selection', (
    tester,
    app,
    navigator,
  ) async {
    final nativeSize = tester.view.physicalSize / tester.view.devicePixelRatio;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cart = tester.element(input).read<CartProvider>();
    final search = tester.element(input).read<ProductSearchProvider>();
    FocusNode focus() => tester.widget<TextField>(input).focusNode!;
    await tester.pump();

    await tester.testTextInput.receiveAction(TextInputAction.search);
    expectSync(deep, findsNothing);
    expectSync(cart.snapshot!.lines, isEmpty);
    await tester.enterText(input, 'kopi');
    await tester.pump(const Duration(milliseconds: 330));
    await wait(
      tester,
      () => global.evaluate().isNotEmpty && !search.loading,
      'Empty catalogue has a completed query',
    );
    expectSync(search.results, isEmpty);

    await drainWidgetDatabase(tester, () => seed(app));
    search.setFilter(filter);
    await tester.pump(const Duration(milliseconds: 330));
    await wait(
      tester,
      () =>
          !search.loading &&
          search.results.singleOrNull?.id == cheap &&
          tile(cheap).evaluate().isNotEmpty,
      'Filtered product appears',
    );
    expectSync(tile(large), findsNothing);
    expectSync(camera, findsNothing);
    expectSync(filterButton, findsNothing);
    expectSync(tester.getSize(input).width, tester.getSize(row).width);
    final panel = find
        .ancestor(
          of: global,
          matching: find.byWidgetPredicate(
            (widget) => widget is Material && widget.elevation == 8,
          ),
        )
        .first;
    expectSync(tester.getSize(panel).width, tester.getSize(input).width);
    final field = tester.widget<TextField>(input).controller;

    focus().unfocus();
    await tester.pumpAndSettle();
    expectSync(camera, findsOneWidget);
    expectSync(filterButton, findsOneWidget);
    expectSync(global, findsNothing);
    expectSync(
      tester.getSize(input).width,
      lessThan(tester.getSize(row).width),
    );
    expectSync(field!.text, 'kopi');
    expectSync(search.filter, filter);

    await drainWidgetDatabase(
      tester,
      () => app.database.transaction((sql) async {
        await sql.update(
          'products',
          {'selling_price_rupiah': 9000, 'stock_quantity': 0},
          where: 'id=?',
          whereArgs: [cheap.value],
        );
        await sql.update(
          'stock_batches',
          {'remaining_quantity': 0},
          where: 'product_id=?',
          whereArgs: [cheap.value],
        );
      }, inventoryChanged: true),
    );
    final resumed = Stopwatch()..start();
    await tester.tap(input);
    await tester.pump();
    expectSync(search.results, isEmpty);
    await wait(
      tester,
      () =>
          tile(cheap).evaluate().isNotEmpty &&
          search.results.singleOrNull?.saleable == 0,
      'Fresh stock and price after blur',
    );
    resumed.stop();
    expectSync(search.results.single.price.amountMinor, 9000);
    expectSync(tester.widget<ListTile>(tile(cheap)).onTap, isNull);
    if (report != null) {
      final warm = <int>[];
      for (var attempt = 0; attempt < 6; attempt++) {
        focus().unfocus();
        await tester.pumpAndSettle();
        final timer = Stopwatch()..start();
        await tester.tap(input);
        await wait(
          tester,
          () => !search.loading && tile(cheap).evaluate().isNotEmpty,
          'Refocus restores the filtered result',
        );
        warm.add(timer.elapsedMicroseconds);
      }
      report({
        'viewport_dp': [nativeSize.width, nativeSize.height],
        'refocus_after_inventory_us': resumed.elapsedMicroseconds,
        'warm_refocus_us': warm,
      });
    }

    tester.view.physicalSize = const Size(1000, 720);
    await tester.pumpAndSettle();
    expectSync(tester.widget<TextField>(input).controller, same(field));
    expectSync(focus().hasFocus, isTrue);
    expectSync(tester.getSize(input).width, tester.getSize(row).width);
    expectSync(tester.getSize(input).width, lessThan(600));
    expectSync(tester.getSize(panel).width, tester.getSize(input).width);
    final draftId = cart.snapshot!.id;
    search.setFilter(ProductSelectionFilter.none);
    await tester.pump(const Duration(milliseconds: 350));
    await wait(
      tester,
      () => tile(large).evaluate().isNotEmpty,
      'Sellable variant in split pane',
    );
    final start = await tester.startGesture(tester.getCenter(tile(large)));
    await tester.pump();
    expectSync(focus().hasFocus, isTrue);
    await start.up();
    await wait(
      tester,
      () => cart.snapshot!.lines.length == 1 && field.text.isEmpty,
      'Tap reaches the product once before panel closes',
    );
    expectSync(cart.snapshot!.id, draftId);
    expectSync(cart.snapshot!.lines.single.quantity, 1);
    expectSync(global, findsNothing);
    expectSync(tester.takeException(), isNull);
  });

  scenario('E.2 Quick Search accepts repeated submissions without refocusing', (
    tester,
    app,
    navigator,
  ) async {
    await drainWidgetDatabase(tester, () => seed(app));
    final field = tester.widget<TextField>(input);
    final cart = tester.element(input).read<CartProvider>();
    final editor = tester.state<EditableTextState>(find.byType(EditableText));
    int units() => cart.snapshot!.lines.singleOrNull?.quantity ?? 0;
    Future<void> scan(String code) async {
      expectSync(field.focusNode!.hasFocus, isTrue);
      expectSync(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(editor),
      );
      final start = tester.testTextInput.log.length;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: code,
          selection: TextSelection.collapsed(offset: code.length),
        ),
      );
      await tester.pump();
      expectSync(
        field.controller!.text,
        code,
        reason: tester.testTextInput.log
            .skip(start)
            .map((call) => call.method)
            .join(', '),
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    }

    await scan('000009001');
    await wait(
      tester,
      () => units() == 1 && !cart.busy,
      'First scan adds once',
    );
    expectSync(field.controller!.text, isEmpty);
    await scan('000009001');
    await wait(
      tester,
      () => units() == 2 && !cart.busy,
      'Repeat scan adds once',
    );
    const unknown = '000009009';
    await scan(unknown);
    await wait(
      tester,
      () => find.text('Barang tidak ditemukan.').evaluate().isNotEmpty,
      'Unknown code is explicitly rejected',
    );
    expectSync(
      field.controller!.selection,
      const TextSelection(baseOffset: 0, extentOffset: 9),
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expectSync(units(), 2);
    await scan('000009001');
    await wait(
      tester,
      () => units() == 3 && !cart.busy,
      'Scan after rejection',
    );
    expectSync(deep, findsNothing);
  });

  scenario(
    'D-04 Global and Scoped edits stay private while the cart is shared',
    (tester, app, navigator) async {
      await drainWidgetDatabase(tester, () => seed(app));
      final search = tester.element(input).read<ProductSearchProvider>();
      final cart = tester.element(input).read<CartProvider>();
      final draftId = cart.snapshot!.id;
      search.setFilter(filter);
      await tester.enterText(input, 'kopi');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 360));
      await wait(
        tester,
        () => global.evaluate().isNotEmpty && tile(cheap).evaluate().isNotEmpty,
        'Search suffix preserves manual text in Quick Search',
      );
      expectSync(deep, findsNothing);
      expectSync(cart.snapshot!.lines, isEmpty);
      await tester.tap(global);
      await wait(
        tester,
        () =>
            deepQuery.evaluate().isNotEmpty &&
            tile(cheap).evaluate().isNotEmpty,
        'Global starts with the cashier filter',
      );
      expectSync(tester.widget<TextField>(deepQuery).controller!.text, 'kopi');
      expectSync(
        tester.widget<DeepCashierSearchScreen>(deep).global.selection,
        filter,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expectSync(tile(large), findsNothing);
      String label(String key) => tr(tester.element(deep), key);
      await tester.tap(
        find.widgetWithText(TextButton, label('selectionClear')),
      );
      await tester.enterText(deepQuery, '800');
      await tester.pump(const Duration(milliseconds: 350));
      await wait(
        tester,
        () => tile(large).evaluate().isNotEmpty,
        'Edited Global finds other SKU',
      );
      await tester.ensureVisible(tile(large));
      await tester.tap(tile(large));
      await wait(
        tester,
        () => cart.snapshot!.lines.singleOrNull?.quantity == 1,
        'Deep Search adds to the shared draft without popping',
      );
      expectSync(deep, findsOneWidget);
      expectSync(search.filter, filter);
      expectSync(search.query, 'kopi');

      navigator.currentState!.pop();
      await wait(
        tester,
        () => deep.evaluate().isEmpty && tile(cheap).evaluate().isNotEmpty,
        'Quick results restore after Global',
      );
      expectSync(tester.widget<TextField>(input).controller!.text, 'kopi');
      expectSync(tile(large), findsNothing);
      await tester.tap(find.byTooltip(tr(tester.element(input), 'deepLayers')));
      await wait(
        tester,
        () =>
            deepQuery.evaluate().isNotEmpty &&
            tile(large).evaluate().isNotEmpty,
        'Scoped starts without the unrelated price filter',
      );
      expectSync(tester.widget<TextField>(deepQuery).controller!.text, isEmpty);
      expectSync(tester.widget<DeepCashierSearchScreen>(deep).group, group);

      final size = find.widgetWithText(
        OutlinedButton,
        label('storeProfileSingleSize'),
      );
      await wait(
        tester,
        () => size.evaluate().isNotEmpty,
        'Scoped size facets arrive',
      );
      await tester.ensureVisible(size);
      await tester.tap(size);
      await wait(
        tester,
        () => find.byType(CatalogFacetPicker).evaluate().isNotEmpty,
        'Scoped facet picker opens',
      );
      final option = find.ancestor(
        of: find.textContaining('800 g ('),
        matching: find.byType(CheckboxListTile),
      );
      await wait(
        tester,
        () => option.evaluate().isNotEmpty,
        '800 g option available',
      );
      await tester.tap(option);
      await tester.tap(find.widgetWithText(FilledButton, label('save')));
      await wait(
        tester,
        () =>
            tile(large).evaluate().isNotEmpty && tile(cheap).evaluate().isEmpty,
        'Local facet filters the group',
      );
      navigator.currentState!.pop();
      await wait(
        tester,
        () => deep.evaluate().isEmpty && tile(cheap).evaluate().isNotEmpty,
        'Quick filter survives Scoped edits',
      );
      expectSync(tester.widget<TextField>(input).controller!.text, 'kopi');
      expectSync(search.filter, filter);
      expectSync(cart.snapshot!.id, draftId);
      expectSync(cart.snapshot!.lines.single.product.id, large);
      expectSync(cart.snapshot!.lines.single.quantity, 1);

      await tester.enterText(input, 'TEST-9001');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await wait(
        tester,
        () => cart.snapshot!.lines.length == 2 && !cart.busy,
        'Exact SKU adds once despite repeated suffix',
      );
      await tester.enterText(input, '000009001');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
      await wait(
        tester,
        () =>
            cart.snapshot!.lines.any(
              (line) => line.product.id == cheap && line.quantity == 2,
            ) &&
            !cart.busy,
        'Exact barcode adds once despite repeated suffix',
      );
      expectSync(deep, findsNothing);
    },
  );
}
