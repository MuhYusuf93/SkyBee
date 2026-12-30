import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/time/store_clock.dart';
import '../application/appearance_store.dart';
import '../domain/appearance_preferences.dart';

/// Owns only device appearance. A single disposable timer rechecks time while
/// visible; routes, baskets, authorization and pairing keep their own state.
final class AppearanceController extends ChangeNotifier {
  AppearanceController(this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now {
    StoreClock(); // Initialize the same IANA data as the store calendar.
  }
  final AppearanceStore store;
  final DateTime Function() _now;
  AppearancePreferences preferences = const AppearancePreferences();
  bool busy = false, loaded = false, _disposed = false;
  bool _active = true;
  bool _canPersist = false;
  String? error;
  Timer? _timer;
  Future<void> _queue = Future.value();
  Future<void>? _load;
  String? _storeZone;
  ThemeMode get mode => modeFor(preferences);

  /// Use the same store clock for the live application and the draft preview.
  ThemeMode modeFor(AppearancePreferences value) => switch (value.theme) {
    AppearanceTheme.light => ThemeMode.light,
    AppearanceTheme.dark => ThemeMode.dark,
    AppearanceTheme.system => ThemeMode.system,
    AppearanceTheme.scheduled =>
      value.lightAt(_now()) ? ThemeMode.light : ThemeMode.dark,
  };
  ThemeMode? _lastMode;
  int get timerCount => _timer == null ? 0 : 1;
  Future<void> load() => _load ??= () async {
    try {
      final saved = await store.read();
      _canPersist = true;
      if (saved != null) {
        preferences = saved.copyWith(zone: _storeZone ?? saved.zone);
      }
    } catch (_) {
      error = 'operationFailed';
    }
    if (_disposed) return;
    loaded = true;
    if (_storeZone != null && _canPersist) _persistZone();
    _reschedule();
    notifyListeners();
  }();
  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    _lastMode = mode;
    if (preferences.theme == AppearanceTheme.scheduled &&
        !_disposed &&
        _active) {
      _timer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => refreshClock(),
      );
    }
  }

  void refreshClock() {
    if (_disposed) return;
    final next = mode;
    if (next != _lastMode) {
      _lastMode = next;
      notifyListeners();
    }
  }

  void setActive(bool active) {
    if (_disposed || active == _active) return;
    _active = active;
    _reschedule();
    if (active) notifyListeners();
  }

  Future<void> save(AppearancePreferences next) {
    next.validate();
    // Serial writes publish only committed snapshots; a zone refresh cannot
    // race an in-flight font choice and revert the user's newer preference.
    final action = _queue.then((_) async {
      if (_disposed) return;
      busy = true;
      error = null;
      notifyListeners();
      try {
        final committed = next.copyWith(zone: _storeZone ?? next.zone);
        await store.write(committed);
        _canPersist = true;
        if (!_disposed) {
          preferences = committed.copyWith(zone: _storeZone ?? committed.zone);
          _reschedule();
        }
      } catch (_) {
        if (!_disposed) error = 'appearanceSaveFailed';
        rethrow;
      } finally {
        if (!_disposed) {
          busy = false;
          notifyListeners();
        }
      }
    });
    _queue = action.catchError((Object _) {});
    return action;
  }

  void setStoreZone(String zone) {
    if (_disposed) return;
    final next = preferences.copyWith(zone: zone);
    next.validate();
    _storeZone = zone;
    if (zone == preferences.zone) return;
    preferences = next;
    _reschedule();
    notifyListeners();
    // Zone is cached presentation metadata, not a modification to shop config.
    // Failure leaves the live authoritative zone usable and is visible in UI.
    if (loaded && _canPersist) _persistZone();
  }

  void _persistZone() {
    _queue = _queue.then((_) async {
      if (_disposed) return;
      try {
        await store.write(preferences.copyWith(zone: _storeZone));
      } catch (_) {
        if (!_disposed) {
          error = 'appearanceSaveFailed';
          notifyListeners();
        }
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

/// Preserve nonlinear system accessibility scaling, then apply the user's
/// device preference. The system scale is never forced to 1 or clamped.
final class AppearanceTextScaler extends TextScaler {
  const AppearanceTextScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;
  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;
  @override
  double get textScaleFactor => scale(14) / 14;
  @override
  bool operator ==(Object other) =>
      other is AppearanceTextScaler &&
      other.system == system &&
      other.factor == factor;
  @override
  int get hashCode => Object.hash(system, factor);
}
