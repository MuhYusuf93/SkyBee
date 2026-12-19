import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_app/experiment/photo_backup_probe.dart';
import 'package:kasir_app/experiment/product_photos.dart';

import 'support/m5132_photo_samples.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Compare recognizable package fronts and bounded JPEG encoding',
    () async {
      final metrics = <String, Object?>{};
      final primary = <String, List<int>>{}, thumbs = <String, List<int>>{};
      final encode = <String, List<int>>{}, decode = <String, List<int>>{};
      final atlas = image.Image(width: 870, height: 692)
        ..clear(image.ColorRgb8(245, 243, 237));
      for (var i = 0; i < 18; i++) {
        final original = photoSample(
          i,
          width: i.isEven ? 1500 : 900,
          height: i.isEven ? 900 : 1350,
        );
        final source = i % 3 == 0
            ? image.encodePng(original)
            : image.encodeJpg(original, quality: 94);
        for (final (column, edge) in [640, 800, 960].indexed) {
          for (final quality in [75, 82]) {
            final key = '$edge/q$quality';
            final clock = Stopwatch()..start();
            final pair = encodePhoto(source, edge: edge, quality: quality);
            encode.putIfAbsent(key, () => []).add(clock.elapsedMicroseconds);
            clock.reset();
            final master = image.decodeJpg(pair.master)!;
            final thumb = image.decodeJpg(pair.thumb)!;
            decode.putIfAbsent(key, () => []).add(clock.elapsedMicroseconds);
            expect(master.width <= edge && master.height <= edge, isTrue);
            expect(thumb.width <= 160 && thumb.height <= 160, isTrue);
            final ratioDiff =
                (original.width / original.height -
                        master.width / master.height)
                    .abs();
            expect(ratioDiff, lessThan(.01));
            primary.putIfAbsent(key, () => []).add(pair.master.length);
            thumbs.putIfAbsent(key, () => []).add(pair.thumb.length);
            if (i < 3 && quality == 82) {
              final x = 12 + column * 286;
              final y = 44 + i * 210;
              if (i == 0) {
                image.drawString(
                  atlas,
                  '$edge px / quality $quality',
                  font: image.arial24,
                  x: x,
                  y: 9,
                  color: image.ColorRgb8(35, 42, 46),
                );
              }
              final preview = image.copyResize(
                master,
                width: master.width >= master.height ? 165 : null,
                height: master.width < master.height ? 165 : null,
              );
              final small = image.copyResize(
                thumb,
                width: thumb.width >= thumb.height ? 44 : null,
                height: thumb.width < thumb.height ? 44 : null,
              );
              image.compositeImage(atlas, preview, dstX: x, dstY: y);
              image.compositeImage(atlas, small, dstX: x + 174, dstY: y);
              image.drawString(
                atlas,
                '${pair.master.length} B  /  ${pair.thumb.length} B',
                font: image.arial14,
                x: x,
                y: y + 172,
                color: image.ColorRgb8(35, 42, 46),
              );
            }
          }
        }
      }
      for (final key in primary.keys) {
        metrics[key] = {
          'primaryBytes': photoStats(primary[key]!),
          'thumbBytes': photoStats(thumbs[key]!),
          'encodeUs': photoStats(encode[key]!),
          'decodeUs': photoStats(decode[key]!),
          'meanPrimaryBytes':
              primary[key]!.reduce((a, b) => a + b) / primary[key]!.length,
          'meanThumbBytes':
              thumbs[key]!.reduce((a, b) => a + b) / thumbs[key]!.length,
        };
      }
      final out = Directory('build/m5132')..createSync(recursive: true);
      File('${out.path}/quality.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'sourceCount': 18,
          'processPeakRssBytes': ProcessInfo.maxRss,
          'profiles': metrics,
        }),
      );
      File(
        '${out.path}/quality-preview.png',
      ).writeAsBytesSync(image.encodePng(atlas));
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );

  test(
    'A denied replacement keeps the old master and cleanup is scoped',
    () async {
      final fixture = await Directory.systemTemp.createTemp('m5132_');
      final photos = ProductPhotos(fixture);
      try {
        final old = encodePhoto(
          image.encodeJpg(photoSample(3, width: 300, height: 260)),
        );
        final incoming = encodePhoto(
          image.encodeJpg(photoSample(4, width: 300, height: 260)),
        );
        expect(photos.enabled, isFalse);
        await photos.replace('synthetic-a', old);
        await photos.replace('synthetic-b', incoming);
        photos.setEnabled(true);
        photos.setEnabled(false);
        expect(await photos.bytes('synthetic-a', master: true), old.master);
        await expectLater(
          photos.replace('synthetic-a', incoming, authorized: () => false),
          throwsStateError,
        );
        expect(await photos.bytes('synthetic-a', master: true), old.master);
        final files = await fixture
            .list(recursive: true)
            .where((f) => f is File)
            .toList();
        expect(files, hasLength(6));
        final current =
            (await fixture.list().where((f) => f is Directory).toList()).first;
        final stale = File(
          '${current.path}/00000000000000000000000000000000.pending',
        );
        await stale.writeAsString('interrupted');
        await photos.recover('synthetic-a');
        await photos.recover('synthetic-b');
        expect(await stale.exists(), isFalse);
        await photos.remove('synthetic-a');
        expect(await photos.bytes('synthetic-a'), isNull);
        expect(
          await photos.bytes('synthetic-b', master: true),
          incoming.master,
        );
      } finally {
        photos.dispose();
        await fixture.delete(recursive: true);
      }
    },
  );

  test(
    'Missing, corrupt and stale thumbnails complete without an image',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'm5132_thumbnail_queue_',
      );
      final photos = ProductPhotos(root, enabledInitially: true);
      try {
        final original = encodePhoto(
          image.encodeJpg(photoSample(2, width: 260, height: 240)),
        );
        await photos.replace('present', original);
        final valid = await photos.thumbnail('present', () => true);
        expect(valid.image, isNotNull);
        valid.image!.dispose();

        final thumb = await root
            .list(recursive: true)
            .where(
              (entity) => entity is File && entity.path.endsWith('-thumb.jpg'),
            )
            .cast<File>()
            .single;
        await thumb.writeAsBytes([255, 216]);
        photos.invalidate();
        expect((await photos.thumbnail('present', () => true)).image, isNull);
        expect((await photos.thumbnail('missing', () => true)).image, isNull);

        photos.readDelay = const Duration(milliseconds: 25);
        final pending = List.generate(
          32,
          (index) => photos.thumbnail('pending-$index', () => true),
        );
        expect(photos.maxQueued, 24);
        expect(photos.skipped, 7);
        photos.setEnabled(false);
        expect(
          (await Future.wait(pending)).map((entry) => entry.image),
          everyElement(isNull),
        );
        expect(photos.cacheBytes, 0);
      } finally {
        photos.dispose();
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'Inclusion cannot omit a master that has a recorded reference',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'm5132_backup_missing_',
      );
      final photos = ProductPhotos(Directory('${root.path}/assets'));
      try {
        final business = File('${root.path}/synthetic-business.db')
          ..writeAsStringSync('synthetic reference only');
        final staged = File('${root.path}/pending');
        final output = File('${root.path}/companion');
        final original = encodePhoto(
          image.encodeJpg(photoSample(3, width: 240, height: 180)),
        );
        expect(await photos.masterForBackup('intentionally-absent'), isNull);
        await photos.replace('recorded', original);
        final master = await photos.root
            .list(recursive: true)
            .where(
              (entity) => entity is File && entity.path.endsWith('-master.jpg'),
            )
            .cast<File>()
            .single;
        await master.delete();
        await expectLater(
          createPhotoCompanion(
            archive: business,
            staging: staged,
            output: output,
            photos: photos,
            ids: const ['intentionally-absent', 'recorded'],
            key: '',
          ),
          throwsFormatException,
        );
        expect(await staged.exists(), isFalse);
        expect(await output.exists(), isFalse);
      } finally {
        photos.dispose();
        await root.delete(recursive: true);
      }
    },
  );

  test('Invalid input and oversized image headers fail without an output', () {
    expect(
      () => encodePhoto(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
    expect(
      () => encodePhoto(Uint8List(maxPhotoInputBytes + 1)),
      throwsFormatException,
    );
  });
}
