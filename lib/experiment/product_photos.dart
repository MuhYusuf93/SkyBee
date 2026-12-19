import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as image;
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

export 'photo_experiment_flag.dart';

const maxPhotoInputBytes = 10 * 1024 * 1024;
const maxPhotoPixels = 12000000;
const _maxEncodedBytes = 2 * 1024 * 1024;
final _assetName = RegExp(r'^[a-f0-9]{32}$');

typedef PhotoPair = ({Uint8List master, Uint8List thumb});
typedef PhotoRead = ({ui.Image? image, int elapsedUs});

/// Reject large dimensions before decoding pixels. JPEG encoding starts from a
/// new image and strips input metadata, including location and EXIF.
PhotoPair encodePhoto(Uint8List bytes, {int edge = 800, int quality = 79}) {
  final upright = _decodePhoto(bytes);
  return (
    master: _photoJpeg(upright, edge, quality),
    thumb: _photoJpeg(upright, 160, 75),
  );
}

image.Image _decodePhoto(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > maxPhotoInputBytes) {
    throw const FormatException('photoSize');
  }
  final decoder = image.findDecoderForData(bytes);
  if (decoder is! image.JpegDecoder && decoder is! image.PngDecoder) {
    throw const FormatException('photoFormat');
  }
  final info = decoder!.startDecode(bytes);
  if (info == null ||
      info.width < 1 ||
      info.height < 1 ||
      info.width * info.height > maxPhotoPixels ||
      info.numFrames != 1) {
    throw const FormatException('photoDimensions');
  }
  final frame = decoder.decodeFrame(0);
  if (frame == null) throw const FormatException('photoFormat');
  return image.bakeOrientation(frame);
}

Uint8List _photoJpeg(image.Image upright, int limit, int quality) {
  final horizontal = upright.width >= upright.height;
  final resized = upright.width <= limit && upright.height <= limit
      ? upright
      : image.copyResize(
          upright,
          width: horizontal ? limit : null,
          height: horizontal ? null : limit,
          interpolation: image.Interpolation.average,
        );
  final flattened = image.compositeImage(
    image.Image(width: resized.width, height: resized.height)
      ..clear(image.ColorRgb8(255, 255, 255)),
    resized,
  );
  return image.encodeJpg(flattened, quality: quality);
}

/// The sidecar belongs to one synthetic store directory and exactly one
/// product identity per pointer. Units reuse the parent's identity. Immutable
/// JPEG files are written before an atomic pointer rename on the same volume.
final class ProductPhotos extends ChangeNotifier {
  ProductPhotos(this.root, {this.enabledInitially = false, this.parallel = 1})
    : _enabled = enabledInitially;
  final bool enabledInitially;
  final Directory root;
  final int parallel;
  Future<void> _writeTail = Future.value();

  Future<void> _write(Future<void> Function() action) {
    final operation = _writeTail.then((_) => action());
    _writeTail = operation.then<void>((_) {}, onError: (Object _) {});
    return operation;
  }

  final _waiting =
      Queue<
        ({String key, bool Function() current, Completer<PhotoRead> result})
      >();
  final _bytes = <String, Uint8List>{};
  int _bytesUsed = 0, _active = 0, _revision = 0;
  int requests = 0, cacheHits = 0, skipped = 0, maxQueued = 0;
  bool _enabled;
  bool _textOnlySearch = false;
  Duration readDelay = Duration.zero;
  bool get enabled => _enabled;
  bool get textOnlySearch => _textOnlySearch;
  int get revision => _revision;
  int get cacheBytes => _bytesUsed;

  Future<void> persistEnabled(bool value, bool Function() current) =>
      _write(() async {
        await root.create(recursive: true);
        final pending = File(path.join(root.path, 'enabled.pending'));
        try {
          await pending.writeAsString(value ? '1' : '0', flush: true);
          if (!current()) return;
          await pending.rename(path.join(root.path, 'enabled'));
          setEnabled(value);
        } finally {
          if (await pending.exists()) await pending.delete();
        }
      });

  Future<void> loadEnabled() async {
    final file = File(path.join(root.path, 'enabled'));
    if (await file.exists() && await file.length() == 1) {
      setEnabled(await file.readAsString() == '1');
    }
  }

  void setEnabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    invalidate();
  }

  /// Fixture comparison of search without slots while other surfaces stay on.
  void setTextOnlySearch(bool value) {
    if (value == _textOnlySearch) return;
    _textOnlySearch = value;
    invalidate();
  }

  void invalidate() {
    _revision++;
    _bytes.clear();
    _bytesUsed = 0;
    notifyListeners();
  }

  Directory _product(String id) => Directory(
    path.join(root.path, sha256.convert(utf8.encode(id)).toString()),
  );

  Future<PhotoPair> process(Uint8List bytes) =>
      Isolate.run(() => encodePhoto(bytes));

  /// The restore probe already has the validated master bytes. Decode them
  /// once to produce a new thumbnail without re-encoding the full master.
  Future<Uint8List> restoredThumbnail(Uint8List master) =>
      Isolate.run(() => _photoJpeg(_decodePhoto(master), 160, 75));

  Future<void> replace(
    String id,
    PhotoPair pair, {
    bool Function()? authorized,
  }) => _write(() async {
    final dir = _product(id);
    await dir.create(recursive: true);
    final name = const Uuid().v4().replaceAll('-', '');
    final master = File(path.join(dir.path, '$name-master.jpg'));
    final thumb = File(path.join(dir.path, '$name-thumb.jpg'));
    final staged = File(path.join(dir.path, '$name.pending'));
    try {
      for (final (file, bytes) in [
        (master, pair.master),
        (thumb, pair.thumb),
      ]) {
        if (bytes.isEmpty ||
            bytes.length > _maxEncodedBytes ||
            image.JpegDecoder().startDecode(bytes) == null) {
          throw const FormatException('photoFormat');
        }
        await file.writeAsBytes(bytes, flush: true);
      }
      await staged.writeAsString(name, flush: true);
      if (authorized?.call() == false) throw StateError('photoSessionChanged');
      await staged.rename(path.join(dir.path, 'current'));
    } catch (_) {
      for (final file in [staged, thumb, master]) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }
    invalidate();
    await _collect(dir, name);
  });

  Future<void> remove(String id, {bool Function()? authorized}) => _write(
    () async {
      if (authorized?.call() == false) throw StateError('photoSessionChanged');
      final dir = _product(id);
      if (!await dir.exists()) return;
      final current = File(path.join(dir.path, 'current'));
      if (await current.exists()) await current.delete();
      invalidate();
      await _collect(dir, null);
    },
  );

  Future<void> recover(String id) => _write(() async {
    final dir = _product(id);
    if (await dir.exists()) await _collect(dir, await _pointer(dir));
  });

  Future<void> _collect(Directory dir, String? keep) async {
    final owned = RegExp(
      r'^([a-f0-9]{32})(?:-(?:master|thumb)\.jpg|\.pending)$',
    );
    await for (final file in dir.list(followLinks: false)) {
      if (file is! File) continue;
      final match = owned.firstMatch(path.basename(file.path));
      if (match != null && match.group(1) != keep) await file.delete();
    }
  }

  Future<String?> _pointer(Directory dir) async {
    final file = File(path.join(dir.path, 'current'));
    if (!await file.exists() || await file.length() != 32) return null;
    final name = await file.readAsString();
    return _assetName.hasMatch(name) ? name : null;
  }

  Future<Uint8List?> bytes(String id, {bool master = false}) async {
    final dir = _product(id);
    final name = await _pointer(dir);
    return name == null ? null : _readVersion(dir, name, master);
  }

  /// For inclusion, a missing current pointer means no photo. A recorded
  /// generation with missing or invalid data must fail instead of omitting it.
  Future<Uint8List?> masterForBackup(String id) async {
    final dir = _product(id);
    final name = await _pointer(dir);
    if (name == null) {
      if (await File(path.join(dir.path, 'current')).exists()) {
        throw const FormatException('photoBundleInvalidReference');
      }
      return null;
    }
    final data = await _readVersion(dir, name, true);
    if (data == null || image.JpegDecoder().startDecode(data) == null) {
      throw const FormatException('photoBundleMissingMaster');
    }
    return data;
  }

  Future<Uint8List?> _readVersion(
    Directory dir,
    String name,
    bool master,
  ) async {
    final file = File(
      path.join(dir.path, '$name-${master ? 'master' : 'thumb'}.jpg'),
    );
    if (!await file.exists() || await file.length() > _maxEncodedBytes) {
      return null;
    }
    return file.readAsBytes();
  }

  /// One or two engine decodes at a time, with a bounded waiting list and
  /// encoded-byte cache. Callers retain their own decoded image only on screen.
  Future<PhotoRead> thumbnail(String id, bool Function() current) {
    if (!_enabled || _waiting.length >= 24) {
      if (_enabled) skipped++;
      return Future.value((image: null, elapsedUs: 0));
    }
    requests++;
    final result = Completer<PhotoRead>();
    _waiting.addLast((key: id, current: current, result: result));
    if (_waiting.length > maxQueued) maxQueued = _waiting.length;
    _schedule();
    return result.future;
  }

  void _schedule() {
    while (_waiting.isNotEmpty && _active < parallel) {
      final job = _waiting.removeFirst();
      if (!job.current() || !_enabled) {
        job.result.complete((image: null, elapsedUs: 0));
        continue;
      }
      _active++;
      unawaited(
        _read(job.key, job.current).then(job.result.complete).whenComplete(() {
          _active--;
          _schedule();
        }),
      );
    }
  }

  Future<PhotoRead> _read(String id, bool Function() current) async {
    final watch = Stopwatch()..start();
    final epoch = _revision;
    ui.Codec? codec;
    try {
      if (readDelay != Duration.zero) await Future<void>.delayed(readDelay);
      if (!current() || epoch != _revision) {
        return (image: null, elapsedUs: watch.elapsedMicroseconds);
      }
      final cached = _bytes.remove(id);
      final data = cached ?? await bytes(id);
      if (data == null || !current() || epoch != _revision) {
        return (image: null, elapsedUs: watch.elapsedMicroseconds);
      }
      if (cached != null) {
        cacheHits++;
      } else if (!_bytes.containsKey(id)) {
        _bytesUsed += data.length;
      }
      _bytes[id] = data;
      while (_bytesUsed > 2 * 1024 * 1024) {
        _bytesUsed -= _bytes.remove(_bytes.keys.first)!.length;
      }
      codec = await ui.instantiateImageCodec(
        data,
        targetWidth: 160,
        allowUpscaling: false,
      );
      final result = (await codec.getNextFrame()).image;
      if (current() && epoch == _revision) {
        return (image: result, elapsedUs: watch.elapsedMicroseconds);
      }
      result.dispose();
    } on Exception {
      // A disappeared or unreadable attachment has an ordinary placeholder.
    } finally {
      codec?.dispose();
    }
    return (image: null, elapsedUs: watch.elapsedMicroseconds);
  }
}
