import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/time/store_clock.dart';
import '../../../core/domain/value_types.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../../data/database/finance_correction_schema.dart';
import '../../../data/database/finance_schema.dart';
import '../../../data/database/finance_settlement_schema.dart';
import '../../../data/database/finance_settlement_audit_schema.dart';
import '../../../data/database/finance_settlement_refinement_schema.dart';
import '../../../data/database/finance_sources.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../../data/database/manual_finance_recovery_schema.dart';
import '../../../data/database/investor_schema.dart';
import '../../../data/database/business_integrity_schema.dart';
import '../../../data/database/exact_sql_sum.dart';
import 'investor_validation.dart';
import 'finance_service.dart' show decodeBusinessClose;

/// Shared by native and Web staged restores. Checks fail before promotion.
abstract final class FinanceValidation {
  static Future<void> validate(DatabaseExecutor db) async {
    const invalid = FormatException('backupFinanceInvalid');
    final version = Sqflite.firstIntValue(
      await db.rawQuery('PRAGMA user_version'),
    )!;
    final corrected = version >= financeCorrectionVersion;
    final manual = version >= manualFinanceVersion;
    final installed = {
      for (final row in await db.rawQuery(
        "SELECT name,sql FROM sqlite_master WHERE name LIKE 'finance_%'",
      ))
        row['name']: row['sql'],
    };
    String name(String sql) => sql
        .replaceFirst('CREATE UNIQUE INDEX ', 'CREATE INDEX ')
        .split(RegExp(r'[ (]+'))[2];
    final statements = {
      for (final sql in financeSchema) name(sql): sql,
      if (corrected)
        for (final sql in financeCorrectionSchema) name(sql): sql,
      if (manual)
        for (final sql in manualFinanceSchema) name(sql): sql,
      if (version >= manualFinanceRecoveryVersion)
        for (final sql in manualFinanceRecoverySchema) name(sql): sql,
      if (version >= financeSettlementVersion)
        for (final sql in financeSettlementSchema) name(sql): sql,
      if (version >= financeSettlementAuditVersion)
        for (final sql in financeSettlementAuditSchema) name(sql): sql,
      if (version >= financeSettlementRefinementVersion)
        for (final sql in financeSettlementRefinementSchema) name(sql): sql,
      if (version >= investorVersion)
        for (final sql in investorSchema) name(sql): sql,
      if (version >= businessIntegrityVersion)
        for (final sql in businessIntegritySchema) name(sql): sql,
    };
    for (final entry in statements.entries) {
      if (installed[entry.key] != entry.value) throw invalid;
    }
    if (version >= investorVersion) await InvestorValidation.validate(db);
    if (version >= businessIntegrityVersion) {
      await _validateStockCauses(db, invalid);
      await _validatePeriodCloses(db, invalid);
      await _validateTaxSettlements(db, invalid);
      await _validateReceiptFunding(db, invalid);
    }
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_entries e LEFT JOIN finance_opening o ON o.id=1
      WHERE o.id IS NULL OR e.currency_code<>o.currency_code OR e.currency_scale<>o.currency_scale
        OR e.mapping_epoch<>0 AND NOT EXISTS(SELECT 1 FROM finance_mappings m WHERE m.epoch=e.mapping_epoch)
        OR e.kind='opening' AND (e.related_id IS NOT o.operation_id
          OR e.source_at<>o.cutoff_at OR e.time_zone<>o.time_zone)
          ${corrected ? 'AND NOT EXISTS(SELECT 1 FROM finance_account_openings a WHERE a.entry_id=e.id)' : ''}
      UNION ALL
      SELECT 1 FROM finance_lines l JOIN finance_entries e ON e.id=l.entry_id
      LEFT JOIN finance_accounts a ON a.id=l.account_id
      WHERE l.account_id IS NOT NULL AND
        (a.id IS NULL OR a.currency_code<>e.currency_code OR a.currency_scale<>e.currency_scale)
      UNION ALL
      SELECT 1 FROM finance_lines GROUP BY entry_id HAVING SUM(minor)<>0 OR SUM(residual)<>0
      UNION ALL
      SELECT 1 FROM finance_opening o WHERE NOT EXISTS(SELECT 1 FROM audit_log a
        WHERE a.action='finance_opening_confirmed' AND a.entity_id=o.operation_id)
        OR NOT EXISTS(SELECT 1 FROM finance_entries WHERE kind='opening')
      UNION ALL
      SELECT 1 FROM finance_accounts a JOIN store_settings s ON s.id=1
      WHERE a.currency_code<>s.currency_code OR a.currency_scale<>s.currency_scale
      UNION ALL
      SELECT 1 FROM finance_mappings m JOIN payment_methods p ON p.id=m.method_id
      JOIN finance_accounts a ON a.id=m.account_id
      WHERE NOT (CASE p.kind WHEN 'cash' THEN a.kind='drawer'
        WHEN 'qris' THEN a.kind='pending' WHEN 'creditCard' THEN a.kind='pending'
        WHEN 'debitCard' THEN a.kind='pending' ELSE a.kind<>'drawer' END)
      LIMIT 1
      ''')).isNotEmpty) {
      throw invalid;
    }
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_entries e WHERE e.kind='opening' AND (
        (e.coverage=32 AND EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id))
        OR (e.coverage<>32 AND ((SELECT COUNT(*) FROM finance_lines l WHERE l.entry_id=e.id)<>2
          OR NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id AND l.leg='offset'
            AND l.account_key='openingOffset')
          OR NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id AND l.leg='position'
            AND (e.source_id=l.account_key OR e.source_id LIKE l.account_key||'/%')
            AND l.account_key IN('receivable','supplierPayable','refundPayable','inventory',
              'supplierCredit','tax','providerClearing')
            OR l.entry_id=e.id AND l.leg='position' AND e.source_id=l.account_id)))
      ) LIMIT 1
      ''')).isNotEmpty) {
      throw invalid;
    }
    final clock = StoreClock();
    for (final row in await db.rawQuery(
      'SELECT DISTINCT time_zone FROM finance_entries',
    )) {
      try {
        clock.validateZone(row['time_zone'] as String);
      } on Exception {
        throw invalid;
      }
    }
    if (!corrected) {
      for (final source in financeSources) {
        if ((await db.rawQuery(source.invalidEntries)).isNotEmpty) {
          throw invalid;
        }
      }
      return;
    }
    await _validateCorrected(
      db,
      invalid,
      manual: manual,
      integrity: version >= businessIntegrityVersion,
    );
    if (manual) await _validateManual(db, invalid, clock);
    if (version >= manualFinanceRecoveryVersion) {
      await _validateRecovery(db, invalid);
    }
    if (version >= financeSettlementVersion) {
      await _validateSettlement(db, invalid, clock);
    }
    if (version >= financeSettlementAuditVersion) {
      if ((await db.rawQuery(
        '''SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_settlement_audit_boundary)
        UNION ALL SELECT 1 FROM finance_settlement_gross_check WHERE claimed>supported AND sequence>
          (SELECT last_sequence FROM finance_settlement_audit_boundary)
        UNION ALL SELECT 1 FROM finance_provider_invalid_offset
        UNION ALL SELECT 1 FROM finance_settlement_invalid_review_capacity
        UNION ALL SELECT 1 FROM finance_settlement_gap_slices a
          JOIN finance_settlement_gap_slices b ON b.entry_id=a.entry_id AND b.leg=a.leg AND b.id<>a.id
          JOIN finance_settlement_open_difference earlier ON earlier.id=a.id AND earlier.open_gap>0
          JOIN finance_settlement_open_difference later ON later.id=b.id AND later.open_gap>0
          WHERE later.sequence>earlier.sequence AND later.sequence>
            (SELECT last_sequence FROM ${version >= financeSettlementRefinementVersion ? 'finance_settlement_refinement_boundary' : 'finance_settlement_audit_boundary'})
        UNION ALL SELECT 1 FROM finance_provider_offsets o WHERE (SELECT COUNT(*) FROM audit_log a
          WHERE a.entity_id=o.id AND a.action='$financeProviderOffsetAudit' AND a.actor_role='owner'
            AND a.mode='management' AND a.created_at>=o.recorded_at)<>1
        UNION ALL SELECT 1 FROM audit_log a WHERE a.action='$financeProviderOffsetAudit'
          AND NOT EXISTS(SELECT 1 FROM finance_provider_offsets o WHERE o.id=a.entity_id)
        LIMIT 1''',
      )).isNotEmpty) {
        throw invalid;
      }
    }
    if (version >= financeSettlementRefinementVersion &&
        (await db.rawQuery('''
        SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_settlement_refinement_boundary)
        UNION ALL SELECT 1 FROM finance_provider_invalid_offset_reversal
        UNION ALL SELECT 1 FROM finance_refund_invalid_reversal
        UNION ALL SELECT 1 FROM finance_provider_offset_reversals r WHERE (SELECT COUNT(*) FROM audit_log a
          WHERE a.entity_id=r.id AND a.action='$financeProviderOffsetReversalAudit' AND a.actor_role='owner'
            AND a.mode='management' AND a.created_at>=r.recorded_at)<>1
        UNION ALL SELECT 1 FROM audit_log a WHERE a.action='$financeProviderOffsetReversalAudit'
          AND NOT EXISTS(SELECT 1 FROM finance_provider_offset_reversals r WHERE r.id=a.entity_id)
        LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
  }

  static Future<void> _validateReceiptFunding(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    final rows = await db.rawQuery('''
      SELECT f.*,r.created_at,r.currency_code AS receipt_currency,r.currency_scale AS receipt_scale,
        o.cutoff_at,a.kind AS account_kind,a.currency_code AS fund_currency,
        a.currency_scale AS fund_scale,p.sequence AS prior_sequence,p.reverses AS prior_reverse,
        p.kind AS prior_kind,p.amount AS prior_amount,p.receipt_id AS prior_receipt,
        p.account_id AS prior_account,p.expense_id AS prior_expense,
        p.recorded_at AS prior_time,d.operation_key,d.source_id,d.source_kind,d.session_id,
        d.cash_in_minor,d.cash_out_minor,s.currency_code AS drawer_currency,s.currency_scale AS drawer_scale,
        EXISTS(SELECT 1 FROM finance_receipt_funding_current c WHERE c.id=f.id) AS active,
        (SELECT count(*) FROM audit_log l WHERE l.entity_id=f.id AND l.action='finance_receipt_funded'
          AND l.actor_role='owner' AND l.mode='management' AND l.created_at>=f.recorded_at) AS approvals
      FROM finance_receipt_funding f JOIN stock_receipts r ON r.id=f.receipt_id
      LEFT JOIN finance_opening o ON o.id=1 LEFT JOIN finance_accounts a ON a.id=f.account_id
      LEFT JOIN finance_receipt_funding p ON p.id=f.reverses
      LEFT JOIN cash_drawer_events d ON d.id=f.drawer_event
      LEFT JOIN cash_drawer_sessions s ON s.id=d.session_id
      ORDER BY f.sequence
      ''');
    final receiptUsed = <String, BigInt>{}, expenseUsed = <String, BigInt>{};
    final receiptCaps = <String, BigInt>{};
    final clock = StoreClock();
    for (final row in rows) {
      final receipt = row['receipt_id'] as String,
          expense = row['expense_id'] as String?;
      final reversing = row['reverses'] != null, paid = row['kind'] == 'paid';
      final request = jsonDecode(row['request'] as String);
      clock.validateZone(row['time_zone'] as String);
      if (row['cutoff_at'] == null ||
          (row['created_at'] as int) < (row['cutoff_at'] as int) ||
          (row['recorded_at'] as int) < (row['created_at'] as int) ||
          row['approvals'] != 1 ||
          row['currency_code'] != row['receipt_currency'] ||
          row['currency_scale'] != row['receipt_scale'] ||
          paid &&
              (!const {
                    'drawer',
                    'reserve',
                    'bank',
                    'wallet',
                  }.contains(row['account_kind']) ||
                  row['fund_currency'] != row['currency_code'] ||
                  row['fund_scale'] != row['currency_scale']) ||
          request is! List ||
          request.length != 12 ||
          request[0] != receipt ||
          request[1] != row['id'] ||
          request[2] != row['kind'] ||
          request[3] != row['amount'] ||
          request[4] != row['currency_code'] ||
          request[5] != row['currency_scale'] ||
          request[6] != row['reference'] ||
          request[7] != row['account_id'] ||
          request[8] != expense ||
          request[11] != row['reverses']) {
        throw invalid;
      }
      if (reversing &&
          (row['prior_sequence'] == null ||
              (row['prior_sequence'] as int) >= (row['sequence'] as int) ||
              (row['prior_time'] as int) > (row['recorded_at'] as int) ||
              row['prior_reverse'] != null ||
              row['prior_kind'] != row['kind'] ||
              row['prior_amount'] != row['amount'] ||
              row['prior_receipt'] != receipt ||
              row['prior_account'] != row['account_id'] ||
              row['prior_expense'] != expense)) {
        throw invalid;
      }
      if (row['drawer_event'] != null) {
        if (row['source_id'] != row['id'] ||
            row['session_id'] != request[9] ||
            row['account_kind'] != 'drawer' ||
            row['drawer_currency'] != row['currency_code'] ||
            row['drawer_scale'] != row['currency_scale'] ||
            row['operation_key'] != 'finance-receipt/${row['id']}' ||
            row['source_kind'] != (reversing ? 'journal_in' : 'journal_out') ||
            row[reversing ? 'cash_in_minor' : 'cash_out_minor'] !=
                row['amount']) {
          throw invalid;
        }
      } else if (request[9] != null || request[10] != null) {
        throw invalid;
      }
      final amount =
          BigInt.from(row['amount'] as int) *
          (reversing ? -BigInt.one : BigInt.one);
      final allocated = (receiptUsed[receipt] ?? BigInt.zero) + amount;
      receiptUsed[receipt] = allocated;
      if (!receiptCaps.containsKey(receipt)) {
        final cap = (await db.rawQuery(
          '''SELECT ${exactSqlSum('amount', 'h.value_delta_micros')},
          max(h.cost_complete=0) AS incomplete FROM finance_entries e JOIN stock_history h ON h.id=e.source_id
          JOIN inventory_operations o ON o.id=h.inventory_operation_id
          WHERE e.kind='stock' AND o.kind='receipt' AND h.stock_receipt_id=? AND h.quantity_delta>0''',
          [receipt],
        )).single;
        if (cap['incomplete'] != 0) throw invalid;
        receiptCaps[receipt] = readExactSqlSum(cap, 'amount');
      }
      if (allocated < BigInt.zero ||
          allocated * BigInt.from(CostAmount.scale) > receiptCaps[receipt]!) {
        throw invalid;
      }
      if (expense != null) {
        final used = (expenseUsed[expense] ?? BigInt.zero) + amount;
        expenseUsed[expense] = used;
        final prior = (await db.rawQuery(
          '''SELECT t.amount,t.effective_at,t.currency_code,t.currency_scale,
          EXISTS(SELECT 1 FROM finance_manual_transactions x WHERE x.reverses=t.id) AS reversed
          FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id
          WHERE t.id=? AND t.kind='expense' AND t.reverses IS NULL''',
          [expense],
        )).singleOrNull;
        if (prior == null ||
            prior['currency_code'] != row['currency_code'] ||
            prior['currency_scale'] != row['currency_scale'] ||
            (prior['effective_at'] as int) > (row['created_at'] as int) ||
            (row['active'] == 1 && prior['reversed'] == 1) ||
            used < BigInt.zero ||
            used > BigInt.from(prior['amount'] as int)) {
          throw invalid;
        }
      }
    }
    if ((await db.rawQuery(
      '''SELECT 1 FROM finance_receipt_funding_current f
      WHERE EXISTS(SELECT 1 FROM supplier_invoices i WHERE i.receipt_id=f.receipt_id AND i.status='posted')
         OR EXISTS(SELECT 1 FROM inventory_operations o JOIN inventory_operations x ON x.reverses_operation_id=o.id
           WHERE o.stock_receipt_id=f.receipt_id)
      UNION ALL SELECT 1 FROM cash_drawer_events e WHERE e.operation_key LIKE 'finance-receipt/%'
        AND NOT EXISTS(SELECT 1 FROM finance_receipt_funding f WHERE f.drawer_event=e.id) LIMIT 1''',
    )).isNotEmpty) {
      throw invalid;
    }
  }

  static Future<void> _validateTaxSettlements(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    const rows = r'''
      SELECT t.* FROM finance_tax_settlements t
      JOIN finance_accounts a ON a.id=t.account_id
      LEFT JOIN finance_entries e ON e.kind='sale' AND e.source_id=t.sale_id
      LEFT JOIN finance_tax_settlements p ON p.id=t.reverses
      LEFT JOIN cash_drawer_events d ON d.id=t.drawer_event
      LEFT JOIN cash_drawer_sessions s ON s.id=d.session_id
      LEFT JOIN finance_opening o ON o.id=1
      WHERE e.id IS NULL OR t.effective_at<e.source_at OR o.id IS NULL OR t.effective_at<o.cutoff_at
        OR a.kind NOT IN('drawer','bank','wallet','reserve')
        OR t.currency_code<>a.currency_code OR t.currency_scale<>a.currency_scale
        OR t.currency_code<>e.currency_code OR t.currency_scale<>e.currency_scale
        OR (t.reverses IS NOT NULL AND (p.reverses IS NOT NULL OR p.sequence>=t.sequence
          OR p.effective_at>t.effective_at OR p.sale_id<>t.sale_id OR p.component<>t.component
          OR p.account_id<>t.account_id OR p.amount<>t.amount))
        OR (t.drawer_event IS NOT NULL AND (a.kind<>'drawer' OR d.source_id<>t.id
          OR d.operation_key<>'finance-tax/'||t.id OR s.currency_code<>t.currency_code
          OR s.currency_scale<>t.currency_scale OR d.session_id IS NOT json_extract(t.request,'$[10]')
          OR (t.reverses IS NULL AND (d.source_kind<>'journal_out' OR d.cash_out_minor<>t.amount))
          OR (t.reverses IS NOT NULL AND (d.source_kind<>'journal_in' OR d.cash_in_minor<>t.amount))))
        OR (t.drawer_event IS NULL AND (json_type(t.request,'$[10]')<>'null' OR json_type(t.request,'$[11]')<>'null'))
        OR (SELECT count(*) FROM audit_log l WHERE l.entity_id=t.id AND l.action='finance_tax_settled'
          AND l.actor_role='owner' AND l.mode='management' AND l.created_at>=t.recorded_at)<>1
      UNION ALL SELECT t.* FROM finance_tax_settlements t
      JOIN sale_taxes a ON a.sale_transaction_id=t.sale_id AND a.component=t.component
      WHERE t.reverses IS NULL AND t.amount+COALESCE((
        SELECT SUM(CASE WHEN p.reverses IS NULL THEN p.amount ELSE -p.amount END)
        FROM finance_tax_settlements p WHERE p.sale_id=t.sale_id AND p.component=t.component
          AND p.sequence<t.sequence AND p.effective_at<=t.effective_at),0)>
        a.added+a.included-COALESCE((SELECT SUM(r.included+r.added) FROM return_taxes r
          JOIN finance_entries e ON e.kind='saleReturn' AND e.source_id=r.sale_return_id
          WHERE r.sale_transaction_id=t.sale_id AND r.component=t.component
            AND e.source_at<=t.effective_at),0)
        - CASE WHEN EXISTS(SELECT 1 FROM finance_entries e WHERE e.kind='saleReversal'
            AND e.related_id=t.sale_id AND e.source_at<=t.effective_at) THEN a.added+a.included ELSE 0 END
      LIMIT 1''';
    if ((await db.rawQuery(rows)).isNotEmpty ||
        (await db.rawQuery(
          '''
      SELECT 1 FROM cash_drawer_events d WHERE d.operation_key LIKE 'finance-tax/%'
      AND NOT EXISTS(SELECT 1 FROM finance_tax_settlements t WHERE t.drawer_event=d.id) LIMIT 1''',
        )).isNotEmpty) {
      throw invalid;
    }
    final clock = StoreClock();
    for (final row in await db.query('finance_tax_settlements')) {
      final request = jsonDecode(row['request'] as String);
      if (request is! List ||
          request.length != 12 ||
          request[0] != row['sale_id'] ||
          request[1] != row['component'] ||
          request[2] != row['account_id'] ||
          request[3] != row['amount'] ||
          request[4] != row['currency_code'] ||
          request[5] != row['currency_scale'] ||
          request[6] !=
              clock
                  .dateAt(
                    row['effective_at'] as int,
                    row['time_zone'] as String,
                  )
                  .iso ||
          request[7] != row['reference'] ||
          request[8] != row['reason'] ||
          request[9] != row['reverses']) {
        throw invalid;
      }
    }
  }

  static Future<void> _validatePeriodCloses(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    final clock = StoreClock();
    int? priorEnd;
    for (final row in await db.rawQuery('''
      SELECT c.*,o.cutoff_at,s.currency_code AS store_currency,s.currency_scale AS store_scale,
        (SELECT count(*) FROM audit_log a WHERE a.entity_id=c.id
          AND a.action='finance_period_closed' AND a.actor_role='owner'
          AND a.mode='management' AND a.created_at>=c.recorded_at) AS authorizations
      FROM finance_period_closes c CROSS JOIN store_settings s
      LEFT JOIN finance_opening o ON o.id=1 WHERE s.id=1 ORDER BY c.period_start
      ''')) {
      final zone = row['time_zone'] as String;
      final start = row['period_start'] as int, end = row['period_end'] as int;
      if (row['cutover'] != row['cutoff_at'] ||
          row['currency_code'] != row['store_currency'] ||
          row['currency_scale'] != row['store_scale'] ||
          row['authorizations'] != 1 ||
          (priorEnd != null && start < priorEnd) ||
          clock
                  .dayStart(CalendarDate(row['first_day'] as String), zone)
                  .milliseconds !=
              start ||
          clock
                  .dayStart(
                    CalendarDate(row['last_day'] as String),
                    zone,
                    nextDay: true,
                  )
                  .milliseconds !=
              end) {
        throw invalid;
      }
      decodeBusinessClose(row['snapshot'] as String);
      priorEnd = end;
    }
  }

  static Future<void> _validateStockCauses(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    final rows = await db.rawQuery('''
      WITH history AS (
        SELECT h.inventory_operation_id AS operation,sum(h.quantity_delta) AS delta,
          sum(h.value_delta_micros) AS value,min(h.cost_complete) AS known
        FROM stock_history h WHERE EXISTS(SELECT 1 FROM finance_stock_causes c
          WHERE c.operation_id=h.inventory_operation_id) GROUP BY h.inventory_operation_id
      ) SELECT c.*,
        CASE WHEN l.id IS NULL THEN o.kind IN('adjustment','waste') AND EXISTS(
          SELECT 1 FROM audit_log a WHERE a.entity_id=o.product_id AND a.actor_role=c.actor
            AND a.mode='management' AND a.created_at>=o.created_at
            AND a.action=CASE o.kind WHEN 'waste' THEN 'stock_wasted' ELSE 'stock_adjusted' END)
          ELSE d.status='posted' AND d.actor_role=c.actor END AS valid_source,
        CASE WHEN l.id IS NULL THEN h.delta ELSE l.final_quantity-l.baseline_quantity END AS delta,
        CASE WHEN l.id IS NULL THEN h.value ELSE l.final_value_micros-l.baseline_value_micros END AS value,
        CASE WHEN l.id IS NULL THEN h.known ELSE l.baseline_complete=1 AND l.final_complete=1 END AS known
      FROM finance_stock_causes c
      JOIN inventory_operations o ON o.id=c.operation_id
      JOIN history h ON h.operation=c.operation_id
      LEFT JOIN stocktake_lines l ON l.operation_id=c.operation_id
      LEFT JOIN stocktake_drafts d ON d.id=l.draft_id
      ORDER BY c.operation_id,c.position
      ''');
    String? operation;
    var remaining = BigInt.zero, value = BigInt.zero, position = 0;
    for (final row in rows) {
      if (row['valid_source'] != 1) {
        throw invalid;
      }
      final delta = row['delta'] as int;
      final known = row['known'] == 1;
      if (operation != row['operation_id']) {
        if (remaining != BigInt.zero) throw invalid;
        operation = row['operation_id'] as String;
        remaining = BigInt.from(delta.abs());
        value = BigInt.from(row['value'] as int).abs();
        position = 0;
      }
      final quantity = BigInt.from(row['quantity'] as int);
      if (quantity <= BigInt.zero ||
          quantity > remaining ||
          row['position'] != position++ ||
          (row['cause'] == 'found') != (delta > 0)) {
        throw invalid;
      }
      final portion = known
          ? (value * quantity + remaining ~/ BigInt.two) ~/ remaining
          : null;
      if (row['value_micros'] != portion?.toInt()) throw invalid;
      if (portion != null) value -= portion;
      remaining -= quantity;
    }
    if (remaining != BigInt.zero) throw invalid;
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_stock_cause_reviews r
      LEFT JOIN finance_stock_review_source s ON s.id=r.operation_id
      WHERE s.delta IS NULL OR s.delta=0 OR r.recorded_at<s.created_at
        OR (r.cause<>'unclassified' AND (r.cause='found')<>(s.delta>0))
        OR (r.revision>1 AND NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews p
          WHERE p.operation_id=r.operation_id AND p.revision=r.revision-1
          AND p.recorded_at<=r.recorded_at))
        OR 1<>(SELECT count(*) FROM audit_log a WHERE a.entity_id=r.id
          AND a.action='stock_cause_reviewed' AND a.actor_role='owner'
          AND a.mode='management' AND a.created_at>=r.recorded_at)
      LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
  }

  static Future<void> _validateSettlement(
    DatabaseExecutor db,
    FormatException invalid,
    StoreClock clock,
  ) async {
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_cashier_invalid_resolution
      UNION ALL SELECT 1 FROM finance_invalid_settlement
      UNION ALL SELECT 1 FROM finance_settlement_invalid_review
      UNION ALL SELECT 1 FROM finance_statement_invalid_match
      UNION ALL SELECT 1 FROM finance_statement_evidence e WHERE e.observation_id IS NOT NULL AND NOT EXISTS(
        SELECT 1 FROM finance_reconciliations r WHERE r.id=e.observation_id AND r.account_id=e.account_id AND r.recorded_at<=e.recorded_at)
      UNION ALL SELECT 1 FROM finance_statement_reopens r JOIN finance_statement_matches m ON m.id=r.match_id
        WHERE r.last_sequence<m.sequence OR r.last_sequence>(SELECT MAX(sequence) FROM finance_statement_matches)
          OR r.recorded_at<m.matched_at
      UNION ALL SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_settlement_policy WHERE id=1)
      UNION ALL SELECT 1 FROM finance_providers p JOIN finance_accounts a ON a.id=p.account_id
        JOIN finance_accounts b ON b.id=p.destination_id
        WHERE a.kind<>'pending' OR b.kind NOT IN('bank','wallet')
      UNION ALL SELECT 1 FROM finance_settlement_attempts a LEFT JOIN finance_settlements s ON s.id=a.id
        WHERE (a.state='committed')<>(s.id IS NOT NULL) OR json_type(a.payload)<>'array'
          OR s.id IS NOT NULL AND (CASE WHEN s.reverses IS NULL THEN
            json_extract(a.payload,'\$[0]') IS NOT 'payout'
            OR json_extract(a.payload,'\$[1]') IS NOT s.provider_id
            OR json_extract(a.payload,'\$[3]') IS NOT s.destination_id
            OR json_extract(a.payload,'\$[4]') IS NOT s.source_at
            OR json_extract(a.payload,'\$[5]') IS NOT s.time_zone
            OR json_extract(a.payload,'\$[6]') IS NOT s.declared
            OR json_extract(a.payload,'\$[7]') IS NOT s.net
            OR json_extract(a.payload,'\$[8]') IS NOT s.mdr
            OR json_extract(a.payload,'\$[9]') IS NOT s.other_fee
            OR json_extract(a.payload,'\$[10]') IS NOT s.evidence
            OR json_extract(a.payload,'\$[11]') IS NOT s.reference
            OR json_array_length(a.payload,'\$[12]') IS NOT
              (SELECT COUNT(*) FROM finance_settlement_allocations c WHERE c.payout_id=s.id)
            OR EXISTS(SELECT c.entry_id,c.leg,c.amount FROM finance_settlement_allocations c WHERE c.payout_id=s.id
                EXCEPT SELECT json_extract(value,'\$[0]'),json_extract(value,'\$[1]'),json_extract(value,'\$[2]')
                FROM json_each(a.payload,'\$[12]'))
            OR json_array_length(a.payload,'\$[13]') IS NOT
              (SELECT COUNT(*) FROM finance_settlement_deductions d WHERE d.payout_id=s.id)
            OR EXISTS(SELECT d.refund_id,d.fee_revision,d.amount FROM finance_settlement_deductions d WHERE d.payout_id=s.id
                EXCEPT SELECT json_extract(value,'\$[0]'),json_extract(value,'\$[1]'),json_extract(value,'\$[2]')
                FROM json_each(a.payload,'\$[13]'))
          ELSE json_extract(a.payload,'\$[0]') IS NOT 'reverse'
            OR json_extract(a.payload,'\$[1]') IS NOT s.reverses
            OR json_extract(a.payload,'\$[2]') IS NOT s.evidence END)
      UNION ALL SELECT 1 FROM finance_settlements s WHERE (SELECT COUNT(*) FROM audit_log l
        WHERE l.action='$settlementAudit' AND l.entity_id=s.id AND l.mode='management'
          AND l.actor_role='owner' AND l.created_at>=s.recorded_at)<>1
      UNION ALL SELECT 1 FROM finance_reconciliations r WHERE (SELECT COUNT(*) FROM audit_log l
        WHERE l.action='$reconciliationAudit' AND l.entity_id=r.id AND l.mode='management'
          AND l.actor_role='owner' AND l.created_at>=r.recorded_at)<>1
      UNION ALL SELECT 1 FROM audit_log l WHERE l.action='$settlementAudit'
        AND NOT EXISTS(SELECT 1 FROM finance_settlements s WHERE s.id=l.entity_id)
      UNION ALL SELECT 1 FROM audit_log l WHERE l.action='$reconciliationAudit'
        AND NOT EXISTS(SELECT 1 FROM finance_reconciliations r WHERE r.id=l.entity_id)
      LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
    for (final (table, key, at, action) in [
      (
        'finance_settlement_reviews',
        'id',
        'recorded_at',
        settlementReviewAudit,
      ),
      ('finance_statement_evidence', 'id', 'recorded_at', statementAudit),
      ('finance_statement_matches', 'id', 'matched_at', statementMatchAudit),
      (
        'finance_statement_reopens',
        'match_id',
        'recorded_at',
        statementReopenAudit,
      ),
    ]) {
      if ((await db.rawQuery(
        '''SELECT 1 FROM $table t WHERE (SELECT COUNT(*) FROM audit_log l
        WHERE l.entity_id=t.$key AND l.action=? AND l.mode='management' AND l.actor_role='owner'
          AND l.created_at>=t.$at)<>1 UNION ALL SELECT 1 FROM audit_log l WHERE l.action=?
          AND NOT EXISTS(SELECT 1 FROM $table t WHERE t.$key=l.entity_id) LIMIT 1''',
        [action, action],
      )).isNotEmpty) {
        throw invalid;
      }
    }
    for (final row in await db.rawQuery(
      '''SELECT DISTINCT time_zone FROM finance_settlements
      UNION SELECT DISTINCT time_zone FROM finance_reconciliations
      UNION SELECT DISTINCT time_zone FROM finance_statement_evidence''',
    )) {
      try {
        clock.validateZone(row['time_zone'] as String);
      } on Exception {
        throw invalid;
      }
    }
    for (final row in await db.rawQuery(
      '''SELECT r.*,a.kind,a.currency_code,c.created_at AS counted_at,
      c.observed_counts_json,s.time_zone AS count_zone,s.currency_code AS count_currency
      FROM finance_reconciliations r JOIN finance_accounts a ON a.id=r.account_id
      LEFT JOIN cash_drawer_closures c ON c.session_id=r.drawer_session
      LEFT JOIN cash_drawer_sessions s ON s.id=c.session_id''',
    )) {
      final recorded = row['recorded_micros'] as String?;
      if (recorded != null &&
          BigInt.tryParse(recorded)?.toString() != recorded) {
        throw invalid;
      }
      if (row['drawer_session'] == null) continue;
      try {
        if (row['kind'] != 'drawer' ||
            row['counted_at'] != row['source_at'] ||
            row['count_zone'] != row['time_zone'] ||
            row['count_currency'] != row['currency_code'] ||
            row['observed_counts_json'] == null ||
            CashPieces.decode(
                  CurrencyPolicy.forCode(row['currency_code'] as String),
                  row['observed_counts_json'] as String,
                ).total.amountMinor !=
                row['actual']) {
          throw invalid;
        }
      } on Exception {
        throw invalid;
      }
    }
  }

  static Future<void> _validateCorrected(
    DatabaseExecutor db,
    FormatException invalid, {
    required bool manual,
    required bool integrity,
  }) async {
    const legacy =
        'e.sequence<=(SELECT legacy_last_sequence FROM finance_boundary WHERE id=1)';
    const active = 'EXISTS(SELECT 1 FROM finance_opening)';
    final metadata = await db.rawQuery('''
      SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_boundary WHERE id=1)
      UNION ALL SELECT 1 FROM finance_boundary b WHERE b.legacy_activated=1 AND NOT $active
        OR b.legacy_activated=0 AND b.legacy_last_sequence<>0
      UNION ALL SELECT 1 FROM finance_entries e
        LEFT JOIN finance_source_postings p ON p.entry_id=e.id
        LEFT JOIN finance_source_exemptions x ON x.entry_id=e.id
        WHERE (e.kind='opening' OR ($legacy)) AND p.entry_id IS NOT NULL
          OR e.kind<>'opening' AND NOT ($legacy) AND (
            p.entry_id IS NULL OR p.mapping_epoch<>e.mapping_epoch OR p.time_zone<>e.time_zone)
          OR x.entry_id IS NOT NULL
      UNION ALL SELECT 1 FROM finance_source_exemptions WHERE NOT $active
      UNION ALL SELECT 1 FROM finance_opening WHERE NOT EXISTS(SELECT 1 FROM finance_cutover_seal)
      UNION ALL SELECT 1 FROM finance_cutover_seal s
        WHERE s.exemptions<>(SELECT COUNT(*) FROM finance_source_exemptions)
           OR s.accounts<>(SELECT COUNT(*) FROM finance_cutover_accounts)
      UNION ALL SELECT 1 FROM finance_cutover_accounts a
        WHERE NOT EXISTS(SELECT 1 FROM finance_entries e JOIN finance_opening o
          ON o.operation_id=e.related_id WHERE e.id='opening:'||a.account_id)
      UNION ALL SELECT 1 FROM finance_entries e JOIN finance_accounts a ON e.id='opening:'||a.id
        JOIN finance_opening o ON o.operation_id=e.related_id
        WHERE NOT EXISTS(SELECT 1 FROM finance_cutover_accounts c WHERE c.account_id=a.id)
      UNION ALL SELECT 1 FROM finance_entries e JOIN finance_opening o ON o.operation_id=e.related_id
        WHERE e.kind='opening' AND NOT EXISTS(SELECT 1 FROM finance_cutover_accounts c
          WHERE c.account_id=e.source_id)
          AND NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.entry_id=e.id AND l.leg='position'
            AND l.account_key IN('receivable','supplierPayable','refundPayable','inventory',
              'supplierCredit','tax','providerClearing')
            AND (e.source_id=l.account_key OR e.source_id LIKE l.account_key||'/%'))
      UNION ALL SELECT 1 FROM finance_account_openings a LEFT JOIN finance_entries e ON e.id=a.entry_id
        WHERE e.id IS NULL OR e.related_id IS NOT a.operation_id OR e.source_at<>a.effective_at
          OR e.time_zone<>a.time_zone OR a.operation_id=(SELECT operation_id FROM finance_opening)
          OR e.coverage<>CASE WHEN a.opening_minor IS NULL THEN 32 ELSE 0 END
          OR a.opening_minor IS NOT NULL AND NOT EXISTS(SELECT 1 FROM finance_lines l
            WHERE l.entry_id=a.entry_id AND l.leg='position' AND l.account_id=a.account_id
              AND l.minor=a.opening_minor AND l.residual=0)
          OR NOT EXISTS(SELECT 1 FROM audit_log l
            WHERE l.entity_id=a.operation_id AND l.action='finance_account_opening_confirmed')
      UNION ALL SELECT 1 FROM audit_log a WHERE a.action='finance_account_opening_confirmed'
        AND NOT EXISTS(SELECT 1 FROM finance_account_openings o WHERE o.operation_id=a.entity_id)
      LIMIT 1''');
    if (metadata.isNotEmpty) throw invalid;
    for (final role in [
      'receivable',
      'supplierPayable',
      'refundPayable',
      'inventory',
      'supplierCredit',
      'tax',
      'providerClearing',
    ]) {
      if ((await db.rawQuery(
        '''SELECT 1 FROM finance_opening o WHERE NOT EXISTS(
        SELECT 1 FROM finance_entries e WHERE e.id=? AND e.related_id=o.operation_id)''',
        ['opening:$role'],
      )).isNotEmpty) {
        throw invalid;
      }
    }
    const cashFacts = 'origin_id,origin_leg,account_id,minor';
    for (final (left, right) in [
      ('finance_cash_corrections', 'finance_expected_cash_corrections'),
      ('finance_expected_cash_corrections', 'finance_cash_corrections'),
    ]) {
      if ((await db.rawQuery(
        'SELECT $cashFacts FROM $left EXCEPT SELECT $cashFacts FROM $right LIMIT 1',
      )).isNotEmpty) {
        throw invalid;
      }
    }
    final activated = (await db.rawQuery('SELECT 1 WHERE $active')).isNotEmpty;
    for (final source in financeSources) {
      final current = source.kind == 'drawer' && manual
          ? (integrity ? integrityDrawerSource : manualDrawerSource)
          : source.corrected;
      if ((await db.rawQuery(source.invalidEntriesFor(legacy))).isNotEmpty ||
          (await db.rawQuery(
            current.invalidEntriesFor('NOT ($legacy)'),
          )).isNotEmpty ||
          activated && (await db.rawQuery(current.missingEntries)).isNotEmpty) {
        throw invalid;
      }
    }
  }

  static Future<void> _validateManual(
    DatabaseExecutor db,
    FormatException invalid,
    StoreClock clock,
  ) async {
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_manual_invalid_source
      UNION ALL SELECT 1 FROM finance_manual_invalid_posting
      UNION ALL SELECT 1 WHERE NOT EXISTS(SELECT 1 FROM finance_manual_policy WHERE id=1)
      UNION ALL SELECT 1 FROM finance_manual_transactions t
        LEFT JOIN finance_manual_postings p ON p.id=t.id
        WHERE p.id IS NULL OR (SELECT COUNT(*) FROM audit_log a
          WHERE a.entity_id=t.id AND a.action='finance_manual_posted' AND a.created_at>=t.posted_at
            AND (t.actor='cashier' AND a.mode='cashier' AND a.actor_role IS NULL
              OR t.actor='owner' AND a.mode='management' AND a.actor_role='owner'))<>1
      UNION ALL SELECT 1 FROM finance_manual_lines l
        WHERE NOT EXISTS(SELECT 1 FROM finance_manual_postings p WHERE p.id=l.id)
      UNION ALL SELECT 1 FROM audit_log a WHERE a.action='finance_manual_posted'
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions t WHERE t.id=a.entity_id)
      UNION ALL SELECT 1 FROM cash_drawer_events d
        WHERE substr(d.operation_key,1,15)='$manualDrawerPrefix'
          AND NOT EXISTS(SELECT 1 FROM finance_manual_postings p WHERE p.drawer_event=d.id)
      UNION ALL SELECT 1 FROM cash_drawer_events d WHERE d.source_kind='journal_reversal'
        AND EXISTS(SELECT 1 FROM finance_manual_postings p WHERE p.drawer_event=d.source_id)
      LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
    final seedCategories = await db.query(
      'finance_manual_categories',
      columns: ['id', 'kind', 'seed'],
      where: 'seed IS NOT NULL',
    );
    final expectedSeeds = {
      for (final seed in manualIncomeSeeds) seed: 'income',
      for (final seed in manualExpenseSeeds) seed: 'expense',
    };
    if (seedCategories.length != expectedSeeds.length ||
        seedCategories.any(
          (row) =>
              row['id'] != 'seed:${row['seed']}' ||
              expectedSeeds[row['seed']] != row['kind'],
        )) {
      throw invalid;
    }
    for (final row in await db.rawQuery(
      'SELECT DISTINCT time_zone FROM finance_manual_transactions',
    )) {
      try {
        clock.validateZone(row['time_zone'] as String);
      } on Exception {
        throw invalid;
      }
    }
  }

  static Future<void> _validateRecovery(
    DatabaseExecutor db,
    FormatException invalid,
  ) async {
    if ((await db.rawQuery('''
      SELECT 1 FROM finance_manual_invalid_metadata
      UNION ALL SELECT 1 FROM finance_manual_metadata m LEFT JOIN finance_manual_attempts a ON a.id=m.id
        WHERE a.id IS NULL OR a.state<>'committed' OR a.actor<>'owner' OR a.action<>'metadata'
          OR json_extract(a.payload,'\$[0]') IS NOT m.transaction_id
          OR json_extract(a.payload,'\$[1]') IS NOT m.revision-1
          OR json_extract(a.payload,'\$[2]') IS NOT m.category_id
          OR json_extract(a.payload,'\$[3]') IS NOT m.note
          OR json_extract(a.payload,'\$[4]') IS NOT m.reason
          OR (SELECT COUNT(*) FROM audit_log l WHERE l.action='$manualFinanceMetadataAudit'
              AND l.entity_id=m.id AND l.mode='management' AND l.actor_role='owner'
              AND l.created_at>=m.recorded_at)<>1
      UNION ALL SELECT 1 FROM audit_log l WHERE l.action='$manualFinanceMetadataAudit'
        AND NOT EXISTS(SELECT 1 FROM finance_manual_metadata m WHERE m.id=l.entity_id)
      UNION ALL SELECT 1 FROM finance_manual_attempts a
        LEFT JOIN finance_manual_transactions t ON t.id=a.id
        LEFT JOIN finance_manual_metadata m ON m.id=a.id
        WHERE (a.state='committed')<>(t.id IS NOT NULL OR m.id IS NOT NULL)
          OR a.state='committed' AND (CASE a.action
            WHEN 'metadata' THEN m.id IS NULL OR t.id IS NOT NULL
            WHEN 'post' THEN t.id IS NULL OR m.id IS NOT NULL OR t.actor<>a.actor
              OR t.reverses IS NOT NULL OR json_extract(a.payload,'\$[0]') IS NOT t.request
            ELSE t.id IS NULL OR m.id IS NOT NULL OR t.reverses IS NULL
              OR json_extract(a.payload,'\$[0]') IS NOT t.reverses
              OR json_extract(a.payload,'\$[1]') IS NOT t.note END)
          OR json_type(a.payload)<>'array'
      LIMIT 1''')).isNotEmpty) {
      throw invalid;
    }
  }
}
