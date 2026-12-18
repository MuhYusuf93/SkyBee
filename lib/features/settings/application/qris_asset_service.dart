import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as raster;
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/platform/browser_tools.dart';
import '../../../data/database/database_coordinator.dart';
import '../../cashier/application/cashier_store.dart';
import '../../management/application/management_service.dart';

/// Only the immutable normalized image is persisted inside SQLCipher. Pixels
/// are preserved at full size including all margins around the user's code.
final class QrisImageAsset {
  QrisImageAsset._(Uint8List bytes, this.width, this.height)
    : bytes = bytes.asUnmodifiableView(),
      hash = sha256.convert(bytes).toString();
  final Uint8List bytes;
  final int width, height;
  final String hash;
}

final class QrisAssetService {
  const QrisAssetService(this.database, this.access, this.store, this.platform);
  final DatabaseCoordinator database;
  final ManagementService access;
  final CashierStore store;
  final KasirPlatform platform;
  static const _maxBytes = 4194304;
  static const _invalid = AppError('m54QrisImageInvalid');

  Future<QrisImageAsset?> choose() async {
    if (kIsWeb) {
      // Invoke the chooser before awaiting the database so the browser keeps
      // the activation from the owner's click. No bytes are published until
      // both the current grant and the decoded image have been validated.
      access.requireAccess();
      try {
        final bytes = await pickBrowserFile(
          'image/png,image/jpeg,image/webp',
          _maxBytes,
        );
        await access.authorizeCurrent();
        return bytes == null ? null : await normalize(bytes);
      } on FormatException {
        throw _invalid;
      }
    }
    await access.authorizeCurrent();
    final selected = File(
      path.join(
        path.dirname(database.databasePath),
        'm54_qris_${const Uuid().v4()}.input',
      ),
    );
    try {
      final result = await access.systemInteraction(
        () => platform.callNullable<String>('pickImport', {
          'path': selected.path,
          'mime': 'image/*',
          'maxBytes': _maxBytes,
        }),
      );
      if (result == null) return null;
      if (result != selected.path ||
          !await selected.exists() ||
          await selected.length() > _maxBytes) {
        throw _invalid;
      }
      final asset = await normalize(await selected.readAsBytes());
      await access.authorizeCurrent();
      return asset;
    } finally {
      if (await selected.exists()) await selected.delete();
    }
  }

  static Future<QrisImageAsset> normalize(Uint8List input) async {
    if (input.isEmpty || input.length > _maxBytes) throw _invalid;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? image;
    try {
      if (kIsWeb) {
        // CanvasKit's encoded descriptor exposes no dimensions on web.
        // Bound all supported formats before asking it to allocate pixels.
        final decoders = [
          raster.PngDecoder(),
          raster.JpegDecoder(),
          raster.WebPDecoder(),
        ];
        final header = decoders
            .where((decoder) => decoder.isValidFile(input))
            .firstOrNull
            ?.startDecode(input);
        if (header == null) throw _invalid;
        _validateDimensions(header.width, header.height);
        codec = await ui.instantiateImageCodec(input);
      } else {
        buffer = await ui.ImmutableBuffer.fromUint8List(input);
        descriptor = await ui.ImageDescriptor.encoded(buffer);
        _validateDimensions(descriptor.width, descriptor.height);
        codec = await descriptor.instantiateCodec();
      }
      if (codec.frameCount != 1) throw _invalid;
      image = (await codec.getNextFrame()).image;
      _validateDimensions(image.width, image.height);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null || png.lengthInBytes > _maxBytes) throw _invalid;
      return QrisImageAsset._(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        image.width,
        image.height,
      );
    } catch (_) {
      throw _invalid;
    } finally {
      image?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }

  static void _validateDimensions(int width, int height) {
    if (width < 64 ||
        height < 64 ||
        width > 4096 ||
        height > 4096 ||
        width * height > _maxBytes) {
      throw _invalid;
    }
  }

  Future<void> save(
    QrisImageAsset? value, {
    required String? expectedHash,
    String methodId = 'qris',
    int? expectedGeneration,
  }) => database.transaction((dbTxn) async {
    await access.authorize(dbTxn);
    if (database.schemaVersion < 43) throw _invalid;
    final custom = methodId != 'qris';
    if (expectedGeneration != null &&
        database.generation != expectedGeneration) {
      throw _invalid;
    }
    if (custom &&
        (database.schemaVersion < 70 ||
            (await dbTxn.query(
              'payment_methods',
              where: "id=? AND kind='qris'",
              whereArgs: [methodId],
              limit: 1,
            )).isEmpty)) {
      throw _invalid;
    }
    final table = custom ? 'payment_qris_assets' : 'store_qris_asset';
    final condition = custom ? 'method_id=?' : 'id=1';
    final args = custom ? [methodId] : null;
    final current = (await dbTxn.query(
      table,
      columns: ['hash'],
      where: condition,
      whereArgs: args,
    )).firstOrNull?['hash'];
    if (current != expectedHash) {
      throw const AppError('m54QrisImageChanged');
    }
    if (value == null) {
      await dbTxn.delete(table, where: condition, whereArgs: args);
    } else {
      await dbTxn.insert(table, {
        if (custom) 'method_id': methodId else 'id': 1,
        'bytes': value.bytes,
        'hash': value.hash,
        'width': value.width,
        'height': value.height,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await access.audit(
      dbTxn,
      value == null ? 'qris_image_removed' : 'qris_image_saved',
      entityId: methodId,
    );
    await access.authorize(dbTxn);
  });

  Future<QrisImageAsset?> ownerImage({String methodId = 'qris'}) =>
      database.read((db) async {
        await access.authorize(db);
        final image = await _imageOn(db, methodId);
        await access.authorize(db);
        return image;
      });

  Future<Uint8List?> checkoutImage({String methodId = 'qris'}) =>
      store.read(database, (db) async => (await _imageOn(db, methodId))?.bytes);

  Future<QrisImageAsset?> _imageOn(DatabaseExecutor db, String methodId) async {
    final custom = methodId != 'qris';
    if (database.schemaVersion < (custom ? 70 : 43)) return null;
    final row = (await db.query(
      custom ? 'payment_qris_assets' : 'store_qris_asset',
      columns: ['bytes', 'width', 'height'],
      where: custom ? 'method_id=?' : 'id=1',
      whereArgs: custom ? [methodId] : null,
    )).firstOrNull;
    return row == null
        ? null
        : QrisImageAsset._(
            row['bytes'] as Uint8List,
            row['width'] as int,
            row['height'] as int,
          );
  }

  static Future<void> validate(DatabaseExecutor db) async {
    const invalid = FormatException('backupQrisImageInvalid');
    if ((await db.rawQuery('''SELECT 1 FROM store_qris_asset WHERE id<>1 OR
      typeof(bytes)<>'blob' OR length(bytes) NOT BETWEEN 1 AND 4194304 OR
      typeof(width)<>'integer' OR typeof(height)<>'integer' OR width NOT BETWEEN 64 AND 4096 OR
      height NOT BETWEEN 64 AND 4096 OR width*height>4194304 OR
      typeof(hash)<>'text' OR length(hash)<>64 LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
    final schema =
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    if (schema >= 70) {
      if ((await db.rawQuery("""
        SELECT 1 FROM payment_qris_assets a LEFT JOIN payment_methods m ON m.id=a.method_id
        WHERE a.method_id='qris' OR m.kind IS NOT 'qris' OR typeof(a.bytes)<>'blob'
          OR length(a.bytes) NOT BETWEEN 1 AND 4194304 OR length(a.hash)<>64 LIMIT 1
      """)).isNotEmpty) {
        throw invalid;
      }
      var cursor = '';
      while (true) {
        final asset = (await db.query(
          'payment_qris_assets',
          where: 'method_id>?',
          whereArgs: [cursor],
          orderBy: 'method_id',
          limit: 1,
        )).firstOrNull;
        if (asset == null) break;
        await _validateRow(asset, invalid);
        cursor = asset['method_id'] as String;
      }
    }
    final rows = await db.query('store_qris_asset', limit: 2);
    if (rows.isEmpty) return;
    if (rows.length != 1) throw invalid;
    await _validateRow(rows.single, invalid);
  }

  static Future<void> _validateRow(
    Map<String, Object?> row,
    FormatException invalid,
  ) async {
    final bytes = row['bytes'] as Uint8List;
    if (sha256.convert(bytes).toString() != row['hash']) throw invalid;
    try {
      final asset = await normalize(bytes);
      if (asset.width != row['width'] || asset.height != row['height']) {
        throw invalid;
      }
    } catch (_) {
      throw invalid;
    }
  }
}
