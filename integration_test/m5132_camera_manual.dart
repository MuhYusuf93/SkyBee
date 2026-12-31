import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/appearance_scope.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/receipt_photo.dart';
import 'package:kasir_app/features/inventory/presentation/receipt_photo_screen.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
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
          home: const bool.fromEnvironment('KASIR_M5132_CAMERA_QUALITY')
              ? const _QualityReview()
              : ProductDetailScreen(id: product),
        ),
      ),
    ),
  );
}

(PreparedPhoto, PreparedPhoto, Uint8List) _encodeComparison(Uint8List jpeg) {
  final current = encodeProductPhoto(jpeg);
  return (
    current,
    encodeProductPhoto(jpeg, edge: 800, quality: 79),
    deriveProductThumbnail(current.jpeg),
  );
}

/// Compares two encodes of the same approved in-memory camera frame.
class _QualityReview extends StatefulWidget {
  const _QualityReview();
  @override
  State<_QualityReview> createState() => _QualityReviewState();
}

class _QualityReviewState extends State<_QualityReview> {
  var _count = 0;
  bool _busy = false;
  bool _failed = false;
  (PreparedPhoto, PreparedPhoto, Uint8List)? _images;

  Future<void> _capture() async {
    final app = context.read<AppServices>();
    if (!app.management.isUnlocked) {
      await app.management.unlock('8417');
    }
    if (!mounted) return;
    final result = await Navigator.of(context).push<ReceiptPhotoAsset>(
      MaterialPageRoute(
        builder: (_) => const InternalPhotoCaptureScreen(product: true),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final images = await compute(_encodeComparison, result.jpeg);
      if (!mounted) return;
      setState(() {
        _images = images;
        _count++;
      });
      debugPrint(
        'M5132_PHYSICAL_QUALITY ${jsonEncode({'sample': _count, 'sourceWidth': result.width, 'sourceHeight': result.height, 'masterWidth': images.$1.width, 'masterHeight': images.$1.height, 'masterBytes': images.$1.jpeg.length, 'comparisonWidth': images.$2.width, 'comparisonHeight': images.$2.height, 'comparisonBytes': images.$2.jpeg.length, 'thumbnailBytes': images.$3.length})}',
      );
    } on Exception {
      if (mounted) setState(() => _failed = true);
    } on ArgumentError {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Uji mutu foto produk')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: _busy ? null : _capture,
            child: const Text('Ambil sampel'),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_failed) const Text('Perbandingan gagal. Ambil sampel kembali.'),
          if (_images case final images?) ...[
            Text('Sampel $_count'),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (name, jpeg, edge) in [
                  ('640 px · q75', images.$1.jpeg, 160.0),
                  ('800 px · q79', images.$2.jpeg, 160.0),
                  ('Thumbnail', images.$3, 44.0),
                ])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name),
                      Image.memory(
                        jpeg,
                        width: edge,
                        height: edge,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}
