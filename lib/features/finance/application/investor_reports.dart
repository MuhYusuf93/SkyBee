part of 'finance_service.dart';

extension InvestorReporting on FinanceService {
  /// The individual snapshot contains only its own totals and identity. The
  /// same scope predicate is used for every page emitted to screen and export.
  Future<InvestorReportSnapshot> investorReport(
    InvestorReport scope,
    BusinessPeriod period, {
    String? participant,
    bool? archived,
  }) => _read((db) async {
    await _requireInvestor(db);
    if ((scope == InvestorReport.individual) != (participant != null)) {
      throw _invalid;
    }
    final settings = (await db.query('store_settings', where: 'id=1')).single;
    final zone = settings['time_zone'] as String;
    final currency = CurrencyPolicy.forCode(
      settings['currency_code'] as String,
    );
    final start = access.clock.dayStart(period.first, zone).milliseconds;
    final end = access.clock
        .dayStart(period.last, zone, nextDay: true)
        .milliseconds;
    final now = access.clock.milliseconds;
    if (start >= end ||
        period.last.iso.compareTo(access.clock.today(zone).iso) > 0) {
      throw _invalid;
    }
    final opening = await FinanceService._opening(db);
    final policy = await _businessPolicyOn(db);
    final profile = participant == null
        ? null
        : await _investorProfile(db, participant);
    final facts = await db.rawQuery(
      '''
      WITH totals(role,amount) AS (
        SELECT 'capital',f.minor FROM finance_investor_capital_facts f
          WHERE f.effective_at<CAST(?1 AS INTEGER) AND f.posted_at<CAST(?1 AS INTEGER) AND (?2='' OR f.participant=?2)
        UNION ALL SELECT CASE f.kind
          WHEN 'attribution' THEN 'attributed' WHEN 'initial' THEN 'initial'
          WHEN 'additional' THEN 'additional' ELSE 'capitalReturn' END,f.minor
          FROM finance_investor_capital_facts f WHERE f.effective_at<CAST(?1 AS INTEGER) AND f.posted_at<CAST(?1 AS INTEGER)
          AND (?2='' OR f.participant=?2)
        UNION ALL SELECT 'determined',a.amount
          FROM finance_investor_allocations a JOIN finance_investor_decisions d ON d.id=a.decision
          JOIN finance_investor_commands c ON c.id=d.id
          WHERE d.effective_at<CAST(?1 AS INTEGER) AND c.recorded_at<CAST(?1 AS INTEGER) AND (?2='' OR a.participant=?2)
            AND NOT EXISTS(SELECT 1 FROM finance_investor_decisions r
              JOIN finance_investor_commands rc ON rc.id=r.id
              WHERE r.reverses=d.id AND r.effective_at<CAST(?1 AS INTEGER) AND rc.recorded_at<CAST(?1 AS INTEGER))
        UNION ALL SELECT 'paid',p.minor FROM finance_investor_payment_facts p
          WHERE p.effective_at<CAST(?1 AS INTEGER) AND p.posted_at<CAST(?1 AS INTEGER) AND (?2='' OR p.participant=?2)
        UNION ALL SELECT 'unallocated',t.amount-coalesce((SELECT sum(CASE WHEN a.reverses IS NULL THEN a.amount ELSE -a.amount END)
          FROM finance_investor_attributions a JOIN finance_investor_commands c ON c.id=a.id
          WHERE a.source=t.id AND a.effective_at<CAST(?1 AS INTEGER) AND c.recorded_at<CAST(?1 AS INTEGER)),0)
          FROM finance_manual_transactions t WHERE ?2='' AND t.kind='capital' AND t.actor='owner'
          AND t.effective_at<CAST(?1 AS INTEGER) AND t.posted_at<CAST(?1 AS INTEGER) AND t.reverses IS NULL
          AND NOT EXISTS(SELECT 1 FROM finance_investor_movements m WHERE m.source=t.id)
          AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions r
             WHERE r.reverses=t.id AND r.effective_at<CAST(?1 AS INTEGER) AND r.posted_at<CAST(?1 AS INTEGER))
      )
      SELECT role,sum(amount/1000000) AS high,sum(amount%1000000) AS low FROM totals GROUP BY role
      ''',
      [end, participant ?? ''],
    );
    final amounts = <String, BigInt>{
      for (final key in [
        'capital',
        'initial',
        'additional',
        'capitalReturn',
        'attributed',
        'determined',
        'paid',
        if (participant == null) 'unallocated',
      ])
        key: BigInt.zero,
      for (final row in facts)
        row['role'] as String:
            BigInt.from(row['high'] as int) * _unit +
            BigInt.from(row['low'] as int),
    };
    amounts['unpaid'] = amounts['determined']! - amounts['paid']!;
    final count = participant != null
        ? null
        : (await db.rawQuery(
                '''
      SELECT count(*) AS n FROM finance_investor_profiles p JOIN finance_investor_commands c ON c.id=p.operation
      WHERE p.archived=0 AND p.joined<=?2 AND c.recorded_at<?1 AND NOT EXISTS(
        SELECT 1 FROM finance_investor_profiles n JOIN finance_investor_commands nc ON nc.id=n.operation
        WHERE n.participant=p.participant AND n.revision>p.revision AND nc.recorded_at<?1)
      ''',
                [end, period.last.iso],
              )).single['n']
              as int;
    final historicalProfile = participant == null
        ? null
        : (await db.rawQuery(
            '''
      SELECT p.name FROM finance_investor_profiles p JOIN finance_investor_commands c ON c.id=p.operation
      WHERE p.participant=? AND c.recorded_at<? ORDER BY p.revision DESC LIMIT 1
      ''',
            [participant, end],
          )).singleOrNull;
    return (
      scope: scope,
      period: period,
      currency: currency,
      store: settings['name'] as String? ?? '',
      zone: zone,
      start: start,
      end: end,
      generated: now,
      cutover: opening?['cutoff_at'] as int?,
      generation: access.database.generation,
      revision: access.database.revision,
      session: access.generation,
      participant: participant,
      participantName: (historicalProfile ?? profile)?['name'] as String?,
      archived: archived,
      exportEnabled: policy.flags & BusinessReportOption.export.bit != 0,
      amounts: Map<String, BigInt>.unmodifiable(amounts),
      count: count,
    );
  });

  Future<void> requireInvestorReport(
    InvestorReportSnapshot snapshot, {
    bool exporting = false,
    bool staged = false,
  }) => _read(
    (db) => _requireInvestorReportOn(
      db,
      snapshot,
      exporting: exporting,
      staged: staged,
    ),
  );

  Future<void> _requireInvestorReportOn(
    DatabaseExecutor db,
    InvestorReportSnapshot snapshot, {
    required bool exporting,
    bool staged = false,
  }) async {
    await _requireInvestor(db);
    if ((snapshot.scope == InvestorReport.individual) !=
        (snapshot.participant != null)) {
      throw _invalid;
    }
    if (snapshot.generation != access.database.generation ||
        snapshot.session != access.generation ||
        (!staged && snapshot.revision != access.database.revision)) {
      throw _stale;
    }
    if (exporting &&
        (!snapshot.exportEnabled ||
            (await _businessPolicyOn(db)).flags &
                    BusinessReportOption.export.bit ==
                0)) {
      throw _reportDisabled;
    }
  }

  Future<InvestorReportPage> investorReportPage(
    InvestorReportSnapshot snapshot, {
    InvestorReportCursor? after,
  }) => _read((db) async {
    await _requireInvestorReportOn(db, snapshot, exporting: false);
    final historical = snapshot.scope == InvestorReport.ownership;
    final individual = snapshot.scope == InvestorReport.individual;
    final branches = <String>[
      if (snapshot.scope == InvestorReport.summary)
        '''SELECT c.recorded_at AS at,'participant' AS role,p.participant AS id,p.participant,p.name,
          p.participant AS source,coalesce(k.total,0) AS amount,NULL AS bps,NULL AS paid,NULL AS unpaid,
          p.joined AS first_day,NULL AS last_day,NULL AS account,NULL AS evidence,
          NULL AS approved,NULL AS retained,NULL AS method,NULL AS basis,NULL AS reverses,NULL AS agreement
        FROM finance_investor_profiles p JOIN finance_investor_commands c ON c.id=p.operation
        LEFT JOIN (SELECT participant,sum(minor) AS total FROM finance_investor_capital_facts
          WHERE effective_at<CAST(?2 AS INTEGER) AND posted_at<CAST(?2 AS INTEGER) GROUP BY participant) k ON k.participant=p.participant
        WHERE CAST(?1 AS INTEGER)<CAST(?2 AS INTEGER) AND ?3='' AND c.recorded_at<CAST(?2 AS INTEGER) AND NOT EXISTS(
          SELECT 1 FROM finance_investor_profiles n JOIN finance_investor_commands nc ON nc.id=n.operation
          WHERE n.participant=p.participant AND n.revision>p.revision AND nc.recorded_at<CAST(?2 AS INTEGER))''',
      if (historical || individual || snapshot.scope == InvestorReport.summary)
        '''SELECT a.effective_at AS at,'share_'||a.kind AS role,s.participant||':'||a.id AS id,
          s.participant,p.name,a.id AS source,0 AS amount,s.bps AS bps,NULL AS paid,NULL AS unpaid,
          a.day AS first_day,NULL AS last_day,NULL AS account,${individual ? 'NULL' : 'a.evidence'} AS evidence,
          NULL AS approved,NULL AS retained,NULL AS method,NULL AS basis,NULL AS reverses,a.id AS agreement
        FROM finance_investor_agreements a JOIN finance_investor_commands c ON c.id=a.id
        JOIN finance_investor_shares s ON s.agreement=a.id
        JOIN finance_investor_profiles p ON p.participant=s.participant AND p.revision=s.profile_revision
        WHERE a.effective_at<CAST(?2 AS INTEGER) AND c.recorded_at<CAST(?2 AS INTEGER) AND (?3='' OR s.participant=?3)
          ${historical ? 'AND a.effective_at>=CAST(?1 AS INTEGER)' : '''AND NOT EXISTS(
            SELECT 1 FROM finance_investor_agreements n JOIN finance_investor_commands nc ON nc.id=n.id
            WHERE n.kind=a.kind AND n.effective_at>a.effective_at AND n.effective_at<CAST(?2 AS INTEGER) AND nc.recorded_at<CAST(?2 AS INTEGER))'''}''',
      if (individual || snapshot.scope == InvestorReport.capital)
        '''SELECT f.effective_at,'capital_'||f.kind,f.id,f.participant,p.name,f.source,f.minor,NULL,NULL,NULL,
          NULL,NULL,${individual ? 'NULL,NULL' : 'a.name,f.note'},NULL,NULL,NULL,NULL,f.reverses,NULL
        FROM finance_investor_capital_facts f JOIN finance_investor_current_profiles p ON p.participant=f.participant
        LEFT JOIN finance_accounts a ON a.id=f.account_id
        WHERE f.effective_at>=CAST(?1 AS INTEGER) AND f.effective_at<CAST(?2 AS INTEGER) AND f.posted_at<CAST(?2 AS INTEGER) AND (?3='' OR f.participant=?3)''',
      if (individual ||
          snapshot.scope == InvestorReport.distributions ||
          snapshot.scope == InvestorReport.unpaid)
        '''SELECT d.effective_at,'determination',a.participant||':'||d.id,a.participant,p.name,d.id,a.amount,NULL,
          coalesce((SELECT sum(f.minor) FROM finance_investor_payment_facts f
            WHERE f.decision=d.id AND f.participant=a.participant AND f.effective_at<CAST(?2 AS INTEGER) AND f.posted_at<CAST(?2 AS INTEGER)),0),
          CASE WHEN r.id IS NULL THEN a.amount-coalesce((SELECT sum(f.minor) FROM finance_investor_payment_facts f
            WHERE f.decision=d.id AND f.participant=a.participant AND f.effective_at<CAST(?2 AS INTEGER) AND f.posted_at<CAST(?2 AS INTEGER)),0)
            ELSE 0 END,d.first_day,d.last_day,NULL,${individual ? 'NULL,NULL,NULL' : 'd.evidence,d.approved,d.retained'},
          d.method,d.basis,r.id,d.agreement
        FROM finance_investor_allocations a JOIN finance_investor_decisions d ON d.id=a.decision
        JOIN finance_investor_commands c ON c.id=d.id
        JOIN finance_investor_profiles p ON p.participant=a.participant AND p.revision=a.profile_revision
        LEFT JOIN finance_investor_decisions r ON r.reverses=d.id AND r.effective_at<CAST(?2 AS INTEGER)
        WHERE d.effective_at<CAST(?2 AS INTEGER) AND c.recorded_at<CAST(?2 AS INTEGER) AND (?3='' OR a.participant=?3)
          ${snapshot.scope == InvestorReport.unpaid ? '' : 'AND d.effective_at>=CAST(?1 AS INTEGER)'}''',
      if (individual ||
          snapshot.scope == InvestorReport.unpaid ||
          snapshot.scope == InvestorReport.distributions)
        '''SELECT f.effective_at,'payment',f.id,f.participant,p.name,f.decision,f.minor,NULL,NULL,NULL,
          NULL,NULL,${individual ? 'NULL,NULL' : 'a.name,f.note'},NULL,NULL,NULL,NULL,f.reverses,NULL
        FROM finance_investor_payment_facts f JOIN finance_investor_current_profiles p ON p.participant=f.participant
        LEFT JOIN finance_accounts a ON a.id=f.account_id
        WHERE f.effective_at>=CAST(?1 AS INTEGER) AND f.effective_at<CAST(?2 AS INTEGER) AND f.posted_at<CAST(?2 AS INTEGER) AND (?3='' OR f.participant=?3)''',
    ];
    final rows = await db.rawQuery(
      '''
      WITH facts(at,role,id,participant,name,source,amount,bps,paid,unpaid,first_day,last_day,account,evidence,
        approved,retained,method,basis,reverses,agreement) AS (${branches.join(' UNION ALL ')})
      SELECT f.* FROM facts f JOIN finance_investor_current_profiles p ON p.participant=f.participant
      WHERE (?4='' OR p.archived=CAST(?4 AS INTEGER))
      ${snapshot.scope == InvestorReport.unpaid ? "AND (f.role<>'determination' OR f.unpaid>0)" : ''}
      ${after == null ? '' : 'AND (f.at,f.role,f.id)<(CAST(?5 AS INTEGER),?6,?7)'}
      ORDER BY f.at DESC,f.role DESC,f.id DESC LIMIT 41
      ''',
      [
        snapshot.start,
        snapshot.end,
        snapshot.participant ?? '',
        snapshot.archived == null
            ? ''
            : snapshot.archived!
            ? '1'
            : '0',
        if (after != null) ...[after.time, after.role, after.id],
      ],
    );
    final page = rows.take(40).toList(growable: false);
    return (
      rows: page,
      next: rows.length <= 40
          ? null
          : (
              time: page.last['at'] as int,
              role: page.last['role'] as String,
              id: page.last['id'] as String,
            ),
    );
  });

  Future<Map<InvestorAgreementKind, List<InvestorShare>>> investorSummaryShares(
    InvestorReportSnapshot snapshot,
  ) => _read((db) async {
    await _requireInvestorReportOn(db, snapshot, exporting: false);
    if (snapshot.scope != InvestorReport.summary) throw _invalid;
    final rows = await db.rawQuery(
      '''
      SELECT a.kind,s.participant,p.name,s.bps FROM finance_investor_agreements a
      JOIN finance_investor_commands c ON c.id=a.id
      JOIN finance_investor_shares s ON s.agreement=a.id
      JOIN finance_investor_profiles p ON p.participant=s.participant AND p.revision=s.profile_revision
      WHERE a.effective_at<CAST(?1 AS INTEGER) AND c.recorded_at<CAST(?1 AS INTEGER)
        AND NOT EXISTS(SELECT 1 FROM finance_investor_agreements n
          JOIN finance_investor_commands nc ON nc.id=n.id
          WHERE n.kind=a.kind AND n.effective_at>a.effective_at
            AND n.effective_at<CAST(?1 AS INTEGER) AND nc.recorded_at<CAST(?1 AS INTEGER))
      ORDER BY a.kind,s.bps DESC,s.participant LIMIT 501
      ''',
      [snapshot.end],
    );
    return {
      for (final kind in InvestorAgreementKind.values)
        kind: [
          for (final row in rows)
            if (row['kind'] == kind.name)
              (
                id: row['participant'] as String,
                name: row['name'] as String,
                basisPoints: row['bps'] as int,
              ),
        ],
    };
  });
}
