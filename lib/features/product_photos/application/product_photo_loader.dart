import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../data/repositories/search_device.dart'
    if (dart.library.io) '../../../data/repositories/search_device_native.dart';
import 'photo_encoding.dart';
import 'product_photo_files.dart';
import 'product_photo_service.dart';

typedef _Key = (String, bool);
typedef PhotoLoad = ({PhotoImage? image, bool retry});
const _retry = (image: null, retry: true);
const _unavailable = (image: null, retry: false);

final class PhotoImage {
  PhotoImage(this.image, this._release);
  final ui.Image image;
  final VoidCallback _release;

  void dispose() {
    image.dispose();
    _release();
  }
}

final class _Request {
  final watchers = <bool Function()>[];
  final result = Completer<bool>();
  bool invalidated = false;
  bool get wanted => !invalidated && watchers.any((current) => current());
}

/// One I/O/decode worker and a short, deduplicated visible queue. Encoded
/// photos are transient and each master is capped by the asset contract.
final class ProductPhotoLoader with WidgetsBindingObserver {
  ProductPhotoLoader(this.photos) {
    _changes = photos.changes.listen(_invalidate);
    photos.enabled.addListener(_enabledChanged);
  }

  final ProductPhotoService photos;
  late final StreamSubscription<String> _changes;
  final pressure = ValueNotifier(0);
  final _waiting = <_Key, _Request>{};
  final _cache = <_Key, ui.Image?>{};
  _Key? _runningKey;
  _Request? _running;
  int _cacheBytes = 0, _visibleBytes = 0, _checkout = 0;
  bool _observing = false, _disposed = false, _background = false;
  DateTime _resumeAt = DateTime(0);
  static const decodedCacheBudget = 3 * 1024 * 1024;
  static const visibleBudget = 6 * 1024 * 1024;
  final prefetch = constrainedSearchDevice ? 0.0 : 44.0;
  int get _queueLimit => constrainedSearchDevice ? 12 : 18;

  void observe() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addObserver(this);
  }

  static const _fixture = bool.fromEnvironment('KASIR_INTEGRATION_TEST');
  int _fixtureReads = 0, _fixtureDecodes = 0;
  int _fixturePeakQueue = 0, _fixturePeakCache = 0, _fixturePeakVisible = 0;

  /// Synthetic measurements record allocations and queries without product IDs.
  Map<String, int> fixtureUsage() {
    if (!_fixture) throw StateError('Isolated photo benchmark required');
    return {
      'referenceReads': _fixtureReads,
      'decodes': _fixtureDecodes,
      'peakQueued': _fixturePeakQueue,
      'queueLimit': _queueLimit,
      'peakCachedBytes': _fixturePeakCache,
      'peakVisibleBytes': _fixturePeakVisible,
    };
  }

  Duration _fixtureDelay = Duration.zero;
  bool _fixtureTextSearch = false;
  bool get fixtureTextSearch => _fixture && _fixtureTextSearch;

  void configureFixture({
    bool textSearch = false,
    Duration delay = Duration.zero,
  }) {
    if (!_fixture) throw StateError('Isolated photo benchmark required');
    _fixtureTextSearch = textSearch;
    _fixtureDelay = delay;
    _flush();
  }

  bool get _available =>
      !_disposed &&
      photos.enabled.value &&
      !_background &&
      _checkout == 0 &&
      DateTime.now().isAfter(_resumeAt);

  void checkoutActivity(bool busy) {
    _checkout += busy ? 1 : -1;
    if (_checkout == 0 && !_disposed) _pump();
  }

  Future<PhotoLoad> load(
    String product,
    bool detail,
    bool Function() current,
  ) async {
    if (!current() || !_available) return _retry;
    final key = (product, detail);
    if (!_cache.containsKey(key)) {
      final queued = _runningKey == key && _running?.invalidated == false
          ? _running
          : _waiting[key];
      if (queued == null && _waiting.length >= _queueLimit) return _retry;
      final request = queued ?? (_waiting[key] = _Request());
      if (_fixture && _waiting.length > _fixturePeakQueue) {
        _fixturePeakQueue = _waiting.length;
      }
      request.watchers.add(current);
      _pump();
      if (!await request.result.future ||
          !current() ||
          !_available ||
          !_cache.containsKey(key)) {
        return _retry;
      }
    }
    final image = _cache.remove(key);
    _cache[key] = image;
    if (image == null) return _unavailable;
    final cost = _size(image);
    if (_visibleBytes + cost > visibleBudget) return _retry;
    _visibleBytes += cost;
    if (_fixture && _visibleBytes > _fixturePeakVisible) {
      _fixturePeakVisible = _visibleBytes;
    }
    return (
      image: PhotoImage(image.clone(), () => _visibleBytes -= cost),
      retry: false,
    );
  }

  void _pump() {
    if (_running != null || !_available || _waiting.isEmpty) return;
    // Most recently encountered visible rows get the first turn after scrolling.
    final key = _waiting.keys.last;
    final job = _waiting.remove(key)!;
    _runningKey = key;
    _running = job;
    unawaited(
      _run(key, job).whenComplete(() {
        _running = null;
        _runningKey = null;
        _pump();
      }),
    );
  }

  Future<void> _run(_Key key, _Request job) async {
    final epoch = pressure.value;
    final generation = photos.database.generation;
    bool current() =>
        identical(_running, job) &&
        _available &&
        job.wanted &&
        epoch == pressure.value &&
        generation == photos.database.generation;
    var done = false;
    ui.Image? decoded;
    try {
      if (!current()) return;
      final rows = await photos.database.tryIdle((db) {
        if (_fixture) _fixtureReads++;
        return db.query(
          productPhotoTable,
          where: 'product_id=?',
          whereArgs: [key.$1],
          limit: 1,
        );
      });
      if (rows == null || !current()) return;
      if (rows.isNotEmpty) {
        if (_fixture && _fixtureDelay != Duration.zero) {
          await Future<void>.delayed(_fixtureDelay);
          if (!current()) return;
        }
        final ref = ProductPhotoRef.fromRow(rows.single);
        Uint8List? payload = key.$2
            ? null
            : await photos.files.readThumbnail(ref);
        if (!current()) return;
        if (payload == null) {
          final bytes = await photos.files.read(ref);
          if (!current()) return;
          payload = key.$2 ? bytes : await prepareProductThumbnail(bytes);
          if (!key.$2 && current()) {
            await photos.files.writeThumbnail(ref, payload);
          }
        }
        if (!current()) return;
        final limit = key.$2 ? 360 : 160;
        final scale = ref.width >= ref.height ? ref.width : ref.height;
        final codec = await ui.instantiateImageCodec(
          payload,
          targetWidth: (ref.width * limit / scale).round().clamp(1, limit),
          targetHeight: (ref.height * limit / scale).round().clamp(1, limit),
          allowUpscaling: false,
        );
        try {
          if (!current()) return;
          decoded = (await codec.getNextFrame()).image;
          if (_fixture) _fixtureDecodes++;
        } finally {
          codec.dispose();
        }
      }
      done = current();
    } on Exception {
      // Missing/corrupted images produce the same stable placeholder.
      done = current();
    } on StateError {
      done = false;
    } finally {
      if (done) {
        _drop(key);
        _cache[key] = decoded;
        _cacheBytes += _size(decoded);
        while (_cacheBytes > decodedCacheBudget || _cache.length > 160) {
          _drop(_cache.keys.first);
        }
        if (_fixture && _cacheBytes > _fixturePeakCache) {
          _fixturePeakCache = _cacheBytes;
        }
      } else {
        decoded?.dispose();
      }
      if (!job.result.isCompleted) job.result.complete(done);
    }
  }

  int _size(ui.Image? image) =>
      image == null ? 0 : image.width * image.height * 4;

  void _drop(_Key key) {
    final image = _cache.remove(key);
    _cacheBytes -= _size(image);
    image?.dispose();
  }

  void _invalidate(String product) {
    for (final detail in [false, true]) {
      final key = (product, detail);
      _drop(key);
      _waiting.remove(key)?.result.complete(false);
      if (_runningKey == key) _running?.invalidated = true;
    }
  }

  void _flush() {
    for (final key in _cache.keys.toList()) {
      _drop(key);
    }
    for (final job in _waiting.values) {
      job.result.complete(false);
    }
    _waiting.clear();
    _running?.invalidated = true;
    if (!_disposed) pressure.value++;
  }

  void _enabledChanged() {
    if (!photos.enabled.value) _flush();
  }

  @override
  void didHaveMemoryPressure() {
    _resumeAt = DateTime.now().add(const Duration(seconds: 2));
    _flush();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _background = state != AppLifecycleState.resumed;
    if (_background) _flush();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    unawaited(_changes.cancel());
    photos.enabled.removeListener(_enabledChanged);
    _flush();
    pressure.dispose();
  }
}
