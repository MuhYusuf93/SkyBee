import 'dart:async';

enum SearchProfile { lite, balanced, enhanced }

/// Samples only real operations. The profile captured at input controls the
/// debounce for that interaction; it can never invalidate catalogue cursors.
final class SearchPerformance {
  SearchProfile profile = SearchProfile.balanced;
  int _samples = 0, _fast = 0, _slow = 0, _totalUs = 0, _peakUs = 0;
  int _cooldown = 0, cancelled = 0;

  Duration get debounce => switch (profile) {
    SearchProfile.lite => const Duration(milliseconds: 300),
    SearchProfile.balanced => const Duration(milliseconds: 220),
    SearchProfile.enhanced => const Duration(milliseconds: 150),
  };

  int get typoLimit => switch (profile) {
    SearchProfile.lite => 100,
    SearchProfile.balanced => 240,
    SearchProfile.enhanced => 450,
  };

  int get meanMicroseconds => _samples == 0 ? 0 : _totalUs ~/ _samples;
  int get peakMicroseconds => _peakUs;

  void observe(Duration elapsed) {
    final micros = elapsed.inMicroseconds;
    if (_samples == 64) {
      _samples ~/= 2;
      _totalUs ~/= 2;
    }
    _samples++;
    _totalUs += micros;
    if (micros > _peakUs) _peakUs = micros;
    if (_cooldown > 0) {
      _cooldown--;
      return;
    }
    _fast = micros < 35000 ? _fast + 1 : 0;
    _slow = micros > 150000 ? _slow + 1 : 0;
    if (_slow >= 3) {
      pressure();
    } else if (_fast >= 8 && profile != SearchProfile.enhanced) {
      profile = SearchProfile.values[profile.index + 1];
      _fast = 0;
      _cooldown = 8;
    }
  }

  void pressure() {
    profile = SearchProfile.lite;
    _fast = _slow = 0;
    _cooldown = 12;
  }
}

/// One active read and one waiting read. Discarding a response never pretends
/// to interrupt SQL or transport that has already started.
final class LiveSearchSchedule {
  final performance = SearchPerformance();
  Timer? _timer;
  Future<void> Function()? _waiting;
  int _generation = 0;
  bool _running = false;

  bool get busy => _running || _timer != null || _waiting != null;

  void cancel() {
    if (busy) performance.cancelled++;
    _generation++;
    _timer?.cancel();
    _timer = null;
    _waiting = null;
  }

  void request(
    Future<void> Function(bool Function() isCurrent) read, {
    Duration? debounce,
  }) {
    cancel();
    final generation = _generation;
    _timer = Timer(debounce ?? performance.debounce, () {
      _timer = null;
      _waiting = () async {
        final watch = Stopwatch()..start();
        try {
          await read(() => generation == _generation);
        } finally {
          performance.observe(watch.elapsed);
        }
      };
      unawaited(_drain());
    });
  }

  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    try {
      var work = _waiting;
      while (work != null) {
        _waiting = null;
        await work();
        work = _waiting;
      }
    } finally {
      _running = false;
    }
  }
}
