part of 'attendance_service.dart';

extension AttendanceEvents on AttendanceService {
  Future<AttendanceResult> recordSelf({
    required String identity,
    required String pin,
    required AttendanceAction action,
    required String operationKey,
  }) async {
    _requireSupported();
    AttendanceService._operationKey(operationKey);
    final identifier = identity.trim();
    if (identifier.isEmpty || identifier.length > 80) {
      throw const AppError('attendanceCredentialInvalid');
    }
    final generation = database.generation;
    final result = await database.transaction((db) async {
      final policy = await AttendanceService._configurationOn(db);
      if (policy.flags & AttendanceFlags.attendance == 0) {
        throw const AppError('attendanceDisabled');
      }
      final at = access.clock.milliseconds;
      final credential = await _verifyCardOrPin(
        db,
        identifier,
        pin,
        policy,
        at,
      );
      _checkGeneration(generation);
      if (credential == null) return null;
      return _eventOn(
        db,
        policy,
        credential.employee,
        action,
        operationKey,
        credential.method,
        at,
      );
    }, expectedGeneration: generation);
    if (result == null) throw const AppError('attendanceCredentialInvalid');
    return result;
  }

  Future<AttendanceResult> recordOwner({
    required AttendanceAction action,
    required String operationKey,
  }) => _owner((db) async {
    AttendanceService._operationKey(operationKey);
    await AttendanceService._requireFeature(db, AttendanceFlags.attendance);
    final now = access.clock.milliseconds;
    final day = access.clock.dateAt(now, await AttendanceService._zone(db));
    final rows = await db.query(
      'employees',
      columns: ['id'],
      where: "account='owner'",
    );
    if (rows.isEmpty) throw const AppError('attendanceEmployeeIneligible');
    final employee = rows.single['id'] as String;
    final facts = await AttendanceService._eligible(db, employee, day);
    if (!facts.ownerLinked) {
      throw const AppError('attendanceEmployeeIneligible');
    }
    return _eventOn(
      db,
      await AttendanceService._configurationOn(db),
      employee,
      action,
      operationKey,
      AttendanceMethod.ownerAccount,
      now,
    );
  }, write: true);

  /// Enter a real historical interval atomically. This can fill a documented
  /// gap even after a later, disjoint session has already been recorded.
  Future<AttendanceResult> recordManualInterval({
    required String employee,
    required int start,
    required int end,
    required String operationKey,
    required String reason,
  }) => _owner((db) async {
    AttendanceService._operationKey(operationKey);
    final why = AttendanceService._reason(reason);
    final now = access.clock.milliseconds;
    if (end <= start || end > now) {
      throw const AppError('attendanceInvalidTime');
    }
    final secondKey = '$operationKey-return';
    final previous = await db.rawQuery(
      '''
      SELECT s.*,a.actual_at AS start_event,b.actual_at AS end_event,a.reason AS operation_reason
      FROM attendance_event_revisions a JOIN attendance_event_revisions b ON b.session_id=a.session_id
      JOIN attendance_sessions s ON s.id=a.session_id WHERE a.operation_key=? AND b.operation_key=?
    ''',
      [operationKey, secondKey],
    );
    if (previous.isNotEmpty) {
      final row = previous.single;
      if (row['employee_id'] != employee ||
          row['start_event'] != start ||
          row['end_event'] != end ||
          row['operation_reason'] != why) {
        throw const AppError('attendanceChanged');
      }
      return _result(db, row, AttendanceAction.leave);
    }
    await AttendanceService._requireFeature(db, AttendanceFlags.attendance);
    final zone = await AttendanceService._zone(db);
    final row = await _newSession(
      db,
      await AttendanceService._configurationOn(db),
      employee,
      access.clock.dateAt(start, zone),
      start,
      zone,
      null,
      closedAt: end,
    );
    await db.insert('attendance_sessions', row);
    for (final (number, key, action, time) in [
      (1, operationKey, AttendanceAction.arrive, start),
      (2, secondKey, AttendanceAction.leave, end),
    ]) {
      await db.insert('attendance_event_revisions', {
        'session_id': row['id'],
        'event_no': number,
        'version': 1,
        'session_revision': number,
        'operation_key': key,
        'action': action.name,
        'actual_at': time,
        'recorded_at': now,
        'offset_minutes': workOffset(time, zone),
        'method': AttendanceMethod.manual.name,
        'actor': 'owner',
        'reason': why,
        'clock_alert': 0,
      });
    }
    await access.audit(
      db,
      'attendance_manual_interval',
      entityId: row['id'] as String,
    );
    return _result(db, row, AttendanceAction.leave);
  }, write: true);

  Future<AttendanceResult> recordManual({
    required String employee,
    required AttendanceAction action,
    required String operationKey,
    required int actualAt,
    required String reason,
    CalendarDate? workDay,
    String? sessionId,
  }) => _owner((db) async {
    AttendanceService._operationKey(operationKey);
    if (actualAt > access.clock.milliseconds) {
      throw const AppError('attendanceInvalidTime');
    }
    return _eventOn(
      db,
      await AttendanceService._configurationOn(db),
      employee,
      action,
      operationKey,
      AttendanceMethod.manual,
      actualAt,
      reason: AttendanceService._reason(reason),
      workDay: workDay,
      requestedSession: sessionId,
    );
  }, write: true);

  Future<AttendanceResult> _eventOn(
    DatabaseExecutor db,
    AttendanceConfiguration policy,
    String employee,
    AttendanceAction action,
    String operation,
    AttendanceMethod method,
    int actual, {
    String? reason,
    CalendarDate? workDay,
    String? requestedSession,
  }) async {
    final duplicate = await db.rawQuery(
      '''
      SELECT s.*,e.action,e.method,e.actual_at,e.reason FROM attendance_event_revisions e
      JOIN attendance_sessions s ON s.id=e.session_id WHERE e.operation_key=?
    ''',
      [operation],
    );
    if (duplicate.isNotEmpty) {
      final previous = duplicate.single;
      if (previous['employee_id'] != employee ||
          previous['action'] != action.name ||
          previous['method'] != method.name ||
          (method == AttendanceMethod.manual &&
              (previous['actual_at'] != actual ||
                  previous['reason'] != reason))) {
        throw const AppError('attendanceChanged');
      }
      return _result(db, previous, action);
    }

    final active = await db.query(
      'attendance_sessions',
      where: "employee_id=? AND state IN ('working','resting')",
      whereArgs: [employee],
    );
    final current = active.singleOrNull;
    if (requestedSession != null && requestedSession != current?['id']) {
      throw const AppError('attendanceChanged');
    }
    final zone =
        current?['zone'] as String? ?? await AttendanceService._zone(db);
    final actualDay = access.clock.dateAt(actual, zone);
    final isNew = action == AttendanceAction.arrive;
    if (isNew ? current != null : current == null) {
      throw const AppError('attendanceEventState');
    }
    if (isNew && policy.flags & AttendanceFlags.attendance == 0) {
      throw const AppError('attendanceDisabled');
    }
    if (!isNew && method != AttendanceMethod.manual) {
      final valid = await AttendanceService._eligible(db, employee, actualDay);
      if (valid.period != current!['period']) {
        throw const AppError('attendanceOwnerReview');
      }
    }
    final now = access.clock.milliseconds;
    if (actual > now) throw const AppError('attendanceInvalidTime');
    final elapsed = access.clock.elapsedMilliseconds;
    final previousClock = _lastClock;
    final clockAlert =
        method != AttendanceMethod.manual &&
        previousClock != null &&
        previousClock.generation == database.generation &&
        ((now - previousClock.wall) - (elapsed - previousClock.elapsed)).abs() >
            120000;
    final event = <String, Object?>{
      'operation_key': operation,
      'action': action.name,
      'version': 1,
      'actual_at': actual,
      'recorded_at': now,
      'offset_minutes': workOffset(actual, zone),
      'method': method.name,
      'actor':
          method == AttendanceMethod.manual ||
              method == AttendanceMethod.ownerAccount
          ? 'owner'
          : 'employee',
      'reason': reason,
      'clock_alert': clockAlert ? 1 : 0,
    };
    if (isNew) {
      final row = await _newSession(
        db,
        policy,
        employee,
        actualDay,
        actual,
        zone,
        workDay,
      );
      final id = row['id'];
      await db.insert('attendance_sessions', row);
      await db.insert('attendance_event_revisions', {
        ...event,
        'session_id': id,
        'event_no': 1,
        'session_revision': 1,
      });
    } else {
      final id = current!['id'] as String;
      final effective = await attendanceEventsOn(db, id);
      final totals = attendanceTotals(current, [...effective, event]);
      await _verifyIntervalOn(
        db,
        employee,
        id,
        totals.first,
        totals.last,
        totals.state,
      );
      await db.insert('attendance_event_revisions', {
        ...event,
        'session_id': id,
        'event_no': effective.length + 1,
        'session_revision': (current['revision'] as int) + 1,
      });
      await _updateSessionOn(db, current, totals);
    }
    _lastClock = (generation: database.generation, wall: now, elapsed: elapsed);
    final updated = (await db.rawQuery(
      '''
      SELECT s.* FROM attendance_event_revisions e
      JOIN attendance_sessions s ON s.id=e.session_id WHERE e.operation_key=?
    ''',
      [operation],
    )).single;
    if (method == AttendanceMethod.manual ||
        method == AttendanceMethod.ownerAccount) {
      await access.audit(
        db,
        'attendance_${action.name}',
        entityId: updated['id'] as String,
      );
    }
    return _result(db, updated, action);
  }

  Future<Map<String, Object?>> _newSession(
    DatabaseExecutor db,
    AttendanceConfiguration policy,
    String employee,
    CalendarDate actualDay,
    int actual,
    String zone,
    CalendarDate? workDay, {
    int? closedAt,
  }) async {
    final mode = policy.flags & AttendanceFlags.schedule == 0
        ? WorkMode.free
        : policy.mode;
    WorkOccurrence? occurrence;
    if (mode != WorkMode.free) {
      final today = await _occurrencesOn(
        db,
        employee,
        workDay ?? actualDay,
        zone,
      );
      final previous = workDay == null
          ? await _occurrencesOn(db, employee, moveWorkDay(actualDay, -1), zone)
          : <WorkOccurrence>[];
      final within = [
        ...previous,
        ...today,
      ].where((v) => v.start <= actual && actual < v.end);
      if (within.length > 1) throw const AppError('attendanceScheduleOverlap');
      final next = today.where((v) => v.start > actual).firstOrNull;
      occurrence =
          within.firstOrNull ??
          next ??
          (today.length == 1 ? today.single : null);
    }
    final day = occurrence?.day ?? workDay ?? actualDay;
    if (day != actualDay && moveWorkDay(day, 1) != actualDay) {
      throw const AppError('attendanceInvalidTime');
    }
    final facts = await AttendanceService._eligible(db, employee, day);
    final actualFacts = day == actualDay
        ? facts
        : await AttendanceService._eligible(db, employee, actualDay);
    if (actualFacts.period != facts.period) {
      throw const AppError('attendanceEmployeeIneligible');
    }
    await _verifyIntervalOn(
      db,
      employee,
      null,
      actual,
      closedAt ?? actual,
      closedAt == null ? AttendanceState.working : AttendanceState.closed,
    );
    final shift = occurrence?.shift;
    final allowBreaks = policy.flags & AttendanceFlags.breaks != 0;
    return {
      'id': _ids.next().value,
      'employee_id': employee,
      'work_day': day.iso,
      'zone': zone,
      'period': facts.period,
      'recorded_revision': facts.recordedSnapshot.revision,
      'period_revision': facts.periodSnapshot.revision,
      'recorded_status': facts.status.name,
      'status_revision': facts.statusSnapshot?.revision,
      'mode': mode.name,
      'assignment_id': occurrence?.id,
      'assignment_revision': occurrence?.revision,
      'scheduled_start': occurrence?.start,
      'scheduled_end': occurrence?.end,
      'break_mode':
          (allowBreaks ? shift?.breakMode ?? WorkBreak.actual : WorkBreak.none)
              .name,
      'break_minutes': allowBreaks ? shift?.breakMinutes ?? 0 : 0,
      'late_grace': shift?.lateGrace ?? 0,
      'early_grace': shift?.earlyGrace ?? 0,
      'overtime':
          policy.flags & AttendanceFlags.overtime != 0 &&
              shift?.overtime == true
          ? 1
          : 0,
      'first_at': actual,
      'last_at': closedAt ?? actual,
      'revision': closedAt == null ? 1 : 2,
      'state': closedAt == null
          ? AttendanceState.working.name
          : AttendanceState.closed.name,
    };
  }

  Future<void> correctEvent({
    required String sessionId,
    required int expectedRevision,
    required int eventNo,
    required int actualAt,
    required String operationKey,
    required String reason,
  }) => _owner((db) async {
    AttendanceService._operationKey(operationKey);
    final why = AttendanceService._reason(reason);
    final duplicate = await db.query(
      'attendance_event_revisions',
      where: 'operation_key=?',
      whereArgs: [operationKey],
    );
    if (duplicate.isNotEmpty) {
      final prior = duplicate.single;
      if (prior['session_id'] == sessionId &&
          prior['event_no'] == eventNo &&
          prior['actual_at'] == actualAt &&
          prior['reason'] == why) {
        return;
      }
      throw const AppError('attendanceChanged');
    }
    final row = await _sessionOn(db, sessionId, expectedRevision);
    final effective = (await attendanceEventsOn(db, sessionId)).toList();
    if (eventNo < 1 ||
        eventNo > effective.length ||
        actualAt > access.clock.milliseconds) {
      throw const AppError('attendanceInvalidTime');
    }
    final prior = effective[eventNo - 1];
    final zone = row['zone'] as String;
    final replacement = {
      ...prior,
      'version': (prior['version'] as int) + 1,
      'operation_key': operationKey,
      'session_revision': (row['revision'] as int) + 1,
      'actual_at': actualAt,
      'recorded_at': access.clock.milliseconds,
      'offset_minutes': workOffset(actualAt, zone),
      'method': AttendanceMethod.manual.name,
      'actor': 'owner',
      'reason': why,
    };
    effective[eventNo - 1] = replacement;
    final totals = attendanceTotals(row, effective);
    final workDay = CalendarDate(row['work_day'] as String);
    final startDay = access.clock.dateAt(totals.first, zone);
    if (workDay != startDay && moveWorkDay(workDay, 1) != startDay) {
      throw const AppError('attendanceInvalidTime');
    }
    await _verifyIntervalOn(
      db,
      row['employee_id'] as String,
      sessionId,
      totals.first,
      totals.last,
      totals.state,
    );
    await db.insert('attendance_event_revisions', replacement);
    await _updateSessionOn(db, row, totals);
    await access.audit(db, 'attendance_event_corrected', entityId: sessionId);
  }, write: true);

  Future<void> reverseSession(
    String id,
    int revision,
    String operation,
    String reason,
  ) => _owner((db) async {
    AttendanceService._operationKey(operation);
    final why = AttendanceService._reason(reason);
    final duplicates = await db.query(
      'attendance_reversals',
      where: 'operation_key=?',
      whereArgs: [operation],
    );
    if (duplicates.isNotEmpty) {
      if (duplicates.single['session_id'] == id &&
          duplicates.single['reason'] == why) {
        return;
      }
      throw const AppError('attendanceChanged');
    }
    final row = await _sessionOn(db, id, revision);
    await db.insert('attendance_reversals', {
      'session_id': id,
      'operation_key': operation,
      'recorded_at': access.clock.milliseconds,
      'reason': why,
    });
    await db.update(
      'attendance_sessions',
      {
        'state': AttendanceState.reversed.name,
        'revision': (row['revision'] as int) + 1,
      },
      where: 'id=?',
      whereArgs: [id],
    );
    await access.audit(db, 'attendance_session_reversed', entityId: id);
  }, write: true);

  Future<List<Map<String, Object?>>> attendanceHistory(
    String session, {
    int? event,
    int? version,
  }) => _owner(
    (db) => db.query(
      'attendance_event_revisions',
      where: event == null
          ? 'session_id=?'
          : 'session_id=? AND (event_no,version)>(?,?)',
      whereArgs: [
        session,
        if (event != null) ...[event, version!],
      ],
      orderBy: 'event_no,version',
      limit: 50,
    ),
  );

  Future<AttendanceResult> _result(
    DatabaseExecutor db,
    Map<String, Object?> row,
    AttendanceAction action,
  ) async => (
    sessionId: row['id'] as String,
    state: AttendanceState.values.byName(row['state'] as String),
    conflict: await _sessionConflictOn(db, row),
    cashierOpen:
        action == AttendanceAction.leave &&
        (await db.rawQuery('''
        SELECT 1 FROM cash_drawer_sessions s WHERE NOT EXISTS(
          SELECT 1 FROM cash_drawer_closures c WHERE c.session_id=s.id) LIMIT 1
      ''')).isNotEmpty,
  );
}

Future<Map<String, Object?>> _sessionOn(
  DatabaseExecutor db,
  String id,
  int revision,
) async {
  final rows = await db.query(
    'attendance_sessions',
    where: "id=? AND revision=? AND state<>'reversed'",
    whereArgs: [id, revision],
  );
  if (rows.isEmpty) throw const AppError('attendanceChanged');
  return rows.single;
}

Future<void> _updateSessionOn(
  DatabaseExecutor db,
  Map<String, Object?> row,
  AttendanceTotals totals,
) async {
  await db.update(
    'attendance_sessions',
    {
      'first_at': totals.first,
      'last_at': totals.last,
      'state': totals.state.name,
      'revision': (row['revision'] as int) + 1,
    },
    where: 'id=?',
    whereArgs: [row['id']],
  );
}

Future<void> _verifyIntervalOn(
  DatabaseExecutor db,
  String employee,
  String? id,
  int first,
  int last,
  AttendanceState state,
) async {
  final conflict = await db.rawQuery(
    '''
    SELECT 1 FROM attendance_sessions
    WHERE employee_id=? AND state<>'reversed' ${id == null ? '' : 'AND id<>?'}
      AND (state<>'closed' OR last_at>?)
      AND (?=0 OR first_at<?)
    LIMIT 1
  ''',
    [employee, ?id, first, state == AttendanceState.closed ? 1 : 0, last],
  );
  if (conflict.isNotEmpty) throw const AppError('attendanceSessionOverlap');
}

Future<List<Map<String, Object?>>> attendanceEventsOn(
  DatabaseExecutor db,
  String id,
) => db.rawQuery(
  '''
      SELECT e.* FROM attendance_event_revisions e WHERE e.session_id=?
      AND NOT EXISTS(SELECT 1 FROM attendance_event_revisions n
        WHERE n.session_id=e.session_id AND n.event_no=e.event_no AND n.version>e.version)
      ORDER BY e.event_no
    ''',
  [id],
);

AttendanceTotals attendanceTotals(
  Map<String, Object?> session,
  Iterable<Map<String, Object?>> events,
) => replayAttendance(
  events.map(
    (row) => (
      action: AttendanceAction.values.byName(row['action'] as String),
      at: row['actual_at'] as int,
      clockAlert: row['clock_alert'] == 1,
    ),
  ),
  breakMode: WorkBreak.values.byName(session['break_mode'] as String),
  breakMinutes: session['break_minutes'] as int,
  scheduledStart: session['scheduled_start'] as int?,
  scheduledEnd: session['scheduled_end'] as int?,
  lateGrace: session['late_grace'] as int,
  earlyGrace: session['early_grace'] as int,
  overtime: session['overtime'] == 1,
);
