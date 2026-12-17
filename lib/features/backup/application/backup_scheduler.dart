import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../core/domain/app_error.dart';
import '../../management/application/management_service.dart';
import 'scheduled_backup_signals.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;
import '../../../data/database/schema.dart';
import '../../onboarding/data/onboarding_store.dart';
import '../../../demo/skybee_background_guard.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';
import '../../../app/app_services.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/database_coordinator.dart';
import '../../alerts/application/alert_service.dart';
import '../../alerts/application/android_stock_notifications.dart';
import '../../suppliers/application/supplier_reminder_service.dart';
import '../../suppliers/application/android_supplier_reminders.dart';
import 'backup_service.dart';
import 'drive_backup_service.dart';
import 'drive_authorization.dart';
import 'drive_rest.dart';
import 'backup_retry_store.dart';
import 'space_maintenance_service.dart';

/// Pure calendar policy: coalesce missed days to the latest local target,
/// construct the next day in the shop zone (including DST), never add 24h blindly.
final class DailyBackupTarget {
  const DailyBackupTarget(this.due, this.next);
  final DateTime? due;
  final DateTime next;
  static DailyBackupTarget calculate(
    DateTime now,
    String zone, {
    int? previousTarget,
    int? lastSuccess,
    bool zoneChanged = false,
    int dailyMinute = 21 * 60,
  }) {
    final location = tz.getLocation(zone),
        local = tz.TZDateTime.from(now, tz.getLocation(zone));
    final today = tz.TZDateTime(
      location,
      local.year,
      local.month,
      local.day,
      dailyMinute ~/ 60,
      dailyMinute % 60,
    );
    final next = now.isBefore(today)
        ? today
        : tz.TZDateTime(
            location,
            local.year,
            local.month,
            local.day + 1,
            dailyMinute ~/ 60,
            dailyMinute % 60,
          );
    final latest = now.isBefore(today)
        ? tz.TZDateTime(
            location,
            local.year,
            local.month,
            local.day - 1,
            dailyMinute ~/ 60,
            dailyMinute % 60,
          )
        : today;
    final pending =
        previousTarget != null && previousTarget <= now.millisecondsSinceEpoch;
    final due =
        (pending ||
                (!now.isBefore(today) &&
                    (previousTarget == null || zoneChanged))) &&
            (lastSuccess == null || lastSuccess < latest.millisecondsSinceEpoch)
        ? latest.toUtc()
        : null;
    return DailyBackupTarget(due, next.toUtc());
  }
}

/// One immutable store-calendar occurrence shared by the UI and WorkManager.
final class BackupOccurrence {
  const BackupOccurrence({
    required this.target,
    required this.next,
    required this.deadline,
    required this.now,
    required this.zone,
    required this.scope,
    required this.policy,
    this.snoozedUntil,
    this.retryAt,
    this.requested = false,
  });
  final int target, next, deadline, now;
  final String zone, scope;
  final DrivePolicy policy;
  final int? snoozedUntil, retryAt;
  final bool requested;
  bool get expired => now >= deadline;
  bool get deferred => (snoozedUntil ?? 0) > now && !expired;
  bool get cooling => (retryAt ?? 0) > now;
  bool get shouldNotify =>
      !expired && !deferred && !requested && retryAt == null;
  int get snoozeEnd =>
      (now + const Duration(hours: 1).inMilliseconds).clamp(now, deadline);
  Object get identity => (scope, target);
  Object get opportunity => (scope, target, snoozedUntil);
}

/// Owns the persisted schedule. WorkManager jobs are wake-ups; every callback
/// reloads the occurrence and consent before claiming the shared execution gate.
final class BackupScheduler {
  BackupScheduler(
    this.database,
    this.drive, {
    Workmanager? workmanager,
    StoreClock? clock,
    BackupRetryStore? retries,
    ScheduledBackupSignals? signals,
  }) : workmanager = workmanager ?? Workmanager(),
       retries = retries ?? const KeystoreBackupRetryStore(),
       clock = clock ?? StoreClock(),
       signals =
           signals ??
           (!kIsWeb && Platform.isAndroid
               ? ScheduledBackupSignals.android()
               : ScheduledBackupSignals.local());

  final DatabaseCoordinator database;
  final ScheduledDriveBackup drive;
  final Workmanager workmanager;
  final BackupRetryStore retries;
  final ScheduledBackupSignals signals;
  final StoreClock clock;
  static const maxDailyAttempts = 3;
  static const driveTask = 'kasir-drive-backup-v1',
      alertsTask = 'kasir-stock-alerts-v1',
      driveTag = 'kasir-drive-v1';
  static const _retryDelay = Duration(minutes: 15);

  static const _cleared = <String, Object?>{
    'occurrence_deadline': null,
    'snoozed_until': null,
    'run_requested': 0,
    'retry_at': null,
    'anchor_wall': null,
    'anchor_elapsed': null,
    'anchor_boot': null,
  };

  Future<bool> _current(DrivePolicy expected) async {
    final current = await drive.policies.read();
    return current.generation == expected.generation &&
        current.connected &&
        current.enabled;
  }

  Future<void> initialize() async {
    await workmanager.initialize(m5BackgroundDispatcher);
    await workmanager.registerPeriodicTask(
      'kasir-alerts-periodic-v1',
      alertsTask,
      frequency: const Duration(hours: 6),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: _retryDelay,
    );
    await refresh();
    await SpaceMaintenanceService.schedulePending(database);
  }

  /// Schedule settings are Owner-only. An edit replaces the pending intent;
  /// prior successful Drive runs remain available for same-account deduplication.
  Future<void> configure(
    ManagementService owner, {
    required int dailyMinute,
    required int snoozeHours,
  }) async {
    if (dailyMinute < 0 ||
        dailyMinute >= 1440 ||
        snoozeHours < 1 ||
        snoozeHours > 3) {
      throw ArgumentError('backup schedule');
    }
    final generation = owner.generation;
    await database.exclusive((db) async {
      await owner.authorize(db);
      if (generation != owner.generation) {
        throw const AppError('sessionLockedEnterPinAgain');
      }
      await db.update('backup_schedule', {
        'daily_minute': dailyMinute,
        'snooze_hours': snoozeHours,
      }, where: 'id=1');
    });
    await refresh();
  }

  Future<({BackupOccurrence? occurrence, int? next, DrivePolicy policy})>
  _load() async {
    final policy = await drive.policies.read();
    if (!policy.connected || !policy.enabled) {
      return (occurrence: null, next: null, policy: policy);
    }
    final tick = await signals.tick();
    return database.exclusive((db) async {
      if (!await _current(policy)) {
        return (occurrence: null, next: null, policy: policy);
      }
      final row = (await db.query('backup_schedule')).single;
      final zone =
          (await db.query(
                'store_settings',
                columns: ['time_zone'],
              )).single['time_zone']
              as String;
      final minute = row['daily_minute'] as int;
      final hours = row['snooze_hours'] as int;
      final scope = '${policy.generation}:$zone:$minute:$hours';
      final same = row['occurrence_scope'] == scope;
      final legacy = row['occurrence_scope'] == null && row['zone'] == zone;
      final oldTarget = row['next_target'] as int?;
      final wall = clock.milliseconds;
      var now = wall;
      final anchor = same ? row['anchor_wall'] as int? : null;
      if (anchor != null) {
        final elapsed = row['anchor_elapsed'] as int?;
        if (elapsed != null &&
            tick != null &&
            tick.boot == row['anchor_boot'] &&
            tick.elapsed >= elapsed) {
          final observed = anchor + tick.elapsed - elapsed;
          if (observed > now) now = observed;
        } else if (wall < anchor) {
          // A backward clock jump across boots never buys another snooze.
          now = row['occurrence_deadline'] as int? ?? anchor;
        }
      }
      final calendar = DailyBackupTarget.calculate(
        DateTime.fromMillisecondsSinceEpoch(now, isUtc: true),
        zone,
        previousTarget: same || legacy ? oldTarget : null,
        lastSuccess:
            (same || legacy) && (row['last_success'] as int? ?? 0) <= now
            ? row['last_success'] as int?
            : null,
        zoneChanged: !same && !legacy,
        dailyMinute: minute,
      );
      final latest = calendar.due?.millisecondsSinceEpoch;
      final limit = Duration(hours: hours).inMilliseconds;
      final previousDeadline = same ? row['occurrence_deadline'] as int? : null;
      // An outstanding target whose deadline passed while Android was idle
      // must run overdue. Crossing another daily target cannot renew snooze.
      final carryOverdue =
          (same || legacy) &&
          oldTarget != null &&
          latest != null &&
          oldTarget < latest &&
          (previousDeadline ?? oldTarget + limit) <= now;
      final due = carryOverdue ? oldTarget : latest;
      final next = calendar.next.millisecondsSinceEpoch;
      final currentTarget = due ?? next;
      final keep =
          same &&
          oldTarget == currentTarget &&
          row['occurrence_deadline'] != null;
      if (due == null) {
        if (!same || oldTarget != next || row['occurrence_deadline'] != null) {
          await db.update('backup_schedule', {
            ..._cleared,
            'next_target': next,
            'zone': zone,
            'occurrence_scope': scope,
          }, where: 'id=1');
        }
        return (occurrence: null, next: next, policy: policy);
      }

      // A verified manual or automatic upload to this exact Drive account
      // satisfies the occurrence. Local archive creation is deliberately separate.
      final completed = await db.query(
        'backup_runs',
        columns: ['completed_at'],
        where:
            "status='success' AND account_id=? AND "
            "(operation_key=? OR (completed_at>=? AND completed_at<=?))",
        whereArgs: [
          policy.permissionId,
          'auto:$due:${policy.generation}',
          due,
          now,
        ],
        orderBy: 'completed_at DESC',
        limit: 1,
      );
      if (completed.isNotEmpty) {
        await db.update('backup_schedule', {
          ..._cleared,
          'next_target': next,
          'zone': zone,
          'occurrence_scope': scope,
          'last_success': completed.single['completed_at'],
          'error_code': null,
        }, where: 'id=1');
        return (occurrence: null, next: next, policy: policy);
      }
      final deadline = keep ? row['occurrence_deadline'] as int : due + limit;
      if (!keep ||
          (anchor != null &&
              now - anchor >= const Duration(minutes: 1).inMilliseconds)) {
        await db.update('backup_schedule', {
          if (!keep) ..._cleared,
          'next_target': due,
          'zone': zone,
          'occurrence_scope': scope,
          'occurrence_deadline': deadline,
          'anchor_wall': now,
          'anchor_elapsed': tick?.elapsed,
          'anchor_boot': tick?.boot,
        }, where: 'id=1');
      }
      return (
        occurrence: BackupOccurrence(
          target: due,
          next: next,
          deadline: deadline,
          now: now,
          zone: zone,
          scope: scope,
          policy: policy,
          snoozedUntil: keep ? row['snoozed_until'] as int? : null,
          requested: keep && row['run_requested'] == 1,
          retryAt: keep ? row['retry_at'] as int? : null,
        ),
        next: next,
        policy: policy,
      );
    });
  }

  Future<void> _wake(
    int target,
    int when,
    DrivePolicy policy, {
    int? now,
  }) async {
    if (!await _current(policy)) return;
    final name = 'kasir-drive-$target-$when-${policy.generation}';
    final delay = when - (now ?? clock.milliseconds);
    await workmanager.registerOneOffTask(
      name,
      driveTask,
      initialDelay: Duration(milliseconds: delay > 0 ? delay : 0),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: _retryDelay,
      tag: driveTag,
    );
    if (!await _current(policy)) await workmanager.cancelByUniqueName(name);
  }

  Future<BackupOccurrence?> refresh() async {
    final state = await _load();
    final next = state.next;
    if (next == null) {
      if (!state.policy.enabled || !state.policy.connected) {
        await database.exclusive((db) async {
          final current = await drive.policies.read();
          if (current.generation != state.policy.generation ||
              current.enabled) {
            return;
          }
          await workmanager.cancelByTag(driveTag);
          await db.update('backup_schedule', {
            ..._cleared,
            'next_target': null,
            'occurrence_scope': null,
          }, where: 'id=1 AND next_target IS NOT NULL');
        });
      }
      return null;
    }
    final due = state.occurrence;
    if (due == null) {
      await _wake(next, next, state.policy);
    } else {
      final deferredUntil = due.deferred ? due.snoozedUntil : null;
      await _wake(
        due.target,
        due.retryAt ?? deferredUntil ?? due.target,
        state.policy,
        now: due.now,
      );
      if (due.shouldNotify) {
        // The deadline is a separate wake-up if the initial job finds the
        // app in use and the process is later killed without a callback.
        await _wake(due.target, due.deadline, state.policy, now: due.now);
      }
    }
    return due;
  }

  Future<BackupOccurrence?> currentOccurrence() async =>
      (await _load()).occurrence;

  Future<BackupOccurrence?> choose(
    BackupOccurrence shown, {
    required bool postpone,
  }) async {
    BackupOccurrence? saved;
    await signals.execution.tryRun(() async {
      final current = await currentOccurrence();
      if (current == null ||
          !current.shouldNotify ||
          current.opportunity != shown.opportunity) {
        return;
      }
      final written = await _update(
        current,
        postpone
            ? {'snoozed_until': current.snoozeEnd}
            : {'snoozed_until': null, 'run_requested': 1},
      );
      if (written) saved = current;
    });
    if (saved != null) await refresh();
    return saved;
  }

  Future<bool> _update(
    BackupOccurrence occurrence,
    Map<String, Object?> changes,
  ) => database.exclusive((db) async {
    if (!await _current(occurrence.policy)) return false;
    final zone = (await db.query(
      'store_settings',
      columns: ['time_zone'],
    )).single['time_zone'];
    if (zone != occurrence.zone) return false;
    return await db.update(
          'backup_schedule',
          changes,
          where:
              'id=1 AND occurrence_scope=? AND next_target=? AND occurrence_deadline=? '
              'AND occurrence_scope=(? || char(58) || daily_minute || char(58) || snooze_hours)',
          whereArgs: [
            occurrence.scope,
            occurrence.target,
            occurrence.deadline,
            '${occurrence.policy.generation}:${occurrence.zone}',
          ],
        ) ==
        1;
  });

  Future<bool> executeDue({bool foreground = false}) async {
    var result = true;
    await signals.execution.tryRun(() async {
      final due = await refresh();
      if (due == null || due.deferred || due.cooling) return;
      if (due.shouldNotify &&
          (foreground || await signals.foregroundActive())) {
        return;
      }
      int? attempt;
      Future<void> finish(String? code) async {
        await _update(due, {
          ..._cleared,
          'next_target': due.next,
          'error_code': code,
          if (code == null) 'last_success': clock.milliseconds,
        });
        await refresh();
      }

      try {
        // Wait for the payment already in progress, then release the payment
        // fence. Later checkout and LAN writes use the normal FIFO DB lease.
        await signals.payment.run(() async {});
        final started = clock.milliseconds;
        final retryAt =
            (started > due.now ? started : due.now) +
            _retryDelay.inMilliseconds;
        if (!await _update(due, {
          'last_attempt': started,
          'error_code': null,
          'run_requested': 1,
          'retry_at': retryAt,
        })) {
          return;
        }
        attempt = await database.exclusive(
          (_) async => !await _current(due.policy)
              ? null
              : retries.claim(
                  due.policy.generation,
                  due.target,
                  maxDailyAttempts,
                ),
        );
        if (attempt == null) {
          await finish('driveRetryLimitReached');
          return;
        }
        // A foreground process can be killed after claiming the attempt.
        // Arrange a persisted wake-up before snapshot/export begins.
        await _wake(due.target, retryAt, due.policy);
        await signals.running.run(
          () => drive.run(
            operationKey: 'auto:${due.target}:${due.policy.generation}',
            headless: true,
            notBeforeTarget: due.target,
            expectedConsentGeneration: due.policy.generation,
            sourceActivity: signals.source,
          ),
        );
        await finish(null);
      } catch (error) {
        final code = error is DriveFailure
            ? error.code
            : 'backupOperationFailed';
        if (error is DriveFailure &&
            error.retryable &&
            attempt != null &&
            attempt < maxDailyAttempts) {
          await _update(due, {
            'retry_at': clock.milliseconds + _retryDelay.inMilliseconds,
            'error_code': code,
          });
          await refresh();
          result = false;
        } else {
          await finish(
            error is DriveFailure &&
                    error.retryable &&
                    attempt == maxDailyAttempts
                ? 'driveRetryLimitReached'
                : code,
          );
        }
      }
    });
    return result;
  }
}

@pragma('vm:entry-point')
void m5BackgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    if (const bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
        const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
      return true; // Preserve retained fixture data; leave periodic metadata intact.
    }
    WidgetsFlutterBinding.ensureInitialized();
    if (const bool.fromEnvironment('KASIR_SKYBEE_DEMO') &&
        !await SkybeeBackgroundGuard.ready(
          await getDatabasesPath(),
          Schema.version,
        )) {
      return true; // Foreground owns the first audited migration/seed.
    }
    final database = await DatabaseCoordinator.android(headless: true);
    try {
      // A pre-reset callback must not initialize jobs/consent/business in a
      // fresh store. Old already-open engines retain an invalid old SQL key.
      if (await database.read(OnboardingStore.needsSetup)) return true;
      final app = AppServices(database),
          notification = AndroidStockNotifications(
            FlutterLocalNotificationsPlugin(),
          );
      if (task == SpaceMaintenanceService.task) {
        await SpaceMaintenanceService(database).run();
        return true; // A skipped/error maintenance never starts a backup loop.
      }
      await notification.initialize(() {});
      final supplierReminders = SupplierReminderService(
        database,
        app.management.clock,
        AndroidSupplierReminders(notification.plugin),
      );
      if (task == AndroidSupplierReminders.task) {
        if (input?['key'] is String && input?['fingerprint'] is String) {
          await supplierReminders.execute(
            input!['key'] as String,
            input['fingerprint'] as String,
          );
        }
        await supplierReminders.refresh();
        return true;
      }
      final alerts = AlertService(database, app.management.clock, notification);
      final backup = BackupService(database, app.management);
      final drive = DriveBackupService(database, app.management, backup);
      final scheduler = BackupScheduler(
        database,
        drive,
        clock: app.management.clock,
      );
      if (task == BackupScheduler.alertsTask) {
        await alerts.evaluate();
        await supplierReminders.refresh();
        await scheduler.refresh();
        return true;
      }
      if (task == BackupScheduler.driveTask) return scheduler.executeDue();
      return true;
    } catch (_) {
      // A setup/storage failure cannot safely claim/persist another attempt.
      // Complete this invocation; foreground startup/periodic work reports or
      // rechecks it without an unbounded WorkManager retry loop.
      return true;
    } finally {
      await database.close();
    }
  });
}
