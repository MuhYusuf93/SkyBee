import 'dart:math';

import 'package:image/image.dart' as image;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';

import 'support/m5132_benchmark.dart';

void main() => runM5132Benchmark(
  seedPhotos: const bool.fromEnvironment('KASIR_M5132_OFF_ONLY')
      ? null
      : _seedPhotos,
  activeOnly: const bool.fromEnvironment('KASIR_M5132_ACTIVE_ONLY'),
  retainedOffOnly: const bool.fromEnvironment('KASIR_M5132_RETAINED_OFF'),
  setMode: (app, mode) async {
    final photos = app.productPhotos!;
    final enabled = mode != 'B';
    if (const bool.fromEnvironment('KASIR_M5132_MATCHED')) {
      if (enabled) {
        await app.management.unlock('8417');
        await photos.setEnabled(true);
      }
      expectPhotoPreference(
        (await app.settings.preferences())['product_photos_enabled'],
        enabled,
      );
      return;
    }
    photos.enabled.value = enabled;
    app.photoLoader!.configureFixture(
      textSearch: mode == 'E',
      delay: mode == 'D-delayed' ? const Duration(seconds: 3) : Duration.zero,
    );
  },
  memoryPressure: (app) => app.photoLoader!.didHaveMemoryPressure(),
  dispose: (app) {
    app.photoLoader?.dispose();
    app.productPhotos?.dispose();
  },
);

void expectPhotoPreference(Object? value, bool enabled) {
  if (value != (enabled ? 1 : 0)) {
    throw StateError('Unexpected stored photo preference');
  }
}

Future<void> _seedPhotos(AppServices app, List<String> ids) async {
  final photos = app.productPhotos!;
  const matched = bool.fromEnvironment('KASIR_M5132_MATCHED');
  final patterns = List.generate(matched ? 16 : 8, (index) {
    final random = Random(5132 + index);
    final (width, height) = matched
        ? [(700, 480), (480, 700), (512, 512), (960, 360)][index % 4]
        : (700, 480);
    final source = image.Image(width: width, height: height);
    var grain = 0;
    for (final pixel in source) {
      if (pixel.x % (matched ? 1 + index % 5 : 4) == 0) {
        grain = random.nextInt(matched ? 14 + index * 6 : 26);
      }
      pixel.setRgb(
        (50 + index * 12 + ((pixel.x ~/ 44).isEven ? 1 : 0) * 64 + grain).clamp(
          0,
          255,
        ),
        50 + ((pixel.y ~/ 60).isEven ? 1 : 0) * 100 + grain,
        (100 + index * 9 + grain).clamp(0, 255),
      );
    }
    return encodeProductPhoto(image.encodePng(source));
  });
  for (var start = 0; start < ids.length; start += 64) {
    final batch = <ProductPhotoRef>[];
    for (var index = start; index < ids.length && index < start + 64; index++) {
      final photo = patterns[index % patterns.length];
      final ref = ProductPhotoRef.create(ids[index], photo);
      await photos.files.publish(ref, photo.jpeg, deferDirectorySync: true);
      batch.add(ref);
    }
    await photos.files.syncPublished();
    await app.database.transaction((db) async {
      final insert = db.batch();
      for (final ref in batch) {
        insert.insert(productPhotoTable, ref.toRow());
      }
      await insert.apply(noResult: true);
    });
  }
}
