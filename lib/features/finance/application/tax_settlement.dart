part of 'finance_service.dart';

const _invalidTaxSettlement = AppError('financeTaxSettlementInvalid');

typedef RecordedTaxSource = ({
  String sale,
  String component,
  String label,
  int at,
  int remaining,
});

extension InternalTaxSettlement on FinanceService {
  Future<ManualFinanceOptions> businessFundingOptions() => _read((db) async {
    final options = await _manualOptionsOn(db, ManualFinanceKind.transfer);
    return (
      currency: options.currency,
      accounts: options.accounts
          .where(
            (a) =>
                businessAvailableFundsKind(a['kind'] as String) &&
                (!options.drawerTracking ||
                    a['kind'] != 'drawer' ||
                    a['id'] == options.drawer),
          )
          .toList(growable: false),
      categories: const <Map<String, Object?>>[],
      zone: options.zone,
      drawer: options.drawer,
      drawerTracking: options.drawerTracking,
      session: options.session,
      generation: options.generation,
    );
  });

  Future<List<Map<String, Object?>>> taxSettlementHistory({
    FinanceCursor? after,
  }) => _read((db) async {
    if (access.database.schemaVersion < businessIntegrityVersion) return [];
    return db.rawQuery(
      '''SELECT t.*,a.name AS account_name,
      NOT EXISTS(SELECT 1 FROM finance_tax_settlements r WHERE r.reverses=t.id) AS outstanding
      FROM finance_tax_settlements t JOIN finance_accounts a ON a.id=t.account_id
      ${after == null ? '' : 'WHERE (t.effective_at,t.sequence)<(CAST(? AS INTEGER),CAST(? AS INTEGER))'}
      ORDER BY t.effective_at DESC,t.sequence DESC LIMIT 30
      ''',
      [
        if (after != null) ...[after.at, after.sequence],
      ],
    );
  });

  /// Lists the latest eligible sale components. The key is the immutable sale
  /// ID and component, so neither a rule rename nor a later rate moves a lot.
  Future<List<RecordedTaxSource>> recordedTaxSources({
    (int, String, String)? after,
  }) => _read((db) async {
    if (access.database.schemaVersion < businessIntegrityVersion ||
        await FinanceService._opening(db) == null) {
      return [];
    }
    final now = access.clock.milliseconds;
    final payments = _recordedTaxPayments(
      access.database.schemaVersion >= businessRefinementVersion,
    );
    final rows = await db.rawQuery(
      '''
      WITH eligible AS (
        SELECT a.sale_transaction_id AS sale,a.component,e.source_at AS at,
          coalesce(json_extract(a.snapshot,'\$.rule.label'),a.component) AS label,
          a.included+a.added-$_taxReductions-$payments AS remaining
        FROM finance_entries e JOIN sale_taxes a ON a.sale_transaction_id=e.source_id
        WHERE e.kind='sale' AND e.source_at<=CAST(?1 AS INTEGER) AND a.included+a.added>0
          ${after == null ? '' : 'AND (e.source_at,a.sale_transaction_id COLLATE BINARY,a.component COLLATE BINARY)<(CAST(?2 AS INTEGER),?3,?4)'}
      ) SELECT * FROM eligible WHERE remaining>0 ORDER BY at DESC,sale COLLATE BINARY DESC,component COLLATE BINARY DESC LIMIT 30
      ''',
      [
        now,
        if (after != null) ...[after.$1, after.$2, after.$3],
      ],
    );
    return [
      for (final row in rows)
        (
          sale: row['sale'] as String,
          component: row['component'] as String,
          label: row['label'] as String,
          at: row['at'] as int,
          remaining: row['remaining'] as int,
        ),
    ];
  });

  Future<void> settleRecordedTax({
    required String operation,
    required int generation,
    required FreshActionProof proof,
    required String sale,
    required String component,
    required String account,
    required Money money,
    required CalendarDate day,
    required String reference,
    required String reason,
    String? reverses,
    String? session,
    CashPieces? pieces,
  }) => _write(generation, (db) async {
    final request = jsonEncode([
      sale,
      component,
      account,
      money.amountMinor,
      money.currencyCode,
      money.scale,
      day.iso,
      reference.trim(),
      reason.trim(),
      reverses,
      session,
      pieces?.encode(),
    ]);
    if (access.database.schemaVersion < businessIntegrityVersion ||
        operation.length != 36 ||
        reference.trim().isEmpty ||
        reference.trim().length > 80 ||
        reason.trim().isEmpty ||
        reason.trim().length > 300 ||
        money.amountMinor <= 0 ||
        money.amountMinor > 9007199254740991) {
      throw _invalidTaxSettlement;
    }
    final prior = (await db.query(
      'finance_tax_settlements',
      columns: ['request'],
      where: 'id=?',
      whereArgs: [operation],
    )).singleOrNull;
    if (prior != null) {
      if (prior['request'] != request) throw _stale;
      return;
    }
    final opening = await FinanceService._opening(db);
    final settings = await FinanceService._settings(db);
    final zone = settings['time_zone'] as String;
    final currency = CurrencyPolicy.forCode(
      settings['currency_code'] as String,
    );
    final now = access.clock.milliseconds;
    final today = access.clock.today(zone);
    if (opening == null ||
        money.currencyCode != currency.code ||
        money.scale != currency.scale ||
        day.iso.compareTo(today.iso) > 0) {
      throw _invalidTaxSettlement;
    }
    final at = day.iso == today.iso
        ? now
        : access.clock.dayStart(day, zone, nextDay: true).milliseconds - 1;
    final destination = (await db.query(
      'finance_accounts',
      columns: ['kind'],
      where: 'id=? AND currency_code=? AND currency_scale=? AND archived=0',
      whereArgs: [account, currency.code, currency.scale],
    )).singleOrNull;
    final kind = destination?['kind'] as String?;
    if (kind == null ||
        !businessAvailableFundsKind(kind) ||
        at < (opening['cutoff_at'] as int)) {
      throw _invalidTaxSettlement;
    }
    if (reverses == null) {
      if (access.database.schemaVersion >= businessRefinementVersion) {
        final rows = await db.rawQuery(
          '''WITH base AS MATERIALIZED (
          SELECT * FROM ($recordedTaxSource) WHERE sale_id=?3 AND component=?4
            AND source_at<=CAST(?1 AS INTEGER) AND currency_code=?5 AND currency_scale=CAST(?6 AS INTEGER)
        ), $recordedTaxCapacity SELECT available FROM capacity''',
          [at, now, sale, component, money.currencyCode, money.scale],
        );
        if ((rows.singleOrNull?['available'] as int? ?? 0) <
            money.amountMinor) {
          throw _invalidTaxSettlement;
        }
      } else {
        for (final cutoff in {at, now}) {
          final page = await db.rawQuery(
            '''
          SELECT a.included+a.added-$_taxReductions-${_recordedTaxPayments(false)} AS remaining
          FROM sale_taxes a JOIN finance_entries e ON e.kind='sale' AND e.source_id=a.sale_transaction_id
          WHERE a.sale_transaction_id=?2 AND a.component=?3 AND e.source_at<=CAST(?1 AS INTEGER)
          ''',
            [cutoff, sale, component],
          );
          if ((page.singleOrNull?['remaining'] as int? ?? 0) <
              money.amountMinor) {
            throw _invalidTaxSettlement;
          }
        }
      }
    } else {
      final original = (await db.query(
        'finance_tax_settlements',
        where:
            'id=? AND reverses IS NULL '
            'AND NOT EXISTS(SELECT 1 FROM finance_tax_settlements r WHERE r.reverses=?)',
        whereArgs: [reverses, reverses],
      )).singleOrNull;
      if (original == null ||
          original['sale_id'] != sale ||
          original['component'] != component ||
          original['account_id'] != account ||
          original['amount'] != money.amountMinor ||
          (original['effective_at'] as int) > at) {
        throw _invalidTaxSettlement;
      }
    }
    final drawer =
        kind == 'drawer' &&
        (await CashDrawerLedger.operationalPolicyOn(db, _cashStore)).active;
    String? drawerEvent;
    if (drawer) {
      if (await financeMappedDrawerOn(db) != account ||
          today.iso != day.iso ||
          session == null ||
          pieces == null ||
          pieces.total.amountMinor != money.amountMinor ||
          pieces.currency.code != currency.code) {
        throw const AppError('financeManualDrawer');
      }
      final empty = CashPieces(currency, {});
      drawerEvent = (await CashDrawerLedger.postOn(
        db,
        _cashStore,
        sourceKind: reverses == null ? 'journal_out' : 'journal_in',
        sourceId: EntityId(operation),
        currency: currency,
        sessionId: EntityId(session),
        incoming: reverses == null ? empty : pieces,
        outgoing: reverses == null ? pieces : empty,
        reason: reason.trim(),
        operationKey: 'finance-tax/$operation',
      ))?.value;
      if (drawerEvent == null) throw _stale;
    } else if (session != null ||
        pieces != null ||
        kind == 'drawer' && day.iso != today.iso) {
      throw const AppError('financeManualDrawer');
    }
    await db.insert('finance_tax_settlements', {
      'id': operation,
      'sale_id': sale,
      'component': component,
      'account_id': account,
      'amount': money.amountMinor,
      'currency_code': currency.code,
      'currency_scale': currency.scale,
      'time_zone': zone,
      'effective_at': at,
      'recorded_at': now,
      'reference': reference.trim(),
      'reason': reason.trim(),
      'reverses': reverses,
      'drawer_event': drawerEvent,
      'request': request,
    });
    await access.audit(db, 'finance_tax_settled', entityId: operation);
  }, proof: proof);
}

// Bound to the source component. Only returns already recognized in the
// canonical finance journal reduce the known obligation at the cutoff.
const _taxReductions =
    '''(coalesce((SELECT sum(r.included+r.added) FROM return_taxes r
    JOIN finance_entries c ON c.kind='saleReturn' AND c.source_id=r.sale_return_id
    WHERE r.sale_transaction_id=a.sale_transaction_id AND r.component=a.component AND c.source_at<=CAST(?1 AS INTEGER)),0)
    + CASE WHEN EXISTS(SELECT 1 FROM finance_entries x WHERE x.kind='saleReversal'
      AND x.related_id=a.sale_transaction_id AND x.source_at<=CAST(?1 AS INTEGER))
      THEN a.included+a.added ELSE 0 END)''';

String _recordedTaxPayments(bool refined) =>
    '''coalesce((SELECT sum(CASE WHEN t.reverses IS NULL THEN t.amount ELSE -t.amount END)
    FROM ${refined ? 'finance_tax_effects' : 'finance_tax_settlements'} t WHERE t.sale_id=a.sale_transaction_id AND t.component=a.component
      AND t.effective_at<=CAST(?1 AS INTEGER)),0)''';
