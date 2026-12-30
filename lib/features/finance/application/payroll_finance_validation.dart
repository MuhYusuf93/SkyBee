import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/payroll_finance_schema.dart';

/// Checks the payroll source family against canonical source facts before a
/// staged workspace can be promoted. A balanced entry alone is insufficient.
abstract final class PayrollFinanceValidation {
  static Future<void> validate(DatabaseExecutor db, {int? version}) async {
    const invalid = FormatException('backupFinanceInvalid');
    final missing = await db.rawQuery('''
      SELECT 1 FROM finance_payroll_cutover c LEFT JOIN finance_opening o ON o.id=1
      LEFT JOIN audit_log a ON a.id=c.audit_id
      WHERE o.id IS NULL OR c.effective_at<o.cutoff_at OR c.currency_code<>o.currency_code
        OR c.currency_scale<>o.currency_scale OR a.action IS NOT 'payroll_finance_cutover'
        OR a.actor_role IS NOT 'owner' OR a.entity_id IS NOT c.operation_id
      UNION ALL SELECT 1 FROM finance_payroll_posts p LEFT JOIN finance_payroll_cutover c ON c.id=1
      LEFT JOIN audit_log a ON a.id=p.audit_id
      WHERE c.id IS NULL OR p.effective_at<c.effective_at OR p.recorded_at<p.effective_at
        OR p.time_zone<>c.zone OR p.currency_code<>c.currency_code OR p.currency_scale<>c.currency_scale
        OR NOT (a.action IS 'payroll_finance_posted'
          OR (p.kind='payrollAccrual' AND a.action IS 'payroll_finance_recognized_today'))
        OR a.actor_role IS NOT 'owner' OR a.entity_id IS NOT p.id
        OR EXISTS(SELECT 1 FROM finance_payroll_legs l WHERE l.post_id=p.id GROUP BY l.post_id HAVING sum(l.minor)<>0)
      UNION ALL SELECT 1 FROM payroll_slips s JOIN finance_payroll_cutover c ON s.rowid>c.slip_watermark
      WHERE s.state IN('finalized','adjusted','reversed') AND NOT EXISTS(
        SELECT 1 FROM finance_payroll_posts p WHERE p.id=s.operation_key AND p.slip_id=s.id
          AND p.slip_revision=s.revision AND p.event_id IS NULL
          AND p.kind=CASE s.state WHEN 'finalized' THEN 'payrollAccrual' WHEN 'adjusted' THEN 'payrollAdjustment' ELSE 'payrollVoid' END)
      UNION ALL SELECT 1 FROM payroll_events e JOIN finance_payroll_cutover c ON e.rowid>c.event_watermark
      WHERE e.kind IN('payment','paymentReversal') AND NOT EXISTS(
        SELECT 1 FROM finance_payroll_posts p WHERE p.id=e.id AND p.event_id=e.id AND p.slip_id=e.slip_id
          AND p.slip_revision=e.slip_revision AND p.account_id=e.finance_account_id
          AND p.kind=CASE e.kind WHEN 'payment' THEN 'payrollPayment' ELSE 'payrollPaymentReversal' END)
      UNION ALL SELECT 1 FROM payroll_advances a JOIN finance_payroll_cutover c ON a.rowid>c.advance_watermark
      WHERE NOT EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.id=a.id AND p.advance_id=a.id
        AND p.account_id=a.finance_account_id AND p.kind='payrollAdvance')
      UNION ALL SELECT 1 FROM payroll_events e LEFT JOIN finance_payroll_cutover c ON c.id=1
        WHERE e.finance_account_id IS NOT NULL
          AND (c.id IS NULL OR e.rowid<=c.event_watermark OR e.kind NOT IN('payment','paymentReversal'))
      UNION ALL SELECT 1 FROM payroll_advances a LEFT JOIN finance_payroll_cutover c ON c.id=1
        WHERE a.finance_account_id IS NOT NULL AND (c.id IS NULL OR a.rowid<=c.advance_watermark)
      UNION ALL SELECT 1 FROM finance_payroll_open_positions o JOIN finance_payroll_cutover c ON c.id=o.cutover_id
      WHERE NOT EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.kind='payrollOpening'
        AND p.id=c.operation_id||'/'||o.source_type||'/'||o.source_id)
      UNION ALL SELECT 1 FROM finance_payroll_batches b
        LEFT JOIN audit_log a ON a.id=b.audit_id LEFT JOIN finance_payroll_cutover c ON c.id=1
        WHERE c.id IS NULL OR b.recorded_at<c.effective_at OR a.action IS NOT 'payroll_batch_confirmed'
          OR a.entity_id IS NOT b.id OR a.actor_role IS NOT 'owner'
          OR NOT EXISTS(SELECT 1 FROM finance_payroll_batch_items i WHERE i.batch_id=b.id)
      UNION ALL SELECT 1 FROM finance_payroll_batch_items i JOIN finance_payroll_batches b ON b.id=i.batch_id
        JOIN payroll_slips s ON s.id=i.slip_id AND s.revision=i.slip_revision
        LEFT JOIN payroll_events e ON e.id=i.operation_id
        WHERE s.period_id<>b.period_id OR s.state NOT IN ('finalized','adjusted') OR i.amount>s.net
          OR e.id IS NOT NULL AND (e.kind<>'payment' OR e.amount<>i.amount OR e.slip_id<>i.slip_id
            OR e.slip_revision<>i.slip_revision OR e.day<>b.day OR e.method<>b.method OR e.reference<>b.reference
            OR NOT EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.event_id=e.id AND p.account_id=b.account_id))
      UNION ALL SELECT 1 FROM finance_payroll_batch_cancellations c
        JOIN finance_payroll_batches b ON b.id=c.batch_id LEFT JOIN audit_log a ON a.id=c.audit_id
        WHERE c.recorded_at<b.recorded_at OR length(trim(c.reason))=0
          OR a.action IS NOT 'payroll_batch_cancelled' OR a.entity_id IS NOT b.id OR a.actor_role IS NOT 'owner'
          OR EXISTS(SELECT 1 FROM finance_payroll_batch_items i JOIN payroll_events e ON e.id=i.operation_id
            WHERE i.batch_id=b.id AND e.recorded_at>c.recorded_at)
          OR NOT EXISTS(SELECT 1 FROM finance_payroll_batch_items i WHERE i.batch_id=b.id
            AND NOT EXISTS(SELECT 1 FROM payroll_events e WHERE e.id=i.operation_id))
      UNION ALL SELECT 1 FROM cash_drawer_events d WHERE d.operation_key LIKE '$payrollDrawerPrefix%'
      AND NOT EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.drawer_event=d.id)
      UNION ALL SELECT 1 FROM cash_drawer_events d WHERE d.source_kind='journal_reversal'
        AND EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.drawer_event=d.source_id)
      UNION ALL SELECT 1 FROM finance_payroll_component_map m LEFT JOIN audit_log a ON a.id=m.audit_id
      WHERE a.action IS NOT 'payroll_finance_classified' OR a.entity_id IS NOT m.component_id
        OR a.actor_role IS NOT 'owner' OR a.created_at<>m.recorded_at
        OR m.revision>1 AND NOT EXISTS(SELECT 1 FROM finance_payroll_component_map p
          WHERE p.component_id=m.component_id AND p.component_revision=m.component_revision AND p.revision=m.revision-1)
      UNION ALL SELECT 1 FROM finance_payroll_legacy_reviews r
        JOIN payroll_slips s ON s.id=r.slip_id AND s.revision=r.slip_revision
        JOIN finance_manual_transactions m ON m.id=r.manual_id LEFT JOIN finance_payroll_cutover c ON c.id=1
        LEFT JOIN audit_log a ON a.id=r.audit_id
        WHERE c.id IS NULL OR m.kind<>'expense' OR m.reverses IS NOT NULL OR m.amount<>r.matched_minor
          OR m.effective_at>c.effective_at OR s.rowid>c.slip_watermark OR r.recorded_at<c.effective_at
          OR a.actor_role IS NOT 'owner' OR a.action IS NOT 'payroll_legacy_reconciled' OR a.entity_id IS NOT r.id
          OR EXISTS(SELECT 1 FROM finance_manual_transactions v WHERE v.reverses=m.id
            AND NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_review_reversals x WHERE x.review_id=r.id AND x.recorded_at<=v.posted_at))
      UNION ALL SELECT 1 FROM finance_payroll_legacy_review_reversals x
        JOIN finance_payroll_legacy_reviews r ON r.id=x.review_id LEFT JOIN audit_log a ON a.id=x.audit_id
        WHERE x.recorded_at<r.recorded_at OR a.actor_role IS NOT 'owner'
          OR a.action IS NOT 'payroll_legacy_review_released' OR a.entity_id IS NOT x.id
      LIMIT 1''');
    if (missing.isNotEmpty) throw invalid;
    final installed =
        version ??
        Sqflite.firstIntValue(await db.rawQuery('PRAGMA user_version'))!;
    if (installed >= payrollReconciliationVersion) {
      final invalidLinks = await db.rawQuery('''
        SELECT 1 FROM finance_payroll_legacy_reviews r
          JOIN finance_manual_transactions m ON m.id=r.manual_id
          JOIN payroll_slips s ON s.id=r.slip_id AND s.revision=r.slip_revision
          CROSS JOIN finance_payroll_cutover c
        WHERE s.state NOT IN ('finalized','adjusted')
          OR m.currency_code<>c.currency_code OR m.currency_scale<>c.currency_scale
          OR m.posted_at>r.recorded_at OR length(trim(r.reason))=0
          OR (r.previous_review_id IS NOT NULL AND NOT EXISTS(
            SELECT 1 FROM finance_payroll_legacy_reviews p
            JOIN finance_payroll_legacy_review_reversals x ON x.review_id=p.id
            WHERE p.id=r.previous_review_id AND p.manual_id=r.manual_id
              AND p.rowid<r.rowid AND x.recorded_at<=r.recorded_at))
          OR r.matched_minor>s.gross
          OR (SELECT coalesce(sum(p.matched_minor),0) FROM finance_payroll_legacy_reviews p
            WHERE p.slip_id=r.slip_id AND p.rowid<r.rowid AND p.recorded_at<=r.recorded_at
              AND NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_review_reversals x
                WHERE x.review_id=p.id AND x.recorded_at<=r.recorded_at))>s.gross-r.matched_minor
        UNION ALL SELECT 1 FROM finance_payroll_legacy_reviews r WHERE $activePayrollExpenseReview
          GROUP BY r.manual_id HAVING count(*)>1
        UNION ALL SELECT 1 FROM finance_payroll_legacy_review_reversals x
          WHERE length(trim(x.reason))=0
        LIMIT 1''');
      if (invalidLinks.isNotEmpty) throw invalid;
    }
    final openingDifferences = await db.rawQuery(
      '''WITH cutover_slips AS (
      SELECT s.* FROM payroll_slips s JOIN finance_payroll_cutover c ON s.rowid<=c.slip_watermark
      WHERE s.state IN('finalized','adjusted') AND NOT EXISTS(SELECT 1 FROM payroll_slips n
        WHERE n.id=s.id AND n.revision>s.revision AND n.rowid<=c.slip_watermark)
    ), expected AS (
      SELECT 'slip' AS type,s.id,s.revision,s.net-coalesce((SELECT sum(CASE e.kind WHEN 'payment' THEN e.amount ELSE -e.amount END)
        FROM payroll_events e WHERE e.slip_id=s.id AND e.kind IN('payment','paymentReversal') AND e.rowid<=c.event_watermark),0) AS value
      FROM cutover_slips s CROSS JOIN finance_payroll_cutover c
      UNION ALL SELECT 'advance',a.id,NULL,a.amount-coalesce((SELECT sum(CASE e.kind WHEN 'allocation' THEN e.amount ELSE -e.amount END)
        FROM payroll_events e WHERE e.advance_id=a.id AND e.kind IN('allocation','allocationReversal') AND e.rowid<=c.event_watermark),0)
        -coalesce((SELECT sum(k.amount-k.previous_amount) FROM payroll_allocation_corrections k
          JOIN payroll_events e ON e.id=k.allocation_id JOIN payroll_slips s ON s.id=k.slip_id AND s.revision=k.slip_revision
          WHERE e.advance_id=a.id AND s.rowid<=c.slip_watermark),0)
      FROM payroll_advances a JOIN finance_payroll_cutover c ON a.rowid<=c.advance_watermark
    ), nonzero AS (SELECT type,id,revision,value FROM expected WHERE value<>0),
    recorded AS (SELECT source_type,source_id,revision,amount FROM finance_payroll_open_positions)
    SELECT 1 FROM (SELECT * FROM nonzero EXCEPT SELECT * FROM recorded)
    UNION ALL SELECT 1 FROM (SELECT * FROM recorded EXCEPT SELECT * FROM nonzero) LIMIT 1''',
    );
    if (openingDifferences.isNotEmpty) throw invalid;
    final clock = StoreClock();
    int cursor = 0;
    while (true) {
      final page = await db.rawQuery(
        '''SELECT p.*,a.action AS audit_action,c.effective_at AS cutoff,c.operation_id,
        c.slip_watermark,c.event_watermark,c.advance_watermark
        FROM finance_payroll_posts p JOIN audit_log a ON a.id=p.audit_id
        CROSS JOIN finance_payroll_cutover c
        WHERE p.sequence>? ORDER BY p.sequence LIMIT 80''',
        [cursor],
      );
      if (page.isEmpty) break;
      for (final post in page) {
        final id = post['id'] as String;
        final lines = await db.query(
          'finance_payroll_legs',
          where: 'post_id=?',
          whereArgs: [id],
        );
        final actual = {
          for (final line in lines)
            line['leg'] as String: (
              line['account_key'] as String,
              line['minor'] as int,
            ),
        };
        final expected = <String, (String, int)>{};
        void add(String leg, String account, int amount) {
          if (amount != 0) expected[leg] = (account, amount);
        }

        void position(int before, int after) {
          add(
            'salary',
            payrollPayable,
            (before > 0 ? before : 0) - (after > 0 ? after : 0),
          );
          add(
            'overpaid',
            payrollOverpaid,
            (after < 0 ? -after : 0) - (before < 0 ? -before : 0),
          );
        }

        Future<int> earlierPaid(String slip) async =>
            (await db.rawQuery(
                  '''
          SELECT coalesce(sum(CASE e.kind WHEN 'payment' THEN e.amount ELSE -e.amount END),0) AS paid
          FROM payroll_events e WHERE e.slip_id=? AND e.kind IN('payment','paymentReversal')
            AND (e.rowid<=? OR EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.event_id=e.id AND p.sequence<?))
        ''',
                  [slip, post['event_watermark'], post['sequence']],
                )).single['paid']
                as int;
        final slip = post['slip_id'] == null
            ? null
            : (await db.rawQuery(
                'SELECT rowid AS source_rowid,* FROM payroll_slips WHERE id=? AND revision=?',
                [post['slip_id'], post['slip_revision']],
              )).singleOrNull;
        final at = post['effective_at'] as int;
        final zone = post['time_zone'] as String;
        final cutoff = post['cutoff'] as int;
        int forDay(String date) {
          final day = CalendarDate(date);
          final midnight = clock.dayStart(day, zone).milliseconds;
          return midnight < cutoff && clock.dateAt(cutoff, zone) == day
              ? cutoff
              : midnight;
        }

        switch (post['kind']) {
          case 'payrollOpening':
            final source = post['slip_id'] ?? post['advance_id'];
            final type = post['slip_id'] == null ? 'advance' : 'slip';
            final opening = (await db.query(
              'finance_payroll_open_positions',
              where: 'source_type=? AND source_id=?',
              whereArgs: [type, source],
            )).singleOrNull;
            if (opening == null ||
                at != cutoff ||
                id != '${post['operation_id']}/$type/$source' ||
                opening['revision'] != post['slip_revision']) {
              throw invalid;
            }
            final amount = opening['amount'] as int;
            if (slip != null) {
              if ((slip['source_rowid'] as int) >
                      (post['slip_watermark'] as int) ||
                  amount !=
                      (slip['net'] as int) -
                          await earlierPaid(source as String)) {
                throw invalid;
              }
            }
            final value = slip == null ? amount : -amount;
            add(
              'position',
              slip == null
                  ? payrollAdvanceReceivable
                  : amount < 0
                  ? payrollOverpaid
                  : payrollPayable,
              value,
            );
            add('offset', 'openingOffset', -value);
          case 'payrollAdvance':
            final advance = (await db.rawQuery(
              'SELECT rowid AS source_rowid,* FROM payroll_advances WHERE id=?',
              [post['advance_id']],
            )).singleOrNull;
            if (advance == null ||
                id != advance['id'] ||
                at != forDay(advance['day'] as String) ||
                (advance['source_rowid'] as int) <=
                    (post['advance_watermark'] as int)) {
              throw invalid;
            }
            add('advance', payrollAdvanceReceivable, advance['amount'] as int);
            add(
              'funds',
              post['account_id'] as String,
              -(advance['amount'] as int),
            );
          case 'payrollPayment':
          case 'payrollPaymentReversal':
            final event = (await db.rawQuery(
              'SELECT rowid AS source_rowid,* FROM payroll_events WHERE id=?',
              [post['event_id']],
            )).singleOrNull;
            final reversal = post['kind'] == 'payrollPaymentReversal';
            if (event == null ||
                slip == null ||
                id != event['id'] ||
                at != forDay(event['day'] as String) ||
                (event['source_rowid'] as int) <=
                    (post['event_watermark'] as int) ||
                event['slip_id'] != slip['id'] ||
                event['slip_revision'] != slip['revision'] ||
                event['kind'] != (reversal ? 'paymentReversal' : 'payment')) {
              throw invalid;
            }
            if (reversal &&
                (await db.query(
                  'finance_payroll_posts',
                  columns: ['id'],
                  where:
                      'event_id=? AND account_id=? AND sequence<? AND effective_at<=?',
                  whereArgs: [
                    event['reverses'],
                    post['account_id'],
                    post['sequence'],
                    at,
                  ],
                )).isEmpty) {
              throw invalid;
            }
            final delta = (event['amount'] as int) * (reversal ? -1 : 1);
            final before =
                (slip['net'] as int) - await earlierPaid(slip['id'] as String);
            add('funds', post['account_id'] as String, -delta);
            position(before, before - delta);
          case 'payrollAccrual':
            if (slip == null ||
                id != slip['operation_key'] ||
                slip['state'] != 'finalized') {
              throw invalid;
            }
            final snapshot = jsonDecode(slip['snapshot'] as String) as Map;
            final useRecorded =
                post['audit_action'] == 'payroll_finance_recognized_today';
            if (at !=
                (useRecorded
                    ? post['recorded_at']
                    : forDay(snapshot['last'] as String))) {
              throw invalid;
            }
            for (final (index, value) in (snapshot['lines'] as List).indexed) {
              final line = value as Map;
              final rate = BigInt.from(line['rate'] as int);
              final divisor = BigInt.from(line['denominator'] as int);
              final amount =
                  ((rate * BigInt.from(line['numerator'] as int) +
                              divisor ~/ BigInt.two) ~/
                          divisor)
                      .toInt();
              if (amount == 0) continue;
              final source = (line['source'] as String).split(':');
              var leg = 'line:$index';
              var account = 'operatingExpense';
              if (source.first == 'advance') account = payrollAdvanceReceivable;
              if (source.first == 'component') {
                final key = actual.keys
                    .where((key) => key.startsWith('$leg:'))
                    .singleOrNull;
                if (key == null) throw invalid;
                final revision = int.parse(key.split(':').last);
                final map = (await db.query(
                  'finance_payroll_component_map',
                  where: '''component_id=?1 AND component_revision=?2
                      AND revision=?3 AND recorded_at<=?4 AND NOT EXISTS(
                        SELECT 1 FROM finance_payroll_component_map m
                        WHERE m.component_id=?1 AND m.component_revision=?2
                          AND m.revision>?3 AND m.recorded_at<?4)''',
                  whereArgs: [
                    source[1],
                    int.parse(source[2]),
                    revision,
                    post['recorded_at'],
                  ],
                )).singleOrNull;
                account = switch (map?['classification']) {
                  'labor' || 'expenseOffset' => 'operatingExpense',
                  'otherPayable' => payrollOtherPayable,
                  _ => throw invalid,
                };
                leg = key;
              }
              add(leg, account, line['kind'] == 'income' ? amount : -amount);
            }
            position(0, slip['net'] as int);
          case 'payrollAdjustment':
            if (slip == null ||
                id != slip['operation_key'] ||
                slip['state'] != 'adjusted' ||
                at != post['recorded_at']) {
              throw invalid;
            }
            final prior = (await db.query(
              'payroll_slips',
              columns: ['net'],
              where: 'id=? AND revision=?',
              whereArgs: [slip['id'], (slip['revision'] as int) - 1],
            )).single;
            final paid = await earlierPaid(slip['id'] as String);
            final delta = (slip['net'] as int) - (prior['net'] as int);
            final correction = (await db.query(
              'payroll_allocation_corrections',
              where: 'slip_id=? AND slip_revision=?',
              whereArgs: [slip['id'], slip['revision']],
            )).singleOrNull;
            if (correction != null) {
              if (delta !=
                  (correction['previous_amount'] as int) -
                      (correction['amount'] as int)) {
                throw invalid;
              }
              add('advance', payrollAdvanceReceivable, delta);
            } else {
              final lines =
                  (jsonDecode(slip['snapshot'] as String) as Map)['lines']
                      as List;
              final source = (lines.last as Map)['source'] as String;
              final suffix = slip['reason'] as String;
              final account = switch ((delta > 0, source)) {
                (true, final value)
                    when value == 'adjustment:$id:labor:$suffix' =>
                  'operatingExpense',
                (false, final value)
                    when value == 'adjustment:$id:expenseOffset:$suffix' =>
                  'operatingExpense',
                (false, final value)
                    when value == 'adjustment:$id:otherPayable:$suffix' =>
                  payrollOtherPayable,
                _ => throw invalid,
              };
              add('adjustment', account, delta);
            }
            position((prior['net'] as int) - paid, (slip['net'] as int) - paid);
          case 'payrollVoid':
            if (slip == null ||
                id != slip['operation_key'] ||
                slip['state'] != 'reversed' ||
                at != post['recorded_at']) {
              throw invalid;
            }
            final originals = await db.rawQuery(
              '''SELECT l.account_key,sum(l.minor) AS minor
              FROM finance_payroll_posts p JOIN finance_payroll_legs l ON l.post_id=p.id
              WHERE p.slip_id=? AND p.sequence<?
                AND p.kind IN('payrollAccrual','payrollAdjustment','payrollPayment','payrollPaymentReversal')
                AND l.account_id IS NULL
              GROUP BY l.account_key ORDER BY l.account_key''',
              [slip['id'], post['sequence']],
            );
            for (final (index, row) in originals.indexed) {
              add(
                'reversal:$index',
                row['account_key'] as String,
                -(row['minor'] as int),
              );
            }
          default:
            throw invalid;
        }
        if (expected.length != actual.length ||
            expected.entries.any((entry) => actual[entry.key] != entry.value)) {
          throw invalid;
        }
        if (post['account_id'] case final String account) {
          final facts = (await db.query(
            'finance_accounts',
            where: 'id=?',
            whereArgs: [account],
          )).single;
          final postDay = clock.dateAt(at, zone);
          final dayEnd = clock
              .dayStart(postDay, zone, nextDay: true)
              .milliseconds;
          final opening = (await db.rawQuery(
            '''SELECT 1 FROM finance_entries e JOIN finance_lines l ON l.entry_id=e.id
               WHERE e.id='opening:'||? AND e.source_at<? AND l.leg='position'
                 AND l.account_id=?''',
            [account, dayEnd, account],
          )).isNotEmpty;
          if (!const {
                'drawer',
                'reserve',
                'bank',
                'wallet',
              }.contains(facts['kind']) ||
              facts['currency_code'] != post['currency_code'] ||
              facts['currency_scale'] != post['currency_scale'] ||
              (facts['created_at'] as int) >= dayEnd ||
              !opening ||
              (facts['kind'] == 'drawer') != (post['drawer_event'] != null)) {
            throw invalid;
          }
          if (post['drawer_event'] case final String drawer) {
            final row = (await db.query(
              'cash_drawer_events',
              where: 'id=?',
              whereArgs: [drawer],
            )).single;
            final delta = actual['funds']!.$2;
            if (row['operation_key'] != '$payrollDrawerPrefix$id' ||
                row['source_id'] != id ||
                row['source_kind'] !=
                    (delta < 0 ? 'journal_out' : 'journal_in') ||
                clock.dateAt(row['created_at'] as int, zone) != postDay ||
                (row['cash_in_minor'] as int) -
                        (row['cash_out_minor'] as int) !=
                    delta) {
              throw invalid;
            }
          }
        }
      }
      cursor = page.last['sequence'] as int;
    }
  }
}
