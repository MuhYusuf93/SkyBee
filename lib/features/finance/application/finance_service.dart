import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/finance_schema.dart';
import '../../../data/database/business_integrity_schema.dart';
import '../../../data/database/business_refinement_schema.dart';
import '../../../data/database/recorded_tax_queries.dart';
import '../../../data/database/exact_sql_sum.dart';
import '../../../data/database/finance_settlement_schema.dart';
import '../../../data/database/finance_settlement_audit_schema.dart';
import '../../../data/database/finance_settlement_refinement_schema.dart';
import '../../../data/database/finance_correction_schema.dart';
import '../../cashier/application/cashier_store.dart';
import '../../cash_drawer/application/cash_drawer_ledger.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../../data/database/manual_finance_recovery_schema.dart';
import '../../../data/database/investor_schema.dart';
import '../../../data/database/payroll_finance_schema.dart';
import '../../../data/database/schema.dart';
import '../../../data/repositories/sqlite_reports_repository.dart';
import '../../management/application/management_service.dart';
import '../../reports/domain/report_models.dart';
import '../../reports/domain/report_profit.dart';
import 'business_analytics_models.dart';
import 'business_report_models.dart';
import 'investor_history.dart';
import 'investor_models.dart';

part 'finance_opening.dart';
part 'finance_account_opening.dart';
part 'manual_finance.dart';
part 'manual_finance_recovery.dart';
part 'finance_settlement.dart';
part 'finance_reconciliation.dart';
part 'business_reports.dart';
part 'business_period_close.dart';
part 'tax_settlement.dart';
part 'tax_batch_settlement.dart';
part 'business_report_queries.dart';
part 'business_analytics.dart';
part 'business_analytics_queries.dart';
part 'investors.dart';
part 'investor_reports.dart';

typedef FinancePosition = ({String key, BigInt value, int coverage});
typedef AccountOpening = ({String operation, int? minor});
typedef FinanceCursor = ({int at, int sequence});
typedef FinanceJournalCursor = ({int at, int sequence, String id});
typedef FinancePage = ({
  List<Map<String, Object?>> entries,
  FinanceJournalCursor? next,
  int generation,
});
typedef FinanceEntryDetail = ({
  Map<String, Object?> entry,
  List<Map<String, Object?>> lines,
  List<Map<String, Object?>> paymentFacts,
  int? actualFee,
  Map<String, Object?>? manual,
  List<Map<String, Object?>> metadata,
});

final _unit = BigInt.from(CostAmount.scale);
const _invalid = AppError('financeInvalid');
const _stale = AppError('financeChanged');
const financePurpose = 'finance-configuration';

Future<String?> financeMappedDrawerOn(DatabaseExecutor db) async =>
    (await db.rawQuery(
          "SELECT account_id FROM finance_mappings WHERE method_id='cash' ORDER BY epoch DESC LIMIT 1",
        )).singleOrNull?['account_id']
        as String?;

BigInt _micros(Map<String, Object?> row) =>
    BigInt.from(row['minor'] as int) * _unit +
    BigInt.from(row['residual'] as int);

/// Owner-only finance reads and configuration. Source writers post independently
/// under their existing operational permission and never use this interface.
final class FinanceService {
  FinanceService(this.access, [CashierStore? cashierStore])
    : _cashStore = cashierStore ?? CashierStore(access.clock);

  final ManagementService access;
  final CashierStore _cashStore;
  static const _ids = IdGenerator();
  bool get _durableManual =>
      access.database.schemaVersion >= manualFinanceRecoveryVersion;
  bool get _manual => access.database.schemaVersion >= manualFinanceVersion;
  bool get _corrected =>
      access.database.schemaVersion >= financeCorrectionVersion;
  String get _entries =>
      _corrected ? 'finance_journal_entries' : 'finance_entries';
  String get _lines => _corrected ? 'finance_journal_lines' : 'finance_lines';

  Future<T> _read<T>(Future<T> Function(DatabaseExecutor db) read) {
    final generation = access.generation;
    return access.database.read((db) async {
      await access.authorize(db);
      if (generation != access.generation) throw _stale;
      final result = await read(db);
      await access.authorize(db);
      if (generation != access.generation) throw _stale;
      return result;
    });
  }

  Future<T> _write<T>(
    int expectedGeneration,
    Future<T> Function(Transaction db) write, {
    FreshActionProof? proof,
  }) async {
    try {
      final grant = access.generation;
      return await access.database.transaction((db) async {
        Future<void> authorize() async {
          await access.authorize(db);
          if (grant != access.generation) throw _stale;
          if (proof != null) access.requireClaim(proof, financePurpose);
        }

        await authorize();
        final result = await write(db);
        await authorize();
        return result;
      }, expectedGeneration: expectedGeneration);
    } finally {
      if (proof != null) access.releaseClaim(proof);
    }
  }

  static Future<Map<String, Object?>> _settings(DatabaseExecutor db) async =>
      (await db.query(
        'store_settings',
        columns: ['currency_code', 'currency_scale', 'time_zone'],
        where: 'id=1',
      )).single;

  static Future<Map<String, Object?>?> _opening(DatabaseExecutor db) async =>
      (await db.query('finance_opening', where: 'id=1')).singleOrNull;

  /// A page is keyed by effective time and sequence within a workspace.
  Future<FinancePage> journal({
    FinanceJournalCursor? after,
    int? generation,
    FinanceHistoryFilter filter = const FinanceHistoryFilter(),
  }) => _read((db) async {
    final workspace = access.database.generation;
    if (generation != null && generation != workspace) throw _stale;
    if (!_manual &&
        (filter.category != null ||
            filter.status != null ||
            filter.actor != null ||
            filter.manual == true)) {
      return (
        entries: const <Map<String, Object?>>[],
        next: null,
        generation: workspace,
      );
    }
    final zone = filter.from == null && filter.through == null
        ? null
        : (await _settings(db))['time_zone'] as String;
    final predicates = <String>[
      if (after != null) '(e.source_at,e.sequence,e.id COLLATE BINARY)<(?,?,?)',
      if (filter.from != null) 'e.source_at>=?',
      if (filter.through != null) 'e.source_at<?',
      if (filter.kind != null) 'e.kind=?',
      if (filter.category != null)
        _durableManual ? 'm.effective_category_id=?' : 'm.category_id=?',
      if (filter.account != null)
        'EXISTS(SELECT 1 FROM $_lines WHERE account_key=? AND entry_id=e.id)',
      if (filter.actor != null) 'm.actor=?',
      if (_manual && filter.manual != null)
        filter.manual! ? 'm.id IS NOT NULL' : 'm.id IS NULL',
      if (filter.status != null) '''m.id IS NOT NULL AND $manualStatusSql=?''',
    ];
    const displayLeg = '''CASE page.kind
      WHEN 'opening' THEN l.leg='position'
      WHEN 'sale' THEN l.leg='debt' OR l.leg LIKE 'instrument:%'
      WHEN 'collection' THEN l.leg LIKE 'instrument:%'
      WHEN 'paymentReversal' THEN l.leg='funds'
      WHEN 'saleReversal' THEN l.leg='debt'
      WHEN 'saleReturn' THEN l.leg IN('debt','refund_due')
      WHEN 'refundFee' THEN l.leg='debit'
      WHEN 'stock' THEN l.leg='value'
      WHEN 'receiptFunding' THEN l.leg='funding'
      WHEN 'receiptFundingReversal' THEN l.leg='funding'
      ELSE l.leg IN('funds','debit') END''';
    final rows = await db.rawQuery(
      '''WITH page AS (SELECT e.* ${_manual ? ''',${_durableManual ? 'm.effective_category_name AS category_name,m.effective_category_seed AS category_seed,m.metadata_revision' : 'm.category_name,m.category_seed,0 AS metadata_revision'},m.actor,
        m.reverses,m.replaces,reversed.id AS reversed_by,pending.id AS replaced_by,
        a.name AS manual_account,b.name AS destination_name''' : ''}
        FROM $_entries e
        ${_manual ? '''LEFT JOIN ${_durableManual ? 'finance_manual_effective' : 'finance_manual_transactions'} m
          ON e.id='manual:'||e.source_id AND m.id=e.source_id
          LEFT JOIN finance_manual_transactions reversed ON reversed.reverses=m.id
          LEFT JOIN finance_manual_transactions pending ON pending.replaces=m.id
          LEFT JOIN finance_accounts a ON a.id=m.account_id
          LEFT JOIN finance_accounts b ON b.id=m.destination_id''' : ''}
        ${predicates.isEmpty ? '' : 'WHERE ${predicates.join(' AND ')}'}
        ORDER BY e.source_at DESC,e.sequence DESC,e.id COLLATE BINARY DESC LIMIT 26)
      SELECT page.*,
        (SELECT SUM(l.minor) FROM $_lines l WHERE l.entry_id=page.id AND ($displayLeg)) AS display_minor,
        (SELECT SUM(l.residual) FROM $_lines l WHERE l.entry_id=page.id AND ($displayLeg)) AS display_residual
      FROM page ORDER BY page.source_at DESC,page.sequence DESC,page.id COLLATE BINARY DESC''',
      [
        if (after != null) ...[after.at, after.sequence, after.id],
        if (filter.from case final day?)
          access.clock.dayStart(day, zone!).milliseconds,
        if (filter.through case final day?)
          access.clock.dayStart(day, zone!, nextDay: true).milliseconds,
        if (filter.kind != null) filter.kind,
        if (filter.category != null) filter.category,
        if (filter.account != null) filter.account,
        if (filter.actor != null) filter.actor,
        if (filter.status != null) filter.status,
      ],
    );
    final page = rows.take(25).toList(growable: false);
    return (
      entries: page,
      next: rows.length <= 25
          ? null
          : (
              at: page.last['source_at'] as int,
              sequence: page.last['sequence'] as int,
              id: page.last['id'] as String,
            ),
      generation: workspace,
    );
  });

  String get manualStatusSql =>
      '''CASE WHEN m.reverses IS NOT NULL THEN 'reversal'
      WHEN pending.id IS NOT NULL THEN 'corrected'
      WHEN reversed.id IS NOT NULL THEN 'reversed'
      ${_durableManual ? "WHEN m.metadata_revision>0 THEN 'corrected'" : ''}
      ELSE 'active' END''';

  Future<FinanceEntryDetail> detail(String id, int generation) =>
      _read((db) async {
        if (generation != access.database.generation) throw _stale;
        final entry = (await db.query(
          _entries,
          where: 'id=?',
          whereArgs: [id],
        )).singleOrNull;
        if (entry == null) throw _stale;
        final lines = await db.rawQuery(
          '''SELECT l.*,a.name FROM $_lines l
      LEFT JOIN finance_accounts a ON a.id=l.account_id WHERE l.entry_id=? ORDER BY l.leg''',
          [id],
        );
        final paymentId = switch (entry['kind']) {
          'sale' => entry['related_id'],
          'collection' => entry['source_id'],
          _ => null,
        };
        final paymentFacts = paymentId == null
            ? const <Map<String, Object?>>[]
            : await db.query(
                'payment_events',
                columns: [
                  'ordinal',
                  'method_name',
                  'amount_minor',
                  'fee_minor',
                  'fee_status',
                ],
                where: 'payment_id=?',
                whereArgs: [paymentId],
                orderBy: 'ordinal',
              );
        final observation = entry['kind'] != 'refundFee'
            ? null
            : (await db.query(
                'refund_fee_observations',
                columns: ['amount_minor'],
                where: 'audit_id=?',
                whereArgs: [entry['source_id']],
              )).single;
        return (
          entry: entry,
          lines: lines,
          paymentFacts: paymentFacts,
          actualFee: observation?['amount_minor'] as int?,
          manual: !_manual || !id.startsWith('manual:')
              ? null
              : (await db.rawQuery(
                  '''
        SELECT t.*,r.id AS reversed_by,p.id AS replaced_by
        FROM ${_durableManual ? 'finance_manual_effective' : 'finance_manual_transactions'} t
        LEFT JOIN finance_manual_transactions r ON r.reverses=t.id
        LEFT JOIN finance_manual_transactions p ON p.replaces=t.id
        WHERE t.id=?''',
                  [entry['source_id']],
                )).single,
          metadata: _durableManual && id.startsWith('manual:')
              ? await db.query(
                  'finance_manual_metadata',
                  where: 'transaction_id=?',
                  whereArgs: [entry['source_id']],
                  orderBy: 'revision DESC',
                )
              : const <Map<String, Object?>>[],
        );
      });

  /// Sum the complete ledger in SQL. Split whole-minor totals into quotients
  /// and remainders to retain integer headroom for very large journals.
  Future<FinanceSummary> summary() => _read((db) async {
    final settings = await _settings(db);
    final opening = await _opening(db);
    final accounts = await db.rawQuery('''SELECT a.*,
        EXISTS(SELECT 1 FROM finance_entries e WHERE e.id='opening:'||a.id) AS opening_exists,
        EXISTS(SELECT 1 FROM finance_entries e JOIN finance_lines l ON l.entry_id=e.id
          WHERE e.id='opening:'||a.id AND l.account_key=a.id) AS opening_known,
        ${_corrected && opening != null ? '''(a.archived=0
          AND NOT EXISTS(SELECT 1 FROM finance_entries e WHERE e.id='opening:'||a.id)
          AND NOT EXISTS(SELECT 1 FROM finance_lines l WHERE l.account_key=a.id)
          AND NOT EXISTS(SELECT 1 FROM finance_cash_corrections c WHERE c.account_id=a.id)
          ${_manual ? "AND NOT EXISTS(SELECT 1 FROM finance_manual_lines l WHERE l.account_key=a.id)" : ""}
          ${_settlement ? 'AND NOT EXISTS(SELECT 1 FROM finance_settlements p WHERE p.destination_id=a.id OR p.provider_id=a.id)' : ''})''' : '0'} AS can_confirm_opening
      FROM finance_accounts a ORDER BY archived,normalized_name,id''');
    final totals = opening == null
        ? const <Map<String, Object?>>[]
        : await db.rawQuery(
            '''
      SELECT account_key,SUM(minor/1000000) AS blocks,SUM(minor%1000000) AS minor,
        SUM(residual) AS residual,COUNT(*) AS leg_count FROM $_lines GROUP BY account_key''',
          );
    final balance = <String, BigInt>{
      for (final row in totals)
        row['account_key'] as String:
            BigInt.from(row['blocks'] as int) * _unit * _unit + _micros(row),
    };
    final unresolved = opening == null
        ? const <String, Object?>{}
        : (await db.rawQuery(
            settlementAuditEnabled
                ? '''SELECT COUNT(DISTINCT entry_id) AS events,
            SUM(abs(minor)/1000000) AS blocks,SUM(abs(minor)%1000000) AS minor,
            SUM(abs(residual)) AS residual FROM finance_current_unassigned
            WHERE minor<>0 OR residual<>0'''
                : '''SELECT COUNT(DISTINCT entry_id) AS events,
        SUM(CASE WHEN account_key='unassigned' THEN abs(minor)/1000000 ELSE 0 END) AS blocks,
        SUM(CASE WHEN account_key='unassigned' THEN abs(minor)%1000000 ELSE 0 END) AS minor,
        SUM(CASE WHEN account_key='unassigned' THEN abs(residual) ELSE 0 END) AS residual
        FROM finance_lines WHERE account_key='unassigned'
        AND (minor<>0 OR residual<>0)
        ${_corrected ? '''AND NOT EXISTS(SELECT 1 FROM finance_cash_corrections c
          WHERE c.origin_id=finance_lines.entry_id AND c.origin_leg=finance_lines.leg)''' : ''}''',
          )).single;
    final coverage = opening == null
        ? 0
        : ((await db.rawQuery('''SELECT
        COALESCE(MAX(coverage&1),0)|COALESCE(MAX(coverage&2),0)|
        COALESCE(MAX(coverage&4),0)|COALESCE(MAX(coverage&8),0)|
        COALESCE(MAX(coverage&16),0)|COALESCE(MAX(coverage&32),0) AS flags
        FROM finance_entries''')).single['flags']
              as int);
    return FinanceSummary(
      CurrencyPolicy.forCode(settings['currency_code'] as String),
      opening,
      accounts,
      balance,
      unresolved,
      coverage,
      access.database.generation,
    );
  });

  Future<List<Map<String, Object?>>> mappings() => _read(
    (db) => db.rawQuery('''
    SELECT p.id,p.name,p.kind,p.active,p.revision,m.epoch,m.account_id FROM payment_methods p
    LEFT JOIN finance_mappings m ON m.epoch=(SELECT epoch FROM finance_mappings h
      WHERE h.method_id=p.id ORDER BY epoch DESC LIMIT 1)
    WHERE p.active=1 OR m.account_id IS NOT NULL
    ORDER BY p.display_order,p.id'''),
  );

  /// Edits only display metadata. Prior journal destinations retain the same
  /// account identity, even if the owner subsequently renames the account.
  Future<void> saveAccount({
    required int generation,
    required String name,
    required String kind,
    String? id,
    int? revision,
    AccountOpening? opening,
    FreshActionProof? proof,
  }) => _write(generation, (db) async {
    final value = name.trim();
    final normalized = normalizeName(value);
    if (value.isEmpty ||
        value.length > 64 ||
        normalized.isEmpty ||
        !financeAccountKinds.contains(kind)) {
      throw _invalid;
    }
    final active = _corrected && await _opening(db) != null;
    if (id == null && active != (opening != null) ||
        id != null && opening != null) {
      throw _stale;
    }
    if (opening != null) {
      FinanceAccountOpening._requireOpeningProof(opening, proof);
    }
    final account = id ?? opening?.operation ?? _ids.next().value;
    if (opening != null &&
        await FinanceAccountOpening._openingRecorded(db, account, opening)) {
      final same = await db.query(
        'finance_accounts',
        columns: ['id'],
        where: 'id=? AND name=? AND kind=?',
        whereArgs: [account, value, kind],
      );
      if (same.isEmpty) throw _stale;
      return;
    }
    final duplicate = await db.rawQuery(
      'SELECT 1 FROM finance_accounts WHERE normalized_name=? AND id<>? LIMIT 1',
      [normalized, account],
    );
    if (duplicate.isNotEmpty) throw _invalid;
    final now = access.clock.milliseconds;
    if (id == null) {
      final settings = await _settings(db);
      await db.insert('finance_accounts', {
        'id': account,
        'name': value,
        'normalized_name': normalized,
        'kind': kind,
        'currency_code': settings['currency_code'],
        'currency_scale': settings['currency_scale'],
        'created_at': now,
        'updated_at': now,
      });
      if (opening != null) {
        await _recordAccountOpening(db, account, opening);
      }
    } else if (await db.update(
          'finance_accounts',
          {
            'name': value,
            'normalized_name': normalized,
            'revision': (revision ?? 0) + 1,
            'updated_at': now,
          },
          where: 'id=? AND revision=? AND kind=? AND archived=0',
          whereArgs: [id, revision, kind],
        ) !=
        1) {
      throw _stale;
    }
    await access.audit(db, 'finance_account_saved', entityId: account);
  }, proof: proof);

  Future<void> archive({
    required int generation,
    required String id,
    required int revision,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    final mapped = await db.rawQuery(
      '''SELECT 1 FROM payment_methods p
      JOIN finance_mappings m ON m.epoch=(SELECT epoch FROM finance_mappings h
        WHERE h.method_id=p.id ORDER BY epoch DESC LIMIT 1) WHERE m.account_id=? LIMIT 1''',
      [id],
    );
    final amount = (await db.rawQuery(
      '''SELECT COUNT(*) AS n,
      COALESCE(SUM(minor/1000000),0) AS blocks,COALESCE(SUM(minor%1000000),0) AS minor,
      COALESCE(SUM(residual),0) AS residual,
      COALESCE(MAX(entry_id='opening:'||?),0) AS known,
      EXISTS(SELECT 1 FROM finance_entries WHERE id='opening:'||? AND coverage=32) AS unknown_opening
      FROM $_lines WHERE account_key=?''',
      [id, id, id],
    )).single;
    final hasExposure =
        amount['n'] != 0 &&
        (amount['known'] == 0 ||
            BigInt.from(amount['blocks'] as int) * _unit * _unit +
                    _micros(amount) !=
                BigInt.zero);
    if (mapped.isNotEmpty || hasExposure || amount['unknown_opening'] == 1) {
      throw const AppError('financeArchiveBlocked');
    }
    if (await db.update(
          'finance_accounts',
          {
            'archived': 1,
            'revision': revision + 1,
            'updated_at': access.clock.milliseconds,
          },
          where: 'id=? AND revision=? AND archived=0',
          whereArgs: [id, revision],
        ) !=
        1) {
      throw _stale;
    }
    await access.audit(db, 'finance_account_archived', entityId: id);
  }, proof: proof);

  static bool canMap(String method, String account) => switch (method) {
    'cash' => account == 'drawer',
    'qris' || 'creditCard' || 'debitCard' => account == 'pending',
    _ => account != 'drawer',
  };

  Future<void> map({
    required int generation,
    required String method,
    required int methodRevision,
    required int? previousEpoch,
    required String? account,
    required int? accountRevision,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    final instrument = (await db.query(
      'payment_methods',
      where: 'id=?',
      whereArgs: [method],
    )).singleOrNull;
    final prior = (await db.query(
      'finance_mappings',
      where: 'method_id=?',
      whereArgs: [method],
      orderBy: 'epoch DESC',
      limit: 1,
    )).singleOrNull;
    if (instrument == null ||
        instrument['revision'] != methodRevision ||
        prior?['epoch'] != previousEpoch) {
      throw _stale;
    }
    if (account != null) {
      final target = (await db.query(
        'finance_accounts',
        where: 'id=?',
        whereArgs: [account],
      )).singleOrNull;
      if (target == null ||
          target['archived'] == 1 ||
          target['revision'] != accountRevision) {
        throw _stale;
      }
      if (instrument['active'] != 1 ||
          !canMap(instrument['kind'] as String, target['kind'] as String)) {
        throw _invalid;
      }
    }
    if (prior?['account_id'] == account) return;
    await db.insert('finance_mappings', {
      'method_id': method,
      'account_id': account,
      'created_at': access.clock.milliseconds,
    });
    await access.audit(db, 'finance_mapping_changed', entityId: method);
  }, proof: proof);
}

final class FinanceSummary {
  const FinanceSummary(
    this.currency,
    this.opening,
    this.accounts,
    this.balance,
    this.unresolved,
    this.coverage,
    this.generation,
  );
  final CurrencyPolicy currency;
  final Map<String, Object?>? opening;
  final List<Map<String, Object?>> accounts;
  final Map<String, BigInt> balance;
  final Map<String, Object?> unresolved;
  final int coverage, generation;

  int get unresolvedEvents => unresolved['events'] as int? ?? 0;
  BigInt get unassignedMovement => unresolved['minor'] == null
      ? BigInt.zero
      : BigInt.from(unresolved['blocks'] as int) * _unit * _unit +
            _micros(unresolved);
}

final class FinanceHistoryFilter {
  const FinanceHistoryFilter({
    this.from,
    this.through,
    this.kind,
    this.category,
    this.account,
    this.actor,
    this.status,
    this.manual,
  });
  final CalendarDate? from, through;
  final String? kind, category, account, actor, status;
  final bool? manual;
}

extension FinanceArchivedPosition on FinanceSummary {
  Iterable<Map<String, Object?>> get archivedResiduals => accounts.where(
    (account) =>
        account['archived'] == 1 &&
        ((balance[account['id']] ?? BigInt.zero) != BigInt.zero ||
            account['opening_known'] != 1 && account['opening_exists'] == 1),
  );

  BigInt get archivedRecordedTotal => archivedResiduals.fold(
    BigInt.zero,
    (sum, account) => sum + (balance[account['id']] ?? BigInt.zero),
  );
}
