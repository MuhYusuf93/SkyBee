part of 'payroll_service.dart';

enum PayrollClassification { labor, expenseOffset, otherPayable, review }

typedef PayrollFunds = ({
  String account,
  int revision,
  String? session,
  CashPieces? pieces,
});
typedef PayrollOpeningPosition = ({
  String type,
  String id,
  int? revision,
  int amount,
  String employee,
});
typedef PayrollCutoverPreview = ({
  int workspace,
  int owner,
  String zone,
  String currency,
  int scale,
  int financeCutoff,
  int slipWatermark,
  int eventWatermark,
  int advanceWatermark,
  List<PayrollOpeningPosition> positions,
  List<String> priorExpenses,
});
typedef _PayrollLeg = ({String name, String account, int amount});
typedef PayrollAdvanceDetail = ({
  Map<String, Object?> advance,
  List<Map<String, Object?>> journal,
});

extension PayrollFinance on PayrollService {
  bool get financeSupported => database.schemaVersion >= payrollFinanceVersion;

  Future<({bool financeOpen, int? cutover})> financeStatus() =>
      _owner((db) async {
        if (!financeSupported) return (financeOpen: false, cutover: null);
        final cutover = await _payrollCutover(db);
        return (
          financeOpen: cutover != null || await _financeOpeningOn(db) != null,
          cutover: cutover?['effective_at'] as int?,
        );
      });

  Future<PayrollCutoverPreview> previewPayrollCutover() =>
      _owner(_previewCutoverOn);

  Future<PayrollCutoverPreview> _previewCutoverOn(DatabaseExecutor db) async {
    final opening = await _financeOpeningOn(db);
    if (opening == null ||
        await _payrollCutover(db) != null ||
        (await db.query(
              'store_feature_policy',
              columns: ['payroll_finance_enabled'],
              where: 'id=1',
            )).single['payroll_finance_enabled'] !=
            1) {
      throw const AppError('payrollFinanceSetupRequired');
    }
    final positions = await db.rawQuery('''
      SELECT s.id,'slip' AS type,s.revision,s.net-${PayrollService._paid} AS amount,
        json_extract(s.snapshot,'\$.name') AS employee
      FROM payroll_slips s WHERE ${PayrollService._latest} AND s.state IN ('finalized','adjusted')
        AND s.net<>${PayrollService._paid}
      UNION ALL SELECT a.id,'advance',NULL,a.amount-${PayrollService._allocatedAt(payrollFinanceVersion)},e.name
      FROM payroll_advances a JOIN employees e ON e.id=a.employee_id
      WHERE a.amount<>${PayrollService._allocatedAt(payrollFinanceVersion)}
      ORDER BY type,id LIMIT 1001
    ''');
    if (positions.length > 1000) throw const AppError('m59FileLimit');
    final watermarks = (await db.rawQuery(
      '''SELECT
      (SELECT coalesce(max(rowid),0) FROM payroll_slips) AS slips,
      (SELECT coalesce(max(rowid),0) FROM payroll_events) AS events,
      (SELECT coalesce(max(rowid),0) FROM payroll_advances) AS advances''',
    )).single;
    final expenses = await db.rawQuery(
      '''SELECT id FROM finance_manual_transactions m
      WHERE m.kind='expense' AND m.reverses IS NULL AND NOT EXISTS(
        SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=m.id)
      ORDER BY m.effective_at DESC,m.id LIMIT 40''',
    );
    return (
      workspace: database.generation,
      owner: access.generation,
      zone: await _zone(db),
      currency: opening['currency_code'] as String,
      scale: opening['currency_scale'] as int,
      financeCutoff: opening['cutoff_at'] as int,
      slipWatermark: watermarks['slips'] as int,
      eventWatermark: watermarks['events'] as int,
      advanceWatermark: watermarks['advances'] as int,
      positions: List<PayrollOpeningPosition>.unmodifiable(
        positions.map(
          (row) => (
            type: row['type'] as String,
            id: row['id'] as String,
            revision: row['revision'] as int?,
            amount: row['amount'] as int,
            employee: row['employee'] as String,
          ),
        ),
      ),
      priorExpenses: List<String>.unmodifiable(
        expenses.map((row) => row['id'] as String),
      ),
    );
  }

  Future<void> confirmPayrollCutover(
    PayrollCutoverPreview preview,
    String operation,
    String reason,
    FreshActionProof proof,
  ) => _owner(
    (db) async {
      EntityId(operation);
      final note = payrollText(reason);
      final prior = await _payrollCutover(db);
      if (prior != null) {
        if (prior['operation_id'] != operation ||
            prior['reason'] != note ||
            prior['slip_watermark'] != preview.slipWatermark ||
            prior['event_watermark'] != preview.eventWatermark ||
            prior['advance_watermark'] != preview.advanceWatermark) {
          throw const AppError('payrollChanged');
        }
        return;
      }
      access.requireClaim(proof, 'payroll');
      final current = await _previewCutoverOn(db);
      if (jsonEncode(
                current.positions
                    .map((p) => [p.type, p.id, p.revision, p.amount])
                    .toList(),
              ) !=
              jsonEncode(
                preview.positions
                    .map((p) => [p.type, p.id, p.revision, p.amount])
                    .toList(),
              ) ||
          jsonEncode(current.priorExpenses) !=
              jsonEncode(preview.priorExpenses) ||
          current.financeCutoff != preview.financeCutoff ||
          current.zone != preview.zone ||
          current.currency != preview.currency ||
          current.scale != preview.scale ||
          current.slipWatermark != preview.slipWatermark ||
          current.eventWatermark != preview.eventWatermark ||
          current.advanceWatermark != preview.advanceWatermark) {
        throw const AppError('payrollChanged');
      }
      final now = access.clock.milliseconds;
      await _requireOpenFinancePeriod(db, now, current.financeCutoff);
      final audit = await _payrollFinanceAudit(
        db,
        'payroll_finance_cutover',
        operation,
      );
      final cutover = <String, Object?>{
        'id': 1,
        'operation_id': operation,
        'effective_at': now,
        'zone': current.zone,
        'currency_code': current.currency,
        'currency_scale': current.scale,
        'slip_watermark': current.slipWatermark,
        'event_watermark': current.eventWatermark,
        'advance_watermark': current.advanceWatermark,
        'reason': note,
        'audit_id': audit,
      };
      await db.insert('finance_payroll_cutover', cutover);
      for (final position in current.positions) {
        await db.insert('finance_payroll_open_positions', {
          'cutover_id': 1,
          'source_type': position.type,
          'source_id': position.id,
          'revision': position.revision,
          'amount': position.amount,
        });
        final isSlip = position.type == 'slip';
        final value = isSlip ? -position.amount : position.amount;
        await _sealPayrollPost(
          db,
          cutover,
          id: '$operation/${position.type}/${position.id}',
          kind: 'payrollOpening',
          effective: now,
          slipId: isSlip ? position.id : null,
          revision: position.revision,
          advance: isSlip ? null : position.id,
          legs: [
            (
              name: 'position',
              account: isSlip
                  ? position.amount < 0
                        ? payrollOverpaid
                        : payrollPayable
                  : payrollAdvanceReceivable,
              amount: value,
            ),
            (name: 'offset', account: 'openingOffset', amount: -value),
          ],
        );
      }
      access.requireClaim(proof, 'payroll');
    },
    write: true,
    expected: (database: preview.workspace, owner: preview.owner),
  );

  Future<void> classifyPayrollComponent(
    String id,
    int componentRevision,
    int expectedRevision,
    PayrollClassification classification,
    String reason,
    FreshActionProof proof,
  ) => _owner((db) async {
    access.requireClaim(proof, 'payroll');
    if (!financeSupported) invalidPayroll();
    final component = (await db.query(
      'payroll_components',
      where: 'id=? AND revision=?',
      whereArgs: [id, componentRevision],
    )).singleOrNull;
    if (component == null) invalidPayroll();
    final kind = PayrollComponent.fromJson(
      payrollJson(component['terms']),
    ).kind;
    if (classification != PayrollClassification.review &&
        (kind == PayrollLineKind.income) !=
            (classification == PayrollClassification.labor)) {
      throw const AppError('payrollFinanceMappingRequired');
    }
    final prior = (await db.query(
      'finance_payroll_component_map',
      columns: ['revision'],
      where: 'component_id=? AND component_revision=?',
      whereArgs: [id, componentRevision],
      limit: 1,
      orderBy: 'revision DESC',
    )).singleOrNull;
    if ((prior?['revision'] ?? 0) != expectedRevision) {
      throw const AppError('payrollChanged');
    }
    final audit = await _payrollFinanceAudit(
      db,
      'payroll_finance_classified',
      id,
    );
    final auditRow = (await db.query(
      'audit_log',
      columns: ['created_at'],
      where: 'id=?',
      whereArgs: [audit],
    )).single;
    await db.insert('finance_payroll_component_map', {
      'component_id': id,
      'component_revision': componentRevision,
      'revision': expectedRevision + 1,
      'classification': classification.name,
      'reason': payrollText(reason),
      'recorded_at': auditRow['created_at'],
      'audit_id': audit,
    });
    access.requireClaim(proof, 'payroll');
  }, write: true);

  Future<List<Map<String, Object?>>> payrollFundAccounts() =>
      _owner((db) async {
        if (await _payrollCutover(db) == null) return [];
        return db.query(
          'finance_accounts',
          columns: ['id', 'name', 'kind', 'revision'],
          where: "archived=0 AND kind IN ('reserve','bank','wallet','drawer')",
          orderBy: 'normalized_name,id',
          limit: 100,
        );
      });

  Future<List<Map<String, Object?>>> payrollHistoricalExpenseCandidates(
    String slip, {
    ({int date, int sequence})? before,
    CalendarDate? first,
    CalendarDate? last,
    String search = '',
    PayrollGrant? expected,
  }) => _owner((db) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return [];
    final effective = await _slipOn(db, slip);
    if (!await _legacySlipEligible(db, effective, cutover)) return [];
    if (first != null && last != null && first.iso.compareTo(last.iso) > 0) {
      invalidPayroll();
    }
    final cutoff = cutover['effective_at'] as int;
    final term = search.trim();
    if (term.length > 200) invalidPayroll();
    final relink = database.schemaVersion >= payrollReconciliationVersion;
    // A source expense retains its recorded business zone after store changes.
    // Broad UTC bounds let the existing date index narrow the zone lookup.
    const dayMs = 86400000;
    int utcMidnight(CalendarDate day) =>
        DateTime.parse('${day.iso}T00:00:00Z').millisecondsSinceEpoch;
    final broadStart = first == null ? null : utcMidnight(first) - dayMs;
    final broadEnd = last == null ? null : utcMidnight(last) + 2 * dayMs;
    String? sourceDayBounds;
    if (broadStart != null || broadEnd != null) {
      final zones = await db.rawQuery(
        '''SELECT DISTINCT t.time_zone FROM finance_manual_transactions t
        WHERE t.kind='expense' AND t.effective_at<=?
        ${broadStart == null ? '' : 'AND t.effective_at>=?'}
        ${broadEnd == null ? '' : 'AND t.effective_at<?'}''',
        [cutoff, ?broadStart, ?broadEnd],
      );
      if (zones.isEmpty) return [];
      sourceDayBounds = jsonEncode({
        for (final row in zones)
          row['time_zone'] as String: [
            if (first != null)
              access.clock
                  .dayStart(first, row['time_zone'] as String)
                  .milliseconds
            else
              null,
            if (last != null)
              access.clock
                  .dayStart(last, row['time_zone'] as String, nextDay: true)
                  .milliseconds
            else
              null,
          ],
      });
    }
    return db.rawQuery(
      '''SELECT t.id,t.amount,t.note,t.category_name,t.effective_at,t.sequence,
        t.time_zone,t.actor,t.currency_code,a.name AS account_name
      FROM finance_manual_transactions t JOIN finance_accounts a ON a.id=t.account_id
      WHERE t.kind='expense' AND t.reverses IS NULL AND t.effective_at<=?
        AND t.posted_at<=? AND t.currency_code=? AND t.currency_scale=? AND t.amount<=?
        ${broadStart == null ? '' : 'AND t.effective_at>=?'}
        ${broadEnd == null ? '' : 'AND t.effective_at<?'}
        ${sourceDayBounds == null ? '' : '''AND EXISTS(SELECT 1 FROM json_each(?) z WHERE z.key=t.time_zone
          AND (json_extract(z.value,'\$[0]') IS NULL OR t.effective_at>=json_extract(z.value,'\$[0]'))
          AND (json_extract(z.value,'\$[1]') IS NULL OR t.effective_at<json_extract(z.value,'\$[1]')))'''}
        ${before == null ? '' : 'AND (t.effective_at,t.sequence)<(?,?)'}
        ${term.isEmpty ? '' : '''AND (instr(lower(t.note),lower(?))>0
          OR instr(lower(t.category_name),lower(?))>0 OR t.id=?)'''}
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)
        AND NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_reviews r WHERE r.manual_id=t.id
          ${relink ? 'AND $activePayrollExpenseReview' : ''})
      ORDER BY t.effective_at DESC,t.sequence DESC LIMIT 41''',
      [
        cutoff,
        cutoff,
        cutover['currency_code'],
        cutover['currency_scale'],
        await _remainingHistoricalExpenseOn(db, effective),
        ?broadStart,
        ?broadEnd,
        ?sourceDayBounds,
        if (before != null) ...[before.date, before.sequence],
        if (term.isNotEmpty) ...[term, term, term],
      ],
    );
  }, expected: expected);

  Future<bool> _legacySlipEligible(
    DatabaseExecutor db,
    PayrollSlip slip,
    Map<String, Object?> cutover,
  ) async =>
      slip.effective &&
      (await db.rawQuery(
        '''SELECT 1 FROM payroll_slips
        WHERE id=? AND revision=? AND rowid<=?''',
        [slip.id, slip.revision, cutover['slip_watermark']],
      )).isNotEmpty;

  Future<int> _remainingHistoricalExpenseOn(
    DatabaseExecutor db,
    PayrollSlip slip,
  ) async {
    final row = (await db.rawQuery(
      '''SELECT coalesce(sum(r.matched_minor),0) AS assigned
      FROM finance_payroll_legacy_reviews r WHERE r.slip_id=? AND $activePayrollExpenseReview''',
      [slip.id],
    )).single;
    return slip.totals.gross - (row['assigned'] as int);
  }

  /// Owner attribution is supporting evidence. It produces no journal, cash,
  /// or change to the confirmed opening position.
  Future<void> reconcileHistoricalPayroll(
    String slip,
    int revision,
    String manualId,
    String operation,
    String reason,
    FreshActionProof proof,
  ) => _owner((db) async {
    EntityId(operation);
    final note = payrollText(reason);
    access.requireClaim(proof, 'payroll');
    final prior = (await db.query(
      'finance_payroll_legacy_reviews',
      where: 'id=?',
      whereArgs: [operation],
    )).singleOrNull;
    if (prior != null) {
      if (prior['manual_id'] != manualId ||
          prior['slip_id'] != slip ||
          prior['slip_revision'] != revision ||
          prior['reason'] != note) {
        throw const AppError('payrollChanged');
      }
      return;
    }
    final cutover = await _payrollCutover(db);
    final effective = await _atRevision(db, slip, revision);
    if (cutover == null || !await _legacySlipEligible(db, effective, cutover)) {
      throw const AppError('payrollFinanceLegacyReview');
    }
    final manual = (await db.rawQuery(
      '''SELECT t.amount FROM finance_manual_transactions t
      WHERE t.id=? AND t.kind='expense' AND t.reverses IS NULL AND t.effective_at<=?
        AND t.posted_at<=? AND t.currency_code=? AND t.currency_scale=?
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)''',
      [
        manualId,
        cutover['effective_at'],
        cutover['effective_at'],
        cutover['currency_code'],
        cutover['currency_scale'],
      ],
    )).singleOrNull;
    if (manual == null) throw const AppError('payrollFinanceLegacyReview');
    final relink = database.schemaVersion >= payrollReconciliationVersion;
    final previous = (await db.rawQuery(
      '''SELECT r.id,x.id AS released,x.recorded_at AS released_at
      FROM finance_payroll_legacy_reviews r LEFT JOIN finance_payroll_legacy_review_reversals x ON x.review_id=r.id
      WHERE r.manual_id=? ORDER BY r.rowid DESC LIMIT 1''',
      [manualId],
    )).singleOrNull;
    final timestamp = access.clock.milliseconds;
    if (previous != null &&
        (!relink ||
            previous['released'] == null ||
            (previous['released_at'] as int) > timestamp)) {
      throw const AppError('payrollChanged');
    }
    final amount = manual['amount'] as int;
    if (amount > await _remainingHistoricalExpenseOn(db, effective)) {
      throw const AppError('payrollFinanceLegacyReview');
    }
    await db.insert('finance_payroll_legacy_reviews', {
      'id': operation,
      'slip_id': slip,
      'slip_revision': revision,
      'manual_id': manualId,
      'matched_minor': amount,
      'reason': note,
      'recorded_at': timestamp,
      if (relink) 'previous_review_id': previous?['id'],
      'audit_id': await _payrollFinanceAudit(
        db,
        'payroll_legacy_reconciled',
        operation,
      ),
    });
    access.requireClaim(proof, 'payroll');
  }, write: true);

  Future<List<Map<String, Object?>>> payrollHistoricalExpenseLinks(
    String slip, {
    ({int date, String id})? before,
  }) => _owner((db) async {
    if (!financeSupported) return [];
    return db.rawQuery(
      '''SELECT r.*,x.id AS released,x.reason AS release_reason,x.recorded_at AS release_at,
        m.note AS expense_note,m.category_name,m.effective_at,m.time_zone
      FROM finance_payroll_legacy_reviews r JOIN finance_manual_transactions m ON m.id=r.manual_id
      LEFT JOIN finance_payroll_legacy_review_reversals x ON x.review_id=r.id
      WHERE r.slip_id=? ${before == null ? '' : 'AND (r.recorded_at,r.id)<(?,?)'}
      ORDER BY r.recorded_at DESC,r.id DESC LIMIT 41''',
      [
        slip,
        if (before != null) ...[before.date, before.id],
      ],
    );
  });

  Future<void> releaseHistoricalPayrollExpenseLink(
    String review,
    String operation,
    String reason,
    FreshActionProof proof,
  ) => _owner((db) async {
    EntityId(operation);
    access.requireClaim(proof, 'payroll');
    final original = (await db.query(
      'finance_payroll_legacy_reviews',
      where: 'id=?',
      whereArgs: [review],
    )).singleOrNull;
    if (original == null) throw const AppError('payrollFinanceLegacyReview');
    final note = payrollText(reason);
    final prior = (await db.query(
      'finance_payroll_legacy_review_reversals',
      where: 'review_id=?',
      whereArgs: [review],
    )).singleOrNull;
    if (prior != null) {
      if (prior['id'] != operation || prior['reason'] != note) {
        throw const AppError('payrollChanged');
      }
      return;
    }
    if ((original['recorded_at'] as int) > access.clock.milliseconds ||
        (await db.query(
          'finance_manual_transactions',
          columns: ['id'],
          where: 'reverses=?',
          whereArgs: [original['manual_id']],
          limit: 1,
        )).isNotEmpty) {
      throw const AppError('payrollFinanceLegacyReview');
    }
    await db.insert('finance_payroll_legacy_review_reversals', {
      'id': operation,
      'review_id': review,
      'reason': note,
      'recorded_at': access.clock.milliseconds,
      'audit_id': await _payrollFinanceAudit(
        db,
        'payroll_legacy_review_released',
        operation,
      ),
    });
    access.requireClaim(proof, 'payroll');
  }, write: true);

  Future<Map<String, Object?>?> payrollComponentClassification(
    String id,
    int revision,
  ) => _owner((db) async {
    if (!financeSupported) return null;
    return (await db.query(
      'finance_payroll_component_map',
      where: 'component_id=? AND component_revision=?',
      whereArgs: [id, revision],
      orderBy: 'revision DESC',
      limit: 1,
    )).singleOrNull;
  });

  Future<List<Map<String, Object?>>> payrollJournal(
    String slip, {
    int? before,
  }) => _owner((db) async {
    if (!financeSupported) return [];
    return db.query(
      'finance_payroll_posts',
      columns: ['id', 'kind', 'effective_at', 'sequence'],
      where: before == null ? 'slip_id=?' : 'slip_id=? AND sequence<?',
      whereArgs: [slip, ?before],
      orderBy: 'sequence DESC',
      limit: 40,
    );
  });

  /// Resolves an advance from a journal reference without loading the
  /// employee's full history or the directory.
  Future<PayrollAdvanceDetail> payrollAdvanceDetail(String id) => _owner((
    db,
  ) async {
    final rows = await db.rawQuery(
      '''SELECT a.*, ${PayrollService._allocatedAt(database.schemaVersion)} AS allocated,
         e.name,s.currency_code AS currency
         FROM payroll_advances a JOIN employees e ON e.id=a.employee_id
         CROSS JOIN store_settings s WHERE a.id=? AND s.id=1''',
      [id],
    );
    if (rows.isEmpty) invalidPayroll();
    final linked = financeSupported
        ? await db.query(
            'finance_payroll_posts',
            columns: ['id', 'kind'],
            where: 'advance_id=?',
            whereArgs: [id],
            orderBy: 'sequence DESC',
            limit: 40,
          )
        : <Map<String, Object?>>[];
    return (advance: rows.single, journal: linked);
  });

  Future<Map<String, Object?>?> _financeOpeningOn(DatabaseExecutor db) async =>
      financeSupported
      ? (await db.query('finance_opening', where: 'id=1')).singleOrNull
      : null;

  Future<Map<String, Object?>?> _payrollCutover(DatabaseExecutor db) async =>
      financeSupported
      ? (await db.query('finance_payroll_cutover', where: 'id=1')).singleOrNull
      : null;

  Future<String> _payrollFinanceAudit(
    DatabaseExecutor db,
    String action,
    String entity,
  ) async {
    final audit = _ids.next();
    await access.audit(db, action, entityId: entity, eventId: audit);
    return audit.value;
  }

  Future<void> _requireOpenFinancePeriod(
    DatabaseExecutor db,
    int at,
    int cutoff,
  ) async {
    if (at < cutoff ||
        at > access.clock.milliseconds ||
        (await db.rawQuery(
          '''
      SELECT 1 FROM finance_period_closes WHERE period_start<=? AND period_end>?
      UNION ALL SELECT 1 FROM finance_investor_decisions d
        WHERE d.reverses IS NULL AND d.period_start<=? AND d.period_end>?
          AND NOT EXISTS(SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=d.id) LIMIT 1
    ''',
          [at, at, at, at],
        )).isNotEmpty) {
      throw const AppError('payrollFinanceDateReview');
    }
  }

  Future<void> _sealPayrollPost(
    DatabaseExecutor db,
    Map<String, Object?> cutover, {
    required String id,
    required String kind,
    required int effective,
    int? recordedAt,
    bool recognizeToday = false,
    String? slipId,
    int? revision,
    String? event,
    String? advance,
    String? account,
    String? drawer,
    required List<_PayrollLeg> legs,
  }) async {
    final audit = await _payrollFinanceAudit(
      db,
      recognizeToday
          ? 'payroll_finance_recognized_today'
          : 'payroll_finance_posted',
      id,
    );
    final batch = db.batch();
    for (final leg in legs) {
      if (leg.amount == 0) continue;
      batch.insert('finance_payroll_legs', {
        'post_id': id,
        'leg': leg.name,
        'account_key': leg.account,
        'account_id': leg.account == account ? account : null,
        'minor': leg.amount,
      });
    }
    batch.insert('finance_payroll_posts', {
      'id': id,
      'kind': kind,
      'slip_id': slipId,
      'slip_revision': revision,
      'event_id': event,
      'advance_id': advance,
      'effective_at': effective,
      'recorded_at': recordedAt ?? access.clock.milliseconds,
      'time_zone': cutover['zone'],
      'currency_code': cutover['currency_code'],
      'currency_scale': cutover['currency_scale'],
      'account_id': account,
      'drawer_event': drawer,
      'audit_id': audit,
    });
    await batch.commit(noResult: true);
  }

  Future<int> _payrollEffectiveAt(
    DatabaseExecutor db,
    Map<String, Object?> cutover,
    CalendarDate day, {
    bool canUseNow = false,
  }) async {
    final zone = cutover['zone'] as String;
    final cutoff = cutover['effective_at'] as int;
    final now = access.clock.milliseconds;
    final midnight = access.clock.dayStart(day, zone).milliseconds;
    final sameCutoverDate = access.clock.dateAt(cutoff, zone) == day;
    final at = canUseNow
        ? now
        : sameCutoverDate && midnight < cutoff
        ? cutoff
        : midnight;
    await _requireOpenFinancePeriod(db, at, cutoff);
    return at;
  }

  Future<String?> _payrollDrawerOn(
    Transaction db,
    Map<String, Object?> cutover,
    PayrollFunds funds,
    String operation,
    int delta,
    CalendarDate day,
    String reason,
  ) async {
    final account = (await db.query(
      'finance_accounts',
      where: 'id=? AND archived=0 AND revision=?',
      whereArgs: [funds.account, funds.revision],
    )).singleOrNull;
    if (account == null ||
        account['currency_code'] != cutover['currency_code'] ||
        account['currency_scale'] != cutover['currency_scale']) {
      throw const AppError('payrollFinanceFundsRequired');
    }
    final accountKind = account['kind'];
    if (!const {'drawer', 'reserve', 'bank', 'wallet'}.contains(accountKind)) {
      throw const AppError('payrollFinanceFundsRequired');
    }
    final zone = cutover['zone'] as String;
    final dayEnd = access.clock.dayStart(day, zone, nextDay: true).milliseconds;
    // A backdated movement cannot use funds first confirmed on a later day.
    // Require review if an outgoing payment would rewrite a later balance.
    final balances = (await db.rawQuery(
      '''SELECT ${exactSqlSum('minor', 'CASE WHEN e.source_at<?1 THEN l.minor END')},
      coalesce(max(e.source_at<?1 AND e.id='opening:'||?2),0) AS known,
      coalesce(max(e.source_at>=?1),0) AS later
      FROM finance_journal_lines l JOIN finance_journal_entries e ON e.id=l.entry_id
      WHERE l.account_key=?2''',
      [dayEnd, funds.account],
    )).single;
    if ((account['created_at'] as int) >= dayEnd ||
        balances['known'] != 1 ||
        delta < 0 && balances['later'] == 1 ||
        readExactSqlSum(balances, 'minor') + BigInt.from(delta) < BigInt.zero) {
      throw const AppError('payrollFinanceFundsRequired');
    }
    if (accountKind != 'drawer') {
      if (funds.session != null || funds.pieces != null) invalidPayroll();
      return null;
    }
    final mapping = (await db.query(
      'finance_mappings',
      columns: ['account_id'],
      where: "method_id='cash'",
      orderBy: 'epoch DESC',
      limit: 1,
    )).singleOrNull;
    final pieces = funds.pieces;
    final currency = CurrencyPolicy.forCode(cutover['currency_code'] as String);
    if (mapping?['account_id'] != funds.account ||
        funds.session == null ||
        pieces == null ||
        day != access.clock.today(cutover['zone'] as String) ||
        pieces.total.amountMinor != delta.abs()) {
      throw const AppError('financeManualDrawer');
    }
    final empty = CashPieces(currency, {});
    final drawer = await CashDrawerLedger.postOn(
      db,
      CashierStore(access.clock),
      sourceKind: delta < 0 ? 'journal_out' : 'journal_in',
      sourceId: EntityId(operation),
      currency: currency,
      sessionId: EntityId(funds.session!),
      incoming: delta > 0 ? pieces : empty,
      outgoing: delta < 0 ? pieces : empty,
      reason: reason.isEmpty ? 'Payroll payment' : reason,
      operationKey: '$payrollDrawerPrefix$operation',
    );
    if (drawer == null) throw const AppError('financeManualDrawer');
    return drawer.value;
  }

  List<_PayrollLeg> _positionDelta(int before, int after) => [
    (
      name: 'salary',
      account: payrollPayable,
      amount: (before > 0 ? before : 0) - (after > 0 ? after : 0),
    ),
    (
      name: 'overpaid',
      account: payrollOverpaid,
      amount: (after < 0 ? -after : 0) - (before < 0 ? -before : 0),
    ),
  ];

  Future<_PayrollLeg> _mappedPayrollLeg(
    DatabaseExecutor db,
    PayrollLine line,
    int index,
  ) async {
    final source = line.source.split(':');
    final amount = line.kind == PayrollLineKind.income
        ? line.amount
        : -line.amount;
    String account;
    var name = 'line:$index';
    switch (source.first) {
      case 'rate':
      case 'overtime':
        account = 'operatingExpense';
      case 'advance':
        account = payrollAdvanceReceivable;
      case 'component':
        final map = (await db.query(
          'finance_payroll_component_map',
          where: 'component_id=? AND component_revision=?',
          whereArgs: [source[1], int.parse(source[2])],
          orderBy: 'revision DESC',
          limit: 1,
        )).singleOrNull;
        account = switch (map?['classification']) {
          'labor' || 'expenseOffset' => 'operatingExpense',
          'otherPayable' => payrollOtherPayable,
          _ => throw const AppError('payrollFinanceMappingRequired'),
        };
        name = '$name:${map!['revision']}';
      default:
        throw const AppError('payrollFinanceMappingRequired');
    }
    return (name: name, account: account, amount: amount);
  }

  Future<void> _postPayrollAccrual(
    DatabaseExecutor db,
    PayrollSlip slip,
    String operation, {
    required bool recognizeToday,
  }) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return;
    final expectedDay = CalendarDate(slip.snapshot['last'] as String);
    final at = await _payrollEffectiveAt(
      db,
      cutover,
      expectedDay,
      canUseNow: recognizeToday,
    );
    final legs = <_PayrollLeg>[
      for (final (index, line) in slip.lines.indexed)
        if (line.amount != 0) await _mappedPayrollLeg(db, line, index),
      ..._positionDelta(0, slip.totals.net),
    ];
    await _sealPayrollPost(
      db,
      cutover,
      id: operation,
      kind: 'payrollAccrual',
      effective: at,
      recordedAt: recognizeToday ? at : null,
      recognizeToday: recognizeToday,
      slipId: slip.id,
      revision: slip.revision,
      legs: legs,
    );
  }

  Future<void> _postPayrollCorrection(
    DatabaseExecutor db,
    PayrollSlip current,
    PayrollSlip saved,
    String operation,
    _PayrollLeg counterpart,
  ) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return;
    final now = access.clock.milliseconds;
    await _requireOpenFinancePeriod(db, now, cutover['effective_at'] as int);
    await _sealPayrollPost(
      db,
      cutover,
      id: operation,
      kind: 'payrollAdjustment',
      effective: now,
      recordedAt: now,
      slipId: saved.id,
      revision: saved.revision,
      legs: [
        counterpart,
        ..._positionDelta(
          current.outstanding!,
          saved.totals.net - current.paid,
        ),
      ],
    );
  }

  Future<void> _postPayrollVoid(
    DatabaseExecutor db,
    PayrollSlip saved,
    String operation,
  ) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return;
    final exact = await db.query(
      'finance_payroll_posts',
      columns: ['id'],
      where: "slip_id=? AND kind='payrollAccrual'",
      whereArgs: [saved.id],
      limit: 1,
    );
    if (exact.isEmpty) throw const AppError('payrollFinanceLegacyReview');
    final now = access.clock.milliseconds;
    await _requireOpenFinancePeriod(db, now, cutover['effective_at'] as int);
    final prior = await db.rawQuery(
      '''SELECT l.account_key,sum(l.minor) AS minor
      FROM finance_payroll_posts p JOIN finance_payroll_legs l ON l.post_id=p.id
      WHERE p.slip_id=? AND p.kind IN('payrollAccrual','payrollAdjustment','payrollPayment','payrollPaymentReversal')
        AND l.account_id IS NULL
      GROUP BY l.account_key ORDER BY l.account_key''',
      [saved.id],
    );
    await _sealPayrollPost(
      db,
      cutover,
      id: operation,
      kind: 'payrollVoid',
      effective: now,
      recordedAt: now,
      slipId: saved.id,
      revision: saved.revision,
      legs: [
        for (final (i, row) in prior.indexed)
          (
            name: 'reversal:$i',
            account: row['account_key'] as String,
            amount: -(row['minor'] as int),
          ),
      ],
    );
  }

  Future<void> _postPayrollPayment(
    DatabaseExecutor db,
    PayrollSlip current,
    String event,
    int amount,
    CalendarDate day,
    PayrollFunds? funds,
    String reason, {
    String? reverses,
  }) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return;
    if (funds == null) throw const AppError('payrollFinanceFundsRequired');
    final at = await _payrollEffectiveAt(db, cutover, day);
    final previous =
        (await db.rawQuery(
              '''SELECT max(effective_at) AS effective_at FROM finance_payroll_posts
         WHERE slip_id=? AND kind IN('payrollAccrual','payrollOpening','payrollAdjustment')''',
              [current.id],
            )).single['effective_at']
            as int?;
    final zone = cutover['zone'] as String;
    if (previous != null &&
        day.iso.compareTo(access.clock.dateAt(previous, zone).iso) < 0) {
      throw const AppError('payrollFinanceDateReview');
    }
    if (reverses != null) {
      final original = (await db.query(
        'finance_payroll_posts',
        columns: ['account_id', 'effective_at'],
        where: "event_id=? AND kind='payrollPayment'",
        whereArgs: [reverses],
      )).singleOrNull;
      if (original == null) throw const AppError('payrollFinanceLegacyReview');
      if (original['account_id'] != funds.account) {
        throw const AppError('payrollFinanceFundsRequired');
      }
      if (at < (original['effective_at'] as int)) {
        throw const AppError('payrollFinanceDateReview');
      }
    }
    final outflow = reverses == null ? amount : -amount;
    final drawer = await _payrollDrawerOn(
      db as Transaction,
      cutover,
      funds,
      event,
      -outflow,
      day,
      reason,
    );
    await _sealPayrollPost(
      db,
      cutover,
      id: event,
      kind: reverses == null ? 'payrollPayment' : 'payrollPaymentReversal',
      effective: at,
      slipId: current.id,
      revision: current.revision,
      event: event,
      account: funds.account,
      drawer: drawer,
      legs: [
        (name: 'funds', account: funds.account, amount: -outflow),
        ..._positionDelta(current.outstanding!, current.outstanding! - outflow),
      ],
    );
  }

  Future<void> _postPayrollAdvance(
    DatabaseExecutor db,
    String id,
    int amount,
    CalendarDate day,
    PayrollFunds? funds,
    String reason,
  ) async {
    final cutover = await _payrollCutover(db);
    if (cutover == null) return;
    if (funds == null) throw const AppError('payrollFinanceFundsRequired');
    final at = await _payrollEffectiveAt(db, cutover, day);
    final drawer = await _payrollDrawerOn(
      db as Transaction,
      cutover,
      funds,
      id,
      -amount,
      day,
      reason,
    );
    await _sealPayrollPost(
      db,
      cutover,
      id: id,
      kind: 'payrollAdvance',
      effective: at,
      advance: id,
      account: funds.account,
      drawer: drawer,
      legs: [
        (name: 'advance', account: payrollAdvanceReceivable, amount: amount),
        (name: 'funds', account: funds.account, amount: -amount),
      ],
    );
  }

  Future<void> _checkPayrollFundRetry(
    DatabaseExecutor db,
    String operation,
    PayrollFunds? funds,
  ) async {
    if (!financeSupported) return;
    final prior = (await db.query(
      'finance_payroll_posts',
      columns: ['account_id', 'drawer_event'],
      where: 'id=?',
      whereArgs: [operation],
    )).singleOrNull;
    if (prior?['account_id'] != funds?.account) {
      throw const AppError('payrollChanged');
    }
    if (prior?['drawer_event'] case final String drawer) {
      final event = (await db.query(
        'cash_drawer_events',
        where: 'id=?',
        whereArgs: [drawer],
      )).single;
      final outgoing = (event['cash_out_minor'] as int) > 0;
      if (funds?.session != event['session_id'] ||
          funds?.pieces?.encode() !=
              event[outgoing ? 'out_counts_json' : 'in_counts_json']) {
        throw const AppError('payrollChanged');
      }
    } else if (funds?.session != null || funds?.pieces != null) {
      throw const AppError('payrollChanged');
    }
  }
}
