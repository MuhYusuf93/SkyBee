import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/localization.dart';
import '../application/backup_scheduler.dart';
import '../application/scheduled_backup_signals.dart';

/// Window-scoped state. Source activity can be read even when SQL is queued.
final class AutomaticBackupStatus extends ChangeNotifier
    with WidgetsBindingObserver {
  AutomaticBackupStatus(this.scheduler);
  final BackupScheduler scheduler;
  BackupOccurrence? notice;
  bool running = false, snapshot = false;
  bool _foreground = false,
      _visible = false,
      _disposed = false,
      _checking = false,
      _reading = false,
      _starting = false;
  String? _presence;
  Timer? _timer;
  Future<void> _presenceQueue = Future.value();
  int _nextRead = 0;
  Object? _delivered;

  bool markShown(BackupOccurrence due) {
    if (_delivered == due.opportunity) return false;
    _delivered = due.opportunity;
    return true;
  }

  void start() {
    WidgetsBinding.instance.addObserver(this);
    didChangeAppLifecycleState(
      WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _visible = _foreground || state == AppLifecycleState.inactive;
    _presenceQueue = _presenceQueue
        .then((_) async {
          if (_visible && !_disposed && _presence == null) {
            _presence = await scheduler.signals.enterForeground();
          }
          final token = _presence;
          if ((!_visible || _disposed) && token != null) {
            _presence = null;
            await scheduler.signals.leaveForeground(token);
            if (!_disposed) await scheduler.refresh();
          }
        })
        .catchError((Object _) {});
    _timer?.cancel();
    if (_foreground && !_disposed) {
      _nextRead = 0;
      unawaited(_presenceQueue.then((_) => _poll()));
      _timer = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => unawaited(_poll()),
      );
    }
  }

  Future<void> _poll() async {
    if (_checking || _disposed || !_foreground) return;
    _checking = true;
    try {
      final signal = scheduler.signals;
      final busy = !await signal.running.tryRun(() async {});
      final holding = busy && !await signal.source.tryRun(() async {});
      if (_disposed || !_foreground) return;
      final wasRunning = running;
      if (running != busy || snapshot != holding) {
        running = busy;
        snapshot = holding;
        if (busy) notice = null;
        notifyListeners();
      }
      final now = scheduler.clock.elapsedMilliseconds;
      if (busy || _reading || (!wasRunning && now < _nextRead)) return;
      return _readSchedule(now);
    } catch (_) {
      // A failing platform probe cannot authorize backup activity.
    } finally {
      _checking = false;
    }
  }

  Future<void> _readSchedule(int now) async {
    _reading = true;
    try {
      final due = await scheduler.currentOccurrence();
      if (_disposed || !_foreground || running) return;
      _nextRead = now + 5000;
      if (due != null) {
        final next =
            due.retryAt ?? (due.deferred ? due.snoozedUntil : due.deadline);
        if (next != null && next > due.now) {
          final wake = now + next - due.now;
          if (wake < _nextRead) _nextRead = wake;
        }
      }
      notice = due?.shouldNotify == true ? due : null;
      notifyListeners();
      if (!_starting &&
          due != null &&
          !due.deferred &&
          !due.cooling &&
          (due.expired || due.requested || due.retryAt != null)) {
        _starting = true;
        // Run independently of UI polling so checkout can see the lease.
        unawaited(
          scheduler
              .executeDue(foreground: true)
              .then<void>((_) {}, onError: (Object _, StackTrace _) {})
              .whenComplete(() {
                _starting = false;
                _nextRead = 0;
              }),
        );
      }
    } catch (_) {
      // Storage/permission failure cannot authorize a backup through UI.
      if (!_disposed && notice != null) {
        notice = null;
        notifyListeners();
      }
    } finally {
      _reading = false;
    }
  }

  Future<BackupOccurrence?> choose(
    BackupOccurrence occurrence, {
    required bool postpone,
  }) async {
    try {
      return await scheduler.choose(occurrence, postpone: postpone);
    } catch (_) {
      return null;
    } finally {
      unawaited(refresh());
    }
  }

  /// Recheck the shared occurrence after a foreground action.
  Future<void> refresh() {
    _nextRead = 0;
    return _poll();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(
      _presenceQueue
          .then((_) async {
            if (_presence case final token?) {
              await scheduler.signals.leaveForeground(token);
            }
          })
          .catchError((Object _) {}),
    );
    super.dispose();
  }
}

class AutomaticBackupBanner extends StatelessWidget {
  const AutomaticBackupBanner({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final status = context.watch<AutomaticBackupStatus?>();
    if (status?.running != true) return child;
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(tr(context, 'scheduledBackupRunning')),
                    Text(
                      tr(
                        context,
                        status!.snapshot
                            ? 'scheduledBackupSnapshot'
                            : 'scheduledBackupFinishing',
                      ),
                    ),
                    const LinearProgressIndicator(),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// Mounted at the Cashier and Owner homes. The current route and readiness
/// exclude payment, history and authentication routes from popup delivery.
class AutomaticBackupPrompt extends StatefulWidget {
  const AutomaticBackupPrompt({
    super.key,
    required this.available,
    required this.child,
  });
  final bool available;
  final Widget child;
  @override
  State<AutomaticBackupPrompt> createState() => _AutomaticBackupPromptState();
}

class _AutomaticBackupPromptState extends State<AutomaticBackupPrompt> {
  DialogRoute<bool?>? _dialog;
  Object? _shown;
  bool _withdrawn = false;

  String _time(BackupOccurrence due, int value) {
    final time = context
        .read<AutomaticBackupStatus>()
        .scheduler
        .clock
        .displayTime(value, due.zone);
    return time.substring(time.indexOf(' ') + 1);
  }

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AutomaticBackupStatus?>();
    final route = ModalRoute.of(context);
    if (status != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final due = status.notice;
        final dialog = _dialog;
        if (dialog != null && _shown != due?.opportunity) {
          _withdrawn = true;
          if (dialog.isActive) dialog.navigator?.removeRoute(dialog);
        } else if (dialog == null &&
            due != null &&
            _shown != due.opportunity &&
            widget.available &&
            route?.isCurrent == true &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) {
          unawaited(_show(status, due));
        }
      });
    }
    return widget.child;
  }

  Future<void> _show(AutomaticBackupStatus status, BackupOccurrence due) async {
    if (!status.markShown(due)) return;
    final deadline = _time(due, due.deadline);
    final scheduled = _time(due, due.target);
    _shown = due.opportunity;
    _withdrawn = false;
    final dialog = DialogRoute<bool?>(
      context: context,
      builder: (dialog) => ListenableBuilder(
        listenable: status,
        builder: (dialog, _) {
          final l = AppLocalizations.of(dialog)!;
          final current = status.notice;
          final snooze =
              current != null &&
                  current.deadline - current.now >=
                      const Duration(hours: 1).inMilliseconds
              ? l.scheduledBackupSnooze
              : l.scheduledBackupSnoozeUntil(deadline);
          return AlertDialog(
            scrollable: true,
            title: Text(tr(dialog, 'scheduledBackupTitle')),
            content: Text(
              [
                l.scheduledBackupDue(scheduled),
                tr(dialog, 'scheduledBackupHint'),
                l.scheduledBackupDeadline(deadline),
              ].join('\n\n'),
            ),
            actions: current?.opportunity != due.opportunity
                ? null
                : [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(snooze),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: Text(tr(dialog, 'scheduledBackupNow')),
                    ),
                  ],
          );
        },
      ),
    );
    _dialog = dialog;
    final result = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(dialog);
    _dialog = null;
    if (!mounted || _withdrawn) return;
    final postponed = result != false;
    final saved = await status.choose(due, postpone: postponed);
    if (!mounted) return;
    if (saved != null && postponed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            )!.scheduledBackupPostponed(_time(saved, saved.snoozeEnd)),
          ),
        ),
      );
    } else if (saved == null) {
      // If execution took the occurrence, retain the one-notice claim. A
      // storage failure still gives feedback rather than silently running it.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(context, 'scheduledBackupDecisionChanged'))),
      );
    }
  }
}

/// Opening the database can itself wait for a headless snapshot. The startup
/// message reads the backup's private gate, without opening the database.
class BackupStartupNotice extends StatefulWidget {
  const BackupStartupNotice({super.key, required this.native});
  final bool native;
  @override
  State<BackupStartupNotice> createState() => _BackupStartupNoticeState();
}

class _BackupStartupNoticeState extends State<BackupStartupNotice> {
  Timer? _timer;
  bool _running = false, _polling = false;
  final _signals = ScheduledBackupSignals.android();

  @override
  void initState() {
    super.initState();
    if (widget.native) {
      unawaited(_check());
      _timer = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => unawaited(_check()),
      );
    }
  }

  Future<void> _check() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final running = !await _signals.running.tryRun(() async {});
      if (mounted && _running != running) setState(() => _running = running);
    } catch (_) {
      // Storage startup owns actionable failures.
    } finally {
      _polling = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircularProgressIndicator(semanticsLabel: tr(context, 'loading')),
      if (_running)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(tr(context, 'scheduledBackupRunning')),
        ),
    ],
  );
}
