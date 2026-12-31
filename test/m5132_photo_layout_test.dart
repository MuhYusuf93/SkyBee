import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_loader.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_service.dart';
import 'package:kasir_app/features/product_photos/presentation/product_photo_view.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m54_receipt_photo_fixture.dart';

const _capture = bool.fromEnvironment('KASIR_M5132_VISUAL_EVIDENCE');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (_capture) {
    setUpAll(() async {
      const sdk = String.fromEnvironment('KASIR_M5132_FLUTTER_ROOT');
      final materialFonts =
          '${sdk.isEmpty ? Platform.environment['FLUTTER_ROOT'] : sdk}/bin/cache/artifacts/material_fonts';
      for (final (family, file) in [
        ('Roboto', 'roboto-regular.ttf'),
        ('MaterialIcons', 'materialicons-regular.otf'),
      ]) {
        final loader = FontLoader(family)
          ..addFont(
            File(
              '$materialFonts/$file',
            ).readAsBytes().then(ByteData.sublistView),
          );
        await loader.load();
      }
    });
  }
  late Directory layoutArea;
  late ProductPhotoService layoutPhotos;
  const layoutProduct = 'layout-sample';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  void mockLayoutStorage() {
    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      if (call.method == 'key') return 'ab' * 32;
      if (call.method == 'syncDirectory') return null;
      throw MissingPluginException(call.method);
    });
  }

  setUpAll(() async {
    sqfliteFfiInit();
    mockLayoutStorage();
    layoutArea = await Directory.systemTemp.createTemp('m5132-layout-');
    final db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${layoutArea.path}/test.db',
      closeAfterOperation: true,
    );
    layoutPhotos = ProductPhotoService(
      db,
      ManagementService(db, StoreClock()),
      const KasirPlatform(),
    );
    final sample = img.Image(width: 240, height: 240)
      ..clear(img.ColorRgb8(236, 213, 165));
    img.fillRect(
      sample,
      x1: 77,
      y1: 18,
      x2: 163,
      y2: 223,
      color: img.ColorRgb8(39, 118, 90),
    );
    img.fillRect(
      sample,
      x1: 87,
      y1: 91,
      x2: 153,
      y2: 177,
      color: img.ColorRgb8(238, 179, 49),
    );
    img.fillCircle(
      sample,
      x: 120,
      y: 131,
      radius: 24,
      color: img.ColorRgb8(245, 114, 54),
    );
    final encoded = encodeProductPhoto(img.encodePng(sample));
    final ref = ProductPhotoRef.create(layoutProduct, encoded);
    await layoutPhotos.files.publish(ref, encoded.jpeg);
    await db.read((sql) async {
      await sql.execute('PRAGMA foreign_keys=OFF');
      await sql.insert(productPhotoTable, ref.toRow());
    });
    messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
  });
  tearDownAll(() async {
    layoutPhotos.dispose();
    await layoutArea.delete(recursive: true);
  });

  for (final palette in AppearancePalette.values) {
    for (final brightness in Brightness.values) {
      for (final language in ['id', 'en']) {
        testWidgets(
          'photo slot ${palette.name}/${brightness.name}/$language at 320 dp and 2x',
          (tester) async {
            await tester.binding.setSurfaceSize(const Size(320, 420));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            mockLayoutStorage();
            addTearDown(
              () => messenger.setMockMethodCallHandler(
                KasirPlatform.channel,
                null,
              ),
            );
            final loader = ProductPhotoLoader(layoutPhotos);
            addTearDown(loader.dispose);
            layoutPhotos.enabled.value = false;
            final semantics = tester.ensureSemantics();
            try {
              final capture = GlobalKey();
              const slot = ValueKey('photo-slot');
              final name = language == 'id'
                  ? 'Minuman jeruk dingin'
                  : 'Cold sparkling orange';
              var taps = 0;
              await tester.pumpWidget(
                MaterialApp(
                  theme: kasirTheme(palette: palette, brightness: brightness),
                  home: Builder(
                    builder: (context) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(2)),
                      child: Scaffold(
                        body: RepaintBoundary(
                          key: capture,
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              Card(
                                child: ListTile(
                                  title: Row(
                                    children: [
                                      ProductPhotoView(
                                        layoutProduct,
                                        key: slot,
                                        loader: loader,
                                        size: 38,
                                        inline: true,
                                      ),
                                      Expanded(child: Text(name)),
                                    ],
                                  ),
                                  onTap: () => taps++,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              expect(tester.getSize(find.byKey(slot)), Size.zero);
              layoutPhotos.enabled.value = true;
              await tester.pump();
              expect(tester.getSize(find.byKey(slot)), const Size(46, 38));
              expect(find.bySemanticsLabel(name), findsOneWidget);
              expect(find.byIcon(Icons.image_outlined), findsOneWidget);
              final drawn = find.byKey(
                const ValueKey('product-photo-$layoutProduct'),
              );
              await waitForLoadedPhoto(tester, drawn);
              expect(tester.getSize(find.byKey(slot)), const Size(46, 38));
              expect(find.bySemanticsLabel(name), findsOneWidget);
              expect(tester.takeException(), isNull);
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              await expectLater(tester, meetsGuideline(textContrastGuideline));
              await tester.tap(find.text(name));
              expect(taps, 1);
              if (_capture &&
                  language == 'id' &&
                  palette == AppearancePalette.emerald) {
                final boundary =
                    capture.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                await tester.runAsync(() async {
                  final raster = await boundary.toImage(pixelRatio: 1);
                  try {
                    final png = (await raster.toByteData(
                      format: ui.ImageByteFormat.png,
                    ))!;
                    final output = Directory('docs/evidence/m5132-production');
                    output.createSync(recursive: true);
                    File(
                      '${output.path}/host-photo-loaded-${brightness.name}-id.png',
                    ).writeAsBytesSync(
                      png.buffer.asUint8List(
                        png.offsetInBytes,
                        png.lengthInBytes,
                      ),
                    );
                  } finally {
                    raster.dispose();
                  }
                });
              }
              layoutPhotos.enabled.value = false;
              await tester.pumpAndSettle();
              expect(tester.getSize(find.byKey(slot)), Size.zero);
              expect(drawn, findsNothing);
              await tester.pumpWidget(const SizedBox.shrink());
            } finally {
              semantics.dispose();
            }
          },
        );
      }
    }
  }
  _activePhotoViewport();
}

void _activePhotoViewport() {
  group('active product photos', () {
    late Directory area;
    late ProductPhotoService service;
    final photo = encodeProductPhoto(publicReceiptPhoto().jpeg);
    final refs = [
      for (final name in ['first', 'last']) ProductPhotoRef.create(name, photo),
    ];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void mockStorage() {
      messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
        if (call.method == 'key') return 'ac' * 32;
        if (call.method == 'syncDirectory') return null;
        throw MissingPluginException(call.method);
      });
    }

    setUpAll(() async {
      sqfliteFfiInit();
      mockStorage();
      area = await Directory.systemTemp.createTemp('m5132-viewport-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${area.path}/test.db',
        closeAfterOperation: true,
      );
      service = ProductPhotoService(
        db,
        ManagementService(db, StoreClock()),
        const KasirPlatform(),
      );
      await db.read((sql) async {
        await sql.execute('PRAGMA foreign_keys=OFF');
        for (final ref in refs) {
          await service.files.publish(ref, photo.jpeg);
          await service.files.writeThumbnail(
            ref,
            deriveProductThumbnail(photo.jpeg),
          );
          await sql.insert(productPhotoTable, ref.toRow());
        }
      });
      messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
    });
    tearDownAll(() async {
      service.dispose();
      await area.delete(recursive: true);
    });

    testWidgets(
      'releases offscreen photos and pauses visible work during checkout',
      (tester) async {
        mockStorage();
        addTearDown(
          () => messenger.setMockMethodCallHandler(KasirPlatform.channel, null),
        );
        await tester.binding.setSurfaceSize(const Size(580, 320));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final loader = ProductPhotoLoader(service);
        addTearDown(loader.dispose);
        service.enabled.value = true;
        final scroller = ScrollController();
        addTearDown(scroller.dispose);
        final firstImage = find.byKey(const ValueKey('product-photo-first'));
        final lastImage = find.byKey(const ValueKey('product-photo-last'));
        await tester.pumpWidget(
          MaterialApp(
            theme: kasirTheme(
              palette: AppearancePalette.emerald,
              brightness: Brightness.dark,
            ),
            home: Scaffold(
              body: ListView.builder(
                controller: scroller,
                itemExtent: 56,
                itemCount: 25,
                itemBuilder: (_, i) => ListTile(
                  leading: ProductPhotoView(switch (i) {
                    0 => 'first',
                    24 => 'last',
                    _ => null,
                  }, loader: loader),
                  title: Text('Product $i'),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Product 0'), findsOneWidget);
        await waitForLoadedPhoto(tester, firstImage);
        expect(lastImage, findsNothing);
        loader.checkoutActivity(true);
        scroller.jumpTo(scroller.position.maxScrollExtent);
        await tester.pump(const Duration(milliseconds: 240));
        await tester.pump(const Duration(milliseconds: 240));
        expect(firstImage, findsNothing);
        expect(find.text('Product 24'), findsOneWidget);
        expect(lastImage, findsNothing);
        loader.checkoutActivity(false);
        await waitForLoadedPhoto(tester, lastImage);
        loader.didHaveMemoryPressure();
        await tester.pump();
        expect(lastImage, findsNothing);
        expect(find.text('Product 24'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}

Future<void> waitForLoadedPhoto(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 100 && target.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 30));
  }
  expect(target, findsOneWidget);
}
