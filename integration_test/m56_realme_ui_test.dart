import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../test/support/m53_onboarding_widgets_suite.dart';
import '../test/support/m53_operational_reports_widgets_suite.dart';
import '../test/support/m53_warehouse_widgets_suite.dart';
import '../test/support/m54_product_form_suite.dart';
import '../test/support/m56_redesign_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Realme UI checks require the isolated Android fixture');
  }

  testWidgets('Cashier renders both palettes on the device and at 320 dp', (
    tester,
  ) async {
    final factory = EncryptedFixtureFactory();
    final root = await factory.getDatabasesPath();
    final cache = p.join(p.dirname(root), 'cache');
    final database = DatabaseCoordinator(
      factory: factory,
      databasePath: p.join(
        root,
        'm5_regression_${DateTime.now().microsecondsSinceEpoch}.db',
      ),
    );
    final app = AppServices(database);
    final boundary = GlobalKey();
    Future<void> waitFor(bool Function() ready) async {
      final watch = Stopwatch()..start();
      while (!ready() && watch.elapsed < const Duration(seconds: 90)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 16)),
        );
        await tester.pump(const Duration(milliseconds: 32));
      }
      expect(ready(), isTrue);
    }

    try {
      final product = await tester.runAsync(() async {
        await app.management.configure('PUBLIC UI FIXTURE', '0001', '0001');
        await app.management.unlock('0001');
        final id = await app.inventory.create(
          ProductInput(
            name: 'Beras Simulasi 1 kg',
            sku: 'PUBLIC-001',
            sellingPrice: Money(18500, 'IDR', 0),
          ),
          initialQuantity: 5,
          unitCost: CostAmount.fromMoney(Money(15000, 'IDR', 0)),
        );
        final second = await app.inventory.create(
          ProductInput(
            name: 'Gula Simulasi 500 g',
            sellingPrice: Money(9500, 'IDR', 0),
          ),
          initialQuantity: 5,
          unitCost: CostAmount.fromMoney(Money(7500, 'IDR', 0)),
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, id);
        draft = await app.cart.add(draft.id, second);
        await app.checkout.submit(
          draft.id,
          draft.revision,
          const CheckoutInput(),
        );
        await app.cart.next(draft.id);
        await app.settings.setLanguage('id');
        return id;
      });
      expect(product, isNotNull);
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: KasirApp(services: app),
        ),
      );
      final search = find.byKey(const ValueKey('cashier-product-search'));
      await waitFor(() => search.evaluate().isNotEmpty);
      final context = tester.element(search);
      final cart = context.read<CartProvider>();
      final appearance = context.read<AppearanceController>();
      await waitFor(
        () => appearance.loaded && cart.snapshot != null && !cart.busy,
      );
      expect(await tester.runAsync(() => cart.add(product!)), isTrue);
      await tester.pump();
      final compactToggle = find.byKey(
        const ValueKey('cashier-favorites-size'),
      );
      await waitFor(() => compactToggle.evaluate().isNotEmpty);
      expect(
        find.descendant(
          of: compactToggle,
          matching: find.text(tr(tester.element(search), 'm56Expanded')),
        ),
        findsOneWidget,
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump();

      for (final theme in [AppearanceTheme.light, AppearanceTheme.dark]) {
        // Change the live theme without writing to the device's preferences.
        appearance.preferences = appearance.preferences.copyWith(
          theme: theme,
          font: AppearanceFont.medium,
        );
        appearance.refreshClock();
        // Descendants such as Material buttons start their transition when
        // the theme animation updates. Paint intermediate frames as well.
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
        final actual = Theme.of(tester.element(search));
        expect(
          actual.brightness,
          theme == AppearanceTheme.light ? Brightness.light : Brightness.dark,
        );
        expect(actual.appBarTheme.backgroundColor, actual.colorScheme.surface);
        expect(
          actual.scaffoldBackgroundColor,
          isNot(actual.colorScheme.surface),
        );
        expect(
          find.text(tr(tester.element(search), 'm54CashierFavorites')),
          findsOneWidget,
        );
        final frame =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        // Capture only the synthetic fixture's public cashier route.
        await tester.runAsync(() async {
          final image = await frame.toImage(
            pixelRatio: tester.view.devicePixelRatio,
          );
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File(
              p.join(cache, 'm56-realme-cashier-${theme.name}.png'),
            ).writeAsBytes(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            );
          } finally {
            image.dispose();
          }
        });
      }

      final pixelRatio = tester.view.devicePixelRatio;
      final physicalSize = tester.view.physicalSize;
      tester.view.physicalSize = Size(pixelRatio * 320, physicalSize.height);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pump(const Duration(milliseconds: 400));
      for (final action in [
        'cashier-camera',
        'cashier-filter',
        'cashier-more',
      ]) {
        final finder = find.byKey(ValueKey(action));
        await tester.ensureVisible(finder);
        await tester.pump();
        final size = tester.getSize(finder.hitTestable());
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(cart.snapshot!.lines.single.quantity, 1);
      expect(tester.takeException(), isNull);
    } finally {
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await database.close();
        await factory.deleteDatabase(database.databasePath);
      });
    }
  });

  final factory = EncryptedFixtureFactory();
  group('Redesign', () => m56RedesignSuite(factory));
  group('Onboarding', () => m53OnboardingWidgetsSuite(factory));
  group('Warehouse', () => m53WarehouseWidgetsSuite(factory));
  group('Product form', () => m54ProductFormSuite(factory));
  group('Reports', () => m53OperationalReportsWidgetsSuite(factory));
}
