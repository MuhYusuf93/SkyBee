import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

/// Captures only the fixture's Flutter surface, excluding the Android UI.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated search routes required');
  }

  testWidgets('M584 ranked results, selection, permissions and render', (
    tester,
  ) async {
    final root = await Directory(
      await getDatabasesPath(),
    ).createTemp('m584_ui_');
    final path = '${root.path}/routes.db';
    final platform = KasirPlatform(
      fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
    );
    final db = DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      gate: AndroidDatabaseGate(platform),
      encryption: EncryptedDatabase(
        path,
        keyName: 'm584-ui',
        platform: platform,
      ),
    );
    final app = AppServices(db, backupPlatform: platform);
    final boundary = GlobalKey();
    final nav = GlobalKey<NavigatorState>();
    final observer = RouteObserver<ModalRoute<dynamic>>();
    final owner = ManagementSessionProvider(app.management);
    final evidence = <String>[];
    bool visible(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;
    Future<void> waitFor(bool Function() ready) async {
      final watch = Stopwatch()..start();
      while (!ready() && watch.elapsed < const Duration(seconds: 20)) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
        await tester.pump();
      }
      expect(ready(), isTrue);
    }

    Future<void> capture(String name) async {
      await tester.pump();
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final raster = await render.toImage(pixelRatio: 1);
      try {
        final png = (await raster.toByteData(format: ui.ImageByteFormat.png))!;
        final dir = Directory('${root.parent.parent.path}/cache');
        await File('${dir.path}/m584-$name.png').writeAsBytes(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          flush: true,
        );
        evidence.add(name);
      } finally {
        raster.dispose();
      }
    }

    try {
      await app.management.configure('Toko Contoh', '8417', '8417');
      expect(await owner.unlock('8417'), isTrue);
      Future<EntityId> create(String name, String barcode) =>
          app.inventory.create(
            ProductInput(
              name: name,
              barcode: barcode,
              sellingPrice: Rupiah(2500),
            ),
            initialQuantity: 20,
            unitCost: CostAmount.fromRupiah(Rupiah(1000)),
          );
      final soap = await create('Sabun', '00058401');
      final oil = await create('Minyak Sania', '00058402');
      // Distinct encrypted files keep the first decode cold, without
      // collecting a camera frame or touching a personal gallery.
      final photos = app.productPhotos!;
      await photos.setEnabled(true);
      final photoIds = <EntityId>[];
      final source = image.Image(width: 640, height: 480);
      for (final pixel in source) {
        pixel.setRgb(pixel.x % 251, pixel.y % 241, (pixel.x + pixel.y) % 239);
      }
      final prepared = encodeProductPhoto(image.encodePng(source));
      for (var i = 0; i < 30; i++) {
        final id = await create('Foto ${88100 + i}', '000${88100 + i}');
        photoIds.add(id);
        final ref = ProductPhotoRef.create(id.value, prepared);
        await photos.files.publish(ref, prepared.jpeg);
        await db.transaction(
          (sql) => sql.insert(productPhotoTable, ref.toRow()),
        );
      }
      final draft = await app.cart.open();
      final selected = await app.cart.add(draft.id, oil, units: 3);
      await app.checkout.submit(
        selected.id,
        selected.revision,
        CheckoutInput(
          cash: true,
          tender: selected.total,
          tenderRaw: '${selected.total.amountMinor}',
        ),
      );
      await app.cart.next(draft.id);
      await app.search.refreshPopularityWhenIdle();
      expect((await app.search.scan('00058401')).id, soap);
      for (final query in ['Xabun', 'Jabun']) {
        final search = await app.inventory.warehousePage(
          WarehouseFilter(namePrefix: query),
          null,
          adaptiveSearch: true,
          suggestions: true,
          rankLiveSuggestions: true,
        );
        expect(
          search.items.map((item) => item.id),
          query == 'Xabun' ? [soap] : isEmpty,
        );
        final deep = await app.search.deepPage(DeepSearchRequest(query: query));
        expect(
          deep.items.map((item) => item.id),
          query == 'Xabun' ? [soap] : isEmpty,
        );
      }
      final warehouse = await app.inventory.warehousePage(
        WarehouseFilter(namePrefix: 's'),
        null,
        adaptiveSearch: true,
        suggestions: true,
        rankLiveSuggestions: true,
      );
      expect(warehouse.items.first.id, oil);

      final preferences = await app.settings.preferences();
      tester.testTextInput.register();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            Provider<RouteObserver<ModalRoute<dynamic>>>.value(value: observer),
            ChangeNotifierProvider<ManagementSessionProvider>.value(
              value: owner,
            ),
            ChangeNotifierProvider(
              create: (_) => LocaleProvider(app.settings, preferences),
            ),
          ],
          child: MaterialApp(
            navigatorKey: nav,
            navigatorObservers: [observer],
            locale: const Locale('id'),
            theme: kasirTheme(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (_, child) => RepaintBoundary(key: boundary, child: child),
            home: const CashierScreen(),
          ),
        ),
      );
      final input = find.descendant(
        of: find.byKey(const ValueKey('cashier-product-search')),
        matching: find.byType(EditableText),
      );
      Finder row(EntityId id) => find.byWidgetPredicate(
        (widget) => widget is ListTile && widget.key == ValueKey(id),
      );
      await waitFor(() => visible(input));
      // Manual optical check only. Never capture the scanner surface or
      // accept anything other than the exact synthetic barcode.
      if (const bool.fromEnvironment('KASIR_M584_MANUAL_CAMERA')) {
        final camera = find.byKey(const ValueKey('cashier-camera'));
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await waitFor(
          () =>
              visible(camera) &&
              tester.widget<IconButton>(camera).onPressed != null,
        );
        await tester.tap(camera);
        final arm = find.byKey(const ValueKey('barcode-camera-arm'));
        await waitFor(() => visible(arm));
        await tester.pumpAndSettle();
        await tester.tap(arm);
        debugPrint('M584_CAMERA_START');
        final code = find.byWidgetPredicate(
          (w) => w is SelectableText && w.data == '00058401',
        );
        final timer = Stopwatch()..start();
        var nextProbe = 10;
        while (code.evaluate().isEmpty && timer.elapsed.inSeconds < 90) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump();
          if (timer.elapsed.inSeconds >= nextProbe && code.evaluate().isEmpty) {
            nextProbe += 15;
            final selected = find.byType(SelectableText).evaluate().isNotEmpty;
            final enabled =
                visible(arm) &&
                tester.widget<FilledButton>(arm).onPressed != null;
            debugPrint('M584_CAMERA_CHECK enabled=$enabled selected=$selected');
            if (enabled) await tester.tap(arm);
          }
        }
        expect(code, findsOneWidget);
        final accept = find.byKey(const ValueKey('barcode-camera-accept'));
        await tester.ensureVisible(accept);
        await tester.pump();
        await tester.tap(accept);
        await waitFor(
          () => find.textContaining('Sabun \u00d71').evaluate().isNotEmpty,
        );
        expect(await nav.currentState!.maybePop(), isTrue);
        await waitFor(() => visible(input));
        await waitFor(
          () => find
              .byKey(ValueKey('cart-row-${soap.value}'))
              .evaluate()
              .isNotEmpty,
        );
        expect(find.byKey(ValueKey('cart-row-${oil.value}')), findsNothing);
        debugPrint(
          'M584_CAMERA_RESULT ${jsonEncode({'schema': db.schemaVersion, 'physicalCamera': true, 'exactLeadingZeros': true, 'soapAdded': true})}',
        );
        return;
      }
      await tester.enterText(input, 's');
      await waitFor(() => visible(row(oil)) && visible(row(soap)));
      expect(
        tester.getTopLeft(row(oil)).dy,
        lessThan(tester.getTopLeft(row(soap)).dy),
      );
      await capture('kasir-satu-huruf');
      await tester.enterText(input, 'mi');
      await waitFor(() => visible(row(oil)) && !visible(row(soap)));
      await tester.enterText(input, 's');
      await waitFor(() => visible(row(oil)) && visible(row(soap)));
      expect(
        tester.getTopLeft(row(oil)).dy,
        lessThan(tester.getTopLeft(row(soap)).dy),
      );
      await tester.enterText(input, 'sa');
      await tester.enterText(input, 'xabun');
      await waitFor(() => visible(row(soap)) && !visible(row(oil)));
      await capture('kasir-kata-mirip');
      await tester.tap(row(soap).hitTestable());
      await waitFor(
        () => find
            .byKey(ValueKey('cart-row-${soap.value}'))
            .evaluate()
            .isNotEmpty,
      );
      expect(find.byKey(ValueKey('cart-row-${oil.value}')), findsNothing);

      // Follow the M5.13.2 visible-row to decoded-thumbnail boundary.
      for (var i = 0; i < photoIds.length; i++) {
        final id = photoIds[i];
        final photo = find.byKey(ValueKey('product-photo-${id.value}'));
        final sample = <String, Object>{'sample': i};
        for (final state in ['cold', 'warm']) {
          await tester.enterText(input, '');
          await waitFor(() => !visible(row(id)));
          await tester.enterText(input, 'Foto ${88100 + i}');
          await waitFor(() => visible(row(id)));
          final watch = Stopwatch()..start();
          await waitFor(() => visible(photo));
          sample['${state}Us'] = watch.elapsedMicroseconds;
          expect(tester.widget<RawImage>(photo).image, isNotNull);
        }
        debugPrint('M5132_THUMBNAIL_SAMPLE ${jsonEncode(sample)}');
      }
      await tester.enterText(input, '');
      nav.currentState!.push<void>(
        MaterialPageRoute(builder: (_) => const SettingsScreen()),
      );
      final settings = find.byKey(const ValueKey('settings-search'));
      final settingsEditor = find.descendant(
        of: settings,
        matching: find.byType(TextField),
      );
      await waitFor(
        () =>
            visible(settings) &&
            tester.widget<TextField>(settingsEditor).enabled == true,
      );
      await tester.enterText(settings, 'font szie');
      final font = find.byKey(const ValueKey('settings-result-devices.font'));
      await waitFor(() => visible(font));
      await capture('pengaturan-koreksi');
      await tester.enterText(settings, 'fpnt szie');
      await waitFor(() => !visible(font));
      expect(tester.takeException(), isNull);
      debugPrint(
        'M584_UI_RESULT ${jsonEncode({'schema': db.schemaVersion, 'captures': evidence})}',
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      owner.dispose();
      app.photoLoader?.dispose();
      app.productPhotos?.dispose();
      await db.close();
      await root.delete(recursive: true);
      await platform.removeSecret('m584-ui');
      await platform.removeSecret('product-photos-v1');
    }
  });
}
