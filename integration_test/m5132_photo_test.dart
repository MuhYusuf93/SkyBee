import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/experiment/product_photos.dart';
import 'package:kasir_app/experiment/photo_backup_probe.dart';
import 'package:crypto/crypto.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5132_photo_samples.dart';

const _samples = 12;
const _stressSize = int.fromEnvironment(
  'KASIR_M5132_STRESS',
  defaultValue: 5000,
);
const _reduced = bool.fromEnvironment('KASIR_M5132_SMOKE');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_M5132_FIXTURE') ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated product-photo fixture required');
  }
  testWidgets(
    'Photo experiment on cashier, SQLCipher and safe portable backup',
    (tester) async {
      tester.testTextInput.register();
      final parent = Directory(await databaseFactory.getDatabasesPath());
      final root = await parent.createTemp('m5132_photo_experiment_');
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      DatabaseCoordinator open(String name) {
        final file = '${root.path}/$name.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: file,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            file,
            keyName: 'm5132-$name',
            platform: platform,
          ),
        );
      }

      try {
        for (final size in {
          _reduced ? 20 : 100,
          if (!_reduced) 1000,
          if (!_reduced) _stressSize,
        }) {
          final db = open('catalog-$size');
          final app = AppServices(db, backupPlatform: platform);
          final photos = ProductPhotos(Directory('${root.path}/assets-$size'));
          try {
            await app.management.configure(
              'SYNTHETIC PHOTO EXPERIMENT',
              '0001',
              '0001',
            );
            await app.management.unlock('0001');
            final first = await app.inventory.create(
              ProductInput(
                name: 'Orbit Citrus Sparkling Drink',
                barcode: '00513201',
                sellingPrice: Rupiah(3000),
                baseUnit: 'Bottle',
              ),
              initialQuantity: 10000,
              unitCost: CostAmount.fromRupiah(Rupiah(1000)),
            );
            await _seed(db, first, size);
            debugPrint('M5132_STAGE catalog $size');
            expect(photos.enabled, isFalse);
            if (photoExperiment) {
              photos.setEnabled(true);
              await _observe(tester, app, photos, first, size, 'on-empty');
              photos.setEnabled(false);
            }
            await _observe(
              tester,
              app,
              photos,
              first,
              size,
              photoExperiment ? 'off' : 'baseline',
            );

            if (photoExperiment) {
              final before = await _businessFacts(db);
              final count = _reduced
                  ? size
                  : size <= 100
                  ? size
                  : size <= 1000
                  ? size ~/ 2
                  : 1000;
              final masterBytes = <int>[], thumbBytes = <int>[];
              final encode = Stopwatch()..start();
              final fixtureInput = File(
                '${parent.parent.path}/files/m5132-photos.pack',
              );
              if (!_reduced) {
                final source = await fixtureInput.open();
                try {
                  expect(await _readInt(source), greaterThanOrEqualTo(count));
                  for (var i = 0; i < count; i++) {
                    final pair = (
                      master: await _readBlock(source),
                      thumb: await _readBlock(source),
                    );
                    await photos.replace(i == 0 ? first.value : _id(i), pair);
                    masterBytes.add(pair.master.length);
                    thumbBytes.add(pair.thumb.length);
                  }
                } finally {
                  await source.close();
                }
              } else {
                for (var start = 0; start < count; start += 12) {
                  final stop = (start + 12).clamp(0, count);
                  final batch = await Isolate.run(
                    () => [
                      for (var i = start; i < stop; i++)
                        encodePhoto(
                          image.encodeJpg(photoSample(i), quality: 92),
                        ),
                    ],
                  );
                  for (final (index, pair) in batch.indexed) {
                    final i = start + index;
                    await photos.replace(i == 0 ? first.value : _id(i), pair);
                    masterBytes.add(pair.master.length);
                    thumbBytes.add(pair.thumb.length);
                  }
                  if (start % 120 == 0) {
                    debugPrint('M5132_STAGE photos $size $stop/$count');
                  }
                }
              }
              _case('storage-$size', {
                'size': size,
                'count': count,
                'masterBytes': photoStats(masterBytes),
                'thumbBytes': photoStats(thumbBytes),
                'totalMaster': masterBytes.fold<int>(0, (a, b) => a + b),
                'totalThumb': thumbBytes.fold<int>(0, (a, b) => a + b),
                'seedUs': encode.elapsedMicroseconds,
                'rssBytes': ProcessInfo.currentRss,
                'peakRssBytes': ProcessInfo.maxRss,
              });
              // OFF with retained files must avoid both loading and reserved slots.
              final reads = photos.requests;
              if (size <= 100) {
                await _observe(
                  tester,
                  app,
                  photos,
                  first,
                  size,
                  'off-retained',
                );
                expect(photos.requests, reads);
              }
              photos.setEnabled(true);
              await _observe(tester, app, photos, first, size, 'on-$count');
              final after = await _businessFacts(db);
              expect(
                before.keys.where((table) => after[table] != before[table]),
                isEmpty,
                reason:
                    'Photo changes must not alter business tables or schema version',
              );
            }
            await _operation(tester, app, photos, first, size);
            if (size <= 100) {
              await _backups(app, open, platform, first, photos, root, size);
            }
            await db.read(DatabaseValidation.integrity);
          } finally {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            photos.dispose();
            await app.database.close();
          }
        }
        debugPrint(
          'M5132_RESULT ${jsonEncode({'profile': kProfileMode, 'schema': 71, 'variant': photoExperiment ? 'experiment' : 'baseline'})}',
        );
      } finally {
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 55)),
  );
}

/// Cashier screen mounts and searches may write ordinary drafts and indexes.
Future<Map<String, Object?>> _businessFacts(DatabaseCoordinator db) async {
  final facts = await db.read(
    (sql) => DatabaseValidation.fingerprint(sql, batchMetadata: true),
  );
  final rows = facts['tables']! as Map;
  return {
    'version': facts['version'],
    for (final table in const [
      'products',
      'product_units',
      'stock_history',
      'sale_transactions',
      'sale_transaction_items',
    ])
      table:
          rows[table] ?? (throw StateError('Missing business table: $table')),
  };
}

Future<int> _readInt(RandomAccessFile source) async {
  final bytes = await source.read(4);
  if (bytes.length != 4) throw const FormatException('photoFixtureTruncated');
  return ByteData.sublistView(bytes).getUint32(0);
}

Future<Uint8List> _readBlock(RandomAccessFile source) async {
  final size = await _readInt(source);
  if (size < 1 || size > 2 * 1024 * 1024) {
    throw const FormatException('photoFixtureSize');
  }
  final bytes = await source.read(size);
  if (bytes.length != size) {
    throw const FormatException('photoFixtureTruncated');
  }
  return bytes;
}

String _id(int i) => '51320000-0000-4000-8000-${i.toString().padLeft(12, '0')}';

Future<void> _seed(DatabaseCoordinator db, EntityId first, int size) async {
  final template = await db.read(
    (sql) async => (await sql.query(
      'products',
      where: 'id=?',
      whereArgs: [first.value],
    )).single,
  );
  for (var start = 1; start < size; start += 200) {
    await db.transaction((sql) async {
      final batch = sql.batch();
      for (var i = start; i < (start + 200).clamp(0, size); i++) {
        final (brand, flavor, category, _) =
            photoFamilies[i % photoFamilies.length];
        final name = '$brand $flavor $category ${i.toString().padLeft(4, '0')}';
        batch.insert('products', {
          ...template,
          'id': _id(i),
          'sku': 'PHOTO-$i',
          'barcode': '532${i.toString().padLeft(8, '0')}',
          'name': name,
          'normalized_name': normalizeName(name),
          'compact_name': normalizeName(name).replaceAll(' ', ''),
          'stock_quantity': 0,
          'inventory_value_micros': 0,
        });
      }
      await batch.apply(noResult: true);
    });
  }
}

Future<void> _show(
  WidgetTester tester,
  AppServices app,
  ProductPhotos photos,
) async {
  final prefs = await app.settings.preferences();
  final observer = RouteObserver<ModalRoute<dynamic>>();
  await tester.pumpWidget(
    MultiProvider(
      key: UniqueKey(),
      providers: [
        Provider<AppServices>.value(value: app),
        Provider<RouteObserver<ModalRoute<dynamic>>>.value(value: observer),
        ChangeNotifierProvider(
          create: (_) => ManagementSessionProvider(app.management),
        ),
        ChangeNotifierProvider(
          create: (_) => LocaleProvider(app.settings, prefs),
        ),
        if (photoExperiment)
          ChangeNotifierProvider<ProductPhotos>.value(value: photos),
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
}

final _search = find.descendant(
  of: find.byKey(const ValueKey('cashier-product-search')),
  matching: find.byType(EditableText),
);
final _deep = find.byKey(const ValueKey('cashier-deep-search'));
bool _visible(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;

Future<bool> _wait(
  WidgetTester tester,
  bool Function() ready, {
  int ms = 12000,
}) async {
  final watch = Stopwatch()..start();
  while (!ready() && watch.elapsedMilliseconds < ms) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await tester.pump();
  }
  return ready();
}

void _case(String label, Map<String, Object?> payload) =>
    debugPrint('M5132_CASE $label ${jsonEncode(payload)}');

Future<void> _observe(
  WidgetTester tester,
  AppServices app,
  ProductPhotos photos,
  EntityId id,
  int size,
  String state,
) async {
  final frames = <ui.FrameTiming>[];
  final startup = Stopwatch()..start();
  void receive(List<ui.FrameTiming> batch) => frames.addAll(batch);
  tester.binding.addTimingsCallback(receive);
  try {
    await _show(tester, app, photos);
    expect(await _wait(tester, () => _visible(_search)), isTrue);
    startup.stop();
    final quick = <int>[], deep = <int>[], images = <int>[];
    int? coldImage;
    var pending = 0, imageBeforeText = 0;
    final ready = find.byKey(ValueKey('photo-visible-${id.value}'));
    final row = find.byKey(ValueKey(id));
    final count = _reduced ? 3 : _samples;
    for (var i = 0; i <= count; i++) {
      await tester.enterText(_search, '');
      await tester.pump();
      if (i == 0 && photos.enabled) photos.invalidate();
      final text = Stopwatch()..start();
      await tester.enterText(
        _search,
        i.isEven ? 'orbit citrus sparkling drink' : 'orbit citrus sparkling',
      );
      expect(
        await _wait(
          tester,
          () =>
              _visible(row) &&
              _visible(_deep) &&
              tester.widget<ListTile>(row).onTap != null,
        ),
        isTrue,
        reason: '$state quick action',
      );
      final quickUs = text.elapsedMicroseconds;
      final deepWatch = Stopwatch()..start();
      if (state.startsWith('on-') && state != 'on-empty') {
        if (_visible(ready)) imageBeforeText++;
        final shown = await _wait(tester, () => _visible(ready), ms: 1500);
        if (shown) {
          if (i == 0) {
            coldImage = text.elapsedMicroseconds - quickUs;
          } else {
            images.add(text.elapsedMicroseconds - quickUs);
          }
        } else {
          pending++;
        }
      }
      // Start Deep timing only after the explicit action, independently of photos.
      deepWatch.reset();
      await tester.tap(_deep.hitTestable());
      final deepResult = find.descendant(
        of: find.byType(DeepCashierSearchScreen),
        matching: row,
      );
      expect(
        await _wait(
          tester,
          () =>
              _visible(deepResult) &&
              tester.widget<ListTile>(deepResult).onTap != null,
        ),
        isTrue,
        reason: '$state deep action',
      );
      final deepUs = deepWatch.elapsedMicroseconds;
      if (i > 0) {
        quick.add(quickUs);
        deep.add(deepUs);
      }
      Navigator.of(tester.element(deepResult)).pop();
      expect(
        await _wait(
          tester,
          () =>
              _visible(_search) &&
              find.byType(DeepCashierSearchScreen).evaluate().isEmpty,
        ),
        isTrue,
      );
    }
    _case('$state-$size', {
      'catalog': size,
      'startupUs': startup.elapsedMicroseconds,
      'quickUs': photoStats(quick),
      'deepUs': photoStats(deep),
      'thumbAfterTextUs': photoStats(images),
      'coldThumbAfterTextUs': coldImage,
      'alreadyVisible': imageBeforeText,
      'pending': pending,
      'frameTotalUs': photoStats(
        frames.map((f) => f.totalSpan.inMicroseconds).toList(),
      ),
      'slowFramesOver32ms': frames
          .where((f) => f.totalSpan.inMilliseconds > 32)
          .length,
      'rssBytes': ProcessInfo.currentRss,
      'cacheBytes': photos.cacheBytes,
      'peakRssBytes': ProcessInfo.maxRss,
      'maxQueued': photos.maxQueued,
      'cacheHits': photos.cacheHits,
      'skippedPhotoRequests': photos.skipped,
    });
  } finally {
    tester.binding.removeTimingsCallback(receive);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }
}

Future<void> _operation(
  WidgetTester tester,
  AppServices app,
  ProductPhotos photos,
  EntityId id,
  int size,
) async {
  if (photos.enabled) {
    photos.invalidate();
    photos.readDelay = const Duration(seconds: 3);
  }
  final scans = <int>[], checkout = <int>[];
  final cartRow = find.byKey(ValueKey('cart-row-${id.value}'));
  try {
    for (var sample = 0; sample <= (_reduced ? 2 : 5); sample++) {
      await _show(tester, app, photos);
      expect(await _wait(tester, () => _visible(_search)), isTrue);
      await tester.enterText(_search, '00513201');
      final watch = Stopwatch()..start();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      expect(await _wait(tester, () => cartRow.evaluate().isNotEmpty), isTrue);
      final scanUs = watch.elapsedMicroseconds;
      final model = tester.element(cartRow).read<CartProvider>();
      expect(model.snapshot!.lines.single.product.id, id);
      if (sample == 0 && photos.enabled) {
        expect(
          find.byKey(ValueKey('photo-visible-${id.value}')).evaluate(),
          isEmpty,
        );
      }
      final draft = await app.cart.open();
      final submit = Stopwatch()..start();
      final sale = await app.checkout.submit(
        draft.id,
        draft.revision,
        CheckoutInput(
          cash: true,
          tender: draft.total,
          tenderRaw: '${draft.total.amountMinor}',
        ),
      );
      final submitUs = submit.elapsedMicroseconds;
      expect(sale.total.amountMinor, draft.total.amountMinor);
      await app.cart.next(draft.id);
      if (sample > 0) {
        scans.add(scanUs);
        checkout.add(submitUs);
      }
    }
    _case('checkout-$size', {
      'scanToCartUs': photoStats(scans),
      'submitServiceUs': photoStats(checkout),
      'pendingPhotoDelayMs': photos.readDelay.inMilliseconds,
    });
  } finally {
    photos.readDelay = Duration.zero;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }
}

Future<void> _backups(
  AppServices app,
  DatabaseCoordinator Function(String) open,
  KasirPlatform platform,
  EntityId sku,
  ProductPhotos photos,
  Directory fixture,
  int size,
) async {
  final recovery = BackupService.newRecoveryCode();
  await platform.saveSecret(BackupMode.safe.keyName, recovery);
  for (final mode in BackupMode.values) {
    if (mode == BackupMode.simple) {
      await app.backups.selectMode(mode, acknowledged: true);
    }
    await app.management.unlock('0001');
    final create = Stopwatch()..start();
    final archive = await app.backups.create();
    create.stop();
    if (photoExperiment) {
      final suffix = mode.name;
      final pack = File('${fixture.path}/$suffix.photo-probe');
      final key = mode == BackupMode.safe
          ? sha256.convert(utf8.encode('m5132-companion:$recovery')).toString()
          : List.generate(
              32,
              (_) => Random.secure().nextInt(256),
            ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final ids = [sku.value, for (var i = 1; i < size; i++) _id(i)];
      final restored = ProductPhotos(
        Directory('${fixture.path}/photos-restored-$suffix'),
      );
      final watch = Stopwatch()..start();
      final expected = await createPhotoCompanion(
        archive: archive.file,
        staging: File('${fixture.path}/$suffix-write.tmp'),
        output: pack,
        photos: photos,
        ids: ids,
        key: key,
      );
      final buildUs = watch.elapsedMicroseconds;
      watch.reset();
      try {
        final count = await inspectPhotoCompanion(
          archive: archive.file,
          input: pack,
          staging: File('${fixture.path}/$suffix-read.tmp'),
          restored: restored,
          key: key,
        );
        expect(count, expected);
        expect(
          await restored.bytes(sku.value, master: true),
          await photos.bytes(sku.value, master: true),
        );
        _case('photo-backup-$suffix', {
          'count': count,
          'bytes': await pack.length(),
          'totalBytes': await pack.length() + await archive.file.length(),
          'buildUs': buildUs,
          'inspectUs': watch.elapsedMicroseconds,
          'peakRssBytes': ProcessInfo.maxRss,
        });
      } finally {
        restored.dispose();
      }
    }
    final target = AppServices(
      open('restored-${mode.name}'),
      backupPlatform: platform,
    );
    try {
      await target.management.configure('SYNTHETIC TARGET', '0009', '0009');
      await target.management.unlock('0009');
      final restore = Stopwatch()..start();
      final inspected = await target.backups.inspect(
        archive.file,
        mode == BackupMode.safe ? recovery : '',
      );
      try {
        await target.management.reauthenticate('0009', 'restore');
        await target.backups.restore(inspected, confirmReplaceAndDrafts: true);
      } finally {
        await inspected.dispose();
      }
      restore.stop();
      await target.management.unlock('0001');
      await target.database.read(DatabaseValidation.integrity);
      expect(
        (await target.inventory.detail(sku)).displayName,
        'Orbit Citrus Sparkling Drink',
      );
      _case('backup-${mode.name}', {
        'photoInclusion': false,
        'bytes': await archive.file.length(),
        'createUs': create.elapsedMicroseconds,
        'inspectRestoreUs': restore.elapsedMicroseconds,
        'integrity': true,
      });
    } finally {
      await target.database.close();
    }
  }
}
