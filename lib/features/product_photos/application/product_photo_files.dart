import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'photo_encoding.dart';

const productPhotoTable = 'product_photos';
final _assetName = RegExp(r'^[a-f0-9]{32}-[a-f0-9]{64}$');

final class ProductPhotoRef {
  ProductPhotoRef.fromRow(Map<String, Object?> row)
    : product = row['product_id'] as String,
      asset = row['asset_id'] as String,
      hash = row['sha256'] as String,
      bytes = row['bytes'] as int,
      width = row['width'] as int,
      height = row['height'] as int {
    if (!_assetName.hasMatch(name) ||
        bytes < 1 ||
        bytes > maxPhotoMasterBytes ||
        width < 1 ||
        width > 800 ||
        height < 1 ||
        height > 800) {
      throw const FormatException('productPhotoIntegrity');
    }
  }

  factory ProductPhotoRef.create(String product, PreparedPhoto photo) =>
      ProductPhotoRef.fromRow({
        'product_id': product,
        'asset_id': const Uuid().v4().replaceAll('-', ''),
        'sha256': crypto.sha256.convert(photo.jpeg).toString(),
        'bytes': photo.jpeg.length,
        'width': photo.width,
        'height': photo.height,
      });

  final String product, asset, hash;
  final int bytes, width, height;
  String get name => '$asset-$hash';

  Map<String, Object?> toRow() => {
    'product_id': product,
    'asset_id': asset,
    'sha256': hash,
    'bytes': bytes,
    'width': width,
    'height': height,
  };

  void validate(Uint8List jpeg, {bool checkDimensions = false}) {
    if (jpeg.length != bytes ||
        crypto.sha256.convert(jpeg).toString() != hash) {
      throw const FormatException('productPhotoIntegrity');
    }
    if (checkDimensions) {
      final header = image.JpegDecoder().startDecode(jpeg);
      if (header == null ||
          jpeg.length < 4 ||
          jpeg[jpeg.length - 2] != 0xff ||
          jpeg.last != 0xd9 ||
          header.width != width ||
          header.height != height) {
        throw const FormatException('productPhotoIntegrity');
      }
    }
  }

  static Stream<ProductPhotoRef> ordered(DatabaseExecutor db) async* {
    var cursor = '';
    while (true) {
      final page = await db.query(
        productPhotoTable,
        where: 'asset_id>?',
        whereArgs: [cursor],
        orderBy: 'asset_id',
        limit: 128,
      );
      if (page.isEmpty) return;
      for (final row in page) {
        final ref = ProductPhotoRef.fromRow(row);
        yield ref;
        cursor = ref.asset;
      }
    }
  }
}

/// A durable, immutable write precedes SQL reference publication. An unreferenced
/// write is harmless after interruption and eligible for reconciliation later.
final class ProductPhotoFiles {
  ProductPhotoFiles(String databasePath, this.platform)
    : root = Directory('$databasePath.product-photos');

  final Directory root;
  final KasirPlatform platform;
  final _cipher = AesGcm.with256bits();
  SecretKey? _secret;
  static const _overhead = 12 + 16;
  static const _thumbnailBytes = 128 * 1024;

  Future<SecretKey> _key({required bool write}) async {
    final cached = _secret;
    if (cached != null) return cached;
    final hex = await platform.key('product-photos-v1', allowCreate: write);
    return _secret = SecretKey([
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
  }

  File _file(ProductPhotoRef ref) =>
      File(p.join(root.path, '${ref.name}.photo'));

  List<int> _aad(ProductPhotoRef ref) =>
      'skybee-product-photo/v1/${ref.name}/${ref.width}/${ref.height}'
          .codeUnits;

  Future<Uint8List> read(ProductPhotoRef ref) async {
    final file = _file(ref);
    if (await file.length() != ref.bytes + _overhead) {
      throw const FormatException('productPhotoIntegrity');
    }
    final data = await file.readAsBytes();
    if (data.length != ref.bytes + _overhead) {
      throw const FormatException('productPhotoIntegrity');
    }
    final jpeg = Uint8List.fromList(
      await _cipher.decrypt(
        SecretBox.fromConcatenation(data, nonceLength: 12, macLength: 16),
        secretKey: await _key(write: false),
        aad: _aad(ref),
      ),
    );
    ref.validate(jpeg);
    return jpeg;
  }

  /// Derived data is authenticated against the exact master generation.
  /// It can be dropped without changing the database or an archive.
  Future<Uint8List?> readThumbnail(ProductPhotoRef ref) async {
    final file = File('${_file(ref).path}.thumb');
    try {
      final master = await _file(ref).stat();
      final thumb = await file.stat();
      final length = thumb.size;
      if (master.size != ref.bytes + _overhead ||
          master.modified.isAfter(thumb.modified) ||
          length <= _overhead ||
          length > _thumbnailBytes + _overhead) {
        return null;
      }
      final data = await file.readAsBytes();
      if (data.length != length) return null;
      return Uint8List.fromList(
        await _cipher.decrypt(
          SecretBox.fromConcatenation(data, nonceLength: 12, macLength: 16),
          secretKey: await _key(write: false),
          aad: [..._aad(ref), ...'/thumb160q75'.codeUnits],
        ),
      );
    } on Exception {
      return null;
    }
  }

  Future<void> writeThumbnail(ProductPhotoRef ref, Uint8List thumbnail) async {
    if (thumbnail.isEmpty || thumbnail.length > _thumbnailBytes) return;
    final target = File('${_file(ref).path}.thumb');
    final stage = File('${target.path}.pending');
    try {
      if (!await _file(ref).exists()) return;
      final box = await _cipher.encrypt(
        thumbnail,
        secretKey: await _key(write: false),
        aad: [..._aad(ref), ...'/thumb160q75'.codeUnits],
      );
      await stage.writeAsBytes(box.concatenation());
      await stage.rename(target.path);
    } on Exception {
      // Rebuilding a derivative is opportunistic.
    } finally {
      try {
        if (await stage.exists()) await stage.delete();
      } on FileSystemException {
        // Reconciliation can remove a stale stage later.
      }
    }
  }

  /// Restore can defer directory fsync until the entire payload is verified.
  /// The caller must sync the batch before the database points to new files.
  Future<void> publish(
    ProductPhotoRef ref,
    Uint8List jpeg, {
    bool deferDirectorySync = false,
  }) async {
    ref.validate(jpeg, checkDimensions: true);
    await root.create(recursive: true);
    final target = _file(ref);
    if (await target.exists()) {
      try {
        await read(ref);
        return;
      } on Exception {
        // A valid incoming copy can repair a damaged same-version file.
      }
    }
    final stage = File('${target.path}.pending');
    try {
      final box = await _cipher.encrypt(
        jpeg,
        secretKey: await _key(write: true),
        aad: _aad(ref),
      );
      await stage.writeAsBytes(box.concatenation(), flush: true);
      await stage.rename(target.path);
      if (!deferDirectorySync) await syncPublished();
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  }

  Future<void> syncPublished() async {
    if (!await root.exists()) return;
    await platform.channelCall('syncDirectory', {'path': root.path});
    await platform.channelCall('syncDirectory', {'path': p.dirname(root.path)});
  }

  /// The caller holds the same work lease as backup, restore and photo writes.
  Future<void> reconcile(
    Future<bool> Function(String asset, String hash) referenced,
  ) async {
    if (!await root.exists()) return;
    await for (final entry in root.list(followLinks: false)) {
      if (entry is! File) continue;
      final name = p.basename(entry.path);
      final suffix = [
        '.photo.thumb.pending',
        '.photo.thumb',
        '.photo.pending',
        '.photo',
      ].where(name.endsWith).firstOrNull;
      if (suffix == null) continue;
      final pending = suffix.endsWith('.pending');
      final identity = name.substring(0, name.length - suffix.length);
      if (!_assetName.hasMatch(identity)) continue;
      if (pending ||
          !await referenced(
            identity.substring(0, 32),
            identity.substring(33),
          )) {
        await entry.delete();
      }
    }
  }
}
