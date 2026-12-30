part of 'payroll_service.dart';

typedef PayrollBatchItem = ({String slip, int revision, int amount});
typedef PayrollBatchResult = ({String slip, String employee, String? error});

extension PayrollPaymentBatch on PayrollService {
  /// The list is bounded by the maximum number of items in a reviewed batch.
  /// Exclude completed and already planned items before applying the limit.
  Future<List<PayrollSlip>> payrollPayableSlips(String period) =>
      _owner((db) async {
        if (!financeSupported) return [];
        final rows = await db.rawQuery(
          '''SELECT * FROM (
          SELECT s.*, ${PayrollService._paid} AS paid FROM payroll_slips s
          WHERE s.period_id=? AND s.state IN('finalized','adjusted') AND ${PayrollService._latest}
            AND NOT EXISTS(SELECT 1 FROM finance_payroll_batch_items i WHERE i.slip_id=s.id
              AND NOT EXISTS(SELECT 1 FROM finance_payroll_batch_cancellations c WHERE c.batch_id=i.batch_id)
              AND NOT EXISTS(SELECT 1 FROM payroll_events e WHERE e.id=i.operation_id))
        ) WHERE net>paid ORDER BY id LIMIT 100''',
          [period],
        );
        return [
          for (final row in rows)
            PayrollSlip.fromRow(row, paid: row['paid'] as int),
        ];
      });

  Future<List<Map<String, Object?>>> payrollPaymentBatches(
    String period,
  ) => _owner((db) async {
    if (!financeSupported) return [];
    return db.rawQuery(
      '''SELECT b.id,b.day,b.reference,a.name,c.batch_id IS NOT NULL AS cancelled,
      count(i.operation_id) AS total,count(e.id) AS recorded FROM finance_payroll_batches b
      JOIN finance_accounts a ON a.id=b.account_id JOIN finance_payroll_batch_items i ON i.batch_id=b.id
      LEFT JOIN payroll_events e ON e.id=i.operation_id
      LEFT JOIN finance_payroll_batch_cancellations c ON c.batch_id=b.id
      WHERE b.period_id=?
      GROUP BY b.id ORDER BY b.recorded_at DESC,b.id DESC LIMIT 40''',
      [period],
    );
  });

  /// Close only the unrecorded part of a plan. Committed payroll and journal
  /// events survive, and retries cannot record a cancelled operation key.
  Future<void> cancelRemainingPayrollPayments(
    String batch,
    String reason,
    FreshActionProof proof,
  ) => _owner((db) async {
    access.requireClaim(proof, 'payroll');
    if (!financeSupported) invalidPayroll();
    final note = payrollText(reason);
    final prior = (await db.query(
      'finance_payroll_batch_cancellations',
      where: 'batch_id=?',
      whereArgs: [batch],
    )).singleOrNull;
    if (prior != null) {
      if (prior['reason'] != note) throw const AppError('payrollChanged');
      return;
    }
    if ((await db.rawQuery(
      '''SELECT 1 FROM finance_payroll_batch_items i WHERE i.batch_id=?
        AND NOT EXISTS(SELECT 1 FROM payroll_events e WHERE e.id=i.operation_id) LIMIT 1''',
      [batch],
    )).isEmpty) {
      throw const AppError('payrollChanged');
    }
    final audit = await _payrollFinanceAudit(
      db,
      'payroll_batch_cancelled',
      batch,
    );
    await db.insert('finance_payroll_batch_cancellations', {
      'batch_id': batch,
      'audit_id': audit,
      'reason': note,
      'recorded_at': access.clock.milliseconds,
    });
    access.requireClaim(proof, 'payroll');
  }, write: true);

  /// Persist the explicit list of real payments before attempting individual
  /// commits. Reopening a batch keeps the same operation ID for every payment.
  Future<void> preparePayrollPayments(
    String period,
    String batch,
    List<PayrollBatchItem> items,
    CalendarDate day,
    PayrollFunds funds,
    PayrollMethod method,
    String reference,
    FreshActionProof proof,
  ) => _owner((db) async {
    EntityId(batch);
    if (items.isEmpty ||
        items.length > 100 ||
        funds.session != null ||
        funds.pieces != null ||
        items.map((item) => item.slip).toSet().length != items.length) {
      invalidPayroll();
    }
    access.requireClaim(proof, 'payroll');
    final cutover = await _payrollCutover(db);
    if (cutover == null) throw const AppError('payrollFinanceSetupRequired');
    await _payrollEffectiveAt(db, cutover, day);
    final account = (await db.query(
      'finance_accounts',
      columns: ['kind'],
      where: 'id=? AND revision=? AND archived=0',
      whereArgs: [funds.account, funds.revision],
    )).singleOrNull;
    if (!const {'bank', 'wallet', 'reserve'}.contains(account?['kind'])) {
      throw const AppError('payrollFinanceFundsRequired');
    }
    final input = {
      'id': batch,
      'period_id': period,
      'account_id': funds.account,
      'account_revision': funds.revision,
      'day': day.iso,
      'method': method.name,
      'reference': payrollText(reference, optional: true),
    };
    final prior = (await db.query(
      'finance_payroll_batches',
      where: 'id=?',
      whereArgs: [batch],
    )).singleOrNull;
    if (prior != null) {
      final saved = await db.query(
        'finance_payroll_batch_items',
        where: 'batch_id=?',
        whereArgs: [batch],
      );
      if (input.entries.any((entry) => prior[entry.key] != entry.value) ||
          saved.length != items.length ||
          items.any(
            (item) => !saved.any(
              (row) =>
                  row['slip_id'] == item.slip &&
                  row['slip_revision'] == item.revision &&
                  row['amount'] == item.amount,
            ),
          )) {
        throw const AppError('payrollChanged');
      }
      return;
    }
    for (final item in items) {
      final slip = await _atRevision(db, item.slip, item.revision);
      final pending = await db.rawQuery(
        '''SELECT 1 FROM finance_payroll_batch_items i
        WHERE i.slip_id=? AND NOT EXISTS(SELECT 1 FROM payroll_events e WHERE e.id=i.operation_id)
          AND NOT EXISTS(SELECT 1 FROM finance_payroll_batch_cancellations c WHERE c.batch_id=i.batch_id)
        LIMIT 1''',
        [item.slip],
      );
      if (slip.period != period ||
          !slip.effective ||
          item.amount <= 0 ||
          item.amount > slip.outstanding! ||
          pending.isNotEmpty) {
        throw const AppError('payrollChanged');
      }
    }
    final audit = await _payrollFinanceAudit(
      db,
      'payroll_batch_confirmed',
      batch,
    );
    final writes = db.batch()
      ..insert('finance_payroll_batches', {
        ...input,
        'audit_id': audit,
        'recorded_at': access.clock.milliseconds,
      });
    for (final item in items) {
      writes.insert('finance_payroll_batch_items', {
        'batch_id': batch,
        'operation_id': _ids.next().value,
        'slip_id': item.slip,
        'slip_revision': item.revision,
        'amount': item.amount,
      });
    }
    await writes.commit(noResult: true);
    access.requireClaim(proof, 'payroll');
  }, write: true);

  Future<List<PayrollBatchResult>> recordPayrollPayments(
    String batch,
    FreshActionProof proof, {
    void Function(int completed, int total)? onProgress,
  }) async {
    final expected = grant;
    final (settings, items) = await _owner((db) async {
      access.requireClaim(proof, 'payroll');
      final settings = (await db.query(
        'finance_payroll_batches',
        where: 'id=?',
        whereArgs: [batch],
      )).singleOrNull;
      if (settings == null) invalidPayroll();
      return (
        settings,
        await db.rawQuery(
          r'''SELECT i.*,e.id IS NOT NULL AS recorded,c.batch_id IS NOT NULL AS cancelled,
        json_extract(s.snapshot,'$.name') AS employee
        FROM finance_payroll_batch_items i LEFT JOIN payroll_events e ON e.id=i.operation_id
        JOIN payroll_slips s ON s.id=i.slip_id AND s.revision=i.slip_revision
        LEFT JOIN finance_payroll_batch_cancellations c ON c.batch_id=i.batch_id
        WHERE i.batch_id=? ORDER BY i.slip_id''',
          [batch],
        ),
      );
    }, expected: expected);
    final funds = (
      account: settings['account_id'] as String,
      revision: settings['account_revision'] as int,
      session: null,
      pieces: null,
    );
    final results = <PayrollBatchResult>[];
    for (final item in items) {
      final slip = item['slip_id'] as String;
      String? error;
      try {
        if (item['recorded'] != 1 && item['cancelled'] == 1) {
          error = 'payrollFinanceBatchCancelled';
        } else if (item['recorded'] != 1) {
          await pay(
            slip,
            item['slip_revision'] as int,
            item['operation_id'] as String,
            CalendarDate(settings['day'] as String),
            item['amount'] as int,
            method: PayrollMethod.values.byName(settings['method'] as String),
            reference: settings['reference'] as String,
            funds: funds,
            proof: proof,
            expected: expected,
          );
        }
      } on AppError catch (problem) {
        error = problem.message;
      } on DatabaseException {
        error = 'operationFailedTryAgainOrCheckDevice';
      }
      results.add((
        slip: slip,
        employee: item['employee'] as String,
        error: error,
      ));
      onProgress?.call(results.length, items.length);
    }
    return results;
  }
}
