part of 'payroll_service.dart';

typedef _RateGroup = ({Map<String, Object?> row, List<CalendarDate> dates});

extension PayrollCalculation on PayrollService {
  /// A batch reports each outcome individually and uses one transaction per
  /// employee. The caller supplies stable IDs so a retry does not add drafts.
  Future<Map<String, String?>> createDrafts(
    String period,
    Map<String, ({String id, int employmentPeriod, PayrollInput input})>
    employees, {
    PayrollGrant? expected,
    void Function(String employee, String? slipId, int completed, int total)?
    onProgress,
    void Function(String phase, int microseconds)? onTiming,
  }) async {
    if (employees.isEmpty || employees.length > 100) invalidPayroll();
    final before = expected ?? grant;
    final results = <String, String?>{};
    for (final entry in employees.entries) {
      final draft = entry.value;
      String? slipId;
      try {
        final saved = await saveDraft(
          draft.id,
          period,
          entry.key,
          draft.employmentPeriod,
          draft.input,
          operation: draft.id,
          expectedRevision: 0,
          expected: before,
          resumeExisting: true,
          onTiming: onTiming,
        );
        slipId = saved.id;
        results[entry.key] = null;
      } on AppError catch (error) {
        results[entry.key] = error.message;
      } on DatabaseException {
        results[entry.key] = 'operationFailedTryAgainOrCheckDevice';
      }
      onProgress?.call(entry.key, slipId, results.length, employees.length);
    }
    return results;
  }

  Future<PayrollSlip> saveDraft(
    String id,
    String period,
    String employee,
    int employmentPeriod,
    PayrollInput input, {
    required String operation,
    required int expectedRevision,
    PayrollGrant? expected,
    bool resumeExisting = false,
    bool confirmChangedSources = false,
    void Function(String phase, int microseconds)? onTiming,
  }) => _owner(
    (db) async {
      final timer = onTiming == null ? null : (Stopwatch()..start());
      void mark(String phase) {
        if (timer == null) return;
        onTiming!(phase, timer.elapsedMicroseconds);
        timer.reset();
      }

      EntityId(id);
      EntityId(operation);
      final encoded = jsonEncode(input.toJson());
      final prior = await _operationSlipOn(db, operation);
      if (prior != null) {
        if (prior.id != id ||
            prior.period != period ||
            prior.employee != employee ||
            prior.employmentPeriod != employmentPeriod ||
            prior.state != PayrollState.draft ||
            prior.revision != expectedRevision + 1 ||
            jsonEncode(prior.input.toJson()) != encoded) {
          throw const AppError('payrollChanged');
        }
        return resumeExisting ? _slipOn(db, prior.id) : prior;
      }
      if (resumeExisting) {
        final matches = await db.rawQuery(
          '''SELECT s.*, ${PayrollService._paid} AS paid FROM payroll_slips s
          WHERE s.period_id=? AND s.employee_id=? AND s.employment_period=?
          AND ${PayrollService._latest} AND s.state IN ('draft','finalized','adjusted')
          ORDER BY s.id LIMIT 2''',
          [period, employee, employmentPeriod],
        );
        if (matches.length > 1) throw const AppError('payrollReviewRequired');
        if (matches.isNotEmpty) {
          final row = matches.single;
          return PayrollSlip.fromRow(row, paid: row['paid'] as int);
        }
      }
      final last = await db.query(
        'payroll_slips',
        where: 'id=?',
        whereArgs: [id],
        orderBy: 'revision DESC',
        limit: 1,
      );
      if (expectedRevision == 0 && last.isNotEmpty ||
          expectedRevision != 0 &&
              (last.isEmpty ||
                  last.single['revision'] != expectedRevision ||
                  last.single['state'] != 'draft' ||
                  last.single['employee_id'] != employee ||
                  last.single['period_id'] != period ||
                  last.single['employment_period'] != employmentPeriod)) {
        throw const AppError('payrollChanged');
      }
      final cycle = (await _periodOn(db, period))!;
      mark('draftLookup');
      var snapshot = await _calculate(
        db,
        cycle,
        employee,
        employmentPeriod,
        input,
        mark: onTiming == null ? null : mark,
      );
      if (input.unitsConfirmed && !confirmChangedSources && last.isNotEmpty) {
        final previous = PayrollSlip.fromRow(last.single);
        if (previous.input.unitsConfirmed &&
            (previous.review.contains('payrollConfirmUnitsReview') ||
                const [
                  'rates',
                  'components',
                  'sources',
                  'employment',
                  'units',
                ].any(
                  (key) =>
                      jsonEncode(previous.snapshot[key]) !=
                      jsonEncode(snapshot[key]),
                ))) {
          snapshot = {
            ...snapshot,
            'review': {
              ...(snapshot['review'] as List).cast<String>(),
              'payrollConfirmUnitsReview',
            }.toList(),
          };
        }
      }
      final saved = await _insertSlip(
        db,
        id,
        employee,
        employmentPeriod,
        period,
        expectedRevision + 1,
        PayrollState.draft,
        input,
        snapshot,
        '',
        operation,
      );
      mark('persistAndAudit');
      return saved;
    },
    write: true,
    draftWrite: true,
    expected: expected,
  );

  Future<PayrollSlip?> _operationSlipOn(DatabaseExecutor db, String key) async {
    final row = (await db.query(
      'payroll_slips',
      where: 'operation_key=?',
      whereArgs: [key],
    )).singleOrNull;
    return row == null ? null : PayrollSlip.fromRow(row);
  }

  Future<PayrollSlip> _insertSlip(
    DatabaseExecutor db,
    String id,
    String employee,
    int employment,
    String period,
    int revision,
    PayrollState state,
    PayrollInput input,
    Map<String, Object?> snapshot,
    String reason,
    String operation,
  ) async {
    final row = {
      'id': id,
      'employee_id': employee,
      'employment_period': employment,
      'period_id': period,
      'revision': revision,
      'state': state.name,
      'input': jsonEncode(input.toJson()),
      'snapshot': jsonEncode(snapshot),
      'reason': reason,
      'operation_key': operation,
      'gross': snapshot['gross'],
      'deductions': snapshot['deductions'],
      'net': snapshot['net'],
      'recorded_at': access.clock.milliseconds,
      if (database.schemaVersion >= payrollRefinementVersion)
        'snapshot_contract': snapshot['contract'] ?? 1,
    };
    await db.insert('payroll_slips', row);
    await access.audit(db, 'payroll_${state.name}', entityId: id);
    if (state == PayrollState.draft) return PayrollSlip.fromRow(row);
    return _slipOn(db, id, revision: revision);
  }

  Future<Map<String, Object?>> _calculate(
    DatabaseExecutor db,
    Map<String, Object?> cycle,
    String employee,
    int employment,
    PayrollInput input, {
    void Function(String)? mark,
  }) async {
    final first = CalendarDate(cycle['first_day'] as String);
    final last = CalendarDate(cycle['last_day'] as String);
    final manual = {for (final row in input.days) row.day: row};
    if (manual.length != input.days.length ||
        input.components.length > 80 ||
        input.advances.length > 40 ||
        input.overtime.length > 100 ||
        input.monthlyOverrides.length > 40) {
      invalidPayroll();
    }
    final span = workDaysBetween(first, last) + 1;
    if (span < 1 || span > 366 || manual.length > span) invalidPayroll();
    final dates = List.generate(span, (index) => moveWorkDay(first, index));
    final effective = <EmployeeEffectiveFacts?>[];
    for (var i = 0; i < dates.length; i += 100) {
      effective.addAll(
        await EmployeeService.effectiveBatchOn(db, [
          for (final day in dates.skip(i).take(100)) (employee, day),
        ]),
      );
    }
    final eligible = {
      for (final (index, fact) in effective.indexed)
        if (fact != null && fact.eligible && fact.period == employment)
          dates[index]: fact,
    };
    if (eligible.isEmpty || !eligible.keys.toSet().containsAll(manual.keys)) {
      invalidPayroll();
    }
    mark?.call('employment');
    for (final row in manual.values) {
      payrollText(row.reason);
      row.units.validateDay();
    }
    final employeeSnapshot = eligible.values.last.recordedSnapshot;
    final rateRows = await db.rawQuery(
      '''
      SELECT r.* FROM payroll_rates r WHERE r.employee_id=? AND r.employment_period=?
        AND (r.effective_day BETWEEN ? AND ? OR r.revision=(
          SELECT prior.revision FROM payroll_rates prior WHERE prior.employee_id=r.employee_id
          AND prior.employment_period=r.employment_period AND prior.effective_day<?
          ORDER BY prior.effective_day DESC,prior.revision DESC LIMIT 1))
        ORDER BY r.effective_day,r.revision
    ''',
      [employee, employment, first.iso, last.iso, first.iso],
    );
    final groups = <_RateGroup>[];
    final review = <String>[];
    var rateIndex = 0;
    Map<String, Object?>? rate;
    for (final day in eligible.keys) {
      while (rateIndex < rateRows.length &&
          (rateRows[rateIndex]['effective_day'] as String).compareTo(day.iso) <=
              0) {
        rate = rateRows[rateIndex++];
      }
      if (rate == null) {
        if (!review.contains('payrollRateMissing')) {
          review.add('payrollRateMissing');
        }
        continue;
      }
      final terms = PayrollRate.fromJson(payrollJson(rate['terms']));
      if (groups.isEmpty ||
          groups.last.row != rate ||
          (terms.basis == PayrollRateBasis.monthly &&
              groups.last.dates.last.iso.substring(0, 7) !=
                  day.iso.substring(0, 7))) {
        groups.add((row: rate, dates: []));
      }
      groups.last.dates.add(day);
    }

    final sources = <Map<String, Object?>>[];
    final units = {for (final day in manual.values) day.day: day.units};
    final useAttendance = cycle['source'] == PayrollSource.attendance.name;
    final decisions = <AttendanceAdministrativeRow>[];
    final sessionRows = <AttendanceReportRow>[];
    final attendanceDays = <AttendanceDayRow>[];
    final componentInputs =
        <
          String,
          ({
            int revision,
            int through,
            String? effective,
            PayrollComponent terms,
          })
        >{};
    final componentIds = input.components.map((entry) => entry.id).toSet();
    if (componentIds.length != input.components.length ||
        !componentIds.containsAll(input.componentRevisions.keys)) {
      invalidPayroll();
    }
    final timelines = await _componentTimelines(
      db,
      componentIds,
      eligible.keys.last.iso,
    );
    mark?.call('ratesAndComponents');
    for (final entry in input.components) {
      final timeline = timelines[entry.id] ?? const [];
      final firstDay = eligible.keys.first.iso;
      final firstRows = timeline.where(
        (row) =>
            row['effective_day'] == null ||
            (row['effective_day'] as String).compareTo(firstDay) <= 0,
      );
      final selection = input.componentRevisions[entry.id];
      final candidates = [
        ?firstRows.lastOrNull,
        ...timeline.where(
          (row) =>
              row['effective_day'] != null &&
              (row['effective_day'] as String).compareTo(firstDay) > 0,
        ),
      ];
      final row = selection == null
          ? candidates.firstOrNull
          : candidates
                .where((row) => row['revision'] == selection)
                .singleOrNull;
      if (row == null || row['active'] != 1) invalidPayroll();
      if (selection == null && (candidates.length > 1 || firstRows.isEmpty)) {
        review.add('payrollComponentEffectiveReview');
      }
      componentInputs[entry.id] = (
        revision: row['revision'] as int,
        through: timeline.fold<int>(0, (highest, fact) {
          final revision = fact['revision'] as int;
          return revision > highest ? revision : highest;
        }),
        effective: row['effective_day'] as String?,
        terms: PayrollComponent.fromJson(payrollJson(row['terms'])),
      );
    }
    final needsAttendanceUnits =
        groups.any((group) {
          final terms = PayrollRate.fromJson(payrollJson(group.row['terms']));
          return payrollRateUsesUnits(
            terms,
            group.dates.first,
            group.dates.length,
          );
        }) ||
        componentInputs.values.any(
          (row) => payrollQuantityBases.contains(row.terms.basis),
        );
    final refined = database.schemaVersion >= payrollRefinementVersion;
    final confirmedZero = refined && !useAttendance && input.unitsConfirmed;
    if (refined &&
        needsAttendanceUnits &&
        (!useAttendance || manual.isNotEmpty) &&
        !input.unitsConfirmed) {
      review.add('payrollConfirmUnitsReview');
    }
    if (useAttendance || input.overtime.isNotEmpty) {
      final facts = await attendance.payrollFactsOn(
        db,
        employee,
        first,
        last,
        includeDays: useAttendance && needsAttendanceUnits,
      );
      decisions.addAll(facts.decisions);
      sessionRows.addAll(facts.sessions);
      attendanceDays.addAll(facts.days);
      if (useAttendance &&
          needsAttendanceUnits &&
          facts.configuration.flags & AttendanceFlags.attendance == 0) {
        review.add('payrollAttendanceDisabled');
      }
    }
    for (final day in attendanceDays) {
      if (!eligible.containsKey(day.day) || manual.containsKey(day.day)) {
        continue;
      }
      if (needsAttendanceUnits &&
          day.statuses.any(
            (status) => const {
              'attendanceAbsent',
              'attendancePartialAbsent',
              'attendanceIncomplete',
              'attendanceLegacyPolicy',
              'attendanceOwnerReview',
            }.contains(status),
          )) {
        review.add('payrollAttendanceReview|${day.day.iso}');
      }
      sources.add({
        'type': 'calendar',
        'day': day.day.iso,
        'statuses': day.statuses,
        'shifts': [
          for (final shift in day.shifts)
            [shift.id, shift.revision, shift.start, shift.end],
        ],
      });
    }
    for (final row in sessionRows) {
      final captured = (await db.query(
        'attendance_sessions',
        columns: ['period', 'assignment_id'],
        where: 'id=?',
        whereArgs: [row.id],
      )).single;
      final inPeriod = captured['period'] == employment;
      final usable =
          inPeriod &&
          !row.reversed &&
          !row.conflict &&
          !row.totals.anomaly &&
          row.totals.net != null;
      sources.add({
        'type': 'session',
        'id': row.id,
        'revision': row.revision,
        'day': row.day.iso,
        'first': row.totals.first,
        'last': row.totals.last,
        'period': captured['period'],
        'zone': row.zone,
        'net': row.totals.net,
        'usable': usable,
        'reversed': row.reversed,
      });
      if (!useAttendance ||
          manual.containsKey(row.day) ||
          !eligible.containsKey(row.day) ||
          row.reversed) {
        continue;
      }
      if (!usable) {
        if (needsAttendanceUnits) {
          review.add('payrollAttendanceReview|${row.day.iso}');
        }
        continue;
      }
      final previous = units[row.day] ?? const PayrollUnits();
      units[row.day] = PayrollUnits(
        dayThousandths: 1000,
        milliseconds: payrollAmount(previous.milliseconds + row.totals.net!),
        shifts: previous.shifts + (captured['assignment_id'] == null ? 0 : 1),
      );
    }
    for (final row in decisions) {
      sources.add({
        'type': row.kind == 'overtime' ? 'overtime' : 'leave',
        'id': row.id,
        'revision': row.revision,
        'first': row.start.iso,
        'last': row.end.iso,
        'kind': row.kind,
        'state': row.decision.name,
        'paid': row.paid,
        'portion': row.portion?.name,
        'conflict': row.conflict,
        'approved': row.approved,
      });
    }
    if (useAttendance) {
      for (final day in eligible.keys) {
        if (manual.containsKey(day)) continue;
        final actual = units[day];
        final leave = decisions.where(
          (row) =>
              row.kind != 'overtime' &&
              row.decision == WorkDecision.approved &&
              !row.conflict &&
              row.start.iso.compareTo(day.iso) <= 0 &&
              row.end.iso.compareTo(day.iso) >= 0,
        );
        final combined = payrollAttendanceDayUnits(
          worked: actual != null,
          halfDayLeave: leave.any((row) => row.portion != LeavePortion.full),
          paidLeaveUnits: cycle['paid_leave_days'] == 1
              ? leave
                    .where(
                      (row) =>
                          row.paid == true &&
                          row.kind == LeaveCategory.leave.name,
                    )
                    .fold(
                      0,
                      (sum, row) =>
                          sum + (row.portion == LeavePortion.full ? 1000 : 500),
                    )
              : 0,
        );
        if (combined != 0 || actual != null) {
          units[day] = PayrollUnits(
            dayThousandths: combined,
            milliseconds: actual?.milliseconds ?? 0,
            shifts: actual?.shifts ?? 0,
          );
        }
      }
    }
    for (final row in manual.values) {
      sources.add({
        'type': 'manual',
        'day': row.day.iso,
        'units': row.units.toJson(),
        'reason': row.reason,
      });
    }
    final totalUnits = units.values.fold(
      const PayrollUnits(),
      (sum, value) => sum + value,
    );
    final lines = <PayrollLine>[];
    final rateReferences = <Map<String, Object?>>[];
    final overrideKeys = <String>{};
    for (final group in groups) {
      final terms = PayrollRate.fromJson(payrollJson(group.row['terms']));
      final segmentFirst = group.dates.first.iso;
      final segmentLast = group.dates.last.iso;
      final revision = group.row['revision'] as int;
      final source = 'rate:$revision:$segmentFirst/$segmentLast';
      rateReferences.add({
        'revision': revision,
        'first': segmentFirst,
        'last': segmentLast,
        'days': group.dates.map((d) => d.iso).toList(),
        'effective': group.row['effective_day'],
        'terms': terms.toJson(),
      });
      if (terms.basis == PayrollRateBasis.commission) continue;
      final quantity = group.dates
          .map((date) => units[date] ?? const PayrollUnits())
          .fold(const PayrollUnits(), (sum, value) => sum + value);
      final month = DateTime.parse('${segmentFirst}T00:00:00Z');
      final monthLength = DateTime.utc(month.year, month.month + 1, 0).day;
      final fullMonth = group.dates.length == monthLength;
      final override = input.monthlyOverrides[segmentFirst];
      if (override != null) overrideKeys.add(segmentFirst);
      if (terms.basis != PayrollRateBasis.monthly &&
              !confirmedZero &&
              !group.dates.any(units.containsKey) ||
          terms.basis == PayrollRateBasis.monthly &&
              !fullMonth &&
              (terms.proration == PayrollProration.review ||
                  terms.proration == PayrollProration.manual &&
                      override == null ||
                  terms.proration == PayrollProration.agreedDays &&
                      !confirmedZero &&
                      !group.dates.any(units.containsKey))) {
        review.add('payrollSourceMissing|$segmentFirst');
        continue;
      }
      if (override != null &&
          (terms.basis != PayrollRateBasis.monthly ||
              terms.proration != PayrollProration.manual)) {
        invalidPayroll();
      }
      final (amount, numerator, denominator) = switch (terms.basis) {
        PayrollRateBasis.monthly when override != null => (
          override.amount,
          1,
          1,
        ),
        PayrollRateBasis.monthly when fullMonth => (terms.amount, 1, 1),
        PayrollRateBasis.monthly
            when terms.proration == PayrollProration.agreedDays =>
          (terms.amount, quantity.dayThousandths, terms.agreedDays! * 1000),
        PayrollRateBasis.monthly => (
          terms.amount,
          group.dates.length,
          monthLength,
        ),
        PayrollRateBasis.daily => (terms.amount, quantity.dayThousandths, 1000),
        PayrollRateBasis.hourly => (
          terms.amount,
          quantity.milliseconds,
          3600000,
        ),
        PayrollRateBasis.shift => (terms.amount, quantity.shifts, 1),
        PayrollRateBasis.commission => throw StateError(
          'Commission has no base line',
        ),
      };
      if (terms.basis == PayrollRateBasis.monthly && numerator > denominator) {
        invalidPayroll();
      }
      lines.add(
        PayrollLine(
          label: 'payrollBase',
          kind: PayrollLineKind.income,
          rate: amount,
          numerator: numerator,
          denominator: denominator,
          source: override == null
              ? source
              : '$source:${payrollText(override.reason)}',
        ),
      );
    }
    if (overrideKeys.length != input.monthlyOverrides.length) invalidPayroll();
    final base = PayrollTotals(lines).gross;
    final componentRefs = <Map<String, Object?>>[];
    for (final entry in input.components) {
      final row = componentInputs[entry.id]!;
      final component = row.terms;
      final reason = payrollText(entry.reason);
      if (payrollQuantityBases.contains(component.basis)) {
        if (units.isEmpty && !confirmedZero) {
          review.add('payrollSourceMissing|${component.name}');
        }
      }
      final revision = row.revision;
      componentRefs.add({
        'id': entry.id,
        'revision': revision,
        'terms': component.toJson(),
        if (refined) 'effective': row.effective,
        if (refined) 'through': row.through,
      });
      lines.add(
        component.calculate(
          totalUnits,
          base,
          entry.amount,
          'component:${entry.id}:$revision:$reason',
        ),
      );
    }
    if (groups.isNotEmpty &&
        rateReferences.every(
          (row) => (row['terms'] as Map)['basis'] == 'commission',
        ) &&
        !lines.any((line) => line.kind == PayrollLineKind.income)) {
      review.add('payrollCommissionMissing');
    }
    final claims = <Map<String, Object?>>[];
    final overtimeIds = <String>{};
    for (final entry in input.overtime) {
      if (!overtimeIds.add(entry.id)) invalidPayroll();
      final approval = decisions
          .where((row) => row.id == entry.id && row.kind == 'overtime')
          .singleOrNull;
      if (approval == null ||
          approval.decision != WorkDecision.approved ||
          approval.conflict ||
          approval.approved == null ||
          approval.approved! <= 0 ||
          !eligible.containsKey(approval.start)) {
        review.add('payrollOvertimeReview');
        continue;
      }
      final stored = (await db.query(
        'work_overtime_revisions',
        columns: ['period'],
        where: 'id=? AND revision=?',
        whereArgs: [approval.id, approval.revision],
      )).single;
      if (stored['period'] != employment) {
        review.add('payrollOvertimeReview');
        continue;
      }
      // Linked approvals only add an explicit premium. Independent approvals
      // require a recorded interval outside sessions and manual hours.
      if (approval.sessionId == null &&
          (approval.manualInterval == null ||
              manual.values.any(
                (day) =>
                    day.day == approval.start && day.units.milliseconds > 0,
              ) ||
              sessionRows.any(
                (row) =>
                    !row.reversed &&
                    row.totals.first < approval.manualInterval!.end &&
                    (row.totals.net == null ||
                        row.totals.last > approval.manualInterval!.start),
              ))) {
        review.add('payrollOvertimeReview');
        continue;
      }
      claims.add({
        'id': approval.id,
        'revision': approval.revision,
        'minutes': approval.approved,
        'premium': approval.sessionId != null,
      });
      lines.add(
        PayrollLine(
          label: approval.sessionId == null
              ? 'payrollOvertime'
              : 'payrollPremium',
          kind: PayrollLineKind.income,
          rate: entry.rate,
          numerator: approval.approved!,
          denominator: 60,
          source:
              'overtime:${approval.id}:${approval.revision}:${payrollText(entry.reason)}',
        ),
      );
    }
    final advanceIds = <String>{};
    for (final entry in input.advances) {
      if (!advanceIds.add(entry.id) || entry.amount <= 0) invalidPayroll();
      final advance = await _advanceOn(db, entry.id);
      if (advance['employee_id'] != employee ||
          (advance['day'] as String).compareTo(last.iso) > 0) {
        invalidPayroll();
      }
      if (entry.amount >
          (advance['amount'] as int) - (advance['allocated'] as int)) {
        review.add('payrollAdvanceExceeded');
      }
      lines.add(
        PayrollLine(
          label: 'payrollAdvance',
          kind: PayrollLineKind.deduction,
          rate: entry.amount,
          numerator: 1,
          denominator: 1,
          source: 'advance:${entry.id}',
        ),
      );
    }
    final totals = PayrollTotals(lines);
    if (totals.net < 0) review.add('payrollNegative');
    final store = (await db.rawQuery(
      '''SELECT s.name,s.currency_code,s.currency_scale,e.revision
      FROM store_settings s JOIN employees e ON e.id=? WHERE s.id=1''',
      [employee],
    )).single;
    mark?.call('calculateAndStore');
    return {
      if (refined) 'contract': 2,
      if (refined) 'employeeThrough': store['revision'],
      if (refined)
        'rateThrough': rateRows.fold<int>(0, (highest, row) {
          final revision = row['revision'] as int;
          return revision > highest ? revision : highest;
        }),
      'name': employeeSnapshot.name,
      'code': employeeSnapshot.code,
      'job': employeeSnapshot.job,
      'employeeRevision': employeeSnapshot.revision,
      'store': store['name'],
      'currency': store['currency_code'],
      'currencyScale': store['currency_scale'],
      'first': first.iso,
      'last': last.iso,
      'zone': cycle['zone'],
      'rates': rateReferences,
      'components': componentRefs,
      'sources': sources,
      'overtime': claims,
      'units': totalUnits.toJson(),
      'employment': [
        for (final day in eligible.entries)
          [
            day.key.iso,
            day.value.recordedSnapshot.revision,
            day.value.periodSnapshot.revision,
            day.value.statusSnapshot?.revision,
          ],
      ],
      'lines': lines.map((line) => line.toJson()).toList(),
      'gross': totals.gross,
      'deductions': totals.deductions,
      'net': totals.net,
      'review': review.toSet().toList(),
    };
  }
}
