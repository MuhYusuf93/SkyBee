import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/employee_schema.dart';
import '../../../data/database/installation_identity.dart';
import '../../management/application/management_service.dart';
import '../domain/employee.dart';
import '../domain/employee_revision_rules.dart';

/// All personnel reads and writes use the existing Owner grant and database
/// lease. The single-store database scopes identities, including the Owner.
final class EmployeeService {
  const EmployeeService(this.database, this.access);

  final DatabaseCoordinator database;
  final ManagementService access;
  static const pageSize = 25;

  static Future<bool> enabledOn(DatabaseExecutor db) async =>
      (await db.query(
        'store_feature_policy',
        columns: ['employee_management_enabled'],
        where: 'id=1',
      )).single['employee_management_enabled'] ==
      1;

  Future<bool> enabled() async {
    if (database.schemaVersion < employeeManagementVersion) return false;
    return _read(enabledOn, requireEnabled: false);
  }

  Future<String> today() => _read(_todayOn);

  Future<String> _todayOn(DatabaseExecutor db) async {
    final settings = (await db.query(
      'store_settings',
      columns: ['time_zone'],
      where: 'id=1',
    )).single;
    return access.clock.today(settings['time_zone'] as String).iso;
  }

  Future<T> _read<T>(
    Future<T> Function(DatabaseExecutor) read, {
    bool requireEnabled = true,
  }) => _run(read, write: false, requireEnabled: requireEnabled);

  Future<T> _run<T>(
    Future<T> Function(DatabaseExecutor) operation, {
    required bool write,
    bool requireEnabled = true,
  }) async {
    access.requireAccess();
    final grant = access.generation;

    Future<void> check(DatabaseExecutor db) async {
      if (access.generation != grant) {
        throw const AppError('managementSessionLockedEnterPinAgain');
      }
      await access.authorize(db);
    }

    Future<T> checked(DatabaseExecutor db) async {
      await check(db);
      if (requireEnabled &&
          (database.schemaVersion < employeeManagementVersion ||
              !await enabledOn(db))) {
        throw const AppError('employeeDisabled');
      }
      final result = await operation(db);
      await check(db);
      if (write) access.touch();
      return result;
    }

    return write ? database.transaction(checked) : database.read(checked);
  }

  /// Lists never select contact, notes or historical data. The keyset mirrors
  /// the binary name/id indexes and remains deterministic for duplicate names.
  Future<EmployeePage> list({
    EmployeeFilter filter = EmployeeFilter.active,
    String search = '',
    String? job,
    EmploymentType? type,
    EmployeeCursor? after,
  }) => _read((db) async {
    final query = normalizeName(search);
    if (query.length > 120) throw const AppError('employeeNameInvalid');
    final where = [
      switch (filter) {
        EmployeeFilter.active ||
        EmployeeFilter.inactive ||
        EmployeeFilter.ended => 'archived=0 AND status=?',
        EmployeeFilter.archived => 'archived=1',
        EmployeeFilter.all => '1=1',
      },
      if (query.isNotEmpty)
        '(instr(name_key,?)>0 OR instr(code,?)>0 OR instr(lower(job),?)>0)',
      if (job != null) 'job=? COLLATE NOCASE',
      if (type != null) 'work_type=?',
      if (after != null) '(name_key,id)>(?,?)',
    ];
    final rows = await db.query(
      'employees',
      columns: [
        'id',
        'code',
        'name',
        'name_key',
        'job',
        'status',
        'archived',
        'account',
      ],
      where: where.join(' AND '),
      whereArgs: [
        if (filter != EmployeeFilter.all && filter != EmployeeFilter.archived)
          filter.name,
        if (query.isNotEmpty) ...[query, query.toUpperCase(), query],
        if (job != null) job.trim(),
        if (type != null) type.name,
        if (after != null) ...[after.nameKey, after.id],
      ],
      orderBy: 'name_key,id',
      limit: pageSize + 1,
    );
    final shown = rows.take(pageSize).toList();
    return (
      rows: shown
          .map(
            (row) => (
              id: row['id'] as String,
              code: row['code'] as String,
              name: row['name'] as String,
              job: row['job'] as String?,
              status: EmploymentStatus.values.byName(row['status'] as String),
              archived: row['archived'] == 1,
              ownerLinked: row['account'] == 'owner',
            ),
          )
          .toList(),
      next: rows.length <= pageSize
          ? null
          : (
              nameKey: shown.last['name_key'] as String,
              id: shown.last['id'] as String,
            ),
    );
  });

  Future<Employee> detail(String id) =>
      _read((db) async => Employee.fromRow(await _current(db, id)));

  Future<EmployeeHistory> history(String id, {int? before}) => _read((
    db,
  ) async {
    final rows = await db.query(
      'employee_revisions',
      where: before == null ? 'employee_id=?' : 'employee_id=? AND revision<?',
      whereArgs: [id, ?before],
      orderBy: 'revision DESC',
      limit: pageSize + 1,
    );
    final shown = rows.take(pageSize).toList();
    return (
      rows: shown.indexed
          .map(
            (entry) => (
              previous: entry.$1 + 1 < rows.length
                  ? Employee.fromRow(rows[entry.$1 + 1])
                  : null,
              snapshot: Employee.fromRow(entry.$2),
              action: EmployeeAction.values.byName(
                entry.$2['action'] as String,
              ),
              recordedAt: entry.$2['recorded_at'] as int,
              actor: entry.$2['actor_role'] as String,
              reason: entry.$2['reason'] as String?,
            ),
          )
          .toList(),
      next: rows.length <= pageSize ? null : shown.last['revision'] as int,
    );
  });

  /// The period's last revision supplies corrected boundaries. Attribute and
  /// Owner-link history still follow their own effective date and revision.
  /// Before a recorded start moved earlier, the period's first known facts
  /// supply the baseline. An ended period remains visible until the next start.
  Future<EmployeeEffectiveFacts?> effectiveAt(String id, CalendarDate day) =>
      _read((db) => effectiveAtOn(db, id, day));

  /// Resolve effective facts within an enclosing authorized database lease.
  static Future<EmployeeEffectiveFacts?> effectiveAtOn(
    DatabaseExecutor db,
    String id,
    CalendarDate day,
  ) async => (await effectiveBatchOn(db, [(id, day)])).single;

  /// Bounded request lists share the same SQL as a point lookup.
  static Future<List<EmployeeEffectiveFacts?>> effectiveBatchOn(
    DatabaseExecutor db,
    List<(String, CalendarDate)> requested, {
    int? throughRevision,
    int? recordedBy,
  }) async {
    if (requested.length > 150) {
      throw ArgumentError.value(requested.length, 'requested');
    }
    if (requested.isEmpty) return [];
    final values = List.filled(requested.length, '(?,?,?)').join(',');
    final history = throughRevision == null
        ? 'employee_revisions'
        : 'employee_history';
    final rows = await db.rawQuery(
      '''
      WITH requested(k,employee,day) AS (VALUES $values),
      ${throughRevision == null ? '' : '''employee_history AS (
        SELECT e.* FROM employee_revisions e WHERE e.revision<=? AND e.recorded_at<=?
        AND EXISTS(SELECT 1 FROM requested q WHERE q.employee=e.employee_id)),'''}
      periods AS (
        SELECT q.*,p.period,p.revision AS boundary_revision,p.ends_on
        FROM requested q JOIN $history p ON p.employee_id=q.employee
        AND p.revision=(
          SELECT r.revision FROM $history r
          WHERE r.employee_id=q.employee AND r.starts_on<=q.day
          AND r.revision=(SELECT n.revision FROM $history n
            WHERE n.employee_id=r.employee_id AND n.period=r.period
            ORDER BY n.revision DESC LIMIT 1)
          ORDER BY r.period DESC,r.revision DESC LIMIT 1)
      ), source AS (
        SELECT p.*,
          COALESCE((
            SELECT r.revision FROM $history r
            WHERE r.employee_id=p.employee AND r.period=p.period
            AND ${_eligibleRevisionSql.replaceAll('employee_revisions', history)}
            ORDER BY r.effective_on DESC,r.revision DESC LIMIT 1
          ), (SELECT r.revision FROM $history r
              WHERE r.employee_id=p.employee AND r.period=p.period ORDER BY r.revision LIMIT 1)
          ) AS recorded_revision
        FROM periods p
      ), facts AS (
        SELECT p.*,
          CASE WHEN recorded.status='ended' AND p.ends_on>p.day THEN (
            SELECT r.revision FROM $history r
            WHERE r.employee_id=p.employee AND r.period=p.period AND r.status<>'ended'
            AND ${_eligibleRevisionSql.replaceAll('employee_revisions', history)}
            ORDER BY r.effective_on DESC,r.revision DESC LIMIT 1
          ) ELSE NULL END AS status_revision
        FROM source p JOIN $history recorded
        ON recorded.employee_id=p.employee AND recorded.revision=p.recorded_revision
      )
      SELECT p.k AS lookup_key,0 AS lookup_source,r.* FROM facts p
        JOIN $history r ON r.employee_id=p.employee AND r.revision=p.boundary_revision
      UNION ALL
      SELECT p.k,1,r.* FROM facts p
        JOIN $history r ON r.employee_id=p.employee AND r.revision=p.recorded_revision
      UNION ALL
      SELECT p.k,2,r.* FROM facts p
        JOIN $history r ON r.employee_id=p.employee AND r.revision=p.status_revision
    ''',
      [
        for (final (index, pair) in requested.indexed) ...[
          index,
          pair.$1,
          pair.$2.iso,
        ],
        if (throughRevision != null) ...[throughRevision, recordedBy!],
      ],
    );
    final sources = List.generate(requested.length, (_) => <int, Employee>{});
    for (final row in rows) {
      sources[row['lookup_key'] as int][row['lookup_source'] as int] =
          Employee.fromRow(row);
    }
    return [
      for (final (index, facts) in sources.indexed)
        if (facts[0] case final boundary?)
          EmployeeEffectiveFacts(
            recordedSnapshot: facts[1]!,
            periodSnapshot: boundary,
            statusSnapshot: facts[2],
            status:
                boundary.endsOn != null &&
                    boundary.endsOn!.compareTo(requested[index].$2.iso) <= 0
                ? EmploymentStatus.ended
                : (facts[2] ?? facts[1]!).status,
          )
        else
          null,
    ];
  }

  static const _eligibleRevisionSql = '''
    r.effective_on<=p.day
    AND NOT (r.revision=2 AND r.action='edited' AND EXISTS(
      SELECT 1 FROM employee_revisions original
      WHERE original.employee_id=r.employee_id AND original.revision=1
        AND original.starts_on<>r.starts_on AND r.effective_on<original.effective_on
        AND original.effective_on>p.day
    ))
    AND NOT (r.revision=1 AND EXISTS(
      SELECT 1 FROM employee_revisions corrected
      WHERE corrected.employee_id=r.employee_id AND corrected.revision=2
        AND corrected.action='edited' AND corrected.starts_on<>r.starts_on
        AND corrected.effective_on<r.effective_on
    ))
  ''';

  /// Original V85 day lookup, for reviewing recorded decisions. New
  /// scheduling and attendance consumers should use [effectiveAt].
  Future<Employee?> asRecordedAt(String id, CalendarDate day) =>
      _read((db) async {
        final rows = await db.query(
          'employee_revisions',
          where: '''employee_id=? AND effective_on<=? AND
            (revision<>1 OR NOT EXISTS(
              SELECT 1 FROM employee_revisions correction
              WHERE correction.employee_id=employee_revisions.employee_id
                AND correction.revision=2 AND correction.action='edited'
                AND correction.starts_on<>employee_revisions.starts_on
                AND correction.effective_on<=?))''',
          whereArgs: [id, day.iso, day.iso],
          orderBy: 'effective_on DESC,revision DESC',
          limit: 1,
        );
        if (rows.isEmpty) return null;
        final snapshot = Employee.fromRow(rows.single);
        return snapshot.startsOn.compareTo(day.iso) <= 0 ? snapshot : null;
      });

  /// A downstream record that has already captured a revision can always
  /// resolve it independently of later edits, offboarding or relinking.
  Future<Employee?> snapshot(String id, int revision) => _read((db) async {
    final rows = await db.query(
      'employee_revisions',
      where: 'employee_id=? AND revision=?',
      whereArgs: [id, revision],
      limit: 1,
    );
    return rows.isEmpty ? null : Employee.fromRow(rows.single);
  });

  Future<Employee?> ownerEmployee() => _read((db) async {
    final rows = await db.query(
      'employees',
      where: "account='owner'",
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final employee = Employee.fromRow(rows.single);
    return employee.eligibleOn(await _todayOn(db)) ? employee : null;
  });

  Future<EmployeeAccessReview> accessReview(String id) => _read((db) async {
    final row = await _current(db, id);
    final linked = row['account'] == 'owner';
    // A shared drawer has no employee identity. Surface the open drawer as
    // store context without attaching it to the linked person.
    final open =
        linked &&
        (await db.rawQuery('''
      SELECT 1 FROM cash_drawer_sessions s WHERE NOT EXISTS(
        SELECT 1 FROM cash_drawer_closures c WHERE c.session_id=s.id) LIMIT 1
    ''')).isNotEmpty;
    return (ownerLinked: linked, drawerOpen: open);
  });

  /// The form retains one UUID across retries. Replaying the same request
  /// reads the original snapshot and cannot clone a profile or audit event.
  Future<Employee> create(EntityId operationId, EmployeeInput input) =>
      _run((db) async {
        final id = operationId.value;
        final today = await _todayOn(db);
        final starts = _date(
          input.startsOn.isEmpty ? today : input.startsOn,
          today,
        );
        final existing = await db.query(
          'employee_revisions',
          where: 'employee_id=? AND revision=1',
          whereArgs: [id],
        );
        final code = input.code.trim().isNotEmpty
            ? _code(input.code)
            : (existing.singleOrNull?['code'] as String?) ??
                  await _automaticCode(db);
        final fields = _fields(input, code);
        if (existing.isNotEmpty) {
          final first = existing.single;
          if (fields.entries.any((field) => first[field.key] != field.value) ||
              (input.startsOn.isNotEmpty && first['starts_on'] != starts)) {
            throw const AppError('employeeChanged');
          }
          return Employee.fromRow(first);
        }
        await _checkCode(db, code, id);
        final row = {
          ...fields,
          'period': 1,
          'status': EmploymentStatus.active.name,
          'archived': 0,
          'starts_on': starts,
          'ends_on': null,
          'account': null,
          'revision': 1,
          'effective_on': starts,
        };
        await db.insert('employees', {'id': id, ...row});
        await _reserveCode(db, code, id);
        await _record(db, id, row, EmployeeAction.created, null);
        return Employee.fromRow({'id': id, ...row});
      }, write: true);

  Future<Employee> edit(String id, int revision, EmployeeInput input) =>
      _change(id, revision, EmployeeAction.edited, (db, row, today) async {
        final code = _code(input.code);
        final fields = _fields(input, code);
        final starts = _date(input.startsOn, today);
        final changedStart = starts != row['starts_on'];
        if (changedStart) {
          await _validatePeriod(db, row, starts, row['ends_on'] as String?);
        }
        final explicitDay = input.effectiveOn.trim().isEmpty
            ? null
            : _date(input.effectiveOn, today);
        // A boundary correction is applied by period lookup. Profile edits
        // use their own announced date even when saved in the same revision.
        final day = explicitDay ?? today;
        if (day.compareTo(starts) < 0) {
          throw const AppError('employeeDateInvalid');
        }
        if (changedStart &&
            explicitDay != null &&
            fields.entries.every((field) => row[field.key] == field.value)) {
          throw const AppError('employeeCorrectionOwnDate');
        }
        final reason = _reason(
          input.reason,
          required: changedStart || day != today,
        );
        await _checkCode(db, code, id);
        await _reserveCode(db, code, id);
        return (
          fields: {...fields, 'starts_on': starts},
          effective: day,
          reason: reason,
        );
      });

  /// Changing employment or archiving can close a current identity link. It
  /// never alters credentials, grants, drawer state or historical actors.
  Future<Employee> lifecycle(
    String id,
    int revision, {
    required EmploymentStatus status,
    required String reason,
    String? date,
    bool archive = false,
    bool acknowledgeAccess = false,
  }) => _run((db) async {
    final row = await _current(db, id, revision: revision);
    final prior = Employee.fromRow(row);
    final today = await _todayOn(db);
    final why = _reason(reason, required: true);
    final rehire =
        prior.status == EmploymentStatus.ended &&
        status == EmploymentStatus.active;
    if ((archive && status == EmploymentStatus.active) ||
        (prior.status == EmploymentStatus.ended &&
            status == EmploymentStatus.inactive) ||
        (prior.archived && archive && status != prior.status)) {
      throw const AppError('employeeLifecycleInvalid');
    }
    final changesAccess =
        prior.ownerLinked && status != EmploymentStatus.active;
    if (changesAccess && !acknowledgeAccess) {
      throw const AppError('employeeConfirmAccess');
    }
    final explicitDate =
        rehire ||
        status == EmploymentStatus.ended &&
            (date != null || prior.endsOn == null);
    final day = explicitDate ? _date(date ?? today, today) : today;
    // A correction updates the end date recorded for this period. The
    // historical decision to offboard still has its own effective revision.
    final correctingEnd =
        prior.status == EmploymentStatus.ended &&
        status == EmploymentStatus.ended &&
        date != null;
    final starts = rehire ? day : prior.startsOn;
    final ends = status != EmploymentStatus.ended
        ? null
        : explicitDate
        ? day
        : prior.endsOn;
    if (rehire && day.compareTo(prior.endsOn!) <= 0) {
      throw const AppError('employeeDateInvalid');
    }
    if (!rehire) await _validatePeriod(db, row, starts, ends);
    if (day.compareTo(starts) < 0) throw const AppError('employeeDateInvalid');
    final action = rehire
        ? EmployeeAction.rehire
        : archive != prior.archived
        ? EmployeeAction.archive
        : EmployeeAction.status;
    return _save(
      db,
      row,
      action,
      {
        'period': prior.period + (rehire ? 1 : 0),
        'status': status.name,
        'archived': archive ? 1 : 0,
        'starts_on': starts,
        'ends_on': ends,
        'account': status == EmploymentStatus.active ? row['account'] : null,
      },
      correctingEnd ? today : day,
      why,
    );
  }, write: true);

  Future<Employee> setOwnerLink(
    String id,
    int revision, {
    required bool linked,
    required String reason,
  }) => _change(
    id,
    revision,
    linked ? EmployeeAction.link : EmployeeAction.unlink,
    (db, row, today) async {
      final employee = Employee.fromRow(row);
      if (linked && !employee.eligibleOn(today)) {
        throw const AppError('employeeLinkIneligible');
      }
      if (linked &&
          (await db.query(
            'employees',
            columns: ['id'],
            where: "account='owner' AND id<>?",
            whereArgs: [id],
            limit: 1,
          )).isNotEmpty) {
        throw const AppError('employeeOwnerAlreadyLinked');
      }
      return (
        fields: {'account': linked ? 'owner' : null},
        effective: today,
        reason: _reason(reason, required: true),
      );
    },
  );

  Future<Employee> _change(
    String id,
    int revision,
    EmployeeAction action,
    Future<({Map<String, Object?> fields, String effective, String? reason})>
    Function(DatabaseExecutor, Map<String, Object?>, String)
    decide,
  ) => _run((db) async {
    final row = await _current(db, id, revision: revision);
    final change = await decide(db, row, await _todayOn(db));
    return _save(
      db,
      row,
      action,
      change.fields,
      change.effective,
      change.reason,
    );
  }, write: true);

  Future<Employee> _save(
    DatabaseExecutor db,
    Map<String, Object?> before,
    EmployeeAction action,
    Map<String, Object?> fields,
    String day,
    String? reason,
  ) async {
    if (fields.entries.every((field) => before[field.key] == field.value)) {
      return Employee.fromRow(before);
    }
    if (day.compareTo(before['effective_on'] as String) < 0) {
      throw const AppError('employeeEffectiveOrder');
    }
    final id = before['id'] as String;
    final revision = before['revision'] as int;
    final after = {
      ...before,
      ...fields,
      'revision': revision + 1,
      'effective_on': day,
    }..remove('id');
    if (!EmployeeRevisionRules.validTransition(before, after, action, reason)) {
      throw const AppError('employeeLifecycleInvalid');
    }
    final changed = await db.update(
      'employees',
      after,
      where: 'id=? AND revision=?',
      whereArgs: [id, revision],
    );
    if (changed != 1) throw const AppError('employeeChanged');
    await _record(db, id, after, action, reason);
    return Employee.fromRow({'id': id, ...after});
  }

  Future<void> _record(
    DatabaseExecutor db,
    String id,
    Map<String, Object?> row,
    EmployeeAction action,
    String? reason,
  ) async {
    final now = access.clock.milliseconds;
    final actor = await InstallationIdentity.current(db, now);
    await db.insert('employee_revisions', {
      ...row,
      'employee_id': id,
      'action': action.name,
      'actor_installation_id': actor,
      'actor_role': ManagementRole.owner.name,
      'recorded_at': now,
      'reason': reason,
    });
    await access.audit(db, 'employee_${action.name}', entityId: id);
  }

  Future<Map<String, Object?>> _current(
    DatabaseExecutor db,
    String id, {
    int? revision,
  }) async {
    final rows = await db.query('employees', where: 'id=?', whereArgs: [id]);
    if (rows.isEmpty) throw const AppError('employeeMissing');
    final row = rows.single;
    if (revision != null && row['revision'] != revision) {
      throw const AppError('employeeChanged');
    }
    return row;
  }

  Future<void> _validatePeriod(
    DatabaseExecutor db,
    Map<String, Object?> row,
    String starts,
    String? ends,
  ) async {
    if (!EmployeeRevisionRules.validPeriod(starts, ends)) {
      throw const AppError('employeeDateInvalid');
    }
    if (row['period'] == 1) return;
    final prior =
        (await db.query(
              'employee_revisions',
              columns: ['ends_on'],
              where: 'employee_id=? AND period=?',
              whereArgs: [row['id'], (row['period'] as int) - 1],
              orderBy: 'revision DESC',
              limit: 1,
            )).single['ends_on']
            as String;
    if (!EmployeeRevisionRules.validPeriod(starts, ends, previousEnd: prior)) {
      throw const AppError('employeeDateInvalid');
    }
  }

  static String _date(String value, String today) {
    try {
      final day = CalendarDate(value.trim()).iso;
      if (day.compareTo(today) <= 0) return day;
    } on FormatException {
      // Report a domain error rather than echoing the input into a message.
    }
    throw const AppError('employeeDateInvalid');
  }

  static String _code(String value) {
    final code = value.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9_-]{1,32}$').hasMatch(code)) {
      throw const AppError('employeeCodeInvalid');
    }
    return code;
  }

  Future<String> _automaticCode(DatabaseExecutor db) async {
    while (true) {
      final code =
          'K-${const IdGenerator().next().value.replaceAll('-', '').substring(0, 10).toUpperCase()}';
      if (await _codeHolder(db, code) == null) return code;
    }
  }

  Future<String?> _codeHolder(DatabaseExecutor db, String code) async =>
      (await db.query(
            'employee_codes',
            columns: ['employee_id'],
            where: 'code=?',
            whereArgs: [code],
          )).singleOrNull?['employee_id']
          as String?;

  Future<void> _checkCode(DatabaseExecutor db, String code, String id) async {
    final holder = await _codeHolder(db, code);
    if (holder != null && holder != id) {
      throw const AppError('employeeCodeDuplicate');
    }
  }

  Future<void> _reserveCode(DatabaseExecutor db, String code, String id) async {
    if (await _codeHolder(db, code) == null) {
      await db.insert('employee_codes', {'code': code, 'employee_id': id});
    }
  }

  static Map<String, Object?> _fields(EmployeeInput input, String code) {
    final name = input.name.trim();
    final phone = input.phone.trim();
    final job = input.job.trim();
    final notes = input.notes.trim();
    if (name.isEmpty || name.length > 120) {
      throw const AppError('employeeNameInvalid');
    }
    if (phone.isNotEmpty &&
        (!RegExp(r'^\+?[0-9() .-]{3,39}$').hasMatch(phone) ||
            RegExp(r'[0-9]').allMatches(phone).length < 3)) {
      throw const AppError('employeePhoneInvalid');
    }
    if (job.length > 80 || notes.length > 1000) {
      throw const AppError('employeeDetailsInvalid');
    }
    return {
      'code': code,
      'name': name,
      'name_key': normalizeName(name),
      'phone': phone.isEmpty ? null : phone,
      'job': job.isEmpty ? null : job,
      'work_type': input.type?.name,
      'notes': notes.isEmpty ? null : notes,
    };
  }

  static String? _reason(String value, {required bool required}) {
    final reason = value.trim();
    if ((required && reason.isEmpty) || reason.length > 500) {
      throw const AppError('employeeReasonInvalid');
    }
    return reason.isEmpty ? null : reason;
  }
}
