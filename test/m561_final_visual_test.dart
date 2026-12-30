import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/corrections/presentation/correction_dialog.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart' show waitSettings;

void main() {
  const output = String.fromEnvironment('M561_CAPTURE_DIR');
  const fonts = String.fromEnvironment('M561_TEST_FONT_DIR');
  sqfliteFfiInit();
  testWidgets('synthetic inventory and correction captures', (tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final time = ValueNotifier(DateTime.utc(2026, 12, 1));
    final mode = ValueNotifier(Brightness.light);
    addTearDown(time.dispose);
    addTearDown(mode.dispose);
    final (root, app) = (await tester.runAsync(() async {
      for (final (family, names) in [
        (
          'Roboto',
          ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf'],
        ),
        ('MaterialIcons', ['materialicons-regular.otf']),
      ]) {
        final loader = FontLoader(family);
        for (final name in names) {
          loader.addFont(
            File('$fonts/$name').readAsBytes().then(ByteData.sublistView),
          );
        }
        await loader.load();
      }
      final root = await Directory.systemTemp.createTemp('m561_visual_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/visual.db',
      );
      final app = AppServices(db, clock: StoreClock(now: () => time.value));
      await app.management.configure('Toko Contoh', '8041', '8041');
      await app.management.unlock('8041');
      final cost = CostAmount.fromMoney(Money(1000, 'IDR', 0));
      await app.inventory.create(
        ProductInput(
          name: 'Beras contoh',
          sellingPrice: Money(20000, 'IDR', 0),
        ),
        initialQuantity: 1,
        unitCost: cost,
      );
      await app.inventory.create(
        ProductInput(name: 'Jasa contoh', sellingPrice: Money(10000, 'IDR', 0)),
        stockTracking: false,
        initialQuantity: 0,
        referenceCost: cost,
      );
      await app.inventory.create(
        ProductInput(
          name: 'Susu contoh',
          sellingPrice: Money(15000, 'IDR', 0),
          expiryEnabled: true,
        ),
        initialQuantity: 5,
        unitCost: cost,
        expiry: CalendarDate('2026-12-15'),
      );
      time.value = DateTime.utc(2026, 12, 30);
      return (root, app);
    }))!;
    final boundary = GlobalKey();
    final navigator = GlobalKey<NavigatorState>();
    final observer = RouteObserver<ModalRoute<dynamic>>();
    const warehouse = InventoryScreen();
    Future<void> save(String name) async {
      final paint =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await paint.toImage();
        try {
          final bytes = (await image.toByteData(format: ImageByteFormat.png))!;
          await File(
            '$output/$name.png',
          ).writeAsBytes(bytes.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    try {
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MultiProvider(
            providers: [
              Provider.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: observer,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: ValueListenableBuilder(
              valueListenable: mode,
              builder: (_, brightness, _) => MaterialApp(
                navigatorKey: navigator,
                navigatorObservers: [observer],
                debugShowCheckedModeBanner: false,
                locale: const Locale('id'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: kasirTheme(
                  brightness: brightness,
                  palette: AppearancePalette.plum,
                ),
                themeAnimationDuration: Duration.zero,
                home: warehouse,
              ),
            ),
          ),
        ),
      );
      final list = find
          .descendant(
            of: find.byType(InventoryScreen),
            matching: find.byType(CustomScrollView),
          )
          .last;
      final milk = find.text('Susu contoh');
      await waitSettings(
        tester,
        () => find.text('Beras contoh').evaluate().isNotEmpty,
        'catalog ready',
      );
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(milk.hitTestable(), findsOneWidget);
      for (final brightness in Brightness.values) {
        mode.value = brightness;
        await tester.pumpAndSettle();
        await save('stock-${brightness.name}');
        unawaited(
          showCorrection(
            tester.element(find.byType(InventoryScreen)),
            EntityId('00000000-0000-7000-8000-000000000052'),
            sale: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await save('correction-${brightness.name}');
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await app.database.close();
        await root.delete(recursive: true);
      });
    }
  }, skip: output.isEmpty);
}
