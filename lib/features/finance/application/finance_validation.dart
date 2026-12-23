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
import 'investor_validation.dart';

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
    };
    for (final entry in statements.entries) {
      if (installed[entry.key] != entry.value) throw invalid;
    }
    if (version >= investorVersion) await InvestorValidation.validate(db);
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
    await _validateCorrected(db, invalid, manual: manual);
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
      final current = manual && source.kind == "drawer"
          ? manualDrawerSource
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
