import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/exact_sql_sum.dart';
import '../../../data/database/payroll_finance_schema.dart';
import '../../../data/database/payroll_schema.dart';
import '../../attendance/application/attendance_service.dart';
import '../../attendance/domain/work_attendance.dart';
import '../../employees/application/employee_service.dart';
import '../../employees/domain/employee.dart';
import '../../finance/application/finance_service.dart';
import '../../cash_drawer/application/cash_drawer_ledger.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cashier/application/cashier_store.dart';
import '../../management/application/management_service.dart';
import '../domain/payroll.dart';

part 'payroll_calculation.dart';
part 'payroll_settlement.dart';
part 'payroll_finance.dart';
part 'employee_analytics.dart';
part 'employee_analytics_details.dart';
part 'payroll_payment_batch.dart';

typedef PayrollManualDay = ({
  CalendarDate day,
  PayrollUnits units,
  String reason,
});
typedef PayrollComponentInput = ({String id, int? amount, String reason});
typedef PayrollOvertime = ({String id, int rate, String reason});
typedef PayrollAdvanceInput = ({String id, int amount});

/// The user chooses which adjustments and source exceptions to include.
/// Dates with manual inputs replace the corresponding automatic quantities.
final class PayrollInput {
  const PayrollInput({
    this.days = const [],
    this.components = const [],
    this.overtime = const [],
    this.advances = const [],
    this.monthlyOverrides = const {},
    this.componentRevisions = const {},
    this.unitsConfirmed = false,
  });
  final List<PayrollManualDay> days;
  final List<PayrollComponentInput> components;
  final List<PayrollOvertime> overtime;
  final List<PayrollAdvanceInput> advances;
  final Map<String, ({int amount, String reason})> monthlyOverrides;

  /// An explicit choice of one effective revision for the period.
  final Map<String, int> componentRevisions;
  final bool unitsConfirmed;

  Map<String, Object?> toJson() => {
    if (unitsConfirmed) 'unitsConfirmed': true,
    if (componentRevisions.isNotEmpty)
      'componentRevisions': {
        for (final key in componentRevisions.keys.toList()..sort())
          key: componentRevisions[key],
      },
    'days': [
      for (final day in days)
        {'day': day.day.iso, 'units': day.units.toJson(), 'reason': day.reason},
    ],
    'components': [
      for (final c in components)
        {'id': c.id, 'amount': c.amount, 'reason': c.reason},
    ],
    'overtime': [
      for (final o in overtime)
        {'id': o.id, 'rate': o.rate, 'reason': o.reason},
    ],
    'advances': [
      for (final a in advances) {'id': a.id, 'amount': a.amount},
    ],
    'monthlyOverrides': {
      for (final key in monthlyOverrides.keys.toList()..sort())
        key: {
          'amount': monthlyOverrides[key]!.amount,
          'reason': monthlyOverrides[key]!.reason,
        },
    },
  };

  factory PayrollInput.fromJson(Map<String, Object?> value) => PayrollInput(
    unitsConfirmed: value['unitsConfirmed'] == true,
    componentRevisions:
        (value['componentRevisions'] as Map?)?.cast<String, int>() ?? const {},
    days: [
      for (final v in value['days'] as List)
        (
          day: CalendarDate(v['day'] as String),
          units: PayrollUnits.fromJson(v['units'] as Map<String, Object?>),
          reason: v['reason'] as String,
        ),
    ],
    components: [
      for (final v in value['components'] as List)
        (
          id: v['id'] as String,
          amount: v['amount'] as int?,
          reason: v['reason'] as String,
        ),
    ],
    overtime: [
      for (final v in value['overtime'] as List)
        (
          id: v['id'] as String,
          rate: v['rate'] as int,
          reason: v['reason'] as String,
        ),
    ],
    advances: [
      for (final v in value['advances'] as List)
        (id: v['id'] as String, amount: v['amount'] as int),
    ],
    monthlyOverrides: {
      for (final e
          in (value['monthlyOverrides'] as Map<String, Object?>).entries)
        e.key: (
          amount: (e.value as Map)['amount'] as int,
          reason: (e.value as Map)['reason'] as String,
        ),
    },
  );
}

typedef PayrollGrant = ({int database, int owner});
typedef PayrollPage = ({List<PayrollSlip> rows, String? next});

Map<String, Object?> payrollJson(Object? value) =>
    jsonDecode(value as String) as Map<String, Object?>;

final class PayrollSlip {
  PayrollSlip.fromRow(
    Map<String, Object?> row, {
    this.paid = 0,
    this.historical = false,
  }) : id = row['id'] as String,
       employee = row['employee_id'] as String,
       period = row['period_id'] as String,
       employmentPeriod = row['employment_period'] as int,
       revision = row['revision'] as int,
       state = PayrollState.values.byName(row['state'] as String),
       recordedAt = row['recorded_at'] as int,
       reason = row['reason'] as String,
       input = PayrollInput.fromJson(payrollJson(row['input'])),
       snapshot = Map.unmodifiable(payrollJson(row['snapshot']));

  final String id, employee, period, reason;
  final int employmentPeriod, revision, paid, recordedAt;
  final PayrollState state;
  final bool historical;
  final PayrollInput input;
  final Map<String, Object?> snapshot;
  bool get effective =>
      !historical &&
      (state == PayrollState.finalized || state == PayrollState.adjusted);
  List<PayrollLine> get lines => [
    for (final item in snapshot['lines'] as List)
      PayrollLine.fromJson(item as Map<String, Object?>),
  ];
  PayrollTotals get totals => PayrollTotals(lines);
  int? get outstanding => effective ? totals.net - paid : null;
  PayrollPaymentState? get paymentState => switch (outstanding) {
    null => null,
    < 0 => PayrollPaymentState.overpaid,
    0 => PayrollPaymentState.paid,
    _ => paid == 0 ? PayrollPaymentState.unpaid : PayrollPaymentState.partial,
  };
  List<String> get review => (snapshot['review'] as List).cast<String>();
}

/// Owner-only transactions share the existing management and database grants.
/// Journal and drawer postings share the transaction of their payroll source.
final class PayrollService {
  PayrollService(this.database, this.access, this.attendance);

  final DatabaseCoordinator database;
  final ManagementService access;
  final AttendanceService attendance;
  final _ids = const IdGenerator();

  static const _latest = '''NOT EXISTS(SELECT 1 FROM payroll_slips newer
    WHERE newer.id=s.id AND newer.revision>s.revision)''';
  static const _paid =
      '''COALESCE((SELECT SUM(CASE e.kind WHEN 'payment' THEN e.amount
    WHEN 'paymentReversal' THEN -e.amount ELSE 0 END)
    FROM payroll_events e WHERE e.slip_id=s.id),0)''';
  static const _legacyAllocated =
      '''COALESCE((SELECT SUM(CASE e.kind WHEN 'allocation' THEN e.amount
    WHEN 'allocationReversal' THEN -e.amount ELSE 0 END)
    FROM payroll_events e WHERE e.advance_id=a.id),0)''';
  static const _correctionTotal =
      '''COALESCE((SELECT SUM(c.amount-c.previous_amount)
    FROM payroll_allocation_corrections c JOIN payroll_events e ON e.id=c.allocation_id
    WHERE e.advance_id=a.id),0)''';
  static String _allocatedAt(int schema) => schema >= payrollRefinementVersion
      ? '($_legacyAllocated + $_correctionTotal)'
      : _legacyAllocated;

  PayrollGrant get grant =>
      (database: database.generation, owner: access.generation);

  Future<T> _owner<T>(
    Future<T> Function(DatabaseExecutor) operation, {
    bool write = false,
    bool allowDisabled = false,
    bool draftWrite = false,
    PayrollGrant? expected,
  }) async {
    access.requireAccess();
    if (database.schemaVersion < payrollVersion) {
      throw const AppError('payrollDisabled');
    }
    final before = expected ?? grant;
    Future<T> checked(DatabaseExecutor db) async {
      if (grant != before) throw const AppError('payrollChanged');
      await access.authorize(db);
      if (!allowDisabled && !await enabledOn(db)) {
        throw const AppError('payrollDisabled');
      }
      if (!allowDisabled && access.usesLocalOwnerGrant) {
        throw const AppError('storeProfileSensitiveNeedsPin');
      }
      final result = await operation(db);
      if (draftWrite) {
        // The write transaction holds the SQLite write lock. Draft operations
        // cannot change credentials. Check the live in-process grant again at
        // commit, including idle expiry and a concurrent session lock.
        access.requireAccess();
      } else {
        await access.authorize(db);
      }
      if (grant != before) throw const AppError('payrollChanged');
      if (write) access.touch();
      return result;
    }

    return write
        ? database.transaction(checked, expectedGeneration: before.database)
        : database.read(checked);
  }

  Future<bool> enabled() async =>
      database.schemaVersion >= payrollVersion &&
      await _owner(enabledOn, allowDisabled: true);

  static Future<bool> enabledOn(DatabaseExecutor db) async =>
      (await db.query(
        'store_feature_policy',
        columns: ['payroll_enabled'],
        where: 'id=1',
      )).single['payroll_enabled'] ==
      1;

  /// Disabling the feature must leave no unresolved draft, payable or advance.
  static Future<void> preflightDisable(DatabaseExecutor db, int schema) async {
    final blocking = await db.rawQuery('''
      SELECT 1 FROM payroll_slips s WHERE $_latest AND
        (s.state='draft' OR (s.state IN ('finalized','adjusted')
          AND $_paid<>s.net))
      UNION ALL
      SELECT 1 FROM payroll_advances a WHERE a.amount<>${_allocatedAt(schema)} LIMIT 1
    ''');
    if (blocking.isNotEmpty) throw const AppError('payrollUnresolved');
  }

  Future<int> saveRate(
    String employee,
    int period,
    CalendarDate day,
    PayrollRate terms,
    String reason, {
    required int expectedRevision,
    PayrollGrant? expected,
  }) => _owner(
    (db) async {
      terms.validate();
      final facts = await EmployeeService.effectiveAtOn(db, employee, day);
      if (facts?.period != period || facts?.eligible != true) invalidPayroll();
      final latest = await _rateRevisionOn(db, employee, period);
      if (latest != expectedRevision) throw const AppError('payrollChanged');
      await db.insert('payroll_rates', {
        'employee_id': employee,
        'employment_period': period,
        'effective_day': day.iso,
        'revision': latest + 1,
        'terms': jsonEncode(terms.toJson()),
        'reason': payrollText(reason),
        'recorded_at': access.clock.milliseconds,
      });
      await access.audit(db, 'payroll_rate_recorded', entityId: employee);
      return latest + 1;
    },
    write: true,
    expected: expected,
  );

  Future<List<Map<String, Object?>>> rates(
    String employee, {
    int after = 0,
    required int period,
  }) => _owner(
    (db) => db.rawQuery(
      '''SELECT r.*,store.currency_code AS currency
      FROM payroll_rates r CROSS JOIN store_settings store WHERE store.id=1
      AND r.employee_id=? AND r.employment_period=? AND r.revision>?
      ORDER BY r.revision LIMIT 40''',
      [employee, period, after],
    ),
  );

  Future<int> rateRevision(String employee, int period) =>
      _owner((db) => _rateRevisionOn(db, employee, period));

  Future<int> _rateRevisionOn(
    DatabaseExecutor db,
    String employee,
    int period,
  ) async =>
      (await db.rawQuery(
            '''
        SELECT COALESCE(MAX(revision),0) AS revision FROM payroll_rates
        WHERE employee_id=? AND employment_period=?
      ''',
            [employee, period],
          )).single['revision']
          as int;

  Future<String> saveComponent(
    PayrollComponent terms,
    String reason, {
    String? id,
    int expectedRevision = 0,
    bool active = true,
    CalendarDate? effectiveDay,
    PayrollGrant? expected,
  }) => _owner(
    (db) async {
      terms.validate();
      final key = id ?? _ids.next().value;
      final last = await _componentOn(db, key);
      if ((last?['revision'] ?? 0) != expectedRevision) {
        throw const AppError('payrollChanged');
      }
      await db.insert('payroll_components', {
        'id': key,
        'revision': expectedRevision + 1,
        'terms': jsonEncode(terms.toJson()),
        'active': active ? 1 : 0,
        'reason': payrollText(reason),
        'recorded_at': access.clock.milliseconds,
        if (database.schemaVersion >= payrollRefinementVersion)
          'effective_day': effectiveDay?.iso,
      });
      await access.audit(db, 'payroll_component_recorded', entityId: key);
      return key;
    },
    write: true,
    expected: expected,
  );

  Future<Map<String, Object?>?> _componentOn(
    DatabaseExecutor db,
    String id,
  ) async => (await db.query(
    'payroll_components',
    where: 'id=?',
    whereArgs: [id],
    orderBy: 'revision DESC',
    limit: 1,
  )).singleOrNull;

  Future<List<Map<String, Object?>>> componentHistory(
    String id, {
    int? before,
  }) => _owner(
    (db) => db.query(
      'payroll_components',
      where: before == null ? 'id=?' : 'id=? AND revision<?',
      whereArgs: [id, ?before],
      orderBy: 'revision DESC',
      limit: 41,
    ),
  );

  /// Load the applicable timeline in one round trip. Undated V89 revisions
  /// form the compatibility baseline until the first explicit date.
  Future<Map<String, List<Map<String, Object?>>>> _componentTimelines(
    DatabaseExecutor db,
    Set<String> ids,
    String last,
  ) async {
    if (ids.isEmpty) return {};
    final parameters = List.filled(ids.length, '?').join(',');
    final dated = database.schemaVersion >= payrollRefinementVersion;
    final rows = await db.rawQuery(
      '''SELECT c.* FROM payroll_components c
      WHERE c.id IN ($parameters)
      ${dated ? 'AND (c.effective_day IS NULL OR c.effective_day<=?)' : ''}
      AND NOT EXISTS (SELECT 1 FROM payroll_components n
        WHERE n.id=c.id AND n.revision>c.revision
        ${dated ? 'AND n.effective_day IS c.effective_day' : ''})
      ORDER BY c.id,${dated ? 'c.effective_day,' : ''}c.revision''',
      [...ids, if (dated) last],
    );
    final grouped = <String, List<Map<String, Object?>>>{};
    for (final row in rows) {
      (grouped[row['id'] as String] ??= []).add(row);
    }
    return grouped;
  }

  Future<List<Map<String, Object?>>> components({
    String after = '',
    bool activeOnly = false,
  }) => _owner(
    (db) => db.rawQuery(
      '''
        SELECT c.*,store.currency_code AS currency FROM payroll_components c
        CROSS JOIN store_settings store WHERE store.id=1 AND c.id>? AND NOT EXISTS(
          SELECT 1 FROM payroll_components n WHERE n.id=c.id AND n.revision>c.revision)
        ${activeOnly ? 'AND c.active=1' : ''}
        ORDER BY c.id LIMIT 40
      ''',
      [after],
    ),
  );

  Future<PayrollComponent> component(String id) => _owner((db) async {
    final row = await _componentOn(db, id);
    if (row == null || row['active'] != 1) invalidPayroll();
    return PayrollComponent.fromJson(payrollJson(row['terms']));
  });

  Future<String> createPeriod(
    String id,
    PayrollPeriod period, {
    PayrollGrant? expected,
    bool reuseEquivalent = false,
  }) => _owner(
    (db) async {
      EntityId(id);
      final existing = await _periodOn(db, id, optional: true);
      if (existing != null) {
        if (existing['first_day'] != period.first.iso ||
            existing['last_day'] != period.last.iso ||
            existing['frequency'] != period.frequency.name ||
            existing['source'] != period.source.name ||
            existing['paid_leave_days'] != (period.paidLeaveDays ? 1 : 0)) {
          throw const AppError('payrollChanged');
        }
        return id;
      }
      final zone = await _zone(db);
      if (reuseEquivalent) {
        final matching = await db.query(
          'payroll_periods',
          columns: ['id'],
          where: '''first_day=? AND last_day=? AND zone=? AND frequency=?
            AND source=? AND paid_leave_days=?''',
          whereArgs: [
            period.first.iso,
            period.last.iso,
            zone,
            period.frequency.name,
            period.source.name,
            period.paidLeaveDays ? 1 : 0,
          ],
          limit: 2,
        );
        if (matching.length > 1) throw const AppError('payrollReviewRequired');
        if (matching.isNotEmpty) return matching.single['id'] as String;
      }
      await db.insert('payroll_periods', {
        'id': id,
        'first_day': period.first.iso,
        'last_day': period.last.iso,
        'zone': zone,
        'frequency': period.frequency.name,
        'source': period.source.name,
        'paid_leave_days': period.paidLeaveDays ? 1 : 0,
        'recorded_at': access.clock.milliseconds,
      });
      await access.audit(db, 'payroll_period_created', entityId: id);
      return id;
    },
    write: true,
    expected: expected,
  );

  Future<List<Map<String, Object?>>> periods({(String, String)? after}) =>
      _owner(
        (db) => db.query(
          'payroll_periods',
          where: after == null ? null : '(first_day,id)<(?,?)',
          whereArgs: after == null ? null : [after.$1, after.$2],
          orderBy: 'first_day DESC,id DESC',
          limit: 40,
        ),
      );

  Future<Map<String, Object?>?> _periodOn(
    DatabaseExecutor db,
    String id, {
    bool optional = false,
  }) async {
    final row = (await db.query(
      'payroll_periods',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (row == null && !optional) invalidPayroll();
    return row;
  }

  Future<String> _zone(DatabaseExecutor db) async =>
      (await db.query(
            'store_settings',
            columns: ['time_zone'],
            where: 'id=1',
          )).single['time_zone']
          as String;

  Future<PayrollPage> slips(
    String period, {
    String after = '',
    PayrollState? state,
    String? employee,
  }) => _owner(
    (db) =>
        _slipsOn(db, period, after: after, state: state, employee: employee),
  );

  Future<PayrollPage> _slipsOn(
    DatabaseExecutor db,
    String period, {
    required String after,
    PayrollState? state,
    String? employee,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT s.*, $_paid AS paid FROM payroll_slips s
      WHERE s.period_id=? AND s.id>? AND $_latest
      ${state == null ? '' : 'AND s.state=?'}
      ${employee == null ? '' : 'AND s.employee_id=?'}
      ORDER BY s.id LIMIT 41
    ''',
      [period, after, if (state != null) state.name, ?employee],
    );
    return (
      rows: rows
          .take(40)
          .map((r) => PayrollSlip.fromRow(r, paid: r['paid'] as int))
          .toList(),
      next: rows.length > 40 ? rows[39]['id'] as String : null,
    );
  }

  Future<PayrollSlip> detail(String id, {int? revision}) => _owner(
    (db) => _slipOn(db, id, revision: revision, historical: revision != null),
  );

  Future<PayrollSlip> _slipOn(
    DatabaseExecutor db,
    String id, {
    int? revision,
    bool historical = false,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT s.*, $_paid AS paid FROM payroll_slips s WHERE s.id=?
      ${revision == null ? '' : 'AND s.revision=?'} ORDER BY s.revision DESC LIMIT 1
    ''',
      [id, ?revision],
    );
    if (rows.isEmpty) invalidPayroll();
    final row = rows.single;
    return PayrollSlip.fromRow(
      row,
      paid: row['paid'] as int,
      historical: historical,
    );
  }

  Future<List<Map<String, Object?>>> events(String id, {int? before}) => _owner(
    (db) => db.rawQuery(
      '''SELECT e.*,
      EXISTS(SELECT 1 FROM payroll_events r WHERE r.reverses=e.id) AS was_reversed
      FROM payroll_events e WHERE e.slip_id=?
      ${before == null ? '' : 'AND e.sequence<?'} ORDER BY e.sequence DESC LIMIT 40''',
      [id, ?before],
    ),
  );

  Future<List<Map<String, Object?>>> allocationHistory(
    String slip, {
    int? through,
    (int, String)? before,
  }) => _owner(
    (db) => database.schemaVersion < payrollRefinementVersion
        ? Future.value(const [])
        : db.rawQuery(
            '''SELECT c.*,e.advance_id FROM payroll_allocation_corrections c
              JOIN payroll_events e ON e.id=c.allocation_id WHERE c.slip_id=?
              ${through == null ? '' : 'AND c.slip_revision<=?'}
              ${before == null ? '' : 'AND (c.slip_revision<? OR (c.slip_revision=? AND c.allocation_id>?))'}
              ORDER BY c.slip_revision DESC,c.allocation_id LIMIT 40''',
            [
              slip,
              ?through,
              if (before != null) ...[before.$1, before.$1, before.$2],
            ],
          ),
  );

  Future<List<Map<String, Object?>>> componentOptions(
    String slipId,
    String componentId,
  ) => _owner((db) async {
    final slip = await _slipOn(db, slipId);
    final dates = slip.snapshot['employment'] as List;
    final first = (dates.first as List).first as String;
    final last = (dates.last as List).first as String;
    final rows =
        (await _componentTimelines(db, {componentId}, last))[componentId] ??
        const [];
    bool prior(Map<String, Object?> row) =>
        row['effective_day'] == null ||
        (row['effective_day'] as String).compareTo(first) <= 0;
    return [?rows.where(prior).lastOrNull, ...rows.where((row) => !prior(row))];
  });

  Future<void> recheck(PayrollGrant expected) =>
      _owner((_) async {}, expected: expected);

  /// Carry forward reusable formulas only for the same employee and employment
  /// period. An Owner initiates the copy, then reviews prices and quantities.
  Future<List<PayrollComponentInput>> recurringComponents(
    String slipId,
  ) => _owner((db) async {
    final current = await _slipOn(db, slipId);
    final cycle = (await _periodOn(db, current.period))!;
    final rows = await db.rawQuery(
      '''
      SELECT s.input FROM payroll_slips s JOIN payroll_periods p ON p.id=s.period_id
      WHERE s.employee_id=? AND s.employment_period=? AND s.state IN ('finalized','adjusted')
        AND p.last_day<? AND $_latest ORDER BY p.last_day DESC,s.id DESC LIMIT 1
    ''',
      [current.employee, current.employmentPeriod, cycle['first_day']],
    );
    if (rows.isEmpty) return [];
    final previous = PayrollInput.fromJson(payrollJson(rows.single['input']));
    final result = <PayrollComponentInput>[];
    final applicable = await _componentTimelines(
      db,
      previous.components.map((entry) => entry.id).toSet(),
      cycle['first_day'] as String,
    );
    for (final entry in previous.components) {
      final component = applicable[entry.id]?.lastOrNull;
      if (component == null || component['active'] != 1) continue;
      final terms = PayrollComponent.fromJson(payrollJson(component['terms']));
      if (terms.recurring &&
          terms.basis != PayrollBasis.manual &&
          terms.basis != PayrollBasis.salesPercent) {
        result.add((id: entry.id, amount: null, reason: 'payrollRecurring'));
      }
    }
    return result;
  });

  Future<List<AttendanceAdministrativeRow>> approvedOvertime(String slipId) =>
      _owner((db) async {
        final current = await _slipOn(db, slipId);
        final facts = await attendance.payrollFactsOn(
          db,
          current.employee,
          CalendarDate(current.snapshot['first'] as String),
          CalendarDate(current.snapshot['last'] as String),
        );
        return facts.decisions
            .where(
              (row) =>
                  row.kind == 'overtime' &&
                  row.decision == WorkDecision.approved &&
                  !row.conflict,
            )
            .toList();
      });

  /// One consistent read for the selected export. Each lookup stays bounded
  /// and the cap prevents an export from draining memory on small devices.
  Future<List<PayrollSlip>> exportPeriod(
    String period, {
    PayrollState? state,
    String? employee,
    required PayrollGrant expected,
  }) => _owner((db) async {
    final result = <PayrollSlip>[];
    String? cursor = '';
    while (cursor != null) {
      final page = await _slipsOn(
        db,
        period,
        after: cursor,
        state: state,
        employee: employee,
      );
      result.addAll(page.rows);
      if (result.length > 1500) throw const AppError('m59FileLimit');
      cursor = page.next;
    }
    return result;
  }, expected: expected);
}
