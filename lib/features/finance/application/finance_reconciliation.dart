part of 'finance_service.dart';

typedef FinanceComparison = ({
  String account,
  CurrencyPolicy currency,
  int at,
  String zone,
  BigInt? recorded,
  int generation,
  String? drawerSession,
  int? physicalActual,
  int? physicalExpected,
});

extension FinanceReconciliation on FinanceService {
  Future<FinanceComparison> _comparisonOn(
    DatabaseExecutor db,
    String account,
    int instant, {
    String? drawerSession,
    bool historical = false,
  }) async {
    if (!_settlement || instant < 0 || instant > access.clock.milliseconds) {
      throw _invalid;
    }
    final store = await FinanceService._settings(db);
    final row = (await db.query(
      'finance_accounts',
      where: 'id=?',
      whereArgs: [account],
    )).singleOrNull;
    final opening = await FinanceService._opening(db);
    if (row == null || opening == null) throw _invalid;
    final currency = CurrencyPolicy.forCode(row['currency_code'] as String);
    var zone = store['time_zone'] as String;
    var at = instant;
    int? drawerActual, drawerExpected;
    if (drawerSession != null) {
      final count = (await db.rawQuery(
        '''SELECT c.*,s.time_zone,s.currency_code,
          (SELECT m.account_id FROM finance_mappings m WHERE m.method_id='cash'
            AND m.created_at<=s.created_at ORDER BY m.epoch DESC LIMIT 1) AS session_account,
          EXISTS(SELECT 1 FROM finance_mappings m WHERE m.method_id='cash'
            AND m.created_at>s.created_at AND m.created_at<=c.created_at AND m.account_id IS NOT ?) AS remapped
        FROM cash_drawer_closures c JOIN cash_drawer_sessions s ON s.id=c.session_id
        WHERE c.session_id=? AND c.observed_counts_json IS NOT NULL''',
        [account, drawerSession],
      )).singleOrNull;
      if (row['kind'] != 'drawer' ||
          count == null ||
          count['currency_code'] != currency.code ||
          account != count['session_account'] ||
          count['remapped'] != 0 ||
          count['created_at'] != instant) {
        throw _invalid;
      }
      at = count['created_at'] as int;
      zone = count['time_zone'] as String;
      drawerActual = CashPieces.decode(
        currency,
        count['observed_counts_json'] as String,
      ).total.amountMinor;
      if (count['expected_known'] == 1) {
        drawerExpected = CashPieces.decode(
          currency,
          count['expected_counts_json'] as String,
        ).total.amountMinor;
      }
    } else if (!historical &&
        row['kind'] == 'drawer' &&
        (await CashDrawerLedger.operationalPolicyOn(db, _cashStore)).active) {
      throw const AppError('financeReconciliationDrawerCount');
    }
    final knownOpening = (await db.rawQuery(
      '''SELECT 1 FROM finance_entries e
      JOIN finance_lines l ON l.entry_id=e.id AND l.leg='position' AND l.account_id=?
      WHERE e.kind='opening' AND e.source_at<=? LIMIT 1''',
      [account, at],
    )).isNotEmpty;
    BigInt? recorded;
    if (knownOpening && at >= (opening['cutoff_at'] as int)) {
      final sums = (await db.rawQuery(
        '''SELECT COALESCE(SUM(l.minor/1000000),0) AS blocks,
        COALESCE(SUM(l.minor%1000000),0) AS minor,COALESCE(SUM(l.residual),0) AS residual
        FROM $_lines l JOIN $_entries e ON e.id=l.entry_id
        WHERE l.account_key=? AND e.source_at<=?''',
        [account, at],
      )).single;
      recorded =
          BigInt.from(sums['blocks'] as int) * _unit * _unit + _micros(sums);
    }
    return (
      account: account,
      currency: currency,
      at: at,
      zone: zone,
      recorded: recorded,
      generation: access.database.generation,
      drawerSession: drawerSession,
      physicalActual: drawerActual,
      physicalExpected: drawerExpected,
    );
  }

  Future<FinanceComparison> previewReconciliation(
    String account,
    int at, {
    String? drawerSession,
  }) => _read(
    (db) => _comparisonOn(db, account, at, drawerSession: drawerSession),
  );

  Future<FinanceComparison> recompareReconciliation(String id) =>
      _read((db) async {
        if (!_settlement) throw _invalid;
        final row = (await db.query(
          'finance_reconciliations',
          where: 'id=?',
          whereArgs: [id],
        )).singleOrNull;
        if (row == null) throw _stale;
        return _comparisonOn(
          db,
          row['account_id'] as String,
          row['source_at'] as int,
          drawerSession: row['drawer_session'] as String?,
          historical: true,
        );
      });

  Future<List<Map<String, Object?>>> reconciliationDrawerCounts() => _read(
    (db) => db.rawQuery('''
    SELECT c.session_id,c.created_at,s.store_day FROM cash_drawer_closures c
    JOIN cash_drawer_sessions s ON s.id=c.session_id WHERE c.observed_counts_json IS NOT NULL
    ORDER BY c.created_at DESC,c.session_id DESC LIMIT 25'''),
  );

  /// Observations preserve the comparison shown to the owner. A changed ledger
  /// position at the same cutoff requires a new preview, including for cash.
  Future<String> saveReconciliation(
    String id,
    FinanceComparison preview, {
    required int actual,
    String reference = '',
    String note = '',
    required FreshActionProof proof,
  }) => _write(preview.generation, (db) async {
    if (!_settlement ||
        id.length != 36 ||
        actual.abs() > manualFinanceLimit ||
        reference.trim().length > 120 ||
        note.trim().length > 1000) {
      throw _invalid;
    }
    final values = {
      'account_id': preview.account,
      'source_at': preview.at,
      'time_zone': preview.zone,
      'actual': actual,
      'recorded_micros': preview.recorded?.toString(),
      'drawer_session': preview.drawerSession,
      'reference': reference.trim(),
      'note': note.trim(),
    };
    final previous = (await db.query(
      'finance_reconciliations',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (previous != null) {
      if (values.entries.any((entry) => previous[entry.key] != entry.value)) {
        throw _stale;
      }
      return id;
    }
    if ((await _settlementFlagsOn(db) &
            FinanceSettlementCapability.balance.bit) ==
        0) {
      throw _invalid;
    }
    final current = await _comparisonOn(
      db,
      preview.account,
      preview.at,
      drawerSession: preview.drawerSession,
    );
    if (current != preview) throw _stale;
    if (current.physicalActual != null && actual != current.physicalActual) {
      throw _invalid;
    }
    await db.insert('finance_reconciliations', {
      'id': id,
      ...values,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, reconciliationAudit, entityId: id);
    return id;
  }, proof: proof);

  Future<List<Map<String, Object?>>> reconciliationHistory(
    String account, {
    int? beforeAt,
    String? beforeId,
  }) => _read((db) async {
    if (!_settlement || (beforeAt == null) != (beforeId == null)) {
      throw _invalid;
    }
    return db.query(
      'finance_reconciliations',
      where:
          'account_id=? ${beforeAt == null ? '' : 'AND (source_at,id)<(?,?)'}',
      whereArgs: [
        account,
        if (beforeAt != null) ...[beforeAt, beforeId],
      ],
      orderBy: 'source_at DESC,id DESC',
      limit: 25,
    );
  });
}

extension FinanceStatementMatching on FinanceService {
  Future<String> recordStatementEvidence({
    required String id,
    required String account,
    required int at,
    required int amount,
    required String reference,
    required String note,
    String? observation,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    final opening = await FinanceService._opening(db);
    final evidence = note.trim();
    final clean = reference.trim();
    if (!_settlement ||
        opening == null ||
        at < 0 ||
        at > access.clock.milliseconds ||
        id.length != 36 ||
        amount == 0 ||
        amount.abs() > manualFinanceLimit ||
        clean.length > 120 ||
        evidence.isEmpty ||
        evidence.length > 1000) {
      throw _invalid;
    }
    final settings = await FinanceService._settings(db);
    final values = {
      'account_id': account,
      'source_at': at,
      'amount': amount,
      'time_zone': settings['time_zone'],
      'reference': clean.isEmpty ? null : clean,
      'note': evidence,
      'observation_id': observation,
    };
    final same = (await db.query(
      'finance_statement_evidence',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (same != null) {
      if (values.entries.any((e) => same[e.key] != e.value)) throw _stale;
      return id;
    }
    if (await _settlementFlagsOn(db) &
            FinanceSettlementCapability.matching.bit ==
        0) {
      if (!settlementAuditEnabled || observation == null) throw _invalid;
      if (settlementRefinementEnabled) {
        final existing = (await db.query(
          'finance_reconciliations',
          where: 'id=? AND account_id=? AND source_at=?',
          whereArgs: [observation, account, at],
        )).singleOrNull;
        final recorded = existing?['recorded_micros'] as String?;
        if (recorded == null) throw _invalid;
        final difference =
            BigInt.from(existing!['actual'] as int) * _unit -
            BigInt.parse(recorded);
        final proposed = BigInt.from(amount) * _unit;
        final prior = (await db.rawQuery(
          '''SELECT COALESCE(SUM(ABS(amount)/1000000),0) AS blocks,
          COALESCE(SUM(ABS(amount)%1000000),0) AS remainder FROM finance_statement_evidence
          WHERE observation_id=? AND (amount>0)=?''',
          [observation, amount > 0 ? 1 : 0],
        )).single;
        final documented =
            (BigInt.from(prior['blocks'] as int) * _unit +
                BigInt.from(prior['remainder'] as int)) *
            _unit;
        if (difference.sign != proposed.sign ||
            proposed.abs() + documented > difference.abs()) {
          throw _invalid;
        }
      }
    }
    if (clean.isNotEmpty &&
        (await db.query(
          'finance_statement_evidence',
          where: 'account_id=? AND reference=?',
          whereArgs: [account, clean],
        )).isNotEmpty) {
      throw const AppError('financePayoutDuplicateReference');
    }
    await db.insert('finance_statement_evidence', {
      'id': id,
      ...values,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, statementAudit, entityId: id);
    return id;
  }, proof: proof);

  Future<List<Map<String, Object?>>> statementEvidence(
    String account, {
    int? beforeAt,
    String? beforeId,
    String? observation,
  }) => _read((db) async {
    if (!_settlement || (beforeAt == null) != (beforeId == null)) {
      throw _invalid;
    }
    return db.rawQuery(
      '''SELECT e.*,COALESCE((SELECT SUM(m.amount) FROM finance_statement_match_status m
        WHERE m.evidence_id=e.id AND m.status='matched'),0) AS matched,
        EXISTS(SELECT 1 FROM finance_statement_match_status m WHERE m.evidence_id=e.id AND m.status='review') AS needs_review
      FROM finance_statement_evidence e WHERE e.account_id=? ${observation == null ? '' : 'AND e.observation_id=?'}
        ${beforeAt == null ? '' : 'AND (e.source_at,e.id)<(?,?)'}
      ORDER BY e.source_at DESC,e.id DESC LIMIT 25''',
      [
        account,
        ?observation,
        if (beforeAt != null) ...[beforeAt, beforeId],
      ],
    );
  });

  Future<List<Map<String, Object?>>> statementMatches(String evidence) =>
      _read((db) async {
        if (!_settlement) throw _invalid;
        return db.query(
          'finance_statement_match_status',
          where: 'evidence_id=?',
          whereArgs: [evidence],
          orderBy: 'sequence DESC',
          limit: 100,
        );
      });

  /// Candidates are scoped to the evidence account and a chosen bounded date
  /// range. Amount agreement only orders suggestions; the owner confirms.
  Future<List<Map<String, Object?>>> statementCandidates(
    String evidence, {
    required int from,
    required int through,
  }) => _read((db) async {
    if (!_settlement ||
        from < 0 ||
        through < from ||
        through - from > const Duration(days: 93).inMilliseconds) {
      throw _invalid;
    }
    final source = (await db.query(
      'finance_statement_evidence',
      where: 'id=?',
      whereArgs: [evidence],
    )).singleOrNull;
    if (source == null) throw _stale;
    final sign = (source['amount'] as int).sign;
    return db.rawQuery(
      '''SELECT j.id,j.kind,j.source_at,SUM(l.minor)*? AS amount,
      COALESCE((SELECT SUM(m.amount) FROM finance_statement_match_status m
        WHERE m.entry_id=j.id AND m.account_id=? AND m.status<>'reopened'),0) AS allocated
      FROM $_lines l JOIN $_entries j ON j.id=l.entry_id
      WHERE l.account_key=? AND j.source_at BETWEEN ? AND ? AND j.kind NOT IN('opening','settlementReversal')
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE j.id='settlement:'||v.reverses)
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions v WHERE j.id='manual:'||v.reverses)
        AND NOT EXISTS(SELECT 1 FROM finance_entries v WHERE v.kind='paymentReversal' AND j.id='collection:'||v.related_id)
        AND NOT EXISTS(SELECT 1 FROM finance_entries v WHERE v.kind='saleReversal' AND j.id='sale:'||v.related_id)
      GROUP BY j.id HAVING SUM(l.residual)=0 AND amount>allocated
      ORDER BY amount-allocated=? DESC,abs(j.source_at-?),j.source_at DESC,j.sequence DESC LIMIT 25''',
      [
        sign,
        source['account_id'],
        source['account_id'],
        from,
        through,
        (source['amount'] as int).abs(),
        source['source_at'],
      ],
    );
  });

  Future<void> matchStatement({
    required String id,
    required String evidence,
    required String entry,
    required int amount,
    required String reason,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!_settlement ||
        id.length != 36 ||
        amount < 1 ||
        amount > manualFinanceLimit ||
        reason.trim().isEmpty ||
        reason.trim().length > 1000 ||
        !settlementAuditEnabled &&
            (await _settlementFlagsOn(db) &
                    FinanceSettlementCapability.matching.bit) ==
                0) {
      throw _invalid;
    }
    final prior = (await db.query(
      'finance_statement_matches',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (prior != null) {
      if (prior['evidence_id'] != evidence ||
          prior['entry_id'] != entry ||
          prior['amount'] != amount ||
          prior['reason'] != reason.trim()) {
        throw _stale;
      }
      return;
    }
    if (settlementRefinementEnabled &&
        await _settlementFlagsOn(db) &
                FinanceSettlementCapability.matching.bit ==
            0 &&
        (await db.rawQuery(
          '''SELECT 1 FROM finance_statement_evidence e JOIN $_entries j ON j.id=?
          WHERE e.id=? AND j.source_at<=? AND j.kind NOT IN('opening','settlementReversal')
          AND EXISTS(SELECT 1 FROM $_lines l WHERE l.entry_id=j.id AND l.account_id=e.account_id)
          LIMIT 1''',
          [entry, evidence, access.clock.milliseconds],
        )).isEmpty) {
      throw _invalid;
    }
    await db.insert('finance_statement_matches', {
      'id': id,
      'evidence_id': evidence,
      'entry_id': entry,
      'amount': amount,
      'matched_at': access.clock.milliseconds,
      'reason': reason.trim(),
    });
    await access.audit(db, statementMatchAudit, entityId: id);
  }, proof: proof);

  Future<void> reopenStatementMatch(
    String id, {
    required String reason,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!_settlement || reason.trim().isEmpty || reason.trim().length > 1000) {
      throw _invalid;
    }
    final prior = (await db.query(
      'finance_statement_reopens',
      where: 'match_id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (prior != null) {
      if (prior['reason'] != reason.trim()) throw _stale;
      return;
    }
    final last = Sqflite.firstIntValue(
      await db.rawQuery('SELECT MAX(sequence) FROM finance_statement_matches'),
    );
    if (last == null) throw _stale;
    await db.insert('finance_statement_reopens', {
      'match_id': id,
      'last_sequence': last,
      'recorded_at': access.clock.milliseconds,
      'reason': reason.trim(),
    });
    await access.audit(db, statementReopenAudit, entityId: id);
  }, proof: proof);
}
