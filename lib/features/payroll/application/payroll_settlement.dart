part of 'payroll_service.dart';

extension PayrollSettlement on PayrollService {
  Future<PayrollSlip> finalize(
    String id,
    int revision,
    String operation,
    FreshActionProof proof, {
    PayrollGrant? expected,
    bool recognizeToday = false,
  }) => _owner(
    (db) async {
      EntityId(operation);
      final replay = await _operationSlipOn(db, operation);
      if (replay != null) {
        return _sameTransition(
          replay,
          id,
          revision,
          PayrollState.finalized,
          '',
        );
      }
      access.requireClaim(proof, 'payroll');
      final current = await _atRevision(db, id, revision);
      if (current.state != PayrollState.draft) invalidPayroll();
      final period = (await _periodOn(db, current.period))!;
      final snapshot = await _calculate(
        db,
        period,
        current.employee,
        current.employmentPeriod,
        current.input,
      );
      if (jsonEncode(snapshot) != jsonEncode(current.snapshot)) {
        throw const AppError('payrollChanged');
      }
      if (current.review.isNotEmpty ||
          current.totals.net < 0 ||
          (period['last_day'] as String).compareTo(
                access.clock.today(period['zone'] as String).iso,
              ) >
              0) {
        throw const AppError('payrollReviewRequired');
      }
      if ((await db.rawQuery(
        '''
      SELECT 1 FROM payroll_slips s JOIN payroll_periods p ON p.id=s.period_id
      WHERE s.employee_id=? AND s.employment_period=? AND s.id<>?
        AND s.state IN ('finalized','adjusted') AND ${PayrollService._latest}
        AND p.first_day<=? AND p.last_day>=? LIMIT 1
    ''',
        [
          current.employee,
          current.employmentPeriod,
          id,
          period['last_day'],
          period['first_day'],
        ],
      )).isNotEmpty) {
        throw const AppError('payrollOverlap');
      }
      access.requireClaim(proof, 'payroll');
      final saved = await _transition(
        db,
        current,
        PayrollState.finalized,
        snapshot,
        '',
        operation,
      );
      for (final reference in snapshot['components'] as List) {
        final component = reference as Map;
        final entry = current.input.components.singleWhere(
          (row) => row.id == component['id'],
        );
        final terms = PayrollComponent.fromJson(
          component['terms'] as Map<String, Object?>,
        );
        if (terms.recurring &&
            terms.basis != PayrollBasis.salesPercent &&
            terms.basis != PayrollBasis.manual) {
          continue;
        }
        final reason = entry.reason.trim().toLowerCase();
        if ((await db.rawQuery(
          '''
          SELECT 1 FROM payroll_component_claims c JOIN payroll_slips s ON s.id=c.slip_id
          WHERE c.employee_id=? AND c.component_id=? AND c.source_reference=?
            AND s.state IN ('finalized','adjusted') AND ${PayrollService._latest} LIMIT 1
        ''',
          [current.employee, entry.id, reason],
        )).isNotEmpty) {
          throw const AppError('payrollOverlap');
        }
        await db.insert('payroll_component_claims', {
          'employee_id': current.employee,
          'component_id': entry.id,
          'component_revision': component['revision'],
          'source_reference': reason,
          'slip_id': id,
          'slip_revision': saved.revision,
        });
      }
      for (final value in snapshot['overtime'] as List) {
        final approval = value as Map<String, Object?>;
        if ((await db.rawQuery(
          '''
        SELECT 1 FROM payroll_overtime_claims c JOIN payroll_slips s ON s.id=c.slip_id
        WHERE c.approval_id=? AND s.state IN ('finalized','adjusted') AND ${PayrollService._latest} LIMIT 1
      ''',
          [approval['id']],
        )).isNotEmpty) {
          throw const AppError('payrollOverlap');
        }
        await db.insert('payroll_overtime_claims', {
          'approval_id': approval['id'],
          'approval_revision': approval['revision'],
          'slip_id': id,
          'slip_revision': saved.revision,
        });
      }
      for (final entry in current.input.advances) {
        final advance = await _advanceOn(db, entry.id);
        if (entry.amount >
            (advance['amount'] as int) - (advance['allocated'] as int)) {
          throw const AppError('payrollAdvanceExceeded');
        }
        await _event(
          db,
          saved,
          id: _ids.next().value,
          kind: 'allocation',
          amount: entry.amount,
          day: access.clock.today(period['zone'] as String),
          advance: entry.id,
        );
      }
      await _postPayrollAccrual(
        db,
        saved,
        operation,
        recognizeToday: recognizeToday,
      );
      access.requireClaim(proof, 'payroll');
      return saved;
    },
    write: true,
    expected: expected,
  );

  Future<PayrollSlip> cancelDraft(
    String id,
    int revision,
    String operation,
    String reason, {
    PayrollGrant? expected,
  }) => _owner(
    (db) async {
      EntityId(operation);
      final note = payrollText(reason);
      final replay = await _operationSlipOn(db, operation);
      if (replay != null) {
        return _sameTransition(
          replay,
          id,
          revision,
          PayrollState.cancelled,
          note,
        );
      }
      final current = await _atRevision(db, id, revision);
      if (current.state != PayrollState.draft) invalidPayroll();
      return _transition(
        db,
        current,
        PayrollState.cancelled,
        current.snapshot,
        note,
        operation,
      );
    },
    write: true,
    expected: expected,
  );

  Future<PayrollSlip> reverse(
    String id,
    int revision,
    String operation,
    String reason,
    FreshActionProof proof, {
    PayrollGrant? expected,
  }) => _owner(
    (db) async {
      EntityId(operation);
      final note = payrollText(reason);
      final replay = await _operationSlipOn(db, operation);
      if (replay != null) {
        return _sameTransition(
          replay,
          id,
          revision,
          PayrollState.reversed,
          note,
        );
      }
      access.requireClaim(proof, 'payroll');
      final current = await _atRevision(db, id, revision);
      if (!current.effective || current.paid != 0) {
        throw const AppError('payrollReviewRequired');
      }
      final saved = await _transition(
        db,
        current,
        PayrollState.reversed,
        current.snapshot,
        note,
        operation,
      );
      final allocations = await db.query(
        'payroll_events',
        where: 'slip_id=? AND kind=?',
        whereArgs: [id, 'allocation'],
      );
      final today = access.clock.today(current.snapshot['zone'] as String);
      for (final item in allocations) {
        if (database.schemaVersion >= payrollRefinementVersion) {
          final adjusted = await _latestAllocationCorrection(
            db,
            item['id'] as String,
          );
          if (adjusted != null) {
            final remaining = adjusted['amount'] as int;
            if (remaining != 0) {
              await _recordAllocationCorrection(
                db,
                saved,
                item['id'] as String,
                remaining,
                0,
                today,
                note,
              );
            }
            continue;
          }
        }
        await _event(
          db,
          saved,
          id: _ids.next().value,
          kind: 'allocationReversal',
          amount: item['amount'] as int,
          day: today,
          advance: item['advance_id'] as String,
          reverses: item['id'] as String,
          reason: note,
        );
      }
      await _postPayrollVoid(db, saved, operation);
      access.requireClaim(proof, 'payroll');
      return saved;
    },
    write: true,
    expected: expected,
  );

  /// Change only the deduction represented by the original allocation. The
  /// revision and ledger delta commit together, including for already paid pay.
  Future<PayrollSlip> correctAllocation(
    String id,
    int revision,
    String operation, {
    required String advanceId,
    required int amount,
    required String reason,
    required FreshActionProof proof,
    PayrollGrant? expected,
  }) => _owner(
    (db) async {
      if (database.schemaVersion < payrollRefinementVersion) invalidPayroll();
      EntityId(operation);
      payrollAmount(amount);
      final note = payrollText(reason);
      final allocations = await db.query(
        'payroll_events',
        where: "slip_id=? AND advance_id=? AND kind='allocation'",
        whereArgs: [id, advanceId],
      );
      final original = allocations.singleOrNull;
      if (original == null) invalidPayroll();
      final allocation = original['id'] as String;
      final replay = await _operationSlipOn(db, operation);
      if (replay != null) {
        final facts = await db.query(
          'payroll_allocation_corrections',
          where:
              'slip_id=? AND slip_revision=? AND allocation_id=? AND amount=?',
          whereArgs: [id, revision + 1, allocation, amount],
        );
        if (facts.length != 1) throw const AppError('payrollChanged');
        return _sameTransition(
          replay,
          id,
          revision,
          PayrollState.adjusted,
          note,
        );
      }
      access.requireClaim(proof, 'payroll');
      final current = await _atRevision(db, id, revision);
      if (!current.effective) invalidPayroll();
      final latest = await _latestAllocationCorrection(db, allocation);
      final before = (latest?['amount'] ?? original['amount']) as int;
      final advance = await _advanceOn(db, advanceId);
      if (before == amount || advance['employee_id'] != current.employee) {
        invalidPayroll();
      }
      if (amount - before >
          (advance['amount'] as int) - (advance['allocated'] as int)) {
        throw const AppError('payrollAdvanceExceeded');
      }
      final lines = payrollCorrectAllocationLines(
        current.lines,
        advanceId,
        before,
        amount,
      );
      final totals = PayrollTotals(lines);
      if (totals.net < 0) throw const AppError('payrollNegative');
      final saved = await _transition(
        db,
        current,
        PayrollState.adjusted,
        {
          ...current.snapshot,
          'lines': lines.map((line) => line.toJson()).toList(),
          'gross': totals.gross,
          'deductions': totals.deductions,
          'net': totals.net,
        },
        note,
        operation,
      );
      await _recordAllocationCorrection(
        db,
        saved,
        allocation,
        before,
        amount,
        access.clock.today(current.snapshot['zone'] as String),
        note,
      );
      await _postPayrollCorrection(db, current, saved, operation, (
        name: 'advance',
        account: payrollAdvanceReceivable,
        amount: before - amount,
      ));
      access.requireClaim(proof, 'payroll');
      return saved;
    },
    write: true,
    expected: expected,
  );

  Future<Map<String, Object?>?> _latestAllocationCorrection(
    DatabaseExecutor db,
    String allocation,
  ) async => (await db.query(
    'payroll_allocation_corrections',
    where: 'allocation_id=?',
    whereArgs: [allocation],
    orderBy: 'slip_revision DESC',
    limit: 1,
  )).singleOrNull;

  Future<void> _recordAllocationCorrection(
    DatabaseExecutor db,
    PayrollSlip slip,
    String allocation,
    int before,
    int amount,
    CalendarDate day,
    String reason,
  ) async {
    final audit = _ids.next();
    await access.audit(
      db,
      'payroll_allocation_corrected',
      entityId: slip.id,
      eventId: audit,
    );
    await db.insert('payroll_allocation_corrections', {
      'allocation_id': allocation,
      'audit_id': audit.value,
      'slip_id': slip.id,
      'slip_revision': slip.revision,
      'previous_amount': before,
      'amount': amount,
      'day': day.iso,
      'reason': reason,
    });
  }

  /// Correct the existing obligation. A paid balance stays on the same slip
  /// and an excess becomes a visible reconciliation case.
  Future<PayrollSlip> adjust(
    String id,
    int revision,
    String operation, {
    required PayrollLineKind kind,
    required int amount,
    required String label,
    required String reason,
    required FreshActionProof proof,
    PayrollGrant? expected,
    PayrollClassification? classification,
  }) => _owner(
    (db) async {
      EntityId(operation);
      if (amount <= 0) invalidPayroll();
      final note = payrollText(reason);
      final line = PayrollLine(
        label: payrollText(label, max: 120),
        kind: kind,
        rate: amount,
        numerator: 1,
        denominator: 1,
        source: classification == null
            ? 'adjustment:$operation:$note'
            : 'adjustment:$operation:${classification.name}:$note',
      );
      final replay = await _operationSlipOn(db, operation);
      if (replay != null) {
        if (jsonEncode(replay.lines.last.toJson()) !=
            jsonEncode(line.toJson())) {
          throw const AppError('payrollChanged');
        }
        return _sameTransition(
          replay,
          id,
          revision,
          PayrollState.adjusted,
          note,
        );
      }
      access.requireClaim(proof, 'payroll');
      final current = await _atRevision(db, id, revision);
      if (!current.effective || current.lines.length >= 300) invalidPayroll();
      final lines = [...current.lines, line];
      final totals = PayrollTotals(lines);
      if (totals.net < 0) throw const AppError('payrollNegative');
      final snapshot = <String, Object?>{
        ...current.snapshot,
        'lines': lines.map((row) => row.toJson()).toList(),
        'gross': totals.gross,
        'deductions': totals.deductions,
        'net': totals.net,
      };
      final saved = await _transition(
        db,
        current,
        PayrollState.adjusted,
        snapshot,
        note,
        operation,
      );
      if (await _payrollCutover(db) != null) {
        final account = switch ((kind, classification)) {
          (PayrollLineKind.income, PayrollClassification.labor) ||
          (
            PayrollLineKind.deduction,
            PayrollClassification.expenseOffset,
          ) => 'operatingExpense',
          (PayrollLineKind.deduction, PayrollClassification.otherPayable) =>
            payrollOtherPayable,
          _ => throw const AppError('payrollFinanceMappingRequired'),
        };
        await _postPayrollCorrection(db, current, saved, operation, (
          name: 'adjustment',
          account: account,
          amount: kind == PayrollLineKind.income ? amount : -amount,
        ));
      }
      access.requireClaim(proof, 'payroll');
      return saved;
    },
    write: true,
    expected: expected,
  );

  PayrollSlip _sameTransition(
    PayrollSlip actual,
    String id,
    int revision,
    PayrollState state,
    String reason,
  ) {
    if (actual.id != id ||
        actual.revision != revision + 1 ||
        actual.state != state ||
        actual.reason != reason) {
      throw const AppError('payrollChanged');
    }
    return actual;
  }

  Future<PayrollSlip> _atRevision(
    DatabaseExecutor db,
    String id,
    int revision,
  ) async {
    final current = await _slipOn(db, id);
    if (current.revision != revision) throw const AppError('payrollChanged');
    return current;
  }

  Future<PayrollSlip> _transition(
    DatabaseExecutor db,
    PayrollSlip current,
    PayrollState state,
    Map<String, Object?> snapshot,
    String reason,
    String operation,
  ) => _insertSlip(
    db,
    current.id,
    current.employee,
    current.employmentPeriod,
    current.period,
    current.revision + 1,
    state,
    current.input,
    snapshot,
    reason,
    operation,
  );

  Future<String> recordAdvance(
    String id,
    String employee,
    CalendarDate day,
    int amount, {
    required PayrollAdvanceKind kind,
    required PayrollMethod method,
    required String reason,
    String reference = '',
    int installment = 0,
    PayrollGrant? expected,
    PayrollFunds? funds,
    FreshActionProof? proof,
  }) => _owner(
    (db) async {
      EntityId(id);
      final today = access.clock.today(await _zone(db));
      if (amount <= 0 ||
          payrollAmount(installment) > payrollAmount(amount) ||
          day.iso.compareTo(today.iso) > 0) {
        invalidPayroll();
      }
      final row = {
        'id': id,
        'employee_id': employee,
        'day': day.iso,
        'amount': amount,
        'kind': kind.name,
        'method': method.name,
        'reason': payrollText(reason),
        'reference': payrollText(reference, optional: true),
        'installment': installment,
      };
      final prior = (await db.query(
        'payroll_advances',
        where: 'id=?',
        whereArgs: [id],
      )).singleOrNull;
      if (prior != null) {
        if (!row.entries.every((item) => prior[item.key] == item.value)) {
          throw const AppError('payrollChanged');
        }
        await _checkPayrollFundRetry(db, id, funds);
        return id;
      }
      if ((await EmployeeService.effectiveAtOn(db, employee, day))?.eligible !=
          true) {
        invalidPayroll();
      }
      final integrated = await _payrollCutover(db) != null;
      await db.insert('payroll_advances', {
        ...row,
        'recorded_at': access.clock.milliseconds,
        if (integrated) 'finance_account_id': funds?.account,
      });
      await access.audit(db, 'payroll_advance_recorded', entityId: id);
      if (integrated) {
        if (proof == null) {
          throw const AppError('m51FreshAuthenticationRequired');
        }
        access.requireClaim(proof, 'payroll');
        await _postPayrollAdvance(
          db,
          id,
          amount,
          day,
          funds,
          row['reason'] as String,
        );
        access.requireClaim(proof, 'payroll');
      }
      return id;
    },
    write: true,
    expected: expected,
  );

  Future<Map<String, Object?>> _advanceOn(
    DatabaseExecutor db,
    String id,
  ) async {
    final row = (await db.rawQuery(
      '''
      SELECT a.*, ${PayrollService._allocatedAt(database.schemaVersion)} AS allocated FROM payroll_advances a WHERE a.id=?
    ''',
      [id],
    )).singleOrNull;
    return row ?? invalidPayroll();
  }

  Future<List<Map<String, Object?>>> advances({
    String after = '',
    String? employee,
  }) => _owner(
    (db) => db.rawQuery(
      '''
        SELECT a.*, ${PayrollService._allocatedAt(database.schemaVersion)} AS allocated, e.name,
        store.currency_code AS currency
        FROM payroll_advances a JOIN employees e ON e.id=a.employee_id
        CROSS JOIN store_settings store WHERE store.id=1 AND a.id>?
        ${employee == null ? '' : 'AND a.employee_id=?'} ORDER BY a.id LIMIT 40
      ''',
      [after, ?employee],
    ),
  );

  Future<PayrollSlip> pay(
    String id,
    int revision,
    String operation,
    CalendarDate day,
    int amount, {
    required PayrollMethod method,
    String reference = '',
    PayrollGrant? expected,
    PayrollFunds? funds,
    FreshActionProof? proof,
  }) => _owner(
    (db) async {
      EntityId(operation);
      final note = payrollText(reference, optional: true);
      final prior = await _eventOn(db, operation);
      if (prior != null) {
        _matchEvent(
          prior,
          id,
          'payment',
          revision,
          amount,
          day.iso,
          method.name,
          note,
          '',
          null,
        );
        await _checkPayrollFundRetry(db, operation, funds);
        return _slipOn(db, id);
      }
      final current = await _atRevision(db, id, revision);
      if (!current.effective || amount <= 0 || amount > current.outstanding!) {
        throw const AppError('payrollPaymentExceeded');
      }
      if (day.iso.compareTo(current.snapshot['first'] as String) < 0 ||
          day.iso.compareTo(
                access.clock.today(current.snapshot['zone'] as String).iso,
              ) >
              0) {
        invalidPayroll();
      }
      final integrated = await _payrollCutover(db) != null;
      await _event(
        db,
        current,
        id: operation,
        kind: 'payment',
        amount: amount,
        day: day,
        method: method.name,
        reference: note,
        account: integrated ? funds?.account : null,
      );
      if (integrated) {
        if (proof == null) {
          throw const AppError('m51FreshAuthenticationRequired');
        }
        access.requireClaim(proof, 'payroll');
        await _postPayrollPayment(
          db,
          current,
          operation,
          amount,
          day,
          funds,
          note,
        );
        access.requireClaim(proof, 'payroll');
      }
      return _slipOn(db, id);
    },
    write: true,
    expected: expected,
  );

  Future<PayrollSlip> reversePayment(
    String id,
    int revision,
    String payment,
    String operation,
    String reason,
    FreshActionProof proof, {
    PayrollGrant? expected,
    PayrollFunds? funds,
  }) => _owner(
    (db) async {
      EntityId(operation);
      final item = await _eventOn(db, payment);
      final note = payrollText(reason);
      if (item == null || item['slip_id'] != id || item['kind'] != 'payment') {
        invalidPayroll();
      }
      final prior = await _eventOn(db, operation);
      if (prior != null) {
        _matchEvent(
          prior,
          id,
          'paymentReversal',
          revision,
          item['amount'] as int,
          prior['day'] as String,
          '',
          '',
          note,
          payment,
        );
        await _checkPayrollFundRetry(db, operation, funds);
        return _slipOn(db, id);
      }
      access.requireClaim(proof, 'payroll');
      final current = await _atRevision(db, id, revision);
      if (!current.effective ||
          (await db.query(
            'payroll_events',
            columns: ['id'],
            where: 'reverses=?',
            whereArgs: [payment],
          )).isNotEmpty) {
        throw const AppError('payrollChanged');
      }
      final day = access.clock.today(current.snapshot['zone'] as String);
      await _event(
        db,
        current,
        id: operation,
        kind: 'paymentReversal',
        amount: item['amount'] as int,
        day: day,
        reverses: payment,
        reason: note,
        account: await _payrollCutover(db) == null ? null : funds?.account,
      );
      await _postPayrollPayment(
        db,
        current,
        operation,
        item['amount'] as int,
        day,
        funds,
        note,
        reverses: payment,
      );
      access.requireClaim(proof, 'payroll');
      return _slipOn(db, id);
    },
    write: true,
    expected: expected,
  );

  Future<Map<String, Object?>?> _eventOn(
    DatabaseExecutor db,
    String id,
  ) async => (await db.query(
    'payroll_events',
    where: 'id=?',
    whereArgs: [id],
  )).singleOrNull;

  void _matchEvent(
    Map<String, Object?> prior,
    String id,
    String kind,
    int revision,
    int amount,
    String day,
    String method,
    String reference,
    String reason,
    String? reverses,
  ) {
    if (prior['slip_id'] != id ||
        prior['kind'] != kind ||
        prior['slip_revision'] != revision ||
        prior['amount'] != amount ||
        prior['day'] != day ||
        prior['method'] != method ||
        prior['reference'] != reference ||
        prior['reason'] != reason ||
        prior['reverses'] != reverses) {
      throw const AppError('payrollChanged');
    }
  }

  Future<void> _event(
    DatabaseExecutor db,
    PayrollSlip slip, {
    required String id,
    required String kind,
    required int amount,
    required CalendarDate day,
    String method = '',
    String reference = '',
    String reason = '',
    String? advance,
    String? reverses,
    String? account,
  }) async {
    final previous =
        (await db.rawQuery(
              'SELECT MAX(sequence) AS sequence FROM payroll_events WHERE slip_id=?',
              [slip.id],
            )).single['sequence']
            as int? ??
        0;
    await db.insert('payroll_events', {
      'id': id,
      'slip_id': slip.id,
      'slip_revision': slip.revision,
      'sequence': previous + 1,
      'advance_id': advance,
      'reverses': reverses,
      'kind': kind,
      'amount': amount,
      'day': day.iso,
      'method': method,
      'reference': reference,
      'reason': reason,
      'recorded_at': access.clock.milliseconds,
      'finance_account_id': ?account,
    });
    await access.audit(db, 'payroll_$kind', entityId: id);
  }
}
