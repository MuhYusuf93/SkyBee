import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/photo_backup_payload.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_service.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final key = List.filled(32, 'a1').join();
  var rejectDirectorySync = false;

  setUp(() {
    rejectDirectorySync = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(KasirPlatform.channel, (call) async {
          switch (call.method) {
            case 'key':
              return key;
            case 'storeUiRead':
              return null;
            case 'storeUiWrite':
              return true;
            case 'syncDirectory':
              if (rejectDirectorySync) {
                throw PlatformException(code: 'FIXTURE_SYNC_FAILED');
              }
              return null;
            default:
              fail('Unexpected call: ${call.method}');
          }
        });
  });

  test(
    'store presets preserve the photo preference and warehouse cannot toggle it',
    () async {
      final area = await Directory.systemTemp.createTemp('m5132-preset-');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${area.path}/store.db',
      );
      final app = AppServices(database);
      final photos = ProductPhotoService(
        database,
        app.management,
        const KasirPlatform(),
      );
      addTearDown(() async {
        photos.dispose();
        await database.close();
        await area.delete(recursive: true);
      });
      await app.management.configure('Synthetic preset store', '4817', '4817');
      await app.management.unlock('4817');
      for (final enabled in [false, true]) {
        if (enabled) await photos.setEnabled(true);
        for (final template in StoreProfileTemplate.values) {
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: template),
          );
          expect(
            (await app.settings.preferences())['product_photos_enabled'],
            enabled ? 1 : 0,
          );
        }
      }
      await app.management.reauthenticate('4817', 'security');
      await app.management.setTaskPattern(
        3,
        warehousePin: '7284',
        confirmation: '7284',
      );
      await app.management.unlock('7284', role: ManagementRole.warehouse);
      await expectLater(photos.setEnabled(false), throwsA(isA<AppError>()));
      expect((await app.settings.preferences())['product_photos_enabled'], 1);
      expect(photos.enabled.value, isTrue);
    },
  );

  test(
    'private masters survive reopen and backup validates snapshot order',
    () async {
      final area = await Directory.systemTemp.createTemp('m5132-photos-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${area.path}/test.db',
      );
      addTearDown(() async {
        await db.close();
        await area.delete(recursive: true);
      });
      final files = ProductPhotoFiles(db.databasePath, const KasirPlatform());
      final input = img.Image(width: 950, height: 1100)
        ..clear(img.ColorRgb8(25, 110, 90));
      final master = encodeProductPhoto(img.encodePng(input));
      expect(master.height, 640);
      expect(img.decodeJpg(deriveProductThumbnail(master.jpeg))!.height, 160);
      final ref = ProductPhotoRef.create('legacy-1', master);
      await files.publish(ref, master.jpeg);
      final file = File('${files.root.path}/${ref.name}.photo');
      expect(await file.length(), ref.bytes + 28);
      expect(await file.readAsBytes(), isNot(master.jpeg));
      final reopened = ProductPhotoFiles(
        db.databasePath,
        const KasirPlatform(),
      );
      expect(await reopened.read(ref), master.jpeg);
      final thumb = deriveProductThumbnail(master.jpeg);
      await files.writeThumbnail(ref, thumb);
      expect(await reopened.readThumbnail(ref), thumb);

      await db.read((snapshot) async {
        await snapshot.execute('PRAGMA foreign_keys=OFF');
        await snapshot.insert(productPhotoTable, ref.toRow());
        final output = File('${area.path}/photos.bin');
        final payload = PhotoBackupPayload(key);
        await payload.write(output, snapshot, files);
        expect(await output.length(), await PhotoBackupPayload.size(snapshot));
        final destination = ProductPhotoFiles(
          '${area.path}/destination.db',
          const KasirPlatform(),
        );
        await payload.read(output, snapshot, restoreTo: destination);
        expect(await destination.read(ref), master.jpeg);

        final contents = await output.readAsBytes();
        contents[contents.length ~/ 2] ^= 1;
        await output.writeAsBytes(contents);
        await expectLater(
          payload.read(output, snapshot),
          throwsA(isA<Exception>()),
        );
        await output.writeAsBytes(contents.sublist(0, contents.length - 1));
        await expectLater(
          payload.read(output, snapshot),
          throwsFormatException,
        );
      });

      final orphan = ProductPhotoRef.create('orphan', master);
      await files.publish(orphan, master.jpeg);
      await files.reconcile(
        (asset, hash) async => asset == ref.asset && hash == ref.hash,
      );
      expect(await reopened.read(ref), master.jpeg);
      await expectLater(
        files.read(orphan),
        throwsA(isA<FileSystemException>()),
      );
    },
  );

  test(
    'reopen removes interrupted staging and uncommitted promotion',
    () async {
      final area = await Directory.systemTemp.createTemp('m5132-interrupted-');
      addTearDown(() => area.delete(recursive: true));
      final path = '${area.path}/store.db';
      final files = ProductPhotoFiles(path, const KasirPlatform());
      final original = encodeProductPhoto(
        img.encodePng(img.Image(width: 200, height: 200)),
      );
      final replacement = encodeProductPhoto(
        img.encodePng(
          img.Image(width: 200, height: 200)..clear(img.ColorRgb8(20, 100, 80)),
        ),
      );
      final current = ProductPhotoRef.create('product', original);
      final uncommitted = ProductPhotoRef.create('product', replacement);
      final interrupted = ProductPhotoRef.create('product', replacement);
      await files.publish(current, original.jpeg);

      // Model process death during a stage write, and a failure after the next
      // replacement reached its final path but before SQL could reference it.
      final partial = File(
        '${files.root.path}/${interrupted.name}.photo.pending',
      );
      await partial.writeAsBytes([1, 2, 3], flush: true);
      rejectDirectorySync = true;
      await expectLater(
        files.publish(uncommitted, replacement.jpeg),
        throwsA(isA<PlatformException>()),
      );
      rejectDirectorySync = false;
      final reopened = ProductPhotoFiles(path, const KasirPlatform());
      expect(await reopened.read(uncommitted), replacement.jpeg);
      await reopened.reconcile(
        (asset, hash) async => asset == current.asset && hash == current.hash,
      );
      expect(await reopened.read(current), original.jpeg);
      expect(await partial.exists(), isFalse);
      await expectLater(
        reopened.read(uncommitted),
        throwsA(isA<FileSystemException>()),
      );
    },
  );

  test(
    'input profile corrects EXIF orientation before producing a new JPEG',
    () {
      final source = img.Image(width: 220, height: 150)
        ..clear(img.ColorRgb8(100, 150, 200));
      source.exif.imageIfd.orientation = 6;
      final result = encodeProductPhoto(img.encodeJpg(source));
      expect(result.width, 150);
      expect(result.height, 220);
      expect(img.decodeJpg(result.jpeg)?.exif.imageIfd.orientation, isNull);

      expect(
        () => encodeProductPhoto(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    },
  );

  test(
    'streams more than the historical 100 MiB limit',
    () async {
      final area = await Directory.systemTemp.createTemp('m5132-large-');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${area.path}/test.db',
      );
      addTearDown(() async {
        await db.close();
        await area.delete(recursive: true);
      });
      final files = ProductPhotoFiles(db.databasePath, const KasirPlatform());
      final random = Random(5132);
      final source = img.Image(width: 640, height: 640);
      for (final pixel in source) {
        pixel.setRgb(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        );
      }
      final master = encodeProductPhoto(img.encodePng(source));
      const oldLimit = 100 * 1024 * 1024;
      final count = oldLimit ~/ master.jpeg.length + 1;
      await db.read((snapshot) async {
        await snapshot.execute('PRAGMA foreign_keys=OFF');
        final insert = snapshot.batch();
        for (var i = 0; i < count; i++) {
          final ref = ProductPhotoRef.create('stress-$i', master);
          await files.publish(ref, master.jpeg, deferDirectorySync: true);
          insert.insert(productPhotoTable, ref.toRow());
        }
        await files.syncPublished();
        await insert.apply(noResult: true);
        final output = File('${area.path}/photos.bin');
        final payload = PhotoBackupPayload(key);
        final watch = Stopwatch()..start();
        await payload.write(output, snapshot, files);
        final created = watch.elapsedMilliseconds;
        expect(await output.length(), greaterThan(oldLimit));
        await payload.read(output, snapshot);
        final verified = watch.elapsedMilliseconds - created;
        // Fixture metrics contain byte counts and durations only.
        debugPrint(
          'M5132_LARGE masters=$count bytes=${await output.length()} buildMs=$created verifyMs=$verified rssBytes=${ProcessInfo.maxRss}',
        );
      });
    },
    skip: !const bool.fromEnvironment('KASIR_M5132_LARGE_PAYLOAD_TEST'),
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
