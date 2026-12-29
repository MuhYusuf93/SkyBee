import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../attendance/application/attendance_service.dart';
import '../domain/payroll.dart';
import 'payroll_service.dart';

/// Staging independently checks monetary arithmetic, immutable lineage and
/// cross-module references before an authenticated archive can be promoted.
final class PayrollRestoreValidation {
  static Future<void> validate(DatabaseExecutor db) async {
    try {
      await _facts(db);
      await _slips(db);
      await _events(db);
      await _aggregates(db);
    } on Exception {
      throw const FormatException('backupPayrollInvalid');
    } on ArgumentError {
      throw const FormatException('backupPayrollInvalid');
    } on TypeError {
      throw const FormatException('backupPayrollInvalid');
    } on StateError {
      throw const FormatException('backupPayrollInvalid');
    }
  }

  static Never _invalid() =>
      throw const FormatException('backupPayrollInvalid');

  static Future<void> _each(
    DatabaseExecutor db,
    String table,
    Future<void> Function(Map<String, Object?>) check,
  ) async {
    int? cursor;
    while (true) {
      final page = await db.query(
        table,
        columns: ['rowid AS seek_row', '*'],
        where: cursor == null ? null : 'rowid>?',
        whereArgs: cursor == null ? null : [cursor],
        orderBy: 'rowid',
        limit: 100,
      );
      for (final row in page) {
        await check(row);
      }
      if (page.length < 100) return;
      cursor = page.last['seek_row'] as int;
    }
  }

  static Future<Map<String, Object?>> _one(
    DatabaseExecutor db,
    String table,
    String where,
    List<Object?> args,
  ) async {
    final rows = await db.query(table, where: where, whereArgs: args, limit: 2);
    return rows.length == 1 ? rows.single : _invalid();
  }

  static Future<void> _facts(DatabaseExecutor db) async {
    final clock = StoreClock();
    await _each(db, 'payroll_periods', (row) async {
      EntityId(row['id'] as String);
      PayrollPeriod(
        first: CalendarDate(row['first_day'] as String),
        last: CalendarDate(row['last_day'] as String),
        frequency: PayrollFrequency.values.byName(row['frequency'] as String),
        source: PayrollSource.values.byName(row['source'] as String),
        paidLeaveDays: row['paid_leave_days'] == 1,
      );
      clock.validateZone(row['zone'] as String);
    });
    await _each(db, 'payroll_rates', (row) async {
      PayrollRate.fromJson(payrollJson(row['terms']));
      CalendarDate(row['effective_day'] as String);
      payrollText(row['reason'] as String);
      final person = await db.query(
        'employee_revisions',
        columns: ['revision'],
        where: 'employee_id=? AND period=?',
        whereArgs: [row['employee_id'], row['employment_period']],
        limit: 1,
      );
      if (person.isEmpty) _invalid();
    });
    await _each(db, 'payroll_components', (row) async {
      EntityId(row['id'] as String);
      PayrollComponent.fromJson(payrollJson(row['terms']));
      payrollText(row['reason'] as String);
    });
    await _each(db, 'payroll_advances', (row) async {
      EntityId(row['id'] as String);
      CalendarDate(row['day'] as String);
      PayrollMethod.values.byName(row['method'] as String);
      payrollText(row['reason'] as String);
      payrollText(row['reference'] as String, optional: true);
    });
    for (final (table, columns) in [
      ('payroll_rates', 'employee_id,employment_period'),
      ('payroll_components', 'id'),
    ]) {
      if ((await db.rawQuery('''
        SELECT 1 FROM $table GROUP BY $columns
        HAVING MIN(revision)<>1 OR COUNT(*)<>MAX(revision) LIMIT 1
      ''')).isNotEmpty) {
        _invalid();
      }
    }
  }

  static Future<void> _slips(
    DatabaseExecutor db,
  ) => _each(db, 'payroll_slips', (row) async {
    final slip = PayrollSlip.fromRow(row);
    EntityId(slip.id);
    EntityId(row['operation_key'] as String);
    final data = slip.snapshot;
    if (CurrencyPolicy.forCode(data['currency'] as String).scale !=
        data['currencyScale']) {
      _invalid();
    }
    final totals = slip.totals;
    for (final (key, value) in [
      ('gross', totals.gross),
      ('deductions', totals.deductions),
      ('net', totals.net),
    ]) {
      if (value != data[key] || value != row[key]) _invalid();
    }
    final cycle = await _one(db, 'payroll_periods', 'id=?', [slip.period]);
    if (data['first'] != cycle['first_day'] ||
        data['last'] != cycle['last_day'] ||
        data['zone'] != cycle['zone']) {
      _invalid();
    }
    final profile = await _one(
      db,
      'employee_revisions',
      'employee_id=? AND revision=?',
      [slip.employee, data['employeeRevision']],
    );
    if (profile['name'] != data['name'] ||
        profile['code'] != data['code'] ||
        profile['job'] != data['job'] ||
        profile['period'] != slip.employmentPeriod) {
      _invalid();
    }
    if (slip.effective && slip.review.isNotEmpty) _invalid();
    if (slip.revision == 1) {
      if (slip.state != PayrollState.draft) _invalid();
    } else {
      final before = await _one(db, 'payroll_slips', 'id=? AND revision=?', [
        slip.id,
        slip.revision - 1,
      ]);
      if (before['employee_id'] != row['employee_id'] ||
          before['period_id'] != row['period_id'] ||
          before['employment_period'] != row['employment_period']) {
        _invalid();
      }
      if (slip.state != PayrollState.draft) {
        if (before['input'] != row['input']) _invalid();
        final priorState = PayrollState.values.byName(
          before['state'] as String,
        );
        if (slip.state == PayrollState.adjusted) {
          if (priorState != PayrollState.finalized &&
              priorState != PayrollState.adjusted) {
            _invalid();
          }
          final prior = payrollJson(before['snapshot']);
          final last = slip.lines.last;
          if (!last.source.startsWith('adjustment:${row['operation_key']}:') ||
              last.amount <= 0 ||
              last.amount != last.rate ||
              jsonEncode(prior['lines']) !=
                  jsonEncode(
                    (data['lines'] as List)
                        .take(slip.lines.length - 1)
                        .toList(),
                  )) {
            _invalid();
          }
          for (final key in prior.keys) {
            if (!const ['lines', 'gross', 'deductions', 'net'].contains(key) &&
                jsonEncode(prior[key]) != jsonEncode(data[key])) {
              _invalid();
            }
          }
          payrollText(slip.reason);
          return;
        }
        if (slip.state == PayrollState.reversed
            ? priorState != PayrollState.finalized &&
                  priorState != PayrollState.adjusted
            : priorState != PayrollState.draft) {
          _invalid();
        }
        if (before['snapshot'] != row['snapshot']) _invalid();
      } else if (before['state'] != 'draft') {
        _invalid();
      }
    }
    if (slip.state == PayrollState.reversed) return;
    await _replay(db, slip, cycle);
  });

  static Future<void> _replay(
    DatabaseExecutor db,
    PayrollSlip slip,
    Map<String, Object?> cycle,
  ) async {
    final data = slip.snapshot;
    final manual = {for (final input in slip.input.days) input.day.iso: input};
    final unitsByDay = {
      for (final row in manual.values) row.day.iso: row.units,
    };
    final sessionIds = <String>{};
    final manualSources = <String>{};
    final leave = <Map<String, Object?>>[];
    final eligible = <String>{};
    final employmentRevisions = <int>{};
    for (final value in data['employment'] as List) {
      final day = value as List;
      if (day.length != 4 || day[1] is! int || day[2] is! int) _invalid();
      final at = CalendarDate(day[0] as String).iso;
      if (!eligible.add(at) ||
          at.compareTo(data['first'] as String) < 0 ||
          at.compareTo(data['last'] as String) > 0) {
        _invalid();
      }
      employmentRevisions.addAll(day.skip(1).whereType<int>());
    }
    for (final revision in employmentRevisions) {
      final facts = await _one(
        db,
        'employee_revisions',
        'employee_id=? AND revision=?',
        [slip.employee, revision],
      );
      if (facts['period'] != slip.employmentPeriod) _invalid();
    }
    if (eligible.isEmpty ||
        manual.length != slip.input.days.length ||
        !eligible.containsAll(manual.keys)) {
      _invalid();
    }
    for (final entry in manual.values) {
      entry.units.validateDay();
      payrollText(entry.reason);
    }
    for (final entry in data['sources'] as List) {
      final source = entry as Map<String, Object?>;
      if (source['type'] == 'calendar') {
        if (!eligible.contains(source['day'])) _invalid();
        for (final plan in source['shifts'] as List) {
          final real = await _one(
            db,
            'work_assignment_revisions',
            'id=? AND revision=?',
            [plan[0], plan[1]],
          );
          if (real['employee_id'] != slip.employee ||
              (plan[2] as int) >= (plan[3] as int)) {
            _invalid();
          }
        }
        continue;
      }
      if (source['type'] == 'manual') {
        final input = manual[source['day']];
        if (input == null ||
            !manualSources.add(input.day.iso) ||
            input.reason != source['reason'] ||
            jsonEncode(input.units.toJson()) != jsonEncode(source['units'])) {
          _invalid();
        }
        continue;
      }
      if (source['type'] != 'session') {
        final overtime = source['type'] == 'overtime';
        if (!overtime && source['type'] != 'leave') _invalid();
        final real = await _one(
          db,
          overtime ? 'work_overtime_revisions' : 'work_leave_revisions',
          'id=? AND revision=?',
          [source['id'], source['revision']],
        );
        if (real['employee_id'] != slip.employee ||
            real['state'] != source['state'] ||
            real[overtime ? 'work_day' : 'start_day'] != source['first'] ||
            real[overtime ? 'work_day' : 'end_day'] != source['last'] ||
            (overtime && real['approved_minutes'] != source['approved'])) {
          _invalid();
        }
        if (!overtime) {
          final type = await _one(
            db,
            'work_leave_types',
            'id=? AND revision=?',
            [real['type_id'], real['type_revision']],
          );
          if (type['paid'] != (source['paid'] == true ? 1 : 0) ||
              type['category'] != source['kind'] ||
              real['portion'] != source['portion']) {
            _invalid();
          }
          if (real['period'] == slip.employmentPeriod &&
              source['state'] == 'approved' &&
              source['conflict'] == false) {
            leave.add(source);
          }
        }
        continue;
      }
      if (!sessionIds.add(source['id'] as String)) _invalid();
      final session = await _one(db, 'attendance_sessions', 'id=?', [
        source['id'],
      ]);
      if (session['employee_id'] != slip.employee ||
          session['period'] != source['period'] ||
          session['work_day'] != source['day'] ||
          session['zone'] != source['zone'] ||
          (source['revision'] as int) > (session['revision'] as int)) {
        _invalid();
      }
      final events = await db.rawQuery(
        '''
        SELECT e.* FROM attendance_event_revisions e WHERE e.session_id=? AND e.session_revision<=?
          AND NOT EXISTS(SELECT 1 FROM attendance_event_revisions n WHERE n.session_id=e.session_id
            AND n.event_no=e.event_no AND n.version>e.version AND n.session_revision<=?)
          ORDER BY e.event_no
      ''',
        [source['id'], source['revision'], source['revision']],
      );
      final facts = attendanceTotals(session, events);
      if (facts.first != source['first'] ||
          facts.last != source['last'] ||
          facts.net != source['net']) {
        _invalid();
      }
      final day = source['day'] as String;
      if (source['usable'] == true) {
        if (source['reversed'] == true ||
            facts.net == null ||
            facts.anomaly ||
            source['period'] != slip.employmentPeriod) {
          _invalid();
        }
        if (!manual.containsKey(day) &&
            cycle['source'] == PayrollSource.attendance.name) {
          if (eligible.contains(day)) {
            final old = unitsByDay[day] ?? const PayrollUnits();
            unitsByDay[day] = PayrollUnits(
              dayThousandths: 1000,
              milliseconds: old.milliseconds + facts.net!,
              shifts: old.shifts + (session['assignment_id'] == null ? 0 : 1),
            );
          }
        }
      }
    }
    if (manualSources.length != manual.length) _invalid();
    if (cycle['source'] == PayrollSource.attendance.name) {
      for (final day in eligible) {
        if (manual.containsKey(day)) continue;
        final actual = unitsByDay[day];
        final leaveForDay = leave.where(
          (row) =>
              (row['first'] as String).compareTo(day) <= 0 &&
              (row['last'] as String).compareTo(day) >= 0,
        );
        final combined = payrollAttendanceDayUnits(
          worked: actual != null,
          halfDayLeave: leaveForDay.any((row) => row['portion'] != 'full'),
          paidLeaveUnits: cycle['paid_leave_days'] == 1
              ? leaveForDay
                    .where(
                      (row) => row['paid'] == true && row['kind'] == 'leave',
                    )
                    .fold(
                      0,
                      (sum, row) =>
                          sum + (row['portion'] == 'full' ? 1000 : 500),
                    )
              : 0,
        );
        if (combined != 0 || actual != null) {
          unitsByDay[day] = PayrollUnits(
            dayThousandths: combined,
            milliseconds: actual?.milliseconds ?? 0,
            shifts: actual?.shifts ?? 0,
          );
        }
      }
    }
    final units = unitsByDay.values.fold(
      const PayrollUnits(),
      (value, row) => value + row,
    );
    if (jsonEncode(units.toJson()) != jsonEncode(data['units'])) _invalid();
    final originals = slip.lines;
    final bySource = {for (final line in originals) line.source: line};
    if (bySource.length != originals.length) _invalid();
    final consumed = <String>{};
    final componentClaims = <(String, int, String)>{};
    final ratedDays = <String>{};
    var base = 0;
    for (final entry in data['rates'] as List) {
      final rate = entry as Map;
      final real = await _one(
        db,
        'payroll_rates',
        'employee_id=? AND employment_period=? AND revision=?',
        [slip.employee, slip.employmentPeriod, rate['revision']],
      );
      if (real['effective_day'] != rate['effective'] ||
          real['terms'] != jsonEncode(rate['terms'])) {
        _invalid();
      }
      final terms = PayrollRate.fromJson(payrollJson(real['terms']));
      final days = (rate['days'] as List).cast<String>();
      if (days.isEmpty ||
          days.first != rate['first'] ||
          days.last != rate['last'] ||
          days.any(
            (day) =>
                !eligible.contains(day) ||
                !ratedDays.add(day) ||
                day.compareTo(real['effective_day'] as String) < 0,
          ) ||
          (terms.basis == PayrollRateBasis.monthly &&
              days.any(
                (day) => day.substring(0, 7) != days.first.substring(0, 7),
              ))) {
        _invalid();
      }
      final token = 'rate:${rate['revision']}:${rate['first']}/${rate['last']}';
      final override = slip.input.monthlyOverrides[rate['first']];
      final key = override == null ? token : '$token:${override.reason.trim()}';
      final line = bySource[key];
      if (line == null) {
        if (terms.basis != PayrollRateBasis.commission && slip.review.isEmpty) {
          _invalid();
        }
        continue;
      }
      final quantity = days
          .map((day) => unitsByDay[day] ?? const PayrollUnits())
          .fold(const PayrollUnits(), (total, item) => total + item);
      final first = DateTime.parse('${rate['first']}T00:00:00Z');
      final monthDays = DateTime.utc(first.year, first.month + 1, 0).day;
      final expected = switch (terms.basis) {
        PayrollRateBasis.monthly when override != null => (
          override.amount,
          1,
          1,
        ),
        PayrollRateBasis.monthly when days.length == monthDays => (
          terms.amount,
          1,
          1,
        ),
        PayrollRateBasis.monthly
            when terms.proration == PayrollProration.agreedDays =>
          (terms.amount, quantity.dayThousandths, terms.agreedDays! * 1000),
        PayrollRateBasis.monthly
            when terms.proration == PayrollProration.calendar =>
          (terms.amount, days.length, monthDays),
        PayrollRateBasis.daily => (terms.amount, quantity.dayThousandths, 1000),
        PayrollRateBasis.hourly => (
          terms.amount,
          quantity.milliseconds,
          3600000,
        ),
        PayrollRateBasis.shift => (terms.amount, quantity.shifts, 1),
        _ => _invalid(),
      };
      if ((line.rate, line.numerator, line.denominator) != expected ||
          line.label != 'payrollBase' ||
          line.kind != PayrollLineKind.income ||
          !consumed.add(key)) {
        _invalid();
      }
      base = payrollAmount(base + line.amount);
    }
    if (ratedDays.length != eligible.length &&
        !slip.review.contains('payrollRateMissing')) {
      _invalid();
    }
    for (final row in data['components'] as List) {
      final real = await _one(db, 'payroll_components', 'id=? AND revision=?', [
        row['id'],
        row['revision'],
      ]);
      if (real['active'] != 1 || real['terms'] != jsonEncode(row['terms'])) {
        _invalid();
      }
      final entry = slip.input.components.singleWhere((i) => i.id == row['id']);
      final key =
          'component:${entry.id}:${row['revision']}:${entry.reason.trim()}';
      final terms = PayrollComponent.fromJson(payrollJson(real['terms']));
      final line = terms.calculate(units, base, entry.amount, key);
      if (!terms.recurring ||
          terms.basis == PayrollBasis.manual ||
          terms.basis == PayrollBasis.salesPercent) {
        componentClaims.add((
          entry.id,
          real['revision'] as int,
          entry.reason.trim().toLowerCase(),
        ));
      }
      if (jsonEncode(line.toJson()) != jsonEncode(bySource[key]?.toJson()) ||
          !consumed.add(key)) {
        _invalid();
      }
    }
    for (final row in data['overtime'] as List) {
      final real = await _one(
        db,
        'work_overtime_revisions',
        'id=? AND revision=?',
        [row['id'], row['revision']],
      );
      if (real['employee_id'] != slip.employee ||
          real['period'] != slip.employmentPeriod ||
          real['state'] != 'approved' ||
          real['approved_minutes'] != row['minutes'] ||
          row['premium'] != (real['session_id'] != null)) {
        _invalid();
      }
      final entry = slip.input.overtime.singleWhere((i) => i.id == row['id']);
      final key =
          'overtime:${entry.id}:${row['revision']}:${entry.reason.trim()}';
      final line = bySource[key];
      if (line == null ||
          line.kind != PayrollLineKind.income ||
          line.rate != entry.rate ||
          line.numerator != row['minutes'] ||
          line.denominator != 60 ||
          !consumed.add(key)) {
        _invalid();
      }
    }
    for (final entry in slip.input.advances) {
      final real = await _one(db, 'payroll_advances', 'id=?', [entry.id]);
      final key = 'advance:${entry.id}';
      final line = bySource[key];
      if (real['employee_id'] != slip.employee ||
          line == null ||
          line.kind != PayrollLineKind.deduction ||
          line.amount != entry.amount ||
          line.rate != entry.amount ||
          line.numerator != 1 ||
          line.denominator != 1 ||
          !consumed.add(key)) {
        _invalid();
      }
    }
    if (consumed.length != originals.length) _invalid();
    if (slip.state == PayrollState.finalized) {
      final actualComponents = await db.query(
        'payroll_component_claims',
        where: 'slip_id=? AND slip_revision=?',
        whereArgs: [slip.id, slip.revision],
      );
      if (actualComponents.length != componentClaims.length ||
          !actualComponents.every(
            (row) =>
                row['employee_id'] == slip.employee &&
                componentClaims.contains((
                  row['component_id'],
                  row['component_revision'],
                  row['source_reference'],
                )),
          )) {
        _invalid();
      }
      final claims = await db.query(
        'payroll_overtime_claims',
        where: 'slip_id=? AND slip_revision=?',
        whereArgs: [slip.id, slip.revision],
      );
      final expected = (data['overtime'] as List)
          .map((row) => (row['id'], row['revision']))
          .toSet();
      if (claims.length != expected.length ||
          !claims.every(
            (row) => expected.contains((
              row['approval_id'],
              row['approval_revision'],
            )),
          )) {
        _invalid();
      }
      final allocations = await db.query(
        'payroll_events',
        where: "slip_id=? AND slip_revision=? AND kind='allocation'",
        whereArgs: [slip.id, slip.revision],
      );
      if (allocations.length != slip.input.advances.length ||
          !allocations.every(
            (a) => slip.input.advances.any(
              (input) =>
                  input.id == a['advance_id'] && input.amount == a['amount'],
            ),
          )) {
        _invalid();
      }
    }
  }

  static Future<void> _events(DatabaseExecutor db) => _each(
    db,
    'payroll_events',
    (row) async {
      EntityId(row['id'] as String);
      CalendarDate(row['day'] as String);
      final parent = await _one(db, 'payroll_slips', 'id=? AND revision=?', [
        row['slip_id'],
        row['slip_revision'],
      ]);
      final previous = row['sequence'] as int;
      if (previous > 1) {
        final prior = await _one(
          db,
          'payroll_events',
          'slip_id=? AND sequence=?',
          [row['slip_id'], previous - 1],
        );
        if ((prior['slip_revision'] as int) > (row['slip_revision'] as int)) {
          _invalid();
        }
      }
      switch (row['kind']) {
        case 'payment' || 'paymentReversal':
          if (!const ['finalized', 'adjusted'].contains(parent['state'])) {
            _invalid();
          }
          if (row['kind'] == 'payment') {
            PayrollMethod.values.byName(row['method'] as String);
          }
          if (row['kind'] == 'payment') {
            final paid =
                (await db.rawQuery(
                      '''
            SELECT COALESCE(SUM(CASE kind WHEN 'payment' THEN amount
              WHEN 'paymentReversal' THEN -amount ELSE 0 END),0) AS total
            FROM payroll_events WHERE slip_id=? AND sequence<=?
          ''',
                      [row['slip_id'], previous],
                    )).single['total']
                    as int;
            if (paid < 0 || paid > (parent['net'] as int)) _invalid();
          }
        case 'allocation' || 'allocationReversal':
          if (row['kind'] == 'allocation'
              ? parent['state'] != 'finalized'
              : parent['state'] != 'reversed') {
            _invalid();
          }
          final advance = await _one(db, 'payroll_advances', 'id=?', [
            row['advance_id'],
          ]);
          if (advance['employee_id'] != parent['employee_id']) _invalid();
        default:
          _invalid();
      }
      if (row['reverses'] != null) {
        final original = await _one(db, 'payroll_events', 'id=?', [
          row['reverses'],
        ]);
        if (original['kind'] !=
                (row['kind'] == 'paymentReversal' ? 'payment' : 'allocation') ||
            original['slip_id'] != row['slip_id'] ||
            original['advance_id'] != row['advance_id'] ||
            original['amount'] != row['amount'] ||
            (original['sequence'] as int) >= previous) {
          _invalid();
        }
        payrollText(row['reason'] as String);
      }
    },
  );

  static Future<void> _aggregates(DatabaseExecutor db) async {
    const effective = '''state IN ('finalized','adjusted') AND NOT EXISTS(
      SELECT 1 FROM payroll_slips n WHERE n.id=s.id AND n.revision>s.revision)''';
    for (final sql in [
      '''WITH active AS (SELECT s.id,s.employee_id,s.employment_period,p.first_day,p.last_day
        FROM payroll_slips s JOIN payroll_periods p ON p.id=s.period_id WHERE $effective)
        SELECT 1 FROM active a JOIN active b ON a.employee_id=b.employee_id
          AND a.employment_period=b.employment_period AND a.id<b.id
          AND a.first_day<=b.last_day AND b.first_day<=a.last_day LIMIT 1''',
      '''SELECT 1 FROM payroll_overtime_claims c JOIN payroll_slips s ON s.id=c.slip_id
        WHERE $effective GROUP BY c.approval_id HAVING COUNT(*)>1 LIMIT 1''',
      '''SELECT 1 FROM payroll_overtime_claims c JOIN payroll_slips s
        ON s.id=c.slip_id AND s.revision=c.slip_revision WHERE s.state<>'finalized' LIMIT 1''',
      '''SELECT 1 FROM payroll_component_claims c JOIN payroll_slips s ON s.id=c.slip_id
        WHERE $effective GROUP BY c.employee_id,c.component_id,c.source_reference HAVING COUNT(*)>1 LIMIT 1''',
      '''SELECT 1 FROM payroll_component_claims c JOIN payroll_slips s
        ON s.id=c.slip_id AND s.revision=c.slip_revision
        WHERE s.state<>'finalized' OR c.employee_id<>s.employee_id LIMIT 1''',
      '''SELECT 1 FROM payroll_advances a JOIN payroll_events e ON a.id=e.advance_id
        GROUP BY a.id HAVING SUM(CASE e.kind WHEN 'allocation' THEN e.amount ELSE -e.amount END)
        NOT BETWEEN 0 AND a.amount LIMIT 1''',
      '''SELECT 1 FROM payroll_slips s JOIN payroll_events e ON s.id=e.slip_id
        WHERE NOT EXISTS(SELECT 1 FROM payroll_slips n WHERE n.id=s.id AND n.revision>s.revision)
        GROUP BY s.id HAVING SUM(CASE e.kind WHEN 'payment' THEN e.amount
          WHEN 'paymentReversal' THEN -e.amount ELSE 0 END)<0 OR
          (s.state='reversed' AND (SUM(CASE e.kind WHEN 'payment' THEN e.amount
            WHEN 'paymentReversal' THEN -e.amount ELSE 0 END)<>0 OR
            SUM(CASE e.kind WHEN 'allocation' THEN e.amount
            WHEN 'allocationReversal' THEN -e.amount ELSE 0 END)<>0)) LIMIT 1''',
    ]) {
      if ((await db.rawQuery(sql)).isNotEmpty) _invalid();
    }
  }
}
