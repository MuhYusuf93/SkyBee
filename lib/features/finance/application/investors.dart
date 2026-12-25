part of 'finance_service.dart';

const _investmentUnavailable = AppError('investorUnavailable');
const _investmentDependency = AppError('investorDependency');
const _investmentHistory = AppError('investorHistoricalUnsupported');

extension InvestorFinance on FinanceService {
  bool get investorsSupported =>
      access.database.schemaVersion >= investorVersion;

  Future<int> _investorRevision(DatabaseExecutor db) async =>
      (await db.rawQuery(
            'SELECT coalesce(max(rowid),0) AS revision FROM finance_investor_commands',
          )).single['revision']
          as int;

  Future<InvestorWrite> _investorWriteOn(DatabaseExecutor db) async => (
    id: FinanceService._ids.next().value,
    generation: access.database.generation,
    revision: await _investorRevision(db),
  );

  Future<InvestorWrite> investorWrite() => _read(_investorWriteOn);

  Future<InvestorPolicy> _investorPolicyOn(DatabaseExecutor db) async {
    if (!investorsSupported) throw _investmentUnavailable;
    final policy = (await db.rawQuery('''
      SELECT investor_enabled,profile_origin,
        EXISTS(SELECT 1 FROM finance_opening) AS active,
        EXISTS(SELECT 1 FROM finance_investor_participants) AS history
      FROM store_feature_policy WHERE id=1''')).single;
    final override = policy['investor_enabled'] as int?;
    return (
      enabled: override == null
          ? investorDefaultEnabled(policy['profile_origin'] as String?)
          : override == 1,
      active: policy['active'] == 1,
      hasHistory: policy['history'] == 1,
      override: override == null ? null : override == 1,
    );
  }

  Future<InvestorPolicy> investorPolicy() => _read(_investorPolicyOn);

  /// A profile change leaves confirmed payables and agreement history intact.
  Future<({bool unpaid, bool applicableAgreement})> investorProfileRights(
    String participant,
  ) => _read((db) async {
    await _requireInvestor(db);
    final now = access.clock.milliseconds;
    final flags = (await db.rawQuery(
      '''
      SELECT EXISTS(SELECT 1 FROM finance_investor_allocations l
        JOIN finance_investor_decisions d ON d.id=l.decision
        WHERE l.participant=?1 AND NOT EXISTS(
          SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=d.id)
        AND l.amount>coalesce((SELECT sum(p.minor) FROM finance_investor_payment_facts p
          WHERE p.decision=d.id AND p.participant=l.participant),0)) AS unpaid,
      EXISTS(SELECT 1 FROM finance_investor_shares s
        JOIN finance_investor_agreements a ON a.id=s.agreement
        WHERE s.participant=?1 AND s.bps>0 AND a.effective_at<=CAST(?2 AS INTEGER)
        AND NOT EXISTS(SELECT 1 FROM finance_investor_agreements n
          WHERE n.kind=a.kind AND n.effective_at>a.effective_at
          AND n.effective_at<=CAST(?2 AS INTEGER))) AS current_agreement
      ''',
      [participant, now],
    )).single;
    return (
      unpaid: flags['unpaid'] == 1,
      applicableAgreement: flags['current_agreement'] == 1,
    );
  });

  Future<ManualFinanceOptions> investorFundsOptions() => _read((db) async {
    await _requireInvestor(db);
    final options = await _manualOptionsOn(db, ManualFinanceKind.capital);
    return (
      currency: options.currency,
      accounts: options.accounts
          .where((a) => businessAvailableFundsKind(a['kind'] as String))
          .toList(growable: false),
      categories: options.categories,
      zone: options.zone,
      drawer: options.drawer,
      drawerTracking: options.drawerTracking,
      session: options.session,
      generation: options.generation,
    );
  });

  Future<Map<String, Object?>> investorMovementSource(
    String id, {
    required bool attribution,
  }) => _read((db) async {
    await _requireInvestor(db);
    final table = attribution
        ? 'finance_investor_attributions'
        : 'finance_investor_movements';
    return (await db.rawQuery(
          '''
      SELECT m.*,t.account_id,${attribution ? 'm.amount' : 't.amount'} AS amount,t.currency_code,t.currency_scale
      FROM $table m JOIN finance_manual_transactions t ON t.id=m.source
      WHERE m.id=? AND m.reverses IS NULL
        AND NOT EXISTS(SELECT 1 FROM $table r WHERE r.reverses=m.id)
      ''',
          [id],
        )).singleOrNull ??
        (throw _investmentDependency);
  });

  Future<void> _requireInvestor(
    DatabaseExecutor db, {
    bool creating = false,
  }) async {
    final policy = await _investorPolicyOn(db);
    if (!policy.active ||
        (!policy.enabled && (creating || !policy.hasHistory))) {
      throw _investmentUnavailable;
    }
  }

  /// Replays the same authorized command without repeating its financial effect.
  /// Any different request or a changed review revision must be reviewed again.
  Future<void> _investorCommand(
    InvestorWrite write,
    FreshActionProof proof,
    List<Object?> request,
    Future<void> Function(Transaction db, int now) apply, {
    bool creating = false,
    bool settings = false,
  }) => _write(write.generation, (db) async {
    if (!investorsSupported || write.id.length != 36) throw _invalid;
    final fingerprint = jsonEncode(request);
    final previous = (await db.query(
      'finance_investor_commands',
      where: 'id=?',
      whereArgs: [write.id],
    )).singleOrNull;
    if (previous != null) {
      if (previous['request'] != fingerprint) throw _stale;
      return;
    }
    // Successful PIN verification writes an audit record. Only partnership
    // commands advance this revision. Linked finance sources are revalidated
    // separately inside the same transaction.
    if (await _investorRevision(db) != write.revision) throw _stale;
    if (!settings) await _requireInvestor(db, creating: creating);
    final now = access.clock.milliseconds;
    await db.insert('finance_investor_commands', {
      'id': write.id,
      'request': fingerprint,
      'recorded_at': now,
    });
    await apply(db, now);
    await access.audit(db, 'finance_investor_command', entityId: write.id);
  }, proof: proof);

  Future<void> saveInvestorPolicy(
    InvestorWrite write,
    bool? enabled,
    FreshActionProof proof,
  ) => _investorCommand(write, proof, ['policy', enabled], (db, _) async {
    await db.rawUpdate(
      'UPDATE store_feature_policy SET investor_enabled=?,revision=revision+1 WHERE id=1',
      [
        enabled == null
            ? null
            : enabled
            ? 1
            : 0,
      ],
    );
  }, settings: true);

  Future<InvestorPage> investorParticipants({
    String search = '',
    bool? archived,
    ({String name, String id})? after,
    int? revision,
  }) => _read((db) async {
    await _requireInvestor(db);
    if (search.length > 96 ||
        (revision != null && revision != access.database.revision)) {
      throw _stale;
    }
    final filters = [
      if (archived != null) 'archived=?',
      if (search.trim().isNotEmpty) 'instr(normalized,?)>0',
      if (after != null) '(normalized,participant)>(?,?)',
    ];
    final rows = await db.query(
      'finance_investor_current_profiles',
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: [
        if (archived != null) archived ? 1 : 0,
        if (search.trim().isNotEmpty) normalizeName(search),
        if (after != null) ...[after.name, after.id],
      ],
      orderBy: 'normalized COLLATE BINARY,participant',
      limit: 41,
    );
    final page = rows.take(40).toList(growable: false);
    return (
      rows: page,
      next: rows.length <= 40
          ? null
          : (
              name: page.last['normalized'] as String,
              id: page.last['participant'] as String,
            ),
      generation: access.database.generation,
      revision: access.database.revision,
    );
  });

  Future<Map<String, Object?>> _investorProfile(
    DatabaseExecutor db,
    String id,
  ) async =>
      (await db.query(
        'finance_investor_current_profiles',
        where: 'participant=?',
        whereArgs: [id],
      )).singleOrNull ??
      (throw _stale);

  Future<void> saveInvestorProfile(
    InvestorWrite write,
    FreshActionProof proof, {
    String? participant,
    int? profileRevision,
    required String name,
    required Set<InvestorRole> roles,
    required CalendarDate joined,
    String? phone,
    String? email,
    String note = '',
    bool archived = false,
  }) {
    final id = participant ?? write.id;
    final mask = roles.fold(0, (sum, role) => sum | role.bit);
    final label = name.trim(), memo = note.trim();
    final tel = _investorOptional(phone), mail = _investorOptional(email);
    return _investorCommand(
      write,
      proof,
      [
        'profile',
        id,
        profileRevision,
        label,
        mask,
        joined.iso,
        tel,
        mail,
        memo,
        archived,
      ],
      (db, _) async {
        final zone =
            (await FinanceService._settings(db))['time_zone'] as String;
        if (label.isEmpty ||
            label.length > 96 ||
            mask == 0 ||
            memo.length > 500 ||
            (tel?.length ?? 0) > 48 ||
            (mail?.length ?? 0) > 254 ||
            joined.iso.compareTo(access.clock.today(zone).iso) > 0 ||
            (participant == null && archived)) {
          throw _invalid;
        }
        if (participant == null) {
          await db.insert('finance_investor_participants', {'id': id});
        } else {
          final old = await _investorProfile(db, id);
          if (old['revision'] != profileRevision) throw _stale;
          if (old['joined'] != joined.iso) {
            // Joining date is the lower bound for all historical profile references.
            throw _investmentDependency;
          }
        }
        await db.insert('finance_investor_profiles', {
          'participant': id,
          'revision': (profileRevision ?? 0) + 1,
          'operation': write.id,
          'name': label,
          'normalized': normalizeName(label),
          'roles': mask,
          'joined': joined.iso,
          'phone': tel,
          'email': mail,
          'note': memo,
          'archived': archived ? 1 : 0,
        });
      },
      creating: participant == null || !archived,
    );
  }

  Future<InvestorSourcePage> investorCapitalSources({
    ({int time, String id})? after,
  }) => _read((db) async {
    await _requireInvestor(db);
    final rows = await db.query(
      'finance_investor_unallocated',
      where:
          'remaining>0${after == null ? '' : ' AND (effective_at,id)<(?,?)'}',
      whereArgs: after == null ? null : [after.time, after.id],
      orderBy: 'effective_at DESC,id DESC',
      limit: 41,
    );
    return _investorSourcePage(rows);
  });

  Future<void> attributeInvestorCapital(
    InvestorWrite write,
    FreshActionProof proof, {
    required String source,
    required String participant,
    required Money amount,
    required CalendarDate day,
    required String evidence,
    String? reverses,
  }) => _investorCommand(
    write,
    proof,
    [
      'attribution',
      source,
      participant,
      amount.currencyCode,
      amount.scale,
      amount.amountMinor,
      day.iso,
      evidence.trim(),
      reverses,
    ],
    (db, now) async {
      final profile = await _investorProfile(db, participant);
      final original = (await db.query(
        'finance_investor_unallocated',
        where: 'id=?',
        whereArgs: [source],
      )).singleOrNull;
      if (original == null) throw _investmentDependency;
      final effective = _investorEventTime(
        day,
        original['time_zone'] as String,
        now,
      );
      if (evidence.trim().isEmpty ||
          evidence.trim().length > 500 ||
          amount.amountMinor <= 0 ||
          amount.currencyCode != original['currency_code'] ||
          amount.scale != original['currency_scale'] ||
          effective < (original['effective_at'] as int) &&
              day.iso !=
                  access.clock
                      .dateAt(
                        original['effective_at'] as int,
                        original['time_zone'] as String,
                      )
                      .iso) {
        throw _invalid;
      }
      if (reverses == null) {
        _requireInvestorEquity(profile, day);
        if (amount.amountMinor > (original['remaining'] as int)) {
          throw _investmentDependency;
        }
      } else {
        final action = (await db.query(
          'finance_investor_attributions',
          where: '''id=? AND reverses IS NULL AND NOT EXISTS(
          SELECT 1 FROM finance_investor_attributions r WHERE r.reverses=?)''',
          whereArgs: [reverses, reverses],
        )).singleOrNull;
        if (action == null ||
            action['source'] != source ||
            action['participant'] != participant ||
            action['amount'] != amount.amountMinor ||
            (action['effective_at'] as int) > effective) {
          throw _investmentDependency;
        }
      }
      await db.insert('finance_investor_attributions', {
        'id': write.id,
        'source': source,
        'participant': participant,
        'amount': amount.amountMinor,
        'effective_at': effective < (original['effective_at'] as int)
            ? original['effective_at']
            : effective,
        'evidence': evidence.trim(),
        'reverses': reverses,
      });
      await _requireInvestorCapitalPrefix(db, participant);
    },
    creating: reverses == null,
  );

  Future<Map<String, int>> investorProposeOwnership(
    CalendarDate day,
    Set<String> participants,
  ) => _read((db) async {
    await _requireInvestor(db, creating: true);
    return _investorOwnershipOn(db, day, participants);
  });

  Future<Map<String, int>> _investorOwnershipOn(
    DatabaseExecutor db,
    CalendarDate day,
    Set<String> participants,
  ) async {
    if (participants.isEmpty || participants.length > 250) throw _invalid;
    final zone = (await FinanceService._settings(db))['time_zone'] as String;
    final cutoff = access.clock.dayStart(day, zone, nextDay: true).milliseconds;
    final weights = {for (final id in participants) id: BigInt.zero};
    final rows = await db.rawQuery(
      '''
      SELECT participant,sum(minor/1000000) AS high,sum(minor%1000000) AS low
      FROM finance_investor_capital_facts WHERE effective_at<?
        AND participant IN(${List.filled(participants.length, '?').join(',')}) GROUP BY participant
      ''',
      [cutoff, ...participants],
    );
    for (final row in rows) {
      weights[row['participant'] as String] =
          BigInt.from(row['high'] as int) * _unit +
          BigInt.from(row['low'] as int);
    }
    if (weights.values.every((value) => value == BigInt.zero)) {
      throw _investmentDependency;
    }
    return investorCapitalProposal(weights);
  }

  Future<void> confirmInvestorAgreement(
    InvestorWrite write,
    FreshActionProof proof, {
    required InvestorAgreementKind kind,
    required CalendarDate day,
    required Map<String, int> points,
    required String evidence,
    bool basedOnCapital = false,
  }) => _investorCommand(
    write,
    proof,
    [
      'agreement',
      kind.name,
      day.iso,
      _investorSorted(points),
      evidence.trim(),
      basedOnCapital,
    ],
    (db, _) async {
      if (points.isEmpty ||
          points.length > 250 ||
          evidence.trim().isEmpty ||
          evidence.trim().length > 500 ||
          points.values.any((value) => value < 0 || value > 10000) ||
          points.values.fold(0, (sum, value) => sum + value) != 10000 ||
          (basedOnCapital && kind != InvestorAgreementKind.ownership)) {
        throw _invalid;
      }
      if (basedOnCapital &&
          !_investorSameAmounts(
            points,
            await _investorOwnershipOn(db, day, points.keys.toSet()),
          )) {
        throw _stale;
      }
      final zone = (await FinanceService._settings(db))['time_zone'] as String;
      final effective = access.clock.dayStart(day, zone).milliseconds;
      final last =
          (await db.rawQuery(
                'SELECT max(effective_at) AS at FROM finance_investor_agreements WHERE kind=?',
                [kind.name],
              )).single['at']
              as int?;
      if (last != null && effective <= last) throw _investmentDependency;
      final profiles = await _investorEligibleProfiles(db, points.keys, day);
      await db.insert('finance_investor_agreements', {
        'id': write.id,
        'kind': kind.name,
        'day': day.iso,
        'time_zone': zone,
        'effective_at': effective,
        'basis': basedOnCapital ? 'capital' : 'manual',
        'evidence': evidence.trim(),
      });
      final batch = db.batch();
      for (final entry in points.entries) {
        batch.insert('finance_investor_shares', {
          'agreement': write.id,
          'participant': entry.key,
          'profile_revision': profiles[entry.key],
          'bps': entry.value,
        });
      }
      await batch.commit(noResult: true);
    },
    creating: true,
  );

  Future<Map<String, int>> _investorEligibleProfiles(
    DatabaseExecutor db,
    Iterable<String> ids,
    CalendarDate day,
  ) async {
    if (ids.isEmpty || ids.length > 250) throw _invalid;
    final rows = await db.query(
      'finance_investor_current_profiles',
      where: 'participant IN(${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids.toList(),
    );
    if (rows.length != ids.length) throw _stale;
    for (final row in rows) {
      _requireInvestorEquity(row, day);
    }
    return {
      for (final row in rows)
        row['participant'] as String: row['revision'] as int,
    };
  }

  Future<List<Map<String, Object?>>> investorAgreements(
    BusinessPeriod period, {
    bool applicableOnly = false,
  }) => _read((db) async {
    await _requireInvestor(db);
    final settings = await FinanceService._settings(db);
    final zone = settings['time_zone'] as String;
    final start = access.clock.dayStart(period.first, zone).milliseconds;
    final end = access.clock
        .dayStart(period.last, zone, nextDay: true)
        .milliseconds;
    if (start >= end) throw _invalid;
    return db.rawQuery(
      '''
      SELECT a.*,c.recorded_at FROM finance_investor_agreements a
      JOIN finance_investor_commands c ON c.id=a.id
      WHERE ${applicableOnly ? _agreementCoversPeriod('?1', '?2') : 'a.effective_at<CAST(?2 AS INTEGER)'}
      ORDER BY a.effective_at DESC,a.id LIMIT 100
      ''',
      [start, end],
    );
  });

  Future<InvestorDecisionPreview> previewInvestorDecision(
    InvestorDecision input,
  ) => _read((db) async {
    await _requireInvestor(db, creating: true);
    return _reviewInvestorDecision(db, input, await _investorWriteOn(db));
  });

  Future<InvestorDecisionPreview> _reviewInvestorDecision(
    DatabaseExecutor db,
    InvestorDecision input,
    InvestorWrite write,
  ) async {
    final report = await _businessReportOn(
      db,
      BusinessReport.overview,
      input.period,
    );
    final (approved, retained) = (
      input.approved.amountMinor,
      input.retained.amountMinor,
    );
    final now = access.clock.milliseconds;
    if (approved <= 0 ||
        approved > investorLimit ||
        retained < 0 ||
        retained >= approved ||
        input.approved.currencyCode != report.currency.code ||
        input.approved.scale != report.currency.scale ||
        input.retained.currencyCode != report.currency.code ||
        input.retained.scale != report.currency.scale ||
        input.source.trim().isEmpty ||
        input.source.trim().length > 120 ||
        input.evidence.trim().isEmpty ||
        input.evidence.trim().length > 500 ||
        input.day.iso.compareTo(input.period.last.iso) < 0 ||
        input.day.iso.compareTo(access.clock.today(report.zone).iso) > 0) {
      throw _invalid;
    }
    final result = report.rows
        .where((r) => r.metric == BusinessMetric.result)
        .firstOrNull;
    if (report.cutover == null ||
        _investorEventTime(input.day, report.zone, now) < report.cutover!) {
      throw _investmentDependency;
    }
    final verified =
        report.activeAtCutoff &&
        !report.crossesCutover &&
        report.end <= now &&
        report.coverage?.status == ReportProfitStatus.complete &&
        result?.state == BusinessValueState.recorded;
    final positive = result?.micros;
    final suggested = verified && positive != null && positive >= _unit
        ? positive ~/ _unit
        : null;
    final ceiling = BigInt.from(investorLimit);
    final suggestion = suggested == null
        ? null
        : (suggested > ceiling ? ceiling : suggested).toInt();
    if (input.basis == InvestorBasis.recorded &&
        (suggestion == null || approved > suggestion)) {
      throw _investmentDependency;
    }
    final conflicts = (await db.rawQuery(
      '''
      SELECT count(*) AS n,coalesce(sum((d.approved-d.retained)/1000000),0) AS high,
        coalesce(sum((d.approved-d.retained)%1000000),0) AS low
      FROM finance_investor_decisions d WHERE d.reverses IS NULL
        AND (d.source=? OR (d.period_start<? AND d.period_end>?))
        AND NOT EXISTS(SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=d.id)
      ''',
      [normalizeName(input.source), report.end, report.start],
    )).single;
    final total = approved - retained;
    String? agreementDay;
    late final Map<String, int> allocations;
    if (input.method == InvestorAllocationMethod.manual) {
      if (input.agreement != null ||
          input.manual.isEmpty ||
          input.manual.length > 250 ||
          input.manual.values.any((value) => value <= 0 || value > total) ||
          input.manual.values.fold(
                BigInt.zero,
                (sum, value) => sum + BigInt.from(value),
              ) !=
              BigInt.from(total)) {
        throw _invalid;
      }
      allocations = Map.unmodifiable(input.manual);
    } else {
      if (input.manual.isNotEmpty || input.agreement == null) throw _invalid;
      final agreement = (await db.rawQuery(
        '''
        SELECT a.day FROM finance_investor_agreements a WHERE a.id=? AND a.kind=?
          AND ${_agreementCoversPeriod('?', '?')}
        ''',
        [input.agreement, input.method.name, report.start, report.end],
      )).singleOrNull;
      if (agreement == null) throw const AppError('investorAgreementCoverage');
      agreementDay = agreement['day'] as String;
      final shares = await db.query(
        'finance_investor_shares',
        columns: ['participant', 'bps'],
        where: 'agreement=?',
        whereArgs: [input.agreement],
      );
      allocations = allocateInvestorAmount(total, {
        for (final row in shares)
          row['participant'] as String: row['bps'] as int,
      });
    }
    final people = await db.rawQuery(
      '''
      SELECT p.*,EXISTS(SELECT 1 FROM finance_investor_profiles n
        WHERE n.participant=p.participant AND n.revision>s.profile_revision
        AND (n.archived=1 OR n.roles&7=0)) AS interrupted
      FROM finance_investor_current_profiles p
      LEFT JOIN finance_investor_shares s ON s.participant=p.participant AND s.agreement=?
      WHERE p.participant IN(${List.filled(allocations.length, '?').join(',')})
      ''',
      // SQLCipher's raw-query driver requires non-null arguments. An empty
      // agreement ID cannot match a stored agreement for a manual decision.
      [input.agreement ?? '', ...allocations.keys],
    );
    if (people.length != allocations.length) throw _stale;
    final revisions = <String, int>{};
    final historical = <String, String>{};
    final names = <String, String>{};
    for (final person in people) {
      final id = person['participant'] as String;
      names[id] = person['name'] as String;
      // Reactivating a profile cannot extend an earlier agreement past a
      // recorded interruption. A new period needs a version that covers it.
      if (_investorEquity(person, input.day) && person['interrupted'] == 0) {
        revisions[id] = person['revision'] as int;
        continue;
      }
      final agreement = input.agreement;
      if (agreement == null) throw _investmentHistory;
      final right = await investorHistoricalRight(
        db,
        agreement: agreement,
        participant: id,
        firstDay: input.period.first.iso,
        periodStart: report.start,
        periodEnd: report.end,
        zone: report.zone,
        confirmedAt: now,
      );
      if (right == null) throw _investmentHistory;
      revisions[id] = right.revision;
      historical[id] = right.changedDay;
    }
    final prior = access.database.schemaVersion >= businessIntegrityVersion
        ? (await db.query(
            'finance_period_closes',
            columns: ['first_day', 'last_day', 'snapshot'],
            where: 'period_end<=?',
            whereArgs: [report.start],
            orderBy: 'period_end DESC',
            limit: 1,
          )).singleOrNull
        : null;
    final priorResult = prior == null
        ? null
        : decodeBusinessClose(
            prior['snapshot'] as String,
          ).$1.firstWhere((row) => row.metric == BusinessMetric.result);
    return (
      input: input,
      allocations: allocations,
      names: Map<String, String>.unmodifiable(names),
      profileRevisions: Map<String, int>.unmodifiable(revisions),
      historicalChanges: Map<String, String>.unmodifiable(historical),
      report: report,
      suggestedMinor: suggestion,
      committed:
          BigInt.from(conflicts['high'] as int) * _unit +
          BigInt.from(conflicts['low'] as int),
      available: conflicts['n'] == 0,
      write: write,
      agreementDay: agreementDay,
      priorClose: prior == null
          ? null
          : (
              first: prior['first_day'] as String,
              last: prior['last_day'] as String,
              result: priorResult!,
            ),
    );
  }

  /// Agreement versions apply from their effective instant up to the next
  /// version of the same kind. A successor at the exclusive end is valid.
  static String _agreementCoversPeriod(String start, String end) =>
      '''
    a.effective_at<=CAST($start AS INTEGER) AND NOT EXISTS(
      SELECT 1 FROM finance_investor_agreements n WHERE n.kind=a.kind
        AND n.effective_at>a.effective_at AND n.effective_at<CAST($end AS INTEGER))''';

  Future<void> determineInvestorDistribution(
    InvestorDecisionPreview preview,
    FreshActionProof proof, {
    bool acknowledgeHistoricalRights = false,
  }) {
    final input = preview.input, write = preview.write;
    return _investorCommand(
      write,
      proof,
      [
        'decision',
        input.period.first.iso,
        input.period.last.iso,
        input.day.iso,
        input.basis.name,
        input.method.name,
        input.approved.amountMinor,
        input.retained.amountMinor,
        input.approved.currencyCode,
        input.approved.scale,
        input.source.trim(),
        input.evidence.trim(),
        input.agreement,
        _investorSorted(input.manual),
        if (preview.historicalChanges.isNotEmpty)
          [
            'historical',
            acknowledgeHistoricalRights,
            _investorSorted({
              for (final id in preview.historicalChanges.keys)
                id: preview.profileRevisions[id]!,
            }),
          ],
      ],
      (db, now) async {
        final confirmed = await _reviewInvestorDecision(db, input, write);
        if (!confirmed.available ||
            _investorReviewedFacts(confirmed.report) !=
                _investorReviewedFacts(preview.report) ||
            !_investorSameAmounts(confirmed.allocations, preview.allocations) ||
            !_investorSameAmounts(
              confirmed.profileRevisions,
              preview.profileRevisions,
            ) ||
            confirmed.historicalChanges.length !=
                preview.historicalChanges.length ||
            confirmed.historicalChanges.entries.any(
              (entry) => preview.historicalChanges[entry.key] != entry.value,
            )) {
          throw _investmentDependency;
        }
        if (confirmed.historicalChanges.isNotEmpty &&
            !acknowledgeHistoricalRights) {
          throw _investmentHistory;
        }
        final report = confirmed.report;
        await db.insert('finance_investor_decisions', {
          'id': write.id,
          'first_day': input.period.first.iso,
          'last_day': input.period.last.iso,
          'period_start': report.start,
          'period_end': report.end,
          'effective_at': _investorEventTime(input.day, report.zone, now),
          'time_zone': report.zone,
          'currency_code': report.currency.code,
          'currency_scale': report.currency.scale,
          'source': normalizeName(input.source),
          'evidence': input.evidence.trim(),
          'basis': input.basis.name,
          'method': input.method.name,
          'agreement': input.agreement,
          'approved': input.approved.amountMinor,
          'retained': input.retained.amountMinor,
        });
        final batch = db.batch();
        for (final row in confirmed.allocations.entries) {
          batch.insert('finance_investor_allocations', {
            'decision': write.id,
            'participant': row.key,
            'profile_revision': confirmed.profileRevisions[row.key],
            'amount': row.value,
          });
        }
        await batch.commit(noResult: true);
        if (input.agreement != null &&
            access.database.schemaVersion >= businessIntegrityVersion) {
          await access.audit(
            db,
            'finance_investor_period_confirmed',
            entityId: write.id,
          );
        }
      },
      creating: true,
    );
  }

  Future<void> reverseInvestorDecision(
    InvestorWrite write,
    FreshActionProof proof,
    String decision,
    String evidence,
  ) => _investorCommand(
    write,
    proof,
    ['decisionReversal', decision, evidence.trim()],
    (db, now) async {
      final original = (await db.query(
        'finance_investor_decisions',
        where: '''id=? AND reverses IS NULL AND NOT EXISTS(
        SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=?)''',
        whereArgs: [decision, decision],
      )).singleOrNull;
      if (original == null ||
          evidence.trim().isEmpty ||
          evidence.trim().length > 500 ||
          (original['effective_at'] as int) > now ||
          (await db.rawQuery(
            '''SELECT 1 FROM finance_investor_payment_facts
          WHERE decision=? GROUP BY participant HAVING sum(minor)<>0 LIMIT 1''',
            [decision],
          )).isNotEmpty) {
        throw _investmentDependency;
      }
      await db.insert('finance_investor_decisions', {
        ...(Map.of(original)..remove('sequence')),
        'id': write.id,
        'effective_at': now,
        'evidence': evidence.trim(),
        'reverses': decision,
      });
    },
  );

  /// The existing manual posting seals the only actual funds movement and its
  /// drawer session. The investor link supplies the journal classification.
  Future<void> postInvestorMovement(
    InvestorWrite write,
    FreshActionProof proof, {
    required InvestorMovement kind,
    required String participant,
    required String account,
    required Money amount,
    required CalendarDate day,
    required String evidence,
    String? decision,
    String? reverses,
    bool actualWhenBalanceUncertain = false,
    String? session,
    CashPieces? pieces,
  }) => _investorCommand(
    write,
    proof,
    [
      'movement',
      kind.name,
      participant,
      account,
      amount.amountMinor,
      amount.currencyCode,
      amount.scale,
      day.iso,
      evidence.trim(),
      decision,
      reverses,
      actualWhenBalanceUncertain,
      session,
      pieces?.encode(),
    ],
    (db, now) async {
      final profile = await _investorProfile(db, participant);
      final zone = (await FinanceService._settings(db))['time_zone'] as String;
      final effective = _investorEventTime(day, zone, now);
      if (evidence.trim().isEmpty ||
          evidence.trim().length > 500 ||
          (kind == InvestorMovement.payment) != (decision != null)) {
        throw _invalid;
      }
      if (reverses != null) {
        final original = (await db.rawQuery(
          '''
        SELECT m.*,t.effective_at,t.amount,t.account_id,t.currency_code,t.currency_scale
        FROM finance_investor_movements m JOIN finance_manual_transactions t ON t.id=m.source
        WHERE m.id=? AND m.reverses IS NULL AND NOT EXISTS(
          SELECT 1 FROM finance_investor_movements r WHERE r.reverses=m.id)
        ''',
          [reverses],
        )).singleOrNull;
        if (original == null ||
            original['kind'] != kind.name ||
            original['participant'] != participant ||
            original['decision'] != decision ||
            original['account_id'] != account ||
            original['currency_code'] != amount.currencyCode ||
            original['currency_scale'] != amount.scale ||
            original['amount'] != amount.amountMinor ||
            (original['effective_at'] as int) > effective) {
          throw _investmentDependency;
        }
      } else if (kind == InvestorMovement.initial ||
          kind == InvestorMovement.additional) {
        _requireInvestorEquity(profile, day);
        if (kind == InvestorMovement.initial &&
            (await db.rawQuery(
              '''
        SELECT 1 FROM finance_investor_movements
        WHERE participant=? AND kind='initial' AND reverses IS NULL LIMIT 1
        ''',
              [participant],
            )).isNotEmpty) {
          throw _investmentDependency;
        }
      }
      if (decision != null) {
        final allocation = (await db.rawQuery(
          '''
        SELECT a.amount,d.effective_at,d.currency_code,d.currency_scale,
          coalesce((SELECT sum(p.minor) FROM finance_investor_payment_facts p
            WHERE p.decision=d.id AND p.participant=a.participant),0) AS paid
        FROM finance_investor_allocations a JOIN finance_investor_decisions d ON d.id=a.decision
        WHERE d.id=? AND a.participant=?
          AND NOT EXISTS(SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=d.id)
        ''',
          [decision, participant],
        )).singleOrNull;
        if (allocation == null ||
            effective < (allocation['effective_at'] as int) ||
            allocation['currency_code'] != amount.currencyCode ||
            allocation['currency_scale'] != amount.scale ||
            reverses == null &&
                amount.amountMinor >
                    (allocation['amount'] as int) -
                        (allocation['paid'] as int)) {
          throw _investmentDependency;
        }
      }
      final type =
          (await db.query(
                'finance_accounts',
                columns: ['kind'],
                where: 'id=?',
                whereArgs: [account],
              )).singleOrNull?['kind']
              as String?;
      if (type == null || !businessAvailableFundsKind(type)) throw _invalid;
      final isContribution =
          kind == InvestorMovement.initial ||
          kind == InvestorMovement.additional;
      final incoming = isContribution != (reverses != null);
      if (!incoming && !actualWhenBalanceUncertain) {
        final (value, known) = await _manualBalance(db, account);
        if (!known || value < BigInt.from(amount.amountMinor) * _unit) {
          throw _investmentDependency;
        }
      }
      final input = ManualFinanceInput(
        operation: write.id,
        kind: incoming
            ? ManualFinanceKind.capital
            : ManualFinanceKind.withdrawal,
        account: account,
        money: amount,
        zone: zone,
        effectiveAt: effective,
        note: evidence.trim(),
        confirmedMovement: true,
        session: session,
        pieces: pieces,
      );
      await db.insert('finance_investor_movements', {
        'id': write.id,
        'source': write.id,
        'kind': kind.name,
        'participant': participant,
        'decision': decision,
        'reverses': reverses,
      });
      await _postOn(db, input, input.request(null, null), cashier: false);
      if (decision == null) {
        await _requireInvestorCapitalPrefix(db, participant);
      } else if ((await db.rawQuery(
        '''
        SELECT 1 FROM (
          SELECT sum(minor) OVER(ORDER BY effective_at,posted_at RANGE UNBOUNDED PRECEDING) AS paid
          FROM finance_investor_payment_facts WHERE decision=? AND participant=?
        ) t JOIN finance_investor_allocations a ON a.decision=? AND a.participant=?
        WHERE paid<0 OR paid>a.amount LIMIT 1
        ''',
        [decision, participant, decision, participant],
      )).isNotEmpty) {
        throw _investmentDependency;
      }
    },
    creating:
        reverses == null &&
        (kind == InvestorMovement.initial ||
            kind == InvestorMovement.additional),
  );

  int _investorEventTime(CalendarDate day, String zone, int now) {
    final today = access.clock.today(zone).iso;
    if (day.iso.compareTo(today) > 0) throw _invalid;
    return day.iso == today
        ? now
        : access.clock.dayStart(day, zone, nextDay: true).milliseconds - 1;
  }
}

void _requireInvestorEquity(Map<String, Object?> profile, CalendarDate day) {
  if (!_investorEquity(profile, day)) {
    throw _investmentDependency;
  }
}

bool _investorEquity(Map<String, Object?> profile, CalendarDate day) =>
    profile['archived'] == 0 &&
    (profile['roles'] as int) & InvestorRole.equityRoles != 0 &&
    (profile['joined'] as String).compareTo(day.iso) <= 0;

Future<void> _requireInvestorCapitalPrefix(
  DatabaseExecutor db,
  String participant,
) async {
  if ((await db.rawQuery(
    '''
    SELECT 1 FROM (SELECT sum(minor) OVER(
      ORDER BY effective_at,posted_at RANGE UNBOUNDED PRECEDING) AS capital
      FROM finance_investor_capital_facts WHERE participant=?) WHERE capital<0 LIMIT 1
    ''',
    [participant],
  )).isNotEmpty) {
    throw _investmentDependency;
  }
}

List<List<Object>> _investorSorted(Map<String, int> values) => [
  for (final key in values.keys.toList()..sort()) [key, values[key]!],
];

bool _investorSameAmounts(Map<String, int> first, Map<String, int> second) =>
    first.length == second.length &&
    first.entries.every((entry) => second[entry.key] == entry.value);

String _investorReviewedFacts(BusinessReportSnapshot snapshot) => jsonEncode([
  snapshot.cutover,
  snapshot.zone,
  snapshot.currency.code,
  snapshot.currency.scale,
  snapshot.coverage?.status.name,
  for (final row in snapshot.rows)
    [row.metric.name, row.micros?.toString(), row.state.name, row.count],
]);

String? _investorOptional(String? value) {
  final clean = value?.trim();
  return clean == null || clean.isEmpty ? null : clean;
}

InvestorSourcePage _investorSourcePage(List<Map<String, Object?>> rows) {
  final page = rows.take(40).toList(growable: false);
  return (
    rows: page,
    next: rows.length <= 40
        ? null
        : (
            time: page.last['effective_at'] as int,
            id: page.last['id'] as String,
          ),
  );
}
