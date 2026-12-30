import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_favorites_sheet.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/sale_returns_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/receivables/presentation/receivables_screen.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'widget_database_fixture.dart';

const _emptyTitle = 'Belum ada barang favorit';
const _emptyHelp =
    'Mulai lakukan penjualan. Barang yang sering terjual akan otomatis muncul di sini.';
const _long =
    'Kopi campuran arabika pilihan kemasan isi ulang – varian gula aren 750 g';

Widget cashierTestApp(Widget home, {ThemeData? theme}) => MaterialApp(
  home: home,
  theme: theme,
  locale: const Locale('id'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
);

/// Exercises the same presentation code on host and Android fixture devices.
void m572FavoriteSuite({bool sampleFrames = false}) {
  testWidgets('D-03 loading, empty, unavailable, failure and sale refresh', (
    tester,
  ) async {
    final changes = StreamController<void>.broadcast(sync: true);
    Future<void> refresh() async {
      changes.add(null);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 121)),
      );
      await tester.pump(const Duration(milliseconds: 121));
      await tester.pump();
    }

    var next = Completer<CashierFavoriteSelection>();
    var calls = 0;
    const empty = (items: <CashierProduct>[], hasRankedHistory: false);
    final draft = _draft();
    await tester.pumpWidget(
      cashierTestApp(
        Scaffold(
          body: CashierFavoritesBar(
            draft: draft,
            expanded: false,
            onToggle: () {},
            load: (_) {
              calls++;
              return next.future;
            },
            changes: changes.stream,
            onAdd: (_) {},
          ),
        ),
      ),
    );
    expectSync(
      find.byKey(const ValueKey('cashier-favorites-loading')),
      findsOneWidget,
    );
    expectSync(find.text(_emptyTitle), findsNothing);
    next.complete(empty);
    await tester.pumpAndSettle();
    expectSync(find.text(_emptyTitle), findsOneWidget);
    expectSync(find.text(_emptyHelp), findsOneWidget);
    expectSync(find.byIcon(Icons.shopping_basket_outlined), findsOneWidget);

    next = Completer<CashierFavoriteSelection>();
    await refresh();
    expectSync(find.text(_emptyTitle), findsNothing);
    final item = _favorite(_long, 25750);
    next.complete((items: [item], hasRankedHistory: true));
    await tester.pumpAndSettle();
    expectSync(
      find.byKey(ValueKey('cashier-favorite-${item.id.value}')),
      findsOneWidget,
    );
    expectSync(find.text(_emptyHelp), findsNothing);
    expectSync(calls, 2);

    next = Completer<CashierFavoriteSelection>();
    await refresh();
    next.complete((items: <CashierProduct>[], hasRankedHistory: true));
    await tester.pumpAndSettle();
    expectSync(
      find.text('Barang favorit sedang tidak tersedia untuk dijual'),
      findsOneWidget,
    );
    expectSync(find.text(_emptyTitle), findsNothing);

    next = Completer<CashierFavoriteSelection>();
    await refresh();
    next.completeError(StateError('synthetic query failure'));
    await tester.pumpAndSettle();
    expectSync(find.text('Barang favorit gagal dimuat'), findsOneWidget);
    expectSync(find.text(_emptyTitle), findsNothing);
    next = Completer<CashierFavoriteSelection>()..complete(empty);
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    expectSync(find.text(_emptyTitle), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await changes.close();
  });

  testWidgets(
    'D-03 natural row heights, aligned prices and full variant identity',
    (tester) async {
      final draft = _draft();
      final items = [
        _favorite('Teh', 1000),
        _favorite(_long, 25750, size: true),
        _favorite('Roti', 5000),
        _favorite('Sabun', 3000),
        if (sampleFrames)
          for (var i = 0; i < 4; i++) _favorite('Produk favorit $i', 2000 + i),
      ];
      final control = ValueNotifier((false, 1.0));
      addTearDown(control.dispose);
      final initialSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 680);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      CashierProduct? added;
      final result = Future.value((items: items, hasRankedHistory: true));
      await tester.pumpWidget(
        cashierTestApp(
          Scaffold(
            body: ValueListenableBuilder(
              valueListenable: control,
              builder: (context, value, _) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(value.$2)),
                child: SingleChildScrollView(
                  child: CashierFavoritesBar(
                    draft: draft,
                    expanded: value.$1,
                    onToggle: () => control.value = (!value.$1, value.$2),
                    load: (_) => result,
                    onAdd: (product) => added = product,
                  ),
                ),
              ),
            ),
          ),
          theme: ThemeData.dark(),
        ),
      );
      await tester.pumpAndSettle();
      Rect card(int index) => tester.getRect(
        find.byKey(ValueKey('cashier-favorite-${items[index].id.value}')),
      );
      const toggle = ValueKey('cashier-favorites-size');
      expectSync(card(0).height, card(1).height);
      expectSync(card(0).top, card(1).top);
      expectSync(find.byTooltip(_long), findsOneWidget);
      final longTitle = tester.widget<Text>(find.text(_long));
      expectSync(longTitle.semanticsLabel, _long);
      await tester.tap(
        find.byKey(ValueKey('cashier-favorite-${items[0].id.value}')),
      );
      expectSync(added?.id, items[0].id);
      await tester.tap(find.byKey(toggle));
      await tester.pumpAndSettle();
      expectSync(card(0).height, card(1).height);
      expectSync(card(0).top, card(1).top);
      expectSync(card(2).height, card(3).height);
      expectSync(card(2).height, lessThan(card(0).height));
      Finder price(int index) => find.descendant(
        of: find.byKey(ValueKey('cashier-favorite-${items[index].id.value}')),
        matching: find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? '').startsWith('Rp'),
        ),
      );
      expectSync(
        tester.getRect(price(0)).bottom,
        tester.getRect(price(1)).bottom,
      );
      control.value = (true, 2);
      await tester.pumpAndSettle();
      expectSync(card(1).top, greaterThan(card(0).bottom));
      expectSync(card(0).width, card(1).width);
      expectSync(card(1).height, greaterThan(card(0).height));

      tester.view.physicalSize = const Size(680, 320);
      control.value = (true, 1.25);
      await tester.pumpAndSettle();
      expectSync(card(0).height, card(1).height);
      expectSync(card(0).top, card(1).top);
      expectSync(tester.takeException(), isNull);
      if (initialSize.width >= 240) {
        tester.view.physicalSize = initialSize;
        control.value = (true, 1);
        await tester.pumpAndSettle();
        expectSync(tester.takeException(), isNull);
      }
      debugPrint(
        'D2_FAVORITE_VIEWPORT ${initialSize.width}x${initialSize.height}',
      );
      if (sampleFrames) {
        final frames = <FrameTiming>[];
        final binding = SchedulerBinding.instance;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)),
        );
        binding.addTimingsCallback(frames.addAll);
        try {
          for (var i = 0; i < 16; i++) {
            control.value = (i.isOdd, 1);
            await tester.pump();
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 1200)),
          );
        } finally {
          binding.removeTimingsCallback(frames.addAll);
        }
        int p95(Duration Function(FrameTiming) duration) {
          final samples =
              frames.map((frame) => duration(frame).inMicroseconds).toList()
                ..sort();
          return samples.isEmpty
              ? 0
              : samples[(samples.length * 0.95).ceil() - 1];
        }

        debugPrint(
          'D2_FAVORITE_FRAMES samples=${frames.length} build_p95_us=${p95((f) => f.buildDuration)} raster_p95_us=${p95((f) => f.rasterDuration)}',
        );
      }
    },
  );
}

CartSnapshot _draft() => CartSnapshot(
  id: const IdGenerator().next(),
  revision: 0,
  lines: [],
  currency: CurrencyPolicy.forCode('IDR'),
  input: const CheckoutInput(),
);

CashierProduct _favorite(String label, int price, {bool size = false}) =>
    CashierProduct({
      'id': const IdGenerator().next().value,
      'name': label.split(' ').first,
      'group_display_name': label,
      'selling_price_rupiah': price,
      'currency_code': 'IDR',
      'currency_scale': 0,
      if (size) ...{'size_milli': 750000, 'size_unit': 'g'},
    }, 2);

void m572CashierMenuSuite(
  Future<AppServices> Function() fixture,
  Future<void> Function(AppServices) cleanup, {
  required Future<void> Function(AppServices) authorize,
  TargetPlatform? platform,
}) {
  testWidgets(
    'D-01 both menu routes survive every visibility and catalog state',
    (tester) async {
      final app = (await tester.runAsync(fixture))!;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      if (platform != null) debugDefaultTargetPlatformOverride = platform;
      final storeName = await tester.runAsync(
        () async => (await app.settings.cashierInfo())['name'] as String,
      );
      final navigator = GlobalKey<NavigatorState>();
      Future<void> settle() async {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      try {
        for (final populated in [false, true]) {
          if (populated) {
            await drainWidgetDatabase(tester, () async {
              await authorize(app);
              final item = await app.inventory.create(
                ProductInput(
                  name: 'Synthetic D2 item',
                  sellingPrice: Rupiah(5000),
                ),
                initialQuantity: 3,
                unitCost: CostAmount.fromRupiah(Rupiah(2500)),
              );
              final cart = await app.cart.open();
              await app.cart.add(cart.id, item);
            });
          }
          for (final debts in [false, true]) {
            for (final returns in [false, true]) {
              await tester.pumpWidget(const SizedBox());
              await drainWidgetDatabase(tester, () async {
                await authorize(app);
                final profile = await app.settings.storeProfile();
                await app.settings.saveStoreUiPreferences(
                  profile.values.ui.copyWith(
                    debts: debts,
                    returns: returns,
                    credit: true,
                    favorites: true,
                  ),
                  expectedRevision: profile.revision,
                );
                expectSync(
                  (await app.settings.storeUiPreferences()).credit,
                  isTrue,
                );
              });
              await tester.pumpWidget(
                MultiProvider(
                  providers: [
                    Provider<AppServices>.value(value: app),
                    ChangeNotifierProvider(
                      create: (_) => ManagementSessionProvider(app.management),
                    ),
                  ],
                  child: MaterialApp(
                    navigatorKey: navigator,
                    locale: const Locale('id'),
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    home: const CashierScreen(),
                  ),
                ),
              );
              final more = find.byKey(const ValueKey('cashier-more'));
              for (var i = 0; i < 20; i++) {
                if (find.text(_emptyTitle).evaluate().isNotEmpty &&
                    find.byTooltip(storeName!).evaluate().isNotEmpty) {
                  break;
                }
                await settle();
              }
              expectSync(
                find.text(_emptyTitle),
                findsOneWidget,
                reason: tester
                    .widgetList<Text>(find.byType(Text))
                    .map((text) => text.data)
                    .join(' | '),
              );
              final viewport = tester.state<ScrollableState>(
                find
                    .descendant(
                      of: find.byKey(
                        const ValueKey('cashier-products-viewport'),
                      ),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
              viewport.position.jumpTo(viewport.position.maxScrollExtent);
              await settle();
              expectSync(
                find.byKey(const ValueKey('cashier-receivables')),
                debts ? findsOneWidget : findsNothing,
              );
              expectSync(
                find.byKey(const ValueKey('cashier-sale-returns')),
                returns ? findsOneWidget : findsNothing,
              );
              tester
                  .state<NestedScrollViewState>(
                    find.byKey(const ValueKey('cashier-header-viewport')),
                  )
                  .outerController
                  .jumpTo(0);
              await settle();
              expectSync(more.hitTestable(), findsOneWidget);
              final cart = tester.element(more).read<CartProvider>().snapshot!;
              expectSync(cart.lines, hasLength(populated ? 1 : 0));
              for (final (key, route) in [
                ('cashier-menu-receivables', ReceivablesScreen),
                ('cashier-menu-sale-returns', SaleReturnsScreen),
              ]) {
                await tester.tap(more);
                await settle();
                expectSync(
                  find.byKey(const ValueKey('cashier-menu-receivables')),
                  findsOneWidget,
                );
                expectSync(
                  find.byKey(const ValueKey('cashier-menu-sale-returns')),
                  findsOneWidget,
                );
                await tester.tap(find.byKey(ValueKey(key)));
                await settle();
                expectSync(find.byType(route), findsOneWidget);
                navigator.currentState!.pop();
                await settle();
              }
            }
          }
        }
      } finally {
        await tester.pumpWidget(const SizedBox());
        debugDefaultTargetPlatformOverride = previousPlatform;
        await drainWidgetDatabase(tester, () => cleanup(app));
      }
    },
  );
}
