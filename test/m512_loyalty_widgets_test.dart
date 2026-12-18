import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/application/loyalty_admin.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/loyalty/presentation/loyalty_settings_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  for (final lang in ['id', 'en']) {
    testWidgets(
      'M512 $lang price chooser and member checkout share one draft at 320px 2×',
      (tester) async {
        final fixture = await tester.runAsync(_fixture);
        final app = fixture!.app;
        final l = lang == 'id'
            ? await AppLocalizations.delegate.load(const Locale('id'))
            : await AppLocalizations.delegate.load(const Locale('en'));
        final key = GlobalKey<NavigatorState>();
        final observer = RouteObserver<ModalRoute<dynamic>>();
        try {
          tester.testTextInput.register();
          tester.view
            ..physicalSize = const Size(320, 680)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final options = await tester.runAsync(app.settings.preferences);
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
                ChangeNotifierProvider(
                  create: (_) => LocaleProvider(app.settings, options!),
                ),
              ],
              child: MaterialApp(
                navigatorKey: key,
                navigatorObservers: [observer],
                locale: Locale(lang),
                theme: kasirTheme(),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: const CashierScreen(),
              ),
            ),
          );
          CartProvider? cart() {
            final element = find
                .text(fixture.productName)
                .evaluate()
                .firstOrNull;
            return element?.read<CartProvider>();
          }

          await _until(
            tester,
            () => cart()?.snapshot?.id == fixture.draft,
            'cashier ready',
          );
          final cashierCart = cart()!;
          final line = find.byKey(
            ValueKey('cart-price-choice-${fixture.sku.value}'),
          );
          await _reveal(tester, line);
          final popup = tester
              .state<
                PopupMenuButtonState<({CartPriceChoice choice, bool wholesale})>
              >(line);
          expect(popup.widget.enabled, isTrue);
          popup.showButtonMenu();
          final general = find.widgetWithText(
            PopupMenuItem<({CartPriceChoice choice, bool wholesale})>,
            l.m512General,
          );
          await _until(
            tester,
            () => general.evaluate().isNotEmpty,
            'price options',
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(general.hitTestable());
          await tester.pump(const Duration(milliseconds: 400));
          await _until(tester, () {
            expect(cashierCart.error, isNull);
            return cashierCart.snapshot?.lines.single.priceChoice ==
                CartPriceChoice.general;
          }, 'general price mode');
          expect(cashierCart.snapshot!.total.amountMinor, 10000);

          final memberLabel = find.textContaining(fixture.memberName);
          await _reveal(tester, memberLabel);
          await tester.tap(memberLabel);
          await _until(
            tester,
            () => find
                .widgetWithText(TextButton, l.m510General)
                .evaluate()
                .isNotEmpty,
            'member picker',
          );
          await tester.tap(find.widgetWithText(TextButton, l.m510General).last);
          await _until(
            tester,
            () => cashierCart.snapshot?.input.customer.id == null,
            'member detached',
          );
          await _reveal(tester, find.text(l.m510MemberChoose));
          await tester.tap(find.text(l.m510MemberChoose));
          await _until(
            tester,
            () => find
                .widgetWithText(ListTile, fixture.memberName)
                .evaluate()
                .isNotEmpty,
            'member result',
          );
          final hitMember = find.widgetWithText(ListTile, fixture.memberName);
          await tester.pump(const Duration(milliseconds: 400));
          await _reveal(tester, hitMember);
          await tester.tap(hitMember.hitTestable());
          await _until(
            tester,
            () => cashierCart.snapshot?.input.customer.id == fixture.member,
            'member linked',
          );
          expect(cashierCart.snapshot!.id, fixture.draft);

          await tester.tap(find.widgetWithText(FilledButton, l.pay));
          await _until(
            tester,
            () =>
                find.text(l.pay).evaluate().isNotEmpty &&
                find
                    .byKey(const ValueKey('checkout-confirm'))
                    .evaluate()
                    .isNotEmpty,
            'checkout',
          );
          final redeem = find.widgetWithText(TextButton, l.m512Redeem);
          await _reveal(tester, redeem);
          await tester.tap(redeem);
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(find.widgetWithText(TextButton, l.m512MaxRedeem));
          await tester.tap(find.widgetWithText(FilledButton, l.m512Redeem));
          await _until(
            tester,
            () => find.textContaining(l.m512Discount).evaluate().isNotEmpty,
            'discount preview',
          );
          final state = cashierCart.snapshot!;
          expect(state.total.amountMinor, 9500);
          expect(state.input.customer.id, fixture.member);
          expect(tester.takeException(), isNull);
        } finally {
          await _closeFixture(tester, app, fixture.root);
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );

    testWidgets(
      'M512 $lang owner review at 320px 2×',
      (tester) async {
        final fixture = (await tester.runAsync(_fixture))!;
        final app = fixture.app;
        final l = await AppLocalizations.delegate.load(Locale(lang));
        tester.view
          ..physicalSize = const Size(320, 680)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        try {
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                Provider<AppServices>.value(value: app),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
              ],
              child: MaterialApp(
                locale: Locale(lang),
                theme: kasirTheme(),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: const LoyaltySettingsScreen(),
              ),
            ),
          );
          await _until(
            tester,
            () =>
                find.byType(ListView).evaluate().isNotEmpty &&
                find.byType(LinearProgressIndicator).evaluate().isEmpty,
            'owner configuration',
          );
          final points = find.widgetWithText(
            SwitchListTile,
            l.m512EnablePoints,
          );
          final review = find.widgetWithText(FilledButton, l.m512Simulate);
          final position = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(ListView),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          // Jump inside the settings list so a drag cannot land in an editor.
          for (final control in [points, review]) {
            for (var i = 0; i < 30 && control.evaluate().isEmpty; i++) {
              final next = (position.pixels + position.viewportDimension / 2)
                  .clamp(0.0, position.maxScrollExtent);
              if (next == position.pixels) break;
              position.jumpTo(next);
              await tester.pump();
            }
            expect(control, findsOneWidget);
            await tester.ensureVisible(control);
            await tester.pump();
          }
          await tester.tap(review.hitTestable());
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text(l.m512ReviewHelp), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          await _closeFixture(tester, app, fixture.root);
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

Future<void> _closeFixture(
  WidgetTester tester,
  AppServices app,
  Directory root,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  // The payment form can still have a draft write queued in FakeAsync.
  // Drain it with frames before awaiting an actual filesystem cleanup.
  var done = false;
  final closing = app.database.close().whenComplete(() => done = true);
  await _until(tester, () => done, 'fixture database close');
  await closing;
  await tester.runAsync(() => root.delete(recursive: true));
}

Future<void> _until(
  WidgetTester tester,
  bool Function() ready,
  String label,
) async {
  for (var i = 0; i < 160; i++) {
    await tester.pump(const Duration(milliseconds: 30));
    if (ready()) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 12)),
    );
  }
  final visible = tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data)
      .nonNulls
      .join(' | ');
  fail('Timed out waiting for $label. Screen: $visible');
}

Future<void> _reveal(WidgetTester tester, Finder visible) async {
  if (visible.hitTestable().evaluate().isNotEmpty) return;
  if (visible.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(visible, 160, scrollable: scrollable);
  }
  await tester.ensureVisible(visible);
  await tester.pump(const Duration(milliseconds: 100));
}

Future<
  ({
    AppServices app,
    Directory root,
    EntityId draft,
    EntityId member,
    EntityId sku,
    String memberName,
    String productName,
  })
>
_fixture() async {
  final root = await Directory.systemTemp.createTemp('m512_widget_');
  final db = DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${root.path}/fixture.db',
  );
  final app = AppServices(db);
  await app.management.configure('SYNTHETIC UI', '0001', '0001');
  await app.management.unlock('0001');
  await app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.advanced,
    ),
  );
  const memberName = 'Synthetic Person', productName = 'Synthetic Item';
  final person = await app.members.create(
    const MemberInput(name: memberName, phone: '081230000031'),
    requestId: const IdGenerator().next(),
  );
  await app.pricing.saveCategory('Reseller', 2000, 0);
  final category = (await app.pricing.categories()).items.single;
  await app.pricing.assignCategory(person.id, null, category.id);
  await app.loyalty.save(0, const PointRules(enabled: true), const TierRules());
  await app.management.reauthenticate('0001', LoyaltyAdmin.adjustmentPurpose);
  await app.loyalty.adjust(person.id, 'test:5', 0, 5, 'Synthetic balance');
  final sku = await app.inventory.create(
    ProductInput(name: productName, sellingPrice: Rupiah(10000)),
    initialQuantity: 10,
    unitCost: CostAmount.fromRupiah(Rupiah(1000)),
  );
  final draft = await app.cart.open();
  await app.cart.add(draft.id, sku);
  await app.cart.selectMember(draft.id, CustomerChoice(id: person.id));
  return (
    app: app,
    root: root,
    draft: draft.id,
    member: person.id,
    sku: sku,
    memberName: memberName,
    productName: productName,
  );
}
