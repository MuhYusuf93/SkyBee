import 'package:kasir_platform/kasir_platform.dart';

import '../../../data/database/database_gate.dart';

/// Process-death-safe signals share Android's existing private file gates.
/// Reading these signals never waits behind the source database lease.
final class ScheduledBackupSignals {
  ScheduledBackupSignals.android([KasirPlatform native = const KasirPlatform()])
    : platform = native,
      bootClock = null,
      execution = AndroidDatabaseGate(native, 'scheduled-backup'),
      running = AndroidDatabaseGate(native, 'scheduled-backup-running'),
      payment = AndroidDatabaseGate(native, 'scheduled-payment'),
      source = AndroidDatabaseGate(native, 'scheduled-backup-source');
  ScheduledBackupSignals.local({DatabaseGate? payment, this.bootClock})
    : platform = null,
      execution = _LocalSignal(),
      running = _LocalSignal(),
      payment = payment ?? const DirectDatabaseGate(),
      source = _LocalSignal();

  final KasirPlatform? platform;
  final TryDatabaseGate execution, running, source;
  final DatabaseGate payment;
  final Future<({int elapsed, int boot})?> Function()? bootClock;
  static const foregroundName = 'scheduled-backup-foreground';
  bool _localForeground = false;

  Future<String?> enterForeground() async {
    if (platform case final native?) {
      return native.callNullable<String>('tryAcquire', {
        'name': foregroundName,
      });
    }
    if (_localForeground) return null;
    _localForeground = true;
    return 'local';
  }

  Future<void> leaveForeground(String token) async {
    if (platform case final native?) {
      await native.release(token);
    } else {
      _localForeground = false;
    }
  }

  Future<bool> foregroundActive() async {
    final native = platform;
    if (native == null) return _localForeground;
    return !await AndroidDatabaseGate(
      native,
      foregroundName,
    ).tryRun(() async {});
  }

  Future<({int elapsed, int boot})?> tick() async {
    final native = platform;
    if (native == null) return bootClock?.call();
    final values = await native.call<Map>('backupClock');
    final boot = values['boot'] as int;
    return boot < 0 ? null : (elapsed: values['elapsed'] as int, boot: boot);
  }
}

final class _LocalSignal implements TryDatabaseGate {
  bool _held = false;
  @override
  Future<T> run<T>(Future<T> Function() action) async {
    if (_held) throw StateError('Scheduled backup signal already held');
    _held = true;
    try {
      return await action();
    } finally {
      _held = false;
    }
  }

  @override
  Future<bool> tryRun(Future<void> Function() action) async {
    if (_held) return false;
    await run(action);
    return true;
  }
}
