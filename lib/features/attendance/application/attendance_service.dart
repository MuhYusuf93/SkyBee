import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/attendance_schema.dart';
import '../../../data/database/database_coordinator.dart';
import '../../employees/application/employee_service.dart';
import '../../employees/domain/employee.dart';
import '../../management/application/management_service.dart';
import '../../management/application/pin_hasher.dart';
import '../domain/work_attendance.dart';

part 'attendance_events.dart';
part 'attendance_plans.dart';
part 'attendance_review.dart';
part 'attendance_dashboard.dart';

typedef AttendanceConfiguration = ({
  int flags,
  WorkMode mode,
  bool cardPin,
  int cashierFlags,
  int revision,
  int presetRevision,
});

typedef AttendanceResult = ({
  String sessionId,
  AttendanceState state,
  bool cashierOpen,
  bool conflict,
});

typedef _DayPolicy = ({int flags, WorkMode mode, String zone});

/// A single-use receipt of local identity verification. It confers no roles.
final class AttendanceQuickGrant {
  AttendanceQuickGrant._(
    this.name,
    this.zone,
    this.at,
    this.schedule,
    this.actions,
    this.state,
    this._proof,
  );
  final String name, zone;
  final int at;
  final List<WorkOccurrence> schedule;
  final List<AttendanceAction> actions;
  final AttendanceState? state;
  final _QuickProof _proof;
  bool _consumed = false;
  bool _cancelled = false;

  /// Time remaining according to the monotonic clock used to authorize commit.
  int get remainingMilliseconds =>
      _proof.expiry - _proof.service.access.clock.elapsedMilliseconds;

  void cancel() => _cancelled = true;
}

typedef _QuickProof = ({
  AttendanceService service,
  int generation,
  int ownerGeneration,
  int expiry,
  String employee,
  int employeeRevision,
  int? credentialRevision,
  String? session,
  int? sessionRevision,
  AttendanceMethod method,
  AttendanceConfiguration policy,
});

/// Attendance owns its grants, events and projections. Owner operations use
/// the existing management capability and the current database generation.
final class AttendanceService {
  AttendanceService(this.database, this.access);

  final DatabaseCoordinator database;
  final ManagementService access;
  final _hasher = const PinHasher();
  final _ids = const IdGenerator();
  ({int generation, int wall, int elapsed})? _lastClock;

  static const cashierShortcut = 1;
  static const cashierWarning = 2;
  static const cashierRequired = 4;

  bool get supported => database.schemaVersion >= attendanceVersion;

  /// Payroll reads the same replay and administrative decisions used by the
  /// attendance report, within the payroll operation's database transaction.
  Future<
    ({
      AttendanceConfiguration configuration,
      List<AttendanceReportRow> sessions,
      List<AttendanceAdministrativeRow> decisions,
      List<AttendanceDayRow> days,
    })
  >
  payrollFactsOn(
    DatabaseExecutor db,
    String employee,
    CalendarDate from,
    CalendarDate to, {
    bool includeDays = false,
  }) async {
    await access.authorize(db);
    final configuration = await _configurationOn(db);
    final sessions = <AttendanceReportRow>[];
    AttendanceCursor? cursor;
    do {
      final page = await _reportOn(db, from, to, employee, cursor);
      sessions.addAll(page.rows);
      if (sessions.length > 1400) throw const AppError('m59FileLimit');
      cursor = page.next;
    } while (cursor != null);
    return (
      configuration: configuration,
      sessions: sessions,
      decisions: await _administrationOn(db, from, to, employee, 1400),
      days: includeDays
          ? await _selectedDaysOn(db, from, to, employee, 366)
          : const <AttendanceDayRow>[],
    );
  }

  Future<bool> shortcutVisible() async =>
      supported &&
      await database.read(
        (db) async =>
            (await _configurationOn(db)).flags & AttendanceFlags.attendance !=
            0,
      );

  /// Detail and export share the historical day classifier used by analytics.
  Future<List<AttendanceDayRow>> payrollCalendarDetailsOn(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last,
    String? employee, {
    required int through,
    required int limit,
  }) => _selectedDaysOn(db, first, last, employee, limit, through: through);

  /// Lexically paged session records have the same as-of replay and conflict
  /// checks whether they feed analytics summaries or the daily classifier.
  Future<List<Map<String, Object?>>> payrollSessionsAsOfOn(
    DatabaseExecutor db,
    List<Map<String, Object?>> page,
    int through,
  ) async {
    final sessions = await _calendarSessionsAsOf(db, page, through);
    final conflicts = await _sessionConflictsOn(db, sessions, through: through);
    return [
      for (final row in sessions)
        if (conflicts.contains(row['id']))
          {...row, 'history_anomaly': true}
        else
          row,
    ];
  }

  /// Owner summaries reuse the canonical daily classifier within their read
  /// lease. Missing calendar policy and unfinished shifts have no denominator.
  Future<
    ({int scheduled, int present, int awaiting, int scheduledMilliseconds})
  >
  payrollCalendarCountsOn(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last, {
    String? employee,
    String? job,
    required int through,
  }) async {
    await access.authorize(db);
    final records = await _selectedDaysOn(
      db,
      first,
      last,
      employee,
      15000,
      through: through,
    );
    var scheduled = 0, present = 0, awaiting = 0, scheduledMilliseconds = 0;
    for (final row in records) {
      if (job != null && row.job != job) continue;
      if (row.statuses.contains('attendanceCategory_holiday')) continue;
      if (row.statuses.any(
        const {
          'attendanceLegacyPolicy',
          'attendanceOwnerReview',
          'attendanceNotYet',
          'attendanceIncomplete',
        }.contains,
      )) {
        awaiting++;
        continue;
      }
      final unworked =
          row.statuses.contains('attendanceAbsent') ||
          row.statuses.contains('attendancePartialAbsent');
      final worked = row.statuses.contains('attendancePresent');
      if (row.assessableMilliseconds == null || !worked && !unworked) continue;
      scheduled++;
      scheduledMilliseconds += row.assessableMilliseconds!;
      if (worked && !unworked) present++;
    }
    return (
      scheduled: scheduled,
      present: present,
      awaiting: awaiting,
      scheduledMilliseconds: scheduledMilliseconds,
    );
  }

  Future<AttendanceConfiguration> configuration() => _owner(_configurationOn);

  static Future<AttendanceConfiguration> _configurationOn(
    DatabaseExecutor db,
  ) async {
    final row = (await db.rawQuery('''
      SELECT p.*,f.employee_management_enabled,f.attendance_flags,f.revision AS preset_revision
      FROM attendance_policy p CROSS JOIN store_feature_policy f WHERE p.id=1 AND f.id=1
    ''')).single;
    return (
      flags: row['employee_management_enabled'] == 1
          ? row['attendance_flags'] as int
          : 0,
      mode: WorkMode.values.byName(row['mode'] as String),
      cardPin: row['card_pin'] == 1,
      cashierFlags: row['cashier_flags'] as int,
      revision: row['revision'] as int,
      presetRevision: row['preset_revision'] as int,
    );
  }

  Future<void> configure(
    AttendanceConfiguration expected, {
    required int flags,
    required WorkMode mode,
    required bool cardPin,
    required int cashierFlags,
  }) => _owner((db) async {
    if (!AttendanceFlags.valid(flags) ||
        cashierFlags < 0 ||
        cashierFlags > 7 ||
        (mode == WorkMode.fixed && flags & AttendanceFlags.schedule == 0) ||
        (mode == WorkMode.shift && flags & AttendanceFlags.shift == 0) ||
        (flags != 0 && !await EmployeeService.enabledOn(db))) {
      throw const AppError('attendanceInvalidPolicy');
    }
    if (expected != await _configurationOn(db)) {
      throw const AppError('attendanceChanged');
    }
    await preflightPolicyOn(db, flags);
    await db.update('store_feature_policy', {
      'attendance_flags': flags,
      'revision': expected.presetRevision + 1,
    }, where: 'id=1');
    await db.update('attendance_policy', {
      'mode': mode.name,
      'card_pin': cardPin ? 1 : 0,
      'cashier_flags': cashierFlags,
      'revision': expected.revision + 1,
    }, where: 'id=1');
    if (database.schemaVersion >= attendanceHistoryVersion) {
      await recordCalendarPolicyOn(db, access.clock);
    }
    await access.audit(db, 'attendance_policy_changed');
  }, write: true);

  /// Calendar changes begin on the next store work date after the first
  /// known configuration. Active sessions retain their original inputs.
  static Future<void> recordCalendarPolicyOn(
    DatabaseExecutor db,
    StoreClock clock, {
    String? previousZone,
  }) async {
    final now = await _configurationOn(db);
    final zone = await _zone(db);
    final previous = (await db.query(
      'attendance_day_policies',
      orderBy: 'id DESC',
      limit: 1,
    )).singleOrNull;
    if (previous?['flags'] == now.flags &&
        previous?['mode'] == now.mode.name &&
        previous?['zone'] == zone) {
      return;
    }
    final today = clock.today(previousZone ?? zone);
    final date = previous == null ? today : moveWorkDay(today, 1);
    final last = previous?['effective_day'] as String?;
    await db.insert('attendance_day_policies', {
      'effective_day': last != null && last.compareTo(date.iso) > 0
          ? last
          : date.iso,
      'recorded_at': clock.milliseconds,
      'zone': zone,
      'flags': now.flags,
      'mode': now.mode.name,
    });
  }

  Future<_DayPolicy?> _dayPolicyOn(
    DatabaseExecutor db,
    CalendarDate day, {
    int? through,
  }) async {
    if (database.schemaVersion < attendanceHistoryVersion) {
      final previous = await _configurationOn(db);
      return (
        flags: previous.flags,
        mode: previous.mode,
        zone: await _zone(db),
      );
    }
    final record = (await db.query(
      'attendance_day_policies',
      where: 'effective_day<=? ${through == null ? '' : 'AND recorded_at<=?'}',
      whereArgs: [day.iso, ?through],
      orderBy: 'effective_day DESC,id DESC',
      limit: 1,
    )).singleOrNull;
    return record == null
        ? null
        : (
            flags: record['flags'] as int,
            mode: WorkMode.values.byName(record['mode'] as String),
            zone: record['zone'] as String,
          );
  }

  /// Keep the owner completion path available before removing active routes.
  static Future<void> preflightPolicyOn(
    DatabaseExecutor db,
    int nextFlags,
  ) async {
    if (nextFlags & AttendanceFlags.attendance == 0 &&
        (await db.rawQuery(
          "SELECT 1 FROM attendance_sessions WHERE state IN ('working','resting') LIMIT 1",
        )).isNotEmpty) {
      throw const AppError('attendanceFinishOpenSessions');
    }
    for (final (flag, table) in [
      (AttendanceFlags.leave, 'work_leave_revisions'),
      (AttendanceFlags.overtime, 'work_overtime_revisions'),
    ]) {
      if (nextFlags & flag == 0 &&
          (await db.rawQuery('''
            SELECT 1 FROM $table r WHERE r.state IN ('draft','pending')
            AND NOT EXISTS(SELECT 1 FROM $table n WHERE n.id=r.id AND n.revision>r.revision)
            LIMIT 1
          ''')).isNotEmpty) {
        throw const AppError('attendanceResolveRequests');
      }
    }
  }

  Future<T> _owner<T>(
    Future<T> Function(DatabaseExecutor) operation, {
    bool write = false,
  }) async {
    _requireSupported();
    access.requireAccess();
    final grant = access.generation;
    final generation = database.generation;
    Future<T> checked(DatabaseExecutor db) async {
      _checkGeneration(generation, grant: grant);
      await access.authorize(db);
      final result = await operation(db);
      _checkGeneration(generation, grant: grant);
      await access.authorize(db);
      if (write) access.touch();
      return result;
    }

    return write
        ? database.transaction(checked, expectedGeneration: generation)
        : database.read(checked);
  }

  void _requireSupported() {
    if (!supported) throw const AppError('attendanceDisabled');
  }

  void _checkGeneration(int generation, {int? grant}) {
    if (database.generation != generation ||
        (grant != null && access.generation != grant)) {
      throw const AppError('attendanceChanged');
    }
  }

  static Future<String> _zone(DatabaseExecutor db) async =>
      (await db.query(
            'store_settings',
            columns: ['time_zone'],
            where: 'id=1',
          )).single['time_zone']
          as String;

  static Future<void> _requireFeature(DatabaseExecutor db, int flag) async {
    if ((await _configurationOn(db)).flags & flag == 0) {
      throw const AppError('attendanceDisabled');
    }
  }

  static Future<EmployeeEffectiveFacts> _eligible(
    DatabaseExecutor db,
    String employee,
    CalendarDate day,
  ) async {
    final facts = await EmployeeService.effectiveAtOn(db, employee, day);
    if (facts == null || !facts.eligible) {
      throw const AppError('attendanceEmployeeIneligible');
    }
    return facts;
  }

  static String _reason(String input) {
    final reason = input.trim();
    if (reason.isEmpty || reason.length > 500) {
      throw const AppError('attendanceReasonRequired');
    }
    return reason;
  }

  static void _operationKey(String key) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{12,96}$').hasMatch(key)) {
      throw const AppError('attendanceChanged');
    }
  }

  /// Rotate cards and reset attendance PINs within the Owner grant. The
  /// opaque card payload contains no employee data and carries no app access.
  Future<String?> setCredential(
    String employee, {
    String? pin,
    bool rotateCard = false,
    bool revokePin = false,
    bool revokeCard = false,
  }) async {
    if ((pin != null && (!RegExp(r'^\d{6,10}$').hasMatch(pin) || revokePin)) ||
        (rotateCard && revokeCard)) {
      throw const AppError('attendancePinFormat');
    }
    final grant = access.generation;
    final generation = database.generation;
    access.requireAccess();
    final salt = pin == null ? null : _hasher.randomBytes(24);
    final verifier = pin == null
        ? null
        : await _hasher.derive('attendance:$pin', salt!);
    _checkGeneration(generation, grant: grant);
    final card = rotateCard
        ? 'SB-A${_hasher.randomBytes(20).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join()}'
        : null;
    return _owner((db) async {
      await _requireFeature(db, AttendanceFlags.attendance);
      final employees = await db.query(
        'employees',
        columns: ['id'],
        where: 'id=?',
        whereArgs: [employee],
      );
      if (employees.isEmpty) {
        throw const AppError('attendanceEmployeeIneligible');
      }
      await db.insert('attendance_credentials', {
        'employee_id': employee,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await db.update(
        'attendance_credentials',
        {
          if (pin != null || revokePin) ...{'verifier': verifier, 'salt': salt},
          if (rotateCard || revokeCard) 'card': card,
          'failures': 0,
          'retry_at': 0,
        },
        where: 'employee_id=?',
        whereArgs: [employee],
      );
      if (database.schemaVersion >= attendanceHistoryVersion) {
        await db.rawUpdate(
          'UPDATE attendance_credentials SET revision=revision+1 WHERE employee_id=?',
          [employee],
        );
      }
      await access.audit(
        db,
        'attendance_credential_changed',
        entityId: employee,
      );
      return card;
    }, write: true);
  }

  Future<({String employee, AttendanceMethod method})?> _verifyCardOrPin(
    DatabaseExecutor db,
    String identifier,
    String pin,
    AttendanceConfiguration policy,
    int now,
  ) async {
    final card = attendanceCardToken.hasMatch(identifier);
    final rows = await db.rawQuery(
      '''
        SELECT c.* FROM attendance_credentials c JOIN employees e ON e.id=c.employee_id
        WHERE ${card ? 'c.card' : 'e.code'}=? LIMIT 1
      ''',
      [card ? identifier : identifier.toUpperCase()],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    final employee = row['employee_id'] as String;
    final method = card ? AttendanceMethod.card : AttendanceMethod.pin;
    if (card && !policy.cardPin) return (employee: employee, method: method);
    if (now < (row['retry_at'] as int) ||
        row['verifier'] == null ||
        !RegExp(r'^\d{6,10}$').hasMatch(pin)) {
      return null;
    }
    final expected = row['verifier'] as Uint8List;
    final salt = row['salt'] as Uint8List;
    final valid = _hasher.equals(
      expected,
      await _hasher.derive('attendance:$pin', salt),
    );
    final priorFailures = row['failures'] as int;
    final failures = valid ? 0 : (priorFailures < 12 ? priorFailures + 1 : 12);
    final seconds = failures < 4 ? 0 : 15 << (failures - 4).clamp(0, 5);
    await db.update(
      'attendance_credentials',
      {
        'failures': failures,
        'retry_at': seconds == 0 ? 0 : now + seconds * 1000,
      },
      where: 'employee_id=?',
      whereArgs: [employee],
    );
    return valid ? (employee: employee, method: method) : null;
  }
}
