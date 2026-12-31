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
  setMode: (app, mode) async {
    app.productPhotos!.enabled.value = mode != 'B';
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

Future<void> _seedPhotos(AppServices app, List<String> ids) async {
  final photos = app.productPhotos!;
  final patterns = List.generate(8, (index) {
    final random = Random(5132 + index);
    final source = image.Image(width: 700, height: 480);
    var grain = 0;
    for (final pixel in source) {
      if (pixel.x % 4 == 0) grain = random.nextInt(26);
      pixel.setRgb(
        50 + index * 12 + ((pixel.x ~/ 44).isEven ? 1 : 0) * 64 + grain,
        50 + ((pixel.y ~/ 60).isEven ? 1 : 0) * 100 + grain,
        100 + index * 9 + grain,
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
