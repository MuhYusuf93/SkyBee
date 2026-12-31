import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/presentation/backup_settings_screen.dart';
import 'package:kasir_app/features/barcode/application/native_barcode_camera.dart';
import 'package:kasir_app/features/inventory/presentation/receipt_photo_screen.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_loader.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/inventory/presentation/product_detail_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/presentation/product_photo_editor.dart';
import 'package:kasir_app/features/product_photos/presentation/product_photo_settings.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

const _pin = '8417';

/// Exercise normal photo-bearing routes with real encrypted assets and native
/// decoding. Only direct navigation between sections belongs to this fixture.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated product photo viewport fixture required');
  }
  testWidgets(
    'decoded product photos across normal Android routes',
    (tester) async {
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m5132_ui_');
      final path = '${root.path}/routes.db';
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: AndroidDatabaseGate(platform),
        encryption: EncryptedDatabase(
          path,
          keyName: 'm5132-ui',
          platform: platform,
        ),
      );
      final app = AppServices(db, backupPlatform: platform);
      final photos = app.productPhotos!;
      final loader = app.photoLoader!;
      final checks = <String>[];
      void pass(String check) {
        checks.add(check);
        debugPrint('M5132_UI_STAGE $check');
      }

      bool visible(Finder target) => target.hitTestable().evaluate().isNotEmpty;
      Future<void> waitFor(bool Function() ready, String stage) async {
        final watch = Stopwatch()..start();
        while (!ready() && watch.elapsedMilliseconds < 18000) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          await tester.pump();
        }
        expect(ready(), isTrue, reason: stage);
      }

      try {
        await app.management.configure('Synthetic photo routes', _pin, _pin);
        await app.management.unlock(_pin);
        await photos.setEnabled(true);
        final ids = <EntityId>[];
        final patterns = [
          for (var i = 0; i < 3; i++)
            encodeProductPhoto(
              img.encodePng(
                img.Image(width: 512, height: 384)
                  ..clear(img.ColorRgb8(28 + i * 60, 92, 132 + i * 28)),
              ),
            ),
        ];
        for (var i = 0; i < 20; i++) {
          final id = await photos.withEdit(
            (
              replacement: i == 19 ? null : patterns[i % patterns.length],
              remove: false,
            ),
            (commit) => app.inventory.create(
              ProductInput(
                name: 'Pantry fixture ${i.toString().padLeft(2, '0')}',
                barcode: '513205${i.toString().padLeft(2, '0')}',
                sellingPrice: Rupiah(5400),
              ),
              initialQuantity: 8,
              unitCost: CostAmount.fromRupiah(Rupiah(1000)),
              commitPhoto: commit,
            ),
          );
          ids.add(id);
        }
        await app.management.unlock(_pin);
        final initialCart = await app.cart.open();
        final reviewed = await app.cart.add(initialCart.id, ids.first);
        await app.checkout.submit(
          reviewed.id,
          reviewed.revision,
          const CheckoutInput(),
        );
        await app.cart.next(reviewed.id);
        final preferences = await app.settings.preferences();
        final routeObserver = RouteObserver<ModalRoute<dynamic>>();
        final nav = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: routeObserver,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
              ChangeNotifierProvider(
                create: (_) => LocaleProvider(app.settings, preferences),
              ),
            ],
            child: MaterialApp(
              navigatorKey: nav,
              navigatorObservers: [routeObserver],
              locale: const Locale('id'),
              theme: kasirTheme(brightness: Brightness.dark),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const CashierScreen(),
            ),
          ),
        );
        loader.observe();
        tester.testTextInput.register();

        Finder row(EntityId id) => find.byKey(ValueKey(id));
        Finder image(EntityId id) =>
            find.byKey(ValueKey('product-photo-${id.value}'));
        final cashierInput = find.descendant(
          of: find.byKey(const ValueKey('cashier-product-search')),
          matching: find.byType(EditableText),
        );
        final favorite = find.byKey(
          ValueKey('cashier-favorite-${ids.first.value}'),
        );
        final cartRow = find.byKey(ValueKey('cart-row-${ids.last.value}'));
        Future<void> push(Widget screen) async {
          nav.currentState!.push<void>(
            MaterialPageRoute(builder: (_) => screen),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        }

        Future<void> pop() async {
          nav.currentState!.pop();
          await tester.pump();
          await tester.pumpAndSettle();
        }

        await waitFor(() => visible(cashierInput), 'Cashier startup');
        await waitFor(
          () =>
              favorite.evaluate().isNotEmpty &&
              find
                  .descendant(of: favorite, matching: image(ids.first))
                  .evaluate()
                  .isNotEmpty,
          'Favorite photo decoded',
        );
        pass('favorite');

        await tester.enterText(cashierInput, 'Pantry');
        await waitFor(
          () => visible(row(ids.first)),
          'Quick first actionable row',
        );
        Finder quickImage(EntityId id) =>
            find.descendant(of: row(id), matching: image(id));
        final onscreen = ids.where((id) => visible(row(id))).toList();
        expect(onscreen, isNotEmpty);
        await waitFor(
          () => onscreen.every((id) => visible(quickImage(id))),
          'Every visible Quick row decodes',
        );
        final measured = onscreen.first;
        expect(tester.widget<RawImage>(quickImage(measured)).image, isNotNull);
        final rowSize = tester.getSize(row(measured));
        loader.didHaveMemoryPressure();
        await tester.pump();
        expect(quickImage(measured), findsNothing);
        expect(tester.getSize(row(measured)), rowSize);
        expect(tester.widget<ListTile>(row(measured)).onTap, isNotNull);
        await waitFor(
          () => visible(quickImage(measured)),
          'Visible requests resume after pressure',
        );
        final quickScroll = Scrollable.of(
          tester.element(quickImage(measured)),
        ).position;
        quickScroll.jumpTo(quickScroll.maxScrollExtent / 2);
        await tester.pump();
        await waitFor(
          () => ids
              .where((id) => !onscreen.contains(id))
              .any((id) => visible(quickImage(id))),
          'Quick scroll loads another image',
        );
        quickScroll.jumpTo(0);
        await tester.pump();
        pass('quickViewportStableDuringPressure');

        final deep = find.byKey(const ValueKey('cashier-deep-search'));
        await tester.tap(deep);
        await tester.pump();
        await waitFor(
          () =>
              visible(find.byKey(const ValueKey('cashier-deep-query'))) &&
              visible(image(ids[1])),
          'Deep photo visible',
        );
        pass('deep');
        await pop();

        await tester.enterText(cashierInput, 'Pantry fixture 01');
        await waitFor(
          () => visible(row(ids[1])),
          'Cashier selects photographed item',
        );
        await tester.tap(row(ids[1]).hitTestable().first);
        final withPhoto = find.byKey(ValueKey('cart-row-${ids[1].value}'));
        await waitFor(
          () => withPhoto.evaluate().isNotEmpty,
          'Cart creates row',
        );
        await tester.ensureVisible(withPhoto);
        final cartPhoto = find.descendant(
          of: withPhoto,
          matching: image(ids[1]),
        );
        await waitFor(() => visible(cartPhoto), 'Cart decodes its photo');
        final cartOwner = tester.element(cashierInput).read<CartProvider>();
        Future<void> completeSale(EntityId id) async {
          await cartOwner.beginCheckout();
          try {
            final snapshot = cartOwner.snapshot!;
            expect(snapshot.lines.single.product.id, id);
            await app.checkout.submit(
              snapshot.id,
              snapshot.revision,
              const CheckoutInput(),
            );
          } finally {
            cartOwner.endCheckout();
          }
          expect(await cartOwner.refresh(), isTrue);
          await tester.pump();
          final next = find.text(tr(nav.currentContext!, 'm3NextSale'));
          await waitFor(
            () => visible(next),
            'Receipt screen can start a new sale',
          );
          await tester.tap(next);
          await waitFor(
            () => visible(cashierInput),
            'Cashier returns to a new draft',
          );
          await tester.tap(cashierInput);
          await tester.pump();
        }

        await completeSale(ids[1]);
        pass('cartPhotoAndCheckout');

        // A brand-new query supersedes two earlier terms and its missing photo
        // must not deny selection or the resulting checkout.
        await tester.enterText(cashierInput, 'Pantry fixture 02');
        await tester.enterText(cashierInput, 'Pantry fixture 05');
        await tester.enterText(cashierInput, 'Pantry fixture 19');
        await waitFor(() => visible(row(ids.last)), 'Latest query wins');
        expect(row(ids[2]), findsNothing);
        expect(row(ids[5]), findsNothing);
        expect(image(ids.last), findsNothing);
        await tester.tap(row(ids.last).hitTestable().first);
        await waitFor(
          () => cartRow.evaluate().isNotEmpty,
          'Missing photo stays sellable',
        );
        await completeSale(ids.last);
        pass('staleQueryAndMissingPhotoCheckout');

        await app.management.unlock(_pin);
        Future<ScrollPosition> revealWarehouseProducts() async {
          await push(const InventoryBrowseScreen());
          final warehouse = find.byType(InventoryBrowseScreen);
          final view = find.descendant(
            of: warehouse,
            matching: find.byType(CustomScrollView),
          );
          await waitFor(
            () => view.evaluate().isNotEmpty,
            'Warehouse list is ready',
          );
          final scroller = find
              .descendant(of: view.first, matching: find.byType(Scrollable))
              .first;
          final products = find.descendant(
            of: warehouse,
            matching: find.textContaining('Pantry fixture'),
          );
          await tester.scrollUntilVisible(
            products.first,
            160,
            scrollable: scroller,
          );
          await tester.pump();
          return tester.state<ScrollableState>(scroller).position;
        }

        final viewport = await revealWarehouseProducts();
        final visibleWarehouseImages = <EntityId>[];
        await waitFor(() {
          visibleWarehouseImages
            ..clear()
            ..addAll(ids.where((id) => visible(image(id))));
          return visibleWarehouseImages.isNotEmpty;
        }, 'Warehouse displays photos after scrolling past filters');
        viewport.jumpTo(viewport.maxScrollExtent);
        await tester.pump();
        await waitFor(
          () => ids
              .where((id) => !visibleWarehouseImages.contains(id))
              .any((id) => visible(image(id))),
          'Warehouse loads newly visible photos',
        );
        expect(image(visibleWarehouseImages.first).hitTestable(), findsNothing);
        pass('warehouseScroll');
        await pop();

        await push(ProductDetailScreen(id: ids.first));
        await waitFor(() => visible(image(ids.first)), 'Product detail photo');
        final context = tester.element(
          find
              .descendant(
                of: find.byType(ProductDetailScreen),
                matching: image(ids.first),
              )
              .hitTestable()
              .first,
        );
        final detailList = find
            .descendant(
              of: find.byType(ProductDetailScreen),
              matching: find.byType(ListView),
            )
            .first;
        final detailScroll = find
            .descendant(of: detailList, matching: find.byType(Scrollable))
            .first;
        final edit = find.descendant(
          of: detailList,
          matching: find.text(tr(context, 'editProduct')),
        );
        await tester.scrollUntilVisible(edit, 160, scrollable: detailScroll);
        await Scrollable.ensureVisible(tester.element(edit), alignment: 0.5);
        await waitFor(
          () => visible(edit),
          'Edit action in the detail viewport',
        );
        await tester.tap(edit.hitTestable());
        await tester.pump();
        await waitFor(
          () => find
              .descendant(
                of: find.byType(ProductPhotoEditor),
                matching: image(ids.first),
              )
              .evaluate()
              .isNotEmpty,
          'Existing master in editor',
        );
        pass('detailAndEditor');
        await pop();
        await pop();

        await push(const ProductPhotoSettingsScreen());
        final option = find.byType(SwitchListTile);
        await waitFor(() => visible(option), 'Owner setting');
        expect(tester.widget<SwitchListTile>(option).value, isTrue);
        await tester.tap(option);
        await waitFor(
          () => !photos.enabled.value,
          'Disable through owner setting',
        );
        expect((await app.settings.preferences())['product_photos_enabled'], 0);
        final readsWhileOff = loader.fixtureUsage()['referenceReads'];
        await revealWarehouseProducts();
        await waitFor(
          () => visible(find.textContaining('Pantry fixture')),
          'Warehouse remains usable with photos off',
        );
        expect(image(ids.first), findsNothing);
        expect(loader.fixtureUsage()['referenceReads'], readsWhileOff);
        await pop();
        await tester.tap(option);
        await waitFor(
          () => photos.enabled.value,
          'Re-enable through owner setting',
        );
        pass('ownerSetting');
        await pop();

        await push(const BackupSettingsScreen());
        final manual = find.widgetWithText(
          CheckboxListTile,
          tr(
            tester.element(find.byType(BackupSettingsScreen)),
            'productPhotoBackupInclude',
          ),
        );
        await waitFor(
          () => manual.evaluate().isNotEmpty,
          'Manual backup photo option',
        );
        await Scrollable.ensureVisible(
          tester.element(manual.first),
          alignment: 0.5,
        );
        await tester.pump();
        expect(tester.widget<CheckboxListTile>(manual.first).value, isFalse);
        final toggle = find.descendant(
          of: manual.first,
          matching: find.byType(Checkbox),
        );
        await waitFor(
          () =>
              visible(toggle) &&
              tester.widget<CheckboxListTile>(manual.first).onChanged != null,
          'Manual archive checkbox is ready after loading',
        );
        await tester.tap(toggle.hitTestable());
        await waitFor(
          () => tester.widget<CheckboxListTile>(manual.first).value == true,
          'Manual archive can include photos',
        );
        await tester.tap(toggle.hitTestable());
        await waitFor(
          () => tester.widget<CheckboxListTile>(manual.first).value == false,
          'Manual archive can omit photos',
        );
        pass('manualBackupOptIn');
        await pop();
        final usage = loader.fixtureUsage();
        expect(usage['peakQueued'], lessThanOrEqualTo(usage['queueLimit']!));
        expect(
          usage['peakCachedBytes'],
          inInclusiveRange(1, ProductPhotoLoader.decodedCacheBudget),
        );
        expect(
          usage['peakVisibleBytes'],
          inInclusiveRange(1, ProductPhotoLoader.visibleBudget),
        );
        final camera = NativeBarcodeCamera();
        final availability = await camera.probe();
        await camera.dispose();
        if (!availability.available) {
          await app.management.unlock(_pin);
          await push(const InternalPhotoCaptureScreen(product: true));
          final screen = find.byType(InternalPhotoCaptureScreen);
          final context = tester.element(screen);
          await tester.tap(find.text(tr(context, 'm54ReceiptPhotoStart')));
          await waitFor(
            () => visible(find.text(tr(context, 'm54ReceiptPhotoUnavailable'))),
            'Missing camera has a visible fallback',
          );
          expect(find.byType(AndroidView), findsNothing);
          pass('cameraUnavailableFallback');
          await pop();
        }
        expect(tester.takeException(), isNull);
        debugPrint(
          'M5132_UI_RESULT ${jsonEncode({'checks': checks, 'assets': ids.length - 1, 'loader': usage, 'cameraAvailable': availability.available, 'cameraPermission': availability.permission, 'cameraCount': availability.cameras})}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        loader.dispose();
        photos.dispose();
        await db.close();
        await root.delete(recursive: true);
        await platform.removeSecret('m5132-ui');
        await platform.removeSecret('product-photos-v1');
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
