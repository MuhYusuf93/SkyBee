import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/product_search_provider.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'support/m53_cashier_lock_suite.dart' show CashierSyntheticScreens;
import 'package:kasir_app/features/management/presentation/management_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/management/presentation/pin_screen.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/inventory/presentation/product_form.dart';
import 'package:kasir_app/features/reports/presentation/reports_screen.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/features/settings/presentation/appearance_screen.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  for (final language in ['id', 'en']) {
    testWidgets(
      'live appearance preserves cart/filter/auth and scan bypass $language',
      (tester) async {
        tester.view.physicalSize = const Size(320, 780);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? localPreferences;
        binding.defaultBinaryMessenger.setMockMethodCallHandler(
          KasirPlatform.channel,
          (call) async {
            if (call.method == 'appearanceRead') return localPreferences;
            if (call.method == 'appearanceWrite') {
              localPreferences = (call.arguments as Map)['value'] as String;
              return true;
            }
            throw MissingPluginException();
          },
        );
        final directory = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('skybee_appearance_cashier_'),
        ))!;
        late DatabaseCoordinator db;
        late AppServices app;
        late EntityId product;
        Future<void> waitFor(Finder finder) async {
          for (var n = 0; n < 150; n++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
            if (finder.evaluate().isNotEmpty) return;
          }
          final labels = tester
              .widgetList<Text>(find.byType(Text))
              .map((w) => w.data)
              .whereType<String>()
              .take(12)
              .join(' | ');
          fail('Cashier target unavailable: $finder; $labels');
        }

        Future<void> drive(Future<void> Function() action) async {
          var completed = false;
          Object? failure;
          action().then<void>(
            (_) => completed = true,
            onError: (Object e) {
              failure = e;
              completed = true;
            },
          );
          final elapsed = Stopwatch()..start();
          while (!completed && elapsed.elapsed < const Duration(seconds: 30)) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(
            completed,
            isTrue,
            reason: 'Real IO and pending fake-zone callbacks must both drain',
          );
          if (failure != null) throw failure!;
        }

        try {
          await tester.runAsync(() async {
            db = DatabaseCoordinator(
              factory: databaseFactoryFfi,
              databasePath: '${directory.path}/m5_regression_2026112902.db',
            );
            app = AppServices(db, biometrics: CashierSyntheticScreens());
            await app.management.configure(
              'Synthetic appearance store',
              '8041',
              '8041',
            );
            await app.management.unlock('8041');
            product = await app.inventory.create(
              ProductInput(
                name: 'Synthetic rice',
                sellingPrice: Money(20000, 'IDR', 0),
                barcode: 'APP-OUTSIDE',
              ),
              initialQuantity: 5,
              unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
            );
            await db.transaction(
              (sql) => sql.update('store_feature_policy', {
                'onboarding_completed': 1,
              }, where: 'id=1'),
            );
            await app.settings.setLanguage(language);
          });
          debugPrint('Appearance fixture ready');
          await tester.pumpWidget(KasirApp(services: app));
          final input = find.byKey(const ValueKey('cashier-product-search'));
          await waitFor(input);
          debugPrint('Cashier input ready');
          final context = tester.element(input),
              cart = context.read<CartProvider>(),
              search = context.read<ProductSearchProvider>();
          // Startup deliberately revokes a pre-start service grant. Authenticate
          // the live UI session before checking protected screens and retention.
          await drive(() async {
            expect(
              await context.read<ManagementSessionProvider>().unlock('8041'),
              isTrue,
            );
          });
          for (
            var n = 0;
            n < 150 && (cart.snapshot == null || cart.busy);
            n++
          ) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(cart.snapshot, isNotNull);
          await drive(() async {
            await cart.add(product);
          });
          debugPrint('Cashier basket ready');
          await tester.pump();
          search.setFilter(
            ProductSelectionFilter(
              minimumPriceMinor: 30000,
              currencyCode: 'IDR',
            ),
          );
          final cartId = cart.snapshot!.id,
              revision = cart.snapshot!.revision,
              generation = app.management.generation;
          final appearance = context.read<AppearanceController>();
          await drive(
            () => appearance.save(
              appearance.preferences.copyWith(
                theme: language == 'id'
                    ? AppearanceTheme.light
                    : AppearanceTheme.dark,
                font: AppearanceFont.large,
                palette: AppearancePalette.royalIndigo,
              ),
            ),
          );
          debugPrint('Appearance committed');
          await tester.pump(const Duration(milliseconds: 400));
          final fresh = tester.element(input);
          final theme = Theme.of(fresh);
          expect(
            theme.colorScheme.primary,
            paletteColors(
              AppearancePalette.royalIndigo,
              theme.brightness,
            ).primary,
          );
          expect(identical(fresh.read<CartProvider>(), cart), isTrue);
          expect(cart.snapshot!.id, cartId);
          expect(cart.snapshot!.revision, revision);
          expect(cart.snapshot!.lines, hasLength(1));
          expect(
            identical(fresh.read<ProductSearchProvider>(), search),
            isTrue,
          );
          expect(search.filter.minimumPriceMinor, 30000);
          expect(app.management.generation, generation);
          expect(app.management.isUnlocked, isTrue);
          await drive(() async {
            final outside = await search.scan('APP-OUTSIDE');
            expect(outside!.id, product);
            await cart.add(outside.id);
          });
          expect(cart.snapshot!.lines.single.quantity, 2);
          expect(search.filter.minimumPriceMinor, 30000);
          final navigator = Navigator.of(tester.element(input));
          navigator.push<void>(
            MaterialPageRoute<void>(builder: (_) => const ManagementScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(ManagementScreen), findsOneWidget);
          navigator.pop();
          await tester.pump();
          await tester.pumpAndSettle();
          expect(
            find.byType(ManagementScreen, skipOffstage: false),
            findsNothing,
          );
          expect(app.management.isUnlocked, false);
          expect(
            identical(
              tester.element(input).read<ProductSearchProvider>(),
              search,
            ),
            isTrue,
          );
          expect(search.filter.minimumPriceMinor, 30000);
          expect((jsonDecode(localPreferences!) as Map)['font'], 'large');
          // Returning from Kelola intentionally locks its session. Re-enter
          // through the real provider before the protected-layout checks.
          await drive(() async {
            final session = tester
                .element(input)
                .read<ManagementSessionProvider>();
            expect(
              await session.unlock('8041'),
              isTrue,
              reason: session.error ?? 'Management session is not visible',
            );
          });
          late List<Map<String, Object?>> saleRows;
          await drive(() async {
            saleRows = await db.read((sql) => sql.query('sale_transactions'));
          });
          expect(saleRows, isEmpty);
          expect(tester.takeException(), isNull);
          tester.testTextInput.register();
          navigator.push<void>(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          );
          final settingsQuery = find.descendant(
            of: find.byKey(const ValueKey('settings-search')),
            matching: find.byType(TextField),
          );
          await waitFor(settingsQuery);
          await tester.pump(const Duration(milliseconds: 400));
          for (
            var tick = 0;
            tester.widget<TextField>(settingsQuery).enabled != true &&
                tick < 150;
            tick++
          ) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(tester.widget<TextField>(settingsQuery).enabled, isTrue);
          await tester.showKeyboard(settingsQuery);
          await tester.pump();
          await tester.enterText(
            settingsQuery,
            language == 'id' ? 'palet warna' : 'color palette',
          );
          await tester.pump();
          final result = find.byKey(
            const ValueKey('settings-result-devices.palette'),
          );
          await waitFor(result);
          await tester.ensureVisible(result);
          await tester.tap(result);
          await tester.pump(const Duration(milliseconds: 400));
          await waitFor(find.byType(AppearanceScreen));
          final paletteHeading = find.text(
            tr(
              tester.element(find.byType(AppearanceScreen)),
              'appearancePalette',
            ),
          );
          expect(paletteHeading.hitTestable(), findsOneWidget);
          expect(find.byType(PinScreen), findsNothing);
          navigator.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump();
          navigator.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          // System accessibility scaling composes with Large on the actual screen.
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          for (final destination in <Widget>[
            CheckoutScreen(cart: cart),
            const InventoryScreen(),
            const ProductForm(),
            const ReportsScreen(),
            const SettingsScreen(),
            const AppearanceScreen(),
            const PinScreen(allowBiometrics: false),
          ]) {
            debugPrint(
              'Large appearance route: ${destination.runtimeType}, authorized=${app.management.isUnlocked}, generation=${app.management.generation}',
            );
            navigator.push<void>(
              MaterialPageRoute<void>(builder: (_) => destination),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            for (var tick = 0; tick < 35; tick++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
              await tester.pump(const Duration(milliseconds: 20));
            }
            expect(
              tester.takeException(),
              isNull,
              reason:
                  '${destination.runtimeType}, $language, width320, system2 + Large',
            );
            final scrolls = find
                .descendant(
                  of: find.byWidget(destination),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Scrollable &&
                        (widget.axisDirection == AxisDirection.down ||
                            widget.axisDirection == AxisDirection.up),
                  ),
                )
                .hitTestable();
            if (scrolls.evaluate().isNotEmpty) {
              for (var section = 0; section < 10; section++) {
                await tester.drag(scrolls.last, const Offset(0, -450));
                await tester.pump(const Duration(milliseconds: 120));
                expect(
                  tester.takeException(),
                  isNull,
                  reason:
                      '${destination.runtimeType} scrolled section $section, $language',
                );
              }
            }
            FocusManager.instance.primaryFocus?.unfocus();
            navigator.pop();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
          }
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        } finally {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          await tester.pumpWidget(const SizedBox.shrink());
          await drive(() => db.close());
          await drive(() async {
            await databaseFactoryFfi.deleteDatabase(db.databasePath);
            await directory.delete();
          });
          binding.defaultBinaryMessenger.setMockMethodCallHandler(
            KasirPlatform.channel,
            null,
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}
