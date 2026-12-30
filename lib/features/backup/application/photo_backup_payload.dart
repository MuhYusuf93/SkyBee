import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';

import '../../product_photos/application/product_photo_files.dart';

const photoBackupMember = 'photos.bin';
const _signature = [0x53, 0x42, 0x50, 1];
const _overhead = 12 + 16;

/// A fixed header followed by a stream of individually authenticated masters.
/// The authenticated SQLCipher snapshot supplies the sorted index and lengths.
final class PhotoBackupPayload {
  PhotoBackupPayload(String archiveDatabaseKey)
    : _key = Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(
        secretKey: SecretKey([
          for (var i = 0; i < archiveDatabaseKey.length; i += 2)
            int.parse(archiveDatabaseKey.substring(i, i + 2), radix: 16),
        ]),
        info: utf8.encode('kasir-backup-product-photos-v1'),
      );

  final Future<SecretKey> _key;
  final _cipher = AesGcm.with256bits();

  static Future<int> size(DatabaseExecutor db) async {
    final total =
        (await db.rawQuery(
              'SELECT coalesce(sum(bytes + $_overhead),0) AS bytes FROM $productPhotoTable',
            )).single['bytes']
            as int;
    return total + _signature.length;
  }

  List<int> _aad(ProductPhotoRef ref) =>
      'skybee-photo-backup/v1/${ref.name}/${ref.width}/${ref.height}'.codeUnits;

  Future<void> write(
    File target,
    DatabaseExecutor snapshot,
    ProductPhotoFiles live,
  ) async {
    final file = await target.open(mode: FileMode.writeOnly);
    try {
      await file.writeFrom(_signature);
      await for (final ref in ProductPhotoRef.ordered(snapshot)) {
        final jpeg = await live.read(ref);
        ref.validate(jpeg, checkDimensions: true);
        final box = await _cipher.encrypt(
          jpeg,
          secretKey: await _key,
          aad: _aad(ref),
        );
        await file.writeFrom(box.concatenation());
      }
      await file.flush();
    } finally {
      await file.close();
    }
  }

  Future<void> read(
    File source,
    DatabaseExecutor snapshot, {
    ProductPhotoFiles? restoreTo,
  }) async {
    if (await size(snapshot) != await source.length()) {
      throw const FormatException('productPhotoIntegrity');
    }
    final file = await source.open();
    try {
      final actual = await file.read(_signature.length);
      for (var i = 0; i < _signature.length; i++) {
        if (actual.length != _signature.length || actual[i] != _signature[i]) {
          throw const FormatException('productPhotoIntegrity');
        }
      }
      await for (final ref in ProductPhotoRef.ordered(snapshot)) {
        final length = ref.bytes + _overhead;
        final record = await file.read(length);
        if (record.length != length) {
          throw const FormatException('productPhotoIntegrity');
        }
        final jpeg = Uint8List.fromList(
          await _cipher.decrypt(
            SecretBox.fromConcatenation(record, nonceLength: 12, macLength: 16),
            secretKey: await _key,
            aad: _aad(ref),
          ),
        );
        if (restoreTo == null) {
          ref.validate(jpeg, checkDimensions: true);
        } else {
          await restoreTo.publish(ref, jpeg, deferDirectorySync: true);
        }
      }
      if (await file.readByte() != -1) {
        throw const FormatException('productPhotoIntegrity');
      }
      await restoreTo?.syncPublished();
    } finally {
      await file.close();
    }
  }
}
