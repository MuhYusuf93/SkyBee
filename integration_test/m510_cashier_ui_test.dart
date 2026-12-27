import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'support/encrypted_fixture_factory.dart';
import '../test/support/m5164_talkback_checkpoint.dart';

/// Holds the next operation before any SQL, letting the real payment widget
/// cross its delay without sleeping or changing the test database.
final class _PaymentBarrier implements DatabaseGate {
  Completer<void>? pending;

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    final wait = pending;
    if (wait != null) await wait.future;
    return action();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'M510 cashier renders resolved tiers after exact entry and rapid repeats',
    (tester) async {
      tester.testTextInput.register();
      const traceFrames = bool.fromEnvironment('KASIR_M5163_CASHIER_FRAMES');
      final frames = <FrameTiming>[];
      final onTimings = frames.addAll;
      final displayHz = tester.view.display.refreshRate;
      Future<void> reportFrames(String phase) async {
        if (!traceFrames) return;
        // Timing callbacks arrive in batches. Let the engine deliver the last
        // frame before clearing the range for the following UI interaction.
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        final observed = List<FrameTiming>.of(frames);
        frames.clear();
        expect(observed, isNotEmpty, reason: phase);
        debugPrint(
          'M5163_CASHIER_FRAME_PHASE ${jsonEncode({'phase': phase, 'frames': observed.length, 'displayHz': displayHz})}',
        );
        for (var i = 0; i < observed.length; i += 12) {
          final batch = observed
              .skip(i)
              .take(12)
              .map(
                (frame) => [
                  frame.frameNumber,
                  frame.buildDuration.inMicroseconds,
                  frame.rasterDuration.inMicroseconds,
                  frame.totalSpan.inMicroseconds,
                ],
              )
              .toList();
          debugPrint(
            'M5163_CASHIER_FRAME_BATCH ${jsonEncode({'phase': phase, 'values': batch})}',
          );
        }
      }

      final factory = EncryptedFixtureFactory();
      final root = await Directory(
        await factory.getDatabasesPath(),
      ).createTemp('m510_cashier_ui_');
      final path = '${root.path}/m5_regression_510_2.db';
      const refinement = bool.fromEnvironment('KASIR_M5162_REFINEMENT_UI');
      final barrier = _PaymentBarrier();
      final coordinator = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        gate: refinement ? barrier : null,
      );
      final app = AppServices(coordinator);
      try {
        await app.management.configure('SYNTHETIC PRICING UI', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.growing,
          ),
        );
        final id = await app.inventory.create(
          ProductInput(
            name: 'Synthetic priced SKU',
            sku: '51049',
            sellingPrice: Rupiah(10000),
          ),
          initialQuantity: 60,
          unitCost: CostAmount.fromRupiah(Rupiah(4000)),
        );
        await app.pricing.saveTiers(
          id,
          (await app.inventory.detail(id)).revision,
          [const PricingTier(5, 8500), const PricingTier(10, 7500)],
        );
        final settings = await app.settings.preferences();
        final observer = RouteObserver<ModalRoute<dynamic>>();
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
                create: (_) => LocaleProvider(app.settings, settings),
              ),
            ],
            child: MaterialApp(
              navigatorObservers: [observer],
              locale: const Locale('en'),
              theme: kasirTheme(),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const CashierScreen(),
            ),
          ),
        );

        Future<void> ready(bool Function() condition, String action) async {
          final clock = Stopwatch()..start();
          while (!condition() && clock.elapsed < const Duration(seconds: 12)) {
            await Future<void>.delayed(const Duration(milliseconds: 12));
            await tester.pump();
          }
          expect(condition(), isTrue, reason: action);
        }

        final search = find.descendant(
          of: find.byKey(const ValueKey('cashier-product-search')),
          matching: find.byType(EditableText),
        );
        final item = find.byKey(ValueKey('cart-row-${id.value}'));
        await ready(
          () =>
              search.evaluate().isNotEmpty &&
              tester.widget<EditableText>(search).focusNode.hasFocus,
          'Load cashier and focus the exact search field',
        );
        if (traceFrames) tester.binding.addTimingsCallback(onTimings);
        await tester.enterText(search, '51049');
        final exact = Stopwatch()..start();
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await ready(
          () => item.evaluate().isNotEmpty,
          'Render exact SKU in cart',
        );
        final exactUs = exact.elapsedMicroseconds;
        await reportFrames('exactSearch');
        final cart = tester.element(item).read<CartProvider>();
        expect(cart.snapshot!.lines.single.quantity, 1);
        expect(cart.snapshot!.total.amountMinor, 10000);
        await talkBackCheckpoint(
          tester,
          'search-cart',
          RegExp('Synthetic priced SKU'),
        );
        final samples = <int>[];
        final itemTitle = find.descendant(
          of: item,
          matching: find.text('Synthetic priced SKU'),
        );
        for (var units = 2; units <= 22; units++) {
          final watch = Stopwatch()..start();
          await tester.ensureVisible(itemTitle);
          await tester.tap(itemTitle);
          await ready(
            () => !cart.busy && cart.snapshot!.lines.single.quantity == units,
            'Resolve and render quantity $units',
          );
          if (units > 2) samples.add(watch.elapsedMicroseconds);
          expect(
            cart.snapshot!.total.amountMinor,
            units *
                (units >= 10
                    ? 7500
                    : units >= 5
                    ? 8500
                    : 10000),
          );
        }
        await reportFrames('scrollAddAndWholesaleReprice');
        samples.sort();
        Map<String, Object?> operational = const {};
        if (const bool.fromEnvironment('KASIR_M5162_CASHIER_UI')) {
          final filter = find.byKey(const ValueKey('cashier-filter'));
          final camera = find.byKey(const ValueKey('cashier-camera'));
          final focus = tester.widget<EditableText>(search).focusNode;
          focus.unfocus();
          await tester.pump();
          expect(filter, findsOneWidget);
          expect(camera, findsOneWidget);
          final compact = tester.getSize(search).width;
          focus.requestFocus();
          await tester.pump();
          expect(filter, findsNothing);
          expect(camera, findsNothing);
          expect(tester.getSize(search).width, greaterThan(compact));
          focus.unfocus();

          await app.pricing.saveTiers(
            id,
            (await app.inventory.detail(id)).revision,
            [const PricingTier(5, 8500), const PricingTier(10, 8000)],
          );
          final previous = cart.snapshot!.total.amountMinor;
          expect(previous, 165000);
          final pay = find.widgetWithText(FilledButton, 'Pay');
          await tester.ensureVisible(pay);
          final payPosition = tester.getCenter(pay);
          await tester.tapAt(payPosition);
          await tester.tapAt(payPosition);
          final accept = find.widgetWithText(
            FilledButton,
            'Accept latest prices',
          );
          await ready(
            () => accept.evaluate().isNotEmpty,
            'Render price review',
          );
          final dialog = find.byType(AlertDialog);
          expect(dialog, findsOneWidget);
          final copy = tester
              .widgetList<Text>(
                find.descendant(of: dialog, matching: find.byType(Text)),
              )
              .map((widget) => widget.data)
              .toList();
          expect(copy, contains('Previous total Rp. 165.000'));
          expect(copy, contains('New total Rp. 176.000'));
          expect(copy, contains('Difference +Rp. 11.000'));
          await talkBackCheckpoint(
            tester,
            'price-review',
            'Accept latest prices',
          );
          final acceptTimer = Stopwatch()..start();
          await tester.tap(accept);
          await ready(
            () =>
                find.byType(CheckoutScreen).evaluate().isNotEmpty &&
                cart.snapshot!.total.amountMinor == 176000,
            'Review the new payable amount',
          );
          operational = {
            'schema': coordinator.schemaVersion,
            'focusHidesControls': true,
            'previous': previous,
            'reviewed': cart.snapshot!.total.amountMinor,
            'acceptToPaymentUs': acceptTimer.elapsedMicroseconds,
          };
          await reportFrames('focusAndPriceReview');
        }
        if (refinement) {
          final payment = find.byType(CheckoutScreen);
          Navigator.of(tester.element(payment)).pop();
          await tester.pumpAndSettle();
          expect(await cart.quantity(id, 1), isTrue);
          expect(cart.snapshot!.total.amountMinor, 10000);
          await app.inventory.edit(
            id,
            ProductInput(
              name: 'Synthetic priced SKU',
              sku: '51049',
              sellingPrice: Rupiah(11000),
            ),
            (await app.inventory.detail(id)).revision,
          );
          await tester.pump();
          final pay = find.widgetWithText(FilledButton, 'Pay');
          await tester.ensureVisible(pay);
          await tester.tap(pay);
          final accept = find.widgetWithText(
            FilledButton,
            'Accept latest prices',
          );
          await ready(
            () => accept.evaluate().isNotEmpty,
            'Review base-price edit',
          );
          expect(find.text('Previous total Rp. 10.000'), findsOneWidget);
          expect(find.text('New total Rp. 11.000'), findsOneWidget);
          expect(find.text('Difference +Rp. 1.000'), findsOneWidget);
          await tester.tap(accept);
          final confirm = find.byKey(const ValueKey('checkout-confirm'));
          await ready(
            () => confirm.evaluate().isNotEmpty,
            'Open reviewed payment',
          );
          final form = tester.element(confirm).read<CheckoutProvider>();
          await ready(
            () => form.roundingReady && form.drawerReady,
            'Load payment policies',
          );
          await form.exact();
          await tester.pump();
          expect(form.tender?.amountMinor, 11000);
          final release = barrier.pending = Completer<void>();
          try {
            await tester.tap(confirm);
            await tester.pump();
            expect(find.byType(CheckoutPendingStatus), findsNothing);
            await tester.pump(const Duration(milliseconds: 430));
            await ready(
              () => find.byType(CheckoutPendingStatus).evaluate().isNotEmpty,
              'Show delayed indeterminate checkout indicator',
            );
            expect(find.text('Waiting for database access…'), findsOneWidget);
            await talkBackCheckpoint(
              tester,
              'payment-progress',
              'Waiting for database access…',
            );
            expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
            expect(form.submitting, isTrue);
          } finally {
            release.complete();
            barrier.pending = null;
          }
          await ready(
            () => cart.snapshot?.completedId != null,
            'Commit reviewed payment',
          );
          await tester.pumpAndSettle();
          expect(find.byType(CheckoutPendingStatus), findsNothing);
          await reportFrames('basePriceAndCheckoutWait');
          final sale = await app.checkout.receipt(cart.snapshot!.completedId!);
          expect(sale.total.amountMinor, 11000);
          expect(sale.cashTender?.received.amountMinor, 11000);
          expect(
            await coordinator.read((db) => db.query('sale_transactions')),
            hasLength(1),
          );
          operational = {
            ...operational,
            'baseReviewMinor': 11000,
            'delayedIndicator': true,
            'paidMinor': sale.paid.amountMinor,
          };
        }
        expect(tester.takeException(), isNull);
        debugPrint(
          'M510_PRICING_RESULT ${jsonEncode({'exactSkuToCartUs': exactUs, 'uiAddSamples': samples.length, 'uiAddRepriceP50us': samples[9], 'uiAddRepriceP95us': samples[18], 'uiAddRepriceMaxUs': samples.last, 'units': 22, if (!refinement) 'total': cart.snapshot!.total.amountMinor, ...operational})}',
        );
      } finally {
        if (traceFrames) tester.binding.removeTimingsCallback(onTimings);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await coordinator.close();
        await factory.deleteDatabase(path);
        await root.delete(recursive: true);
      }
    },
  );
}
