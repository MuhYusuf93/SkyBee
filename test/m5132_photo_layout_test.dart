import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
  for (final palette in AppearancePalette.values) {
    for (final brightness in Brightness.values) {
      for (final language in ['id', 'en']) {
        testWidgets(
          'photo slot ${palette.name}/${brightness.name}/$language at 320 dp and 2x',
          (tester) async {
            await tester.binding.setSurfaceSize(const Size(320, 420));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            final db = DatabaseCoordinator(
              factory: databaseFactoryFfi,
              databasePath: inMemoryDatabasePath,
            );
            final service = ProductPhotoService(
              db,
              ManagementService(db, StoreClock()),
              const KasirPlatform(),
            );
            final loader = ProductPhotoLoader(service);
            addTearDown(() async {
              loader.dispose();
              service.dispose();
            });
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
                                        null,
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
              service.enabled.value = true;
              await tester.pumpAndSettle();
              expect(tester.getSize(find.byKey(slot)), const Size(46, 38));
              expect(find.bySemanticsLabel(name), findsOneWidget);
              expect(find.byIcon(Icons.image_outlined), findsOneWidget);
              expect(tester.takeException(), isNull);
              await expectLater(
                tester,
                meetsGuideline(androidTapTargetGuideline),
              );
              await expectLater(
                tester,
                meetsGuideline(labeledTapTargetGuideline),
              );
              await tester.tap(find.text(name));
              expect(taps, 1);
              service.enabled.value = false;
              await tester.pumpAndSettle();
              expect(tester.getSize(find.byKey(slot)), Size.zero);
              if (_capture &&
                  language == 'id' &&
                  palette == AppearancePalette.emerald) {
                service.enabled.value = true;
                await tester.pumpAndSettle();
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
                      '${output.path}/host-photo-slot-${brightness.name}-id.png',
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

        Future<void> reveal(Finder target) async {
          for (var i = 0; i < 100 && target.evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 30));
          }
          expect(target, findsOneWidget);
        }

        expect(find.text('Product 0'), findsOneWidget);
        await reveal(firstImage);
        expect(lastImage, findsNothing);
        loader.checkoutActivity(true);
        scroller.jumpTo(scroller.position.maxScrollExtent);
        await tester.pump(const Duration(milliseconds: 240));
        await tester.pump(const Duration(milliseconds: 240));
        expect(firstImage, findsNothing);
        expect(find.text('Product 24'), findsOneWidget);
        expect(lastImage, findsNothing);
        loader.checkoutActivity(false);
        await reveal(lastImage);
        loader.didHaveMemoryPressure();
        await tester.pump();
        expect(lastImage, findsNothing);
        expect(find.text('Product 24'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });
}
