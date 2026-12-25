import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/investor_schema.dart';
import '../../../data/database/business_integrity_schema.dart';
import 'investor_history.dart';
import 'investor_models.dart';

/// Independent semantic audit used before an archive can replace the active
/// workspace. SQL compares source identities and amounts rather than trusting
/// an export's summaries or revision flags.
abstract final class InvestorValidation {
  static Future<void> validate(DatabaseExecutor db) async {
    const invalid = FormatException('backupFinanceInvalid');
    final version = Sqflite.firstIntValue(
      await db.rawQuery('PRAGMA user_version'),
    )!;
    if (version >= businessIntegrityVersion) {
      await _validateAgreementPeriods(db, invalid);
    }
    if ((await db.rawQuery(r'''
      SELECT 1 FROM finance_investor_commands c
      WHERE NOT EXISTS(SELECT 1 FROM audit_log a WHERE a.entity_id=c.id AND
        a.action='finance_investor_command' AND a.actor_role='owner' AND a.created_at>=c.recorded_at)
        OR NOT (json_valid(c.request) AND json_type(c.request)='array')
        OR CASE json_extract(c.request,'$[0]')
          WHEN 'policy' THEN 0
          WHEN 'profile' THEN NOT EXISTS(SELECT 1 FROM finance_investor_profiles p WHERE p.operation=c.id)
          WHEN 'agreement' THEN NOT EXISTS(SELECT 1 FROM finance_investor_agreements a WHERE a.id=c.id)
          WHEN 'decision' THEN NOT EXISTS(SELECT 1 FROM finance_investor_decisions d WHERE d.id=c.id AND d.reverses IS NULL)
          WHEN 'decisionReversal' THEN NOT EXISTS(SELECT 1 FROM finance_investor_decisions d WHERE d.id=c.id AND d.reverses IS NOT NULL)
          WHEN 'movement' THEN NOT EXISTS(SELECT 1 FROM finance_investor_movements m WHERE m.id=c.id)
          WHEN 'attribution' THEN NOT EXISTS(SELECT 1 FROM finance_investor_attributions a WHERE a.id=c.id)
          ELSE 1 END
      UNION ALL
      SELECT 1 FROM finance_investor_participants p
      WHERE NOT EXISTS(SELECT 1 FROM finance_investor_profiles n
        WHERE n.participant=p.id AND n.revision=1 AND n.operation=p.id)
      UNION ALL
      SELECT 1 FROM finance_investor_profiles p
      JOIN finance_investor_commands c ON c.id=p.operation
      LEFT JOIN finance_investor_profiles prior ON prior.participant=p.participant AND prior.revision=p.revision-1
      LEFT JOIN finance_investor_commands pc ON pc.id=prior.operation
      WHERE p.revision>1 AND (prior.operation IS NULL OR p.joined<>prior.joined OR c.recorded_at<pc.recorded_at)
      UNION ALL
      SELECT 1 FROM finance_investor_agreements a LEFT JOIN finance_investor_shares s ON s.agreement=a.id
      LEFT JOIN finance_investor_profiles p ON p.participant=s.participant AND p.revision=s.profile_revision
      LEFT JOIN finance_investor_commands pc ON pc.id=p.operation
      JOIN finance_investor_commands c ON c.id=a.id
      GROUP BY a.id HAVING coalesce(sum(s.bps),0)<>10000 OR count(s.participant)>250
        OR max(p.archived<>0 OR p.roles&7=0 OR p.joined>a.day OR pc.recorded_at>c.recorded_at)=1
      UNION ALL
      SELECT 1 FROM finance_investor_movements m
      JOIN finance_investor_commands c ON c.id=m.id
      JOIN finance_manual_transactions t ON t.id=m.source
      JOIN finance_accounts a ON a.id=t.account_id
      LEFT JOIN finance_investor_movements o ON o.id=m.reverses
      LEFT JOIN finance_manual_transactions ot ON ot.id=o.source
      LEFT JOIN finance_investor_decisions d ON d.id=m.decision
      WHERE t.actor<>'owner' OR t.replaces IS NOT NULL OR t.reverses IS NOT NULL
        OR t.effective_at>c.recorded_at OR a.kind NOT IN('drawer','reserve','bank','wallet')
        OR t.kind<>CASE WHEN (m.kind IN('initial','additional'))<>(m.reverses IS NOT NULL)
          THEN 'capital' ELSE 'withdrawal' END
        OR o.id IS NOT NULL AND (o.reverses IS NOT NULL OR o.kind<>m.kind OR o.participant<>m.participant
          OR o.decision IS NOT m.decision OR ot.amount<>t.amount OR ot.account_id<>t.account_id
          OR ot.currency_code<>t.currency_code OR ot.currency_scale<>t.currency_scale OR ot.effective_at>t.effective_at)
        OR d.id IS NOT NULL AND (d.reverses IS NOT NULL OR d.effective_at>t.effective_at
          OR d.currency_code<>t.currency_code OR d.currency_scale<>t.currency_scale)
        OR EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)
      UNION ALL
      SELECT 1 FROM finance_investor_movements WHERE kind='initial' AND reverses IS NULL
      GROUP BY participant HAVING count(*)>1
      UNION ALL
      SELECT 1 FROM finance_investor_attributions a
      JOIN finance_investor_commands c ON c.id=a.id
      JOIN finance_manual_transactions t ON t.id=a.source
      LEFT JOIN finance_investor_attributions o ON o.id=a.reverses
      WHERE t.kind<>'capital' OR t.reverses IS NOT NULL OR t.actor<>'owner'
        OR a.effective_at<t.effective_at OR a.effective_at>c.recorded_at
        OR EXISTS(SELECT 1 FROM finance_investor_movements m WHERE m.source=t.id)
        OR o.id IS NOT NULL AND (o.reverses IS NOT NULL OR o.source<>a.source
          OR o.participant<>a.participant OR o.amount<>a.amount OR o.effective_at>a.effective_at)
      UNION ALL
      SELECT 1 FROM finance_investor_attributions a JOIN finance_manual_transactions t ON t.id=a.source
      GROUP BY a.source HAVING sum(CASE WHEN a.reverses IS NULL THEN a.amount ELSE -a.amount END)>
        CASE WHEN EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id) THEN 0 ELSE t.amount END
      UNION ALL
      SELECT 1 FROM (SELECT sum(minor) OVER(PARTITION BY participant
        ORDER BY effective_at,posted_at RANGE UNBOUNDED PRECEDING) AS net
        FROM finance_investor_capital_facts) WHERE net<0
      UNION ALL
      SELECT 1 FROM finance_investor_decisions d
      JOIN finance_investor_commands c ON c.id=d.id
      JOIN finance_opening opening ON opening.id=1
      LEFT JOIN finance_investor_decisions o ON o.id=d.reverses
      LEFT JOIN finance_investor_agreements a ON a.id=d.agreement
      WHERE d.currency_code<>opening.currency_code OR d.currency_scale<>opening.currency_scale
        OR d.effective_at>c.recorded_at OR d.effective_at<opening.cutoff_at
        OR d.agreement IS NOT NULL AND (a.kind<>d.method OR a.effective_at>=d.period_end)
        OR o.id IS NULL AND d.approved-d.retained<>coalesce((
          SELECT sum(l.amount) FROM finance_investor_allocations l WHERE l.decision=d.id),0)
        OR o.id IS NOT NULL AND (o.reverses IS NOT NULL OR d.effective_at<o.effective_at OR d.sequence<=o.sequence
          OR d.approved<>o.approved OR d.retained<>o.retained OR d.source<>o.source
          OR d.first_day<>o.first_day OR d.last_day<>o.last_day OR d.period_start<>o.period_start OR d.period_end<>o.period_end
          OR d.basis<>o.basis OR d.method<>o.method OR d.agreement IS NOT o.agreement
          OR EXISTS(SELECT 1 FROM finance_investor_allocations l WHERE l.decision=d.id)
          OR EXISTS(SELECT 1 FROM finance_investor_payment_facts p WHERE p.decision=o.id
            GROUP BY p.participant HAVING sum(p.minor)<>0 OR max(p.effective_at)>d.effective_at))
      UNION ALL
      SELECT 1 FROM finance_investor_decisions d JOIN finance_investor_decisions o
        ON o.sequence<d.sequence AND (o.source=d.source OR (o.period_start<d.period_end AND o.period_end>d.period_start))
      WHERE d.reverses IS NULL AND o.reverses IS NULL AND NOT EXISTS(
        SELECT 1 FROM finance_investor_decisions r WHERE r.reverses=o.id AND r.sequence<d.sequence)
      UNION ALL
      SELECT 1 FROM finance_investor_allocations l
      JOIN finance_investor_decisions d ON d.id=l.decision
      JOIN finance_investor_profiles p ON p.participant=l.participant AND p.revision=l.profile_revision
      JOIN finance_investor_commands command ON command.id=d.id
      JOIN finance_investor_commands profile_command ON profile_command.id=p.operation
      WHERE p.archived<>0 OR p.roles&7=0
        OR profile_command.recorded_at>command.recorded_at OR d.method='manual' AND l.amount<=0
      UNION ALL
      SELECT 1 FROM (
        SELECT p.decision,p.participant,sum(p.minor) OVER(
          PARTITION BY p.decision,p.participant ORDER BY p.effective_at,p.posted_at RANGE UNBOUNDED PRECEDING) AS paid
        FROM finance_investor_payment_facts p
      ) totals JOIN finance_investor_allocations a ON a.decision=totals.decision AND a.participant=totals.participant
      WHERE totals.paid<0 OR totals.paid>a.amount
      LIMIT 1
    ''')).isNotEmpty) {
      throw invalid;
    }

    await _validateManualDecisions(db, invalid);
    await _validateHistoricalDecisions(db, invalid);
    final clock = StoreClock();
    for (final row in await db.query('finance_investor_agreements')) {
      final date = CalendarDate(row['day'] as String);
      if (clock.dayStart(date, row['time_zone'] as String).milliseconds !=
          row['effective_at']) {
        throw invalid;
      }
    }
    final rows = await db.rawQuery('''
      SELECT d.id,d.agreement,d.approved,d.retained,a.participant AS allocated_id,a.amount,
        s.participant AS share_id,s.bps
      FROM finance_investor_decisions d
      LEFT JOIN finance_investor_allocations a ON a.decision=d.id
      LEFT JOIN finance_investor_shares s ON s.agreement=d.agreement AND s.participant=a.participant
      WHERE d.agreement IS NOT NULL AND d.reverses IS NULL
      ORDER BY d.sequence,a.participant
      ''');
    final allocations = <String, int>{}, shares = <String, int>{};
    Object? id;
    var total = 0;
    void compare() {
      if (id == null) return;
      final expected = allocateInvestorAmount(total, shares);
      if (expected.length != allocations.length ||
          expected.entries.any((e) => allocations[e.key] != e.value)) {
        throw invalid;
      }
    }

    for (final row in rows) {
      if (row['id'] != id) {
        compare();
        id = row['id'];
        total = (row['approved'] as int) - (row['retained'] as int);
        allocations.clear();
        shares.clear();
      }
      if (row['allocated_id'] == null || row['share_id'] == null) throw invalid;
      allocations[row['allocated_id'] as String] = row['amount'] as int;
      shares[row['share_id'] as String] = row['bps'] as int;
    }
    compare();
    for (final row in await db.rawQuery('''
      SELECT d.first_day,d.last_day,d.period_start,d.period_end,d.effective_at,d.time_zone
      FROM finance_investor_decisions d
      ''')) {
      final first = CalendarDate(row['first_day'] as String),
          last = CalendarDate(row['last_day'] as String);
      final zone = row['time_zone'] as String;
      if (clock.dayStart(first, zone).milliseconds != row['period_start'] ||
          clock.dayStart(last, zone, nextDay: true).milliseconds !=
              row['period_end'] ||
          clock
                  .dateAt(row['effective_at'] as int, zone)
                  .iso
                  .compareTo(last.iso) <
              0) {
        throw invalid;
      }
    }
  }

  /// Validate against the agreement history visible when the owner made the
  /// decision. A later agreement cannot retroactively invalidate a snapshot.
  static Future<void> _validateAgreementPeriods(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    if ((await db.rawQuery('''
      SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_investor_period_boundary)
      UNION ALL
      SELECT 1 FROM finance_investor_period_boundary b
      WHERE b.last_sequence>0 AND NOT EXISTS(
        SELECT 1 FROM finance_investor_decisions d WHERE d.sequence=b.last_sequence)
      UNION ALL SELECT 1 FROM audit_log l WHERE l.action='finance_investor_period_confirmed'
        AND NOT EXISTS(SELECT 1 FROM finance_investor_decisions d
          WHERE d.id=l.entity_id AND d.agreement IS NOT NULL AND d.reverses IS NULL
            AND d.sequence>(SELECT last_sequence FROM finance_investor_period_boundary))
      LIMIT 1
      ''')).isNotEmpty) {
      throw invalid;
    }
    final clock = StoreClock();
    for (final row in await db.rawQuery('''
      SELECT d.*,c.request,a.effective_at AS agreement_start,
        ac.rowid>=c.rowid AS agreement_added_late,
        (SELECT count(*) FROM audit_log l WHERE l.entity_id=d.id
          AND l.action='finance_investor_period_confirmed' AND l.actor_role='owner'
          AND l.mode='management' AND l.created_at>=c.recorded_at) AS approvals,
        EXISTS(SELECT 1 FROM finance_investor_agreements n
          JOIN finance_investor_commands nc ON nc.id=n.id
          WHERE n.kind=a.kind AND n.effective_at>a.effective_at
            AND n.effective_at<d.period_end AND nc.rowid<c.rowid) AS successor,
        EXISTS(SELECT 1 FROM finance_investor_shares s
          WHERE s.agreement=a.id AND NOT EXISTS(SELECT 1
            FROM finance_investor_allocations l
            WHERE l.decision=d.id AND l.participant=s.participant)) AS missing_share
      FROM finance_investor_decisions d
      JOIN finance_investor_commands c ON c.id=d.id
      JOIN finance_investor_agreements a ON a.id=d.agreement
      JOIN finance_investor_commands ac ON ac.id=a.id
      WHERE d.reverses IS NULL AND d.sequence>(
        SELECT last_sequence FROM finance_investor_period_boundary)
      ''')) {
      final request = jsonDecode(row['request'] as String);
      if ((row['agreement_start'] as int) > (row['period_start'] as int) ||
          row['agreement_added_late'] == 1 ||
          row['successor'] == 1 ||
          row['missing_share'] == 1 ||
          row['approvals'] != 1 ||
          request is! List ||
          (request.length != 14 && request.length != 15) ||
          !_matchesConfirmedHeader(request, row, clock) ||
          request[13] is! List ||
          (request[13] as List).isNotEmpty) {
        throw invalid;
      }
    }
  }

  static Future<void> _validateHistoricalDecisions(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    final rows = await db.rawQuery('''
      SELECT d.*,c.recorded_at,c.request,l.participant,l.profile_revision,
        p.archived AS archived_at_review,p.roles AS roles_at_review,
        EXISTS(SELECT 1 FROM finance_investor_agreements n
          JOIN finance_investor_commands nc ON nc.id=n.id
          WHERE n.kind=a.kind AND n.effective_at>a.effective_at AND n.effective_at<=d.period_start
            AND (nc.recorded_at<c.recorded_at OR nc.recorded_at=c.recorded_at AND nc.rowid<c.rowid)
        ) AS superseded_at_review
      FROM finance_investor_decisions d
      JOIN finance_investor_commands c ON c.id=d.id
      JOIN finance_investor_agreements a ON a.id=d.agreement
      LEFT JOIN finance_investor_allocations l ON l.decision=d.id
      LEFT JOIN finance_investor_profiles p ON p.participant=l.participant AND p.revision=(
        SELECT max(n.revision) FROM finance_investor_profiles n
        JOIN finance_investor_commands nc ON nc.id=n.operation
        WHERE n.participant=l.participant AND (nc.recorded_at<c.recorded_at
          OR nc.recorded_at=c.recorded_at AND nc.rowid<c.rowid))
      WHERE d.agreement IS NOT NULL AND d.reverses IS NULL
      ORDER BY d.sequence,l.participant
      ''');
    String? decision;
    final expected = <String, int>{};
    final clock = StoreClock();
    for (final row in rows) {
      if (row['id'] != decision) {
        if (expected.isNotEmpty) throw invalid;
        decision = row['id'] as String;
        final request = jsonDecode(row['request'] as String);
        if (request is! List) throw invalid;
        if (request.length == 15) {
          if (!_matchesConfirmedHeader(request, row, clock) ||
              request[13] is! List ||
              (request[13] as List).isNotEmpty ||
              row['superseded_at_review'] == 1) {
            throw invalid;
          }
          if (request.last case [
            'historical',
            true,
            final List entries,
          ] when entries.isNotEmpty && entries.length <= 250) {
            for (final entry in entries) {
              if (entry case [
                final String id,
                final int revision,
              ] when revision > 0 && !expected.containsKey(id)) {
                expected[id] = revision;
              } else {
                throw invalid;
              }
            }
          } else {
            throw invalid;
          }
        } else if (request.length != 14) {
          throw invalid;
        }
      }
      final roles = row['roles_at_review'];
      final person = row['participant'];
      if (roles is! int || person is! String) throw invalid;
      final revision = expected.remove(person);
      if (row['archived_at_review'] == 0 &&
          roles & InvestorRole.equityRoles != 0 &&
          revision == null) {
        continue;
      }
      if (revision == null || revision != row['profile_revision']) {
        throw invalid;
      }
      final right = await investorHistoricalRight(
        db,
        agreement: row['agreement'] as String,
        participant: person,
        firstDay: row['first_day'] as String,
        periodStart: row['period_start'] as int,
        periodEnd: row['period_end'] as int,
        zone: row['time_zone'] as String,
        confirmedAt: row['recorded_at'] as int,
      );
      if (right?.revision != revision) throw invalid;
    }
    if (expected.isNotEmpty) throw invalid;
  }

  /// A balanced set of rows can still contradict the owner's exact decision.
  static Future<void> _validateManualDecisions(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    final rows = await db.rawQuery('''
      SELECT d.*,c.request,l.participant,l.amount
      FROM finance_investor_decisions d
      JOIN finance_investor_commands c ON c.id=d.id
      LEFT JOIN finance_investor_allocations l ON l.decision=d.id
      WHERE d.method='manual' AND d.reverses IS NULL
      ORDER BY d.sequence,l.participant
      ''');
    String? decision;
    final expected = <String, int>{};
    final clock = StoreClock();
    for (final row in rows) {
      if (row['id'] != decision) {
        if (expected.isNotEmpty) throw invalid;
        decision = row['id'] as String;
        final raw = row['request'] as String;
        final request = jsonDecode(raw);
        if (request is! List ||
            request.length != 14 ||
            jsonEncode(request) != raw ||
            !_matchesConfirmedHeader(request, row, clock) ||
            request[13] is! List) {
          throw invalid;
        }
        final entries = request[13] as List;
        if (entries.isEmpty || entries.length > 250) throw invalid;
        String? prior;
        for (final entry in entries) {
          if (entry case [final String id, final int amount]
              when id.length == 36 &&
                  amount > 0 &&
                  amount <= investorLimit &&
                  (prior == null || prior.compareTo(id) < 0)) {
            expected[id] = amount;
            prior = id;
          } else {
            throw invalid;
          }
        }
      }
      final id = row['participant'];
      if (id is! String || expected.remove(id) != row['amount']) throw invalid;
    }
    if (expected.isNotEmpty) throw invalid;
  }

  static bool _matchesConfirmedHeader(
    List<Object?> request,
    Map<String, Object?> row,
    StoreClock clock,
  ) =>
      request[0] == 'decision' &&
      request[1] == row['first_day'] &&
      request[2] == row['last_day'] &&
      request[3] ==
          clock
              .dateAt(row['effective_at'] as int, row['time_zone'] as String)
              .iso &&
      request[4] == row['basis'] &&
      request[5] == row['method'] &&
      request[6] is int &&
      request[6] == row['approved'] &&
      request[7] is int &&
      request[7] == row['retained'] &&
      request[8] == row['currency_code'] &&
      request[9] is int &&
      request[9] == row['currency_scale'] &&
      request[10] is String &&
      normalizeName(request[10] as String) == row['source'] &&
      request[11] == row['evidence'] &&
      request[12] == row['agreement'];
}
