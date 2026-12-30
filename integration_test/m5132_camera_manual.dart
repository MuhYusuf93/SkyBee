import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/appearance_scope.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/product_detail_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

/// Opens normal product detail and edit routes under disposable fixture data.
/// The operator can present a test subject without touching the real store.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android camera fixture required');
  }
  final platform = KasirPlatform(
    fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
  );
  final temporary = await Directory(
    await getDatabasesPath(),
  ).createTemp('m5132_camera_');
  final file = '${temporary.path}/camera.db';
  final app = AppServices(
    DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: file,
      gate: AndroidDatabaseGate(platform),
      encryption: EncryptedDatabase(
        file,
        keyName: 'm5132-camera',
        platform: platform,
      ),
    ),
    backupPlatform: platform,
  );
  await app.management.configure('Verification store', '8417', '8417');
  await app.management.unlock('8417');
  final product = await app.inventory.create(
    ProductInput(name: 'Sparkling citrus drink', sellingPrice: Rupiah(6000)),
    initialQuantity: 10,
    unitCost: CostAmount.fromRupiah(Rupiah(2000)),
  );
  await app.productPhotos!.setEnabled(true);
  app.photoLoader!.observe();
  final preferences = await app.settings.preferences();
  final routeObserver = RouteObserver<ModalRoute<dynamic>>();
  final appearance = AppearanceController(PlatformAppearanceStore(platform));
  await appearance.load();
  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: app),
        Provider<RouteObserver<ModalRoute<dynamic>>>.value(
          value: routeObserver,
        ),
        ChangeNotifierProvider.value(value: appearance),
        ChangeNotifierProvider(
          create: (_) => LocaleProvider(app.settings, preferences),
        ),
        ChangeNotifierProvider(
          create: (_) => ManagementSessionProvider(app.management),
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          navigatorObservers: [routeObserver],
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: appearanceTheme(context, Brightness.light),
          darkTheme: appearanceTheme(context, Brightness.dark),
          themeMode: appearanceMode(context),
          builder: appearanceBuilder,
          debugShowCheckedModeBanner: false,
          home: ProductDetailScreen(id: product),
        ),
      ),
    ),
  );
}
