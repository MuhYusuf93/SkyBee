import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_platform/kasir_platform.dart';

import 'product_photos.dart';

const _header = 'SKYBEE-EXPERIMENT-PHOTOS/1';
const _limit = 100 * 1024 * 1024;
const _fileLimit = 2 * 1024 * 1024;

Future<String> _archiveHash(File archive) async =>
    (await sha256.bind(archive.openRead()).first).toString();

Uint8List _u32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

/// A fixture-only candidate: the existing archive remains byte-for-byte
/// readable by ordinary SkyBee. An authenticated sidecar references that exact
/// archive digest and stores only masters. Paths are never taken from bytes.
Future<int> createPhotoCompanion({
  required File archive,
  required File staging,
  required File output,
  required ProductPhotos photos,
  required List<String> ids,
  required String key,
}) async {
  final startRevision = photos.revision;
  final data = await staging.open(mode: FileMode.write);
  var written = 0;
  Future<void> block(List<int> bytes) async {
    written += bytes.length + 4;
    if (written > _limit) throw const FormatException('photoBundleLimit');
    await data.writeFrom(_u32(bytes.length));
    await data.writeFrom(bytes);
  }

  try {
    await block(utf8.encode('$_header\n${await _archiveHash(archive)}'));
    var count = 0;
    for (final id in ids.toSet()) {
      final bytes = await photos.bytes(id, master: true);
      if (bytes == null) continue;
      await block(
        utf8.encode(
          jsonEncode({'id': id, 'digest': sha256.convert(bytes).toString()}),
        ),
      );
      await block(bytes);
      count++;
    }
    if (photos.revision != startRevision) {
      throw StateError('photoSnapshotChanged');
    }
    await block(const []);
    await data.flush();
    await data.close();
    await const KasirPlatform().cryptFile(
      input: staging.path,
      output: output.path,
      key: key,
      decrypt: false,
    );
    return count;
  } finally {
    try {
      await data.close();
    } on FileSystemException {
      // The staging descriptor was already closed after the snapshot.
    }
    if (await staging.exists()) await staging.delete();
  }
}

/// Validate every record before exposing the destination to a fixture reader.
/// The receiver is always an empty synthetic directory.
Future<int> inspectPhotoCompanion({
  required File archive,
  required File input,
  required File staging,
  required ProductPhotos restored,
  required String key,
}) async {
  if (await input.length() > _limit + 150000 || await restored.root.exists()) {
    throw const FormatException('photoBundleLimit');
  }
  await const KasirPlatform().cryptFile(
    input: input.path,
    output: staging.path,
    key: key,
    decrypt: true,
  );
  final reader = await staging.open();
  var valid = false;
  Future<Uint8List> block(int limit) async {
    final length = await reader.read(4);
    if (length.length != 4) throw const FormatException('photoBundleTruncated');
    final size = ByteData.sublistView(length).getUint32(0);
    if (size > limit) throw const FormatException('photoBundleLimit');
    final bytes = await reader.read(size);
    if (bytes.length != size) {
      throw const FormatException('photoBundleTruncated');
    }
    return bytes;
  }

  try {
    if (utf8.decode(await block(175)) !=
        '$_header\n${await _archiveHash(archive)}') {
      throw const FormatException('photoBundleArchiveMismatch');
    }
    final ids = <String>{};
    for (
      var meta = await block(256);
      meta.isNotEmpty;
      meta = await block(256)
    ) {
      final map = jsonDecode(utf8.decode(meta)) as Map<String, dynamic>;
      final id = map['id'] as String;
      final payload = await block(_fileLimit);
      final decoder = image.JpegDecoder();
      final info = decoder.startDecode(payload);
      if (!RegExp(r'^[a-zA-Z0-9-]{1,64}$').hasMatch(id) ||
          !ids.add(id) ||
          ids.length > 10002 ||
          sha256.convert(payload).toString() != map['digest'] ||
          info == null ||
          info.width > 960 ||
          info.height > 960) {
        throw const FormatException('photoBundleAssetInvalid');
      }
      final thumb = await restored.restoredThumbnail(payload);
      await restored.replace(id, (master: payload, thumb: thumb));
    }
    if (await reader.readByte() != -1) {
      throw const FormatException('photoBundleTrailingData');
    }
    valid = true;
    return ids.length;
  } finally {
    await reader.close();
    await staging.delete();
    if (!valid && await restored.root.exists()) {
      await restored.root.delete(recursive: true);
    }
  }
}
