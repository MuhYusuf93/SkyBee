import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/platform/browser_tools.dart';

enum OperationFeedback { added, rejected, checkout, backupSimple }

/// Device preferences load once and stay out of SQL and transaction paths.
final class OperationalFeedback extends ChangeNotifier {
  OperationalFeedback({
    Future<int?> Function()? read,
    Future<void> Function(int)? write,
    Future<void> Function(OperationFeedback, bool, bool)? play,
  }) : _read = read ?? _readDevice,
       _write = write ?? _writeDevice,
       _play = play ?? _playDevice;

  final Future<int?> Function() _read;
  final Future<void> Function(int) _write;
  final Future<void> Function(OperationFeedback, bool, bool) _play;
  static const _key = 'operational-feedback';
  int _flags = 3;
  Future<void>? _loading;
  String? _lastSale;

  bool get sound => (_flags & 1) != 0;
  bool get vibration => (_flags & 2) != 0;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final saved = await _read();
      if (saved != null && saved >= 0 && saved <= 3) _flags = saved;
    } on Object {
      // Defaults still work on a device without preference storage.
    }
    notifyListeners();
  }

  Future<void> save({bool? sound, bool? vibration}) async {
    await load();
    final flags =
        ((sound ?? this.sound) ? 1 : 0) |
        ((vibration ?? this.vibration) ? 2 : 0);
    await _write(flags);
    _flags = flags;
    notifyListeners();
  }

  void checkout(String saleId) {
    if (_lastSale == saleId) return;
    _lastSale = saleId;
    emit(OperationFeedback.checkout);
  }

  /// Feedback is published after the authoritative operation and isolated from
  /// both business failures and platform capability errors.
  void emit(OperationFeedback event) {
    unawaited(
      Future<void>(() async {
        await load();
        final audible =
            sound &&
            (event == OperationFeedback.rejected ||
                event == OperationFeedback.checkout);
        if (audible || vibration) await _play(event, audible, vibration);
      }).catchError((Object _) {}),
    );
  }

  static Future<int?> _readDevice() async => kIsWeb
      ? int.tryParse(readBrowserPreference(_key) ?? '')
      : const KasirPlatform().callNullable<int>('operationFeedbackRead');

  static Future<void> _writeDevice(int flags) async {
    if (kIsWeb) {
      writeBrowserPreference(_key, flags.toString());
    } else {
      final saved = await const KasirPlatform().call<bool>(
        'operationFeedbackWrite',
        {'flags': flags},
      );
      if (!saved) {
        throw StateError('Operational feedback preferences unavailable');
      }
    }
  }

  static Future<void> _playDevice(
    OperationFeedback event,
    bool sound,
    bool vibration,
  ) async {
    if (kIsWeb) {
      await playBrowserOperationalFeedback(
        vibrationMs: vibration
            ? switch (event) {
                OperationFeedback.added => 18,
                OperationFeedback.backupSimple => 24,
                OperationFeedback.rejected => 85,
                OperationFeedback.checkout => 45,
              }
            : 0,
        frequency: sound
            ? (event == OperationFeedback.checkout ? 880 : 260)
            : null,
      );
      return;
    }
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await Future.wait([
      if (sound)
        const KasirPlatform().callNullable<Object>('operationFeedbackTone', {
          'success': event == OperationFeedback.checkout,
        }),
      if (vibration)
        switch (event) {
          OperationFeedback.added => HapticFeedback.lightImpact(),
          OperationFeedback.backupSimple => _playBackupPulse(),
          OperationFeedback.rejected => HapticFeedback.heavyImpact(),
          OperationFeedback.checkout => HapticFeedback.mediumImpact(),
        },
    ]);
  }

  static Future<void> _playBackupPulse() async {
    try {
      if (await const KasirPlatform().callNullable<bool>(
            'operationFeedbackBackupPulse',
          ) ==
          true) {
        return;
      }
    } on MissingPluginException {
      // Older hosts can still provide the standard platform cue.
    }
    await HapticFeedback.lightImpact();
  }
}
