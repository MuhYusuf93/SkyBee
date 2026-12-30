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
import 'package:kasir_app/features/product_photos/application/product_photo_loader.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_service.dart';
import 'package:kasir_app/features/product_photos/presentation/product_photo_view.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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
}
