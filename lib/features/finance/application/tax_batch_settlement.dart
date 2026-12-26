part of 'finance_service.dart';

typedef TaxIdentity = ({String id, String label, String componentKind});
typedef TaxBatchScope = ({
  TaxIdentity identity,
  BusinessPeriod period,
  CalendarDate day,
});

/// The preview binds the exact eligible source rows, not just their total.
final class TaxBatchPreview {
  const TaxBatchPreview._(
    this.scope,
    this.available,
    this.count,
    this.excluded,
    this.currency,
    this.generation,
    this._basis,
  );
  final TaxBatchScope scope;
  final BigInt available;
  final int count, excluded, generation;
  final CurrencyPolicy currency;
  final String _basis;
}

const _taxBatchCapacity =
    '''WITH base AS MATERIALIZED (
  SELECT * FROM ($recordedTaxSource) WHERE source_at>=CAST(?3 AS INTEGER)
    AND source_at<CAST(?4 AS INTEGER) AND source_at<=CAST(?1 AS INTEGER)
    AND rule_id=?5 AND (CASE WHEN component='admin' THEN 'admin' ELSE 'goods' END)=?6
    AND currency_code=?7 AND currency_scale=CAST(?8 AS INTEGER) AND time_zone=?9
), $recordedTaxCapacity''';

extension CollectiveRecordedTax on FinanceService {
  bool get collectiveTaxSupported =>
      access.database.schemaVersion >= businessRefinementVersion;

  Future<BigInt> recordedTaxOverpayment() => _read((db) async {
    if (!collectiveTaxSupported) return BigInt.zero;
    return (await _taxOverpaymentOn(db, access.clock.milliseconds)).total;
  });

  Future<({BigInt total, int count})> _taxOverpaymentOn(
    DatabaseExecutor db,
    int at,
  ) async {
    final row = (await db.rawQuery(
      '''WITH base AS MATERIALIZED (
      SELECT s.* FROM ($recordedTaxSource) s WHERE EXISTS(SELECT 1 FROM finance_tax_effects t
        WHERE t.sale_id=s.sale_id AND t.component=s.component)
    ), $recordedTaxCapacity SELECT ${exactSqlSum('overpaid', '-current_balance')},count(*) AS n
      FROM capacity WHERE current_balance<0''',
      [at, at],
    )).single;
    return (total: readExactSqlSum(row, 'overpaid'), count: row['n'] as int);
  }

  Future<List<TaxIdentity>> recordedTaxIdentities({(String, String)? after}) =>
      _read((db) async {
        if (!collectiveTaxSupported) return [];
        final rows = await db.rawQuery(
          '''SELECT rule_id,component_kind,max(label) AS label FROM (
      SELECT *,CASE WHEN component='admin' THEN 'admin' ELSE 'goods' END AS component_kind
      FROM ($recordedTaxSource) WHERE rule_id IS NOT NULL
    ) ${after == null ? '' : 'WHERE (rule_id,component_kind)>(?,?)'}
    GROUP BY rule_id,component_kind ORDER BY rule_id,component_kind LIMIT 40''',
          [
            if (after != null) ...[after.$1, after.$2],
          ],
        );
        return [
          for (final row in rows)
            (
              id: row['rule_id'] as String,
              label: row['label'] as String,
              componentKind: row['component_kind'] as String,
            ),
        ];
      });

  Future<TaxBatchPreview> previewTaxBatch(TaxBatchScope scope) =>
      _read((db) async {
        final context = await _taxBatchContext(db, scope);
        return _taxBatchPreviewOn(db, scope, context);
      });

  Future<
    ({
      List<Object> args,
      CurrencyPolicy currency,
      int now,
      int at,
      int start,
      int end,
      String zone,
    })
  >
  _taxBatchContext(DatabaseExecutor db, TaxBatchScope scope) async {
    if (!collectiveTaxSupported) throw _invalidTaxSettlement;
    final settings = await FinanceService._settings(db);
    final opening = await FinanceService._opening(db);
    final clock = access.clock, now = access.clock.milliseconds;
    final zone = settings['time_zone'] as String;
    final currency = CurrencyPolicy.forCode(
      settings['currency_code'] as String,
    );
    final today = clock.today(zone);
    final start = clock.dayStart(scope.period.first, zone).milliseconds;
    final end = clock
        .dayStart(scope.period.last, zone, nextDay: true)
        .milliseconds;
    final at = scope.day == today
        ? now
        : clock.dayStart(scope.day, zone, nextDay: true).milliseconds - 1;
    if (opening == null ||
        start >= end ||
        scope.day.iso.compareTo(today.iso) > 0 ||
        at < (opening['cutoff_at'] as int) ||
        scope.identity.id.isEmpty ||
        !const {'goods', 'admin'}.contains(scope.identity.componentKind)) {
      throw _invalidTaxSettlement;
    }
    return (
      args: [
        at,
        now,
        start,
        end,
        scope.identity.id,
        scope.identity.componentKind,
        currency.code,
        currency.scale,
        zone,
      ],
      currency: currency,
      now: now,
      at: at,
      start: start,
      end: end,
      zone: zone,
    );
  }

  Future<TaxBatchPreview> _taxBatchPreviewOn(
    DatabaseExecutor db,
    TaxBatchScope scope,
    ({
      List<Object> args,
      CurrencyPolicy currency,
      int now,
      int at,
      int start,
      int end,
      String zone,
    })
    context,
  ) async {
    final row = (await db.rawQuery(
      '''$_taxBatchCapacity
      SELECT ${exactSqlSum('available', 'CASE WHEN available>0 THEN available END')},
        count(CASE WHEN available>0 THEN 1 END) AS eligible,
        count(CASE WHEN available<=0 AND current_balance<>0 THEN 1 END) AS excluded,
        coalesce(json_group_array(json_array(sale_id,component,source_at,available,current_balance)), '[]') AS selection
      FROM (SELECT * FROM capacity ORDER BY source_at,sale_id COLLATE BINARY,component COLLATE BINARY)''',
      context.args,
    )).single;
    final basis = sha256
        .convert(
          utf8.encode(
            jsonEncode([
              context.zone,
              context.currency.code,
              context.currency.scale,
              context.start,
              context.end,
              row['selection'],
            ]),
          ),
        )
        .toString();
    return TaxBatchPreview._(
      scope,
      readExactSqlSum(row, 'available'),
      row['eligible'] as int,
      row['excluded'] as int,
      context.currency,
      access.database.generation,
      basis,
    );
  }

  /// One intent, one actual bank/wallet/reserve movement, and a set-based
  /// allocation in canonical source order within the same transaction lease.
  Future<void> settleTaxBatch({
    required String operation,
    required int generation,
    required FreshActionProof proof,
    required TaxBatchScope scope,
    TaxBatchPreview? preview,
    required String account,
    required Money money,
    required String reference,
    required String reason,
    String? reverses,
  }) => _write(generation, (db) async {
    final note = reason.trim(), evidence = reference.trim();
    if (operation.length != 36 ||
        money.amountMinor <= 0 ||
        money.amountMinor > 9007199254740991 ||
        note.isEmpty ||
        note.length > 300 ||
        evidence.isEmpty ||
        evidence.length > 80 ||
        (preview == null) != (reverses != null) ||
        !collectiveTaxSupported) {
      throw _invalidTaxSettlement;
    }
    final request = jsonEncode([
      scope.identity.id,
      scope.identity.componentKind,
      scope.period.first.iso,
      scope.period.last.iso,
      scope.day.iso,
      account,
      money.amountMinor,
      money.currencyCode,
      money.scale,
      evidence,
      note,
      reverses,
      preview?._basis,
    ]);
    final prior = (await db.query(
      'finance_tax_batches',
      columns: ['request'],
      where: 'id=?',
      whereArgs: [operation],
    )).singleOrNull;
    if (prior != null) {
      if (prior['request'] != request) throw _stale;
      return;
    }
    final context = await _taxBatchContext(db, scope);
    final target = (await db.query(
      'finance_accounts',
      where:
          "id=? AND archived=0 AND kind IN('bank','wallet','reserve') AND currency_code=? AND currency_scale=?",
      whereArgs: [account, context.currency.code, context.currency.scale],
    )).singleOrNull;
    if (target == null ||
        money.currencyCode != context.currency.code ||
        money.scale != context.currency.scale) {
      throw _invalidTaxSettlement;
    }
    if (reverses == null) {
      final current = await _taxBatchPreviewOn(db, scope, context);
      if (preview!.scope != scope ||
          preview.generation != generation ||
          current._basis != preview._basis) {
        throw _stale;
      }
      if (BigInt.from(money.amountMinor) > current.available) {
        throw _invalidTaxSettlement;
      }
    } else {
      final original = (await db.rawQuery(
        '''SELECT b.* FROM finance_tax_batches b
        WHERE b.id=? AND b.reverses IS NULL AND NOT EXISTS(SELECT 1 FROM finance_tax_batches r WHERE r.reverses=b.id)''',
        [reverses],
      )).singleOrNull;
      if (original == null ||
          original['account_id'] != account ||
          original['amount'] != money.amountMinor ||
          original['rule_id'] != scope.identity.id ||
          original['component_kind'] != scope.identity.componentKind ||
          original['from_at'] != context.start ||
          original['until_at'] != context.end ||
          original['time_zone'] != context.zone ||
          (original['effective_at'] as int) > context.at) {
        throw _invalidTaxSettlement;
      }
    }
    await db.insert('finance_tax_batches', {
      'id': operation,
      'rule_id': scope.identity.id,
      'component_kind': scope.identity.componentKind,
      'first_day': scope.period.first.iso,
      'last_day': scope.period.last.iso,
      'from_at': context.start,
      'until_at': context.end,
      'effective_at': context.at,
      'recorded_at': context.now,
      'time_zone': context.zone,
      'currency_code': context.currency.code,
      'currency_scale': context.currency.scale,
      'account_id': account,
      'amount': money.amountMinor,
      'reference': evidence,
      'reason': note,
      'reverses': reverses,
      'request': request,
    });
    if (reverses == null) {
      // The new header has no linked effects until the allocations are saved.
      final rows = await db.rawQuery(
        '''$_taxBatchCapacity
        SELECT sale_id,component,available FROM capacity WHERE available>0
        ORDER BY source_at,sale_id COLLATE BINARY,component COLLATE BINARY''',
        context.args,
      );
      var remaining = money.amountMinor;
      final writes = db.batch();
      for (final (position, row) in rows.indexed) {
        final capacity = row['available'] as int;
        final allocation = capacity < remaining ? capacity : remaining;
        writes.insert('finance_tax_batch_allocations', {
          'batch_id': operation,
          'position': position,
          'sale_id': row['sale_id'],
          'component': row['component'],
          'amount': allocation,
        });
        remaining -= allocation;
        if (remaining == 0) break;
      }
      if (remaining != 0) throw _invalidTaxSettlement;
      await writes.commit(noResult: true);
    } else {
      await db.rawInsert(
        '''INSERT INTO finance_tax_batch_allocations(batch_id,position,sale_id,component,amount)
        SELECT ?,position,sale_id,component,amount FROM finance_tax_batch_allocations WHERE batch_id=?''',
        [operation, reverses],
      );
    }
    await access.audit(db, 'finance_tax_batch_settled', entityId: operation);
  }, proof: proof);

  Future<List<Map<String, Object?>>> taxBatchHistory({int? after}) => _read(
    (db) async => db.rawQuery(
      '''
    SELECT b.*,a.name AS account_name,NOT EXISTS(SELECT 1 FROM finance_tax_batches r WHERE r.reverses=b.id) AS outstanding,
      (SELECT count(*) FROM finance_tax_batch_allocations c WHERE c.batch_id=b.id) AS source_count
    FROM finance_tax_batches b JOIN finance_accounts a ON a.id=b.account_id
    ${after == null ? '' : 'WHERE b.sequence<CAST(? AS INTEGER)'} ORDER BY b.sequence DESC LIMIT 30''',
      [?after],
    ),
  );

  Future<List<Map<String, Object?>>> taxBatchDetails(String id, {int? after}) =>
      _read(
        (db) async => db.rawQuery(
          '''
    SELECT c.*,e.source_at FROM finance_tax_batch_allocations c
    JOIN finance_entries e ON e.id='sale:'||c.sale_id WHERE c.batch_id=?
    ${after == null ? '' : 'AND c.position>CAST(? AS INTEGER)'} ORDER BY c.position LIMIT 30''',
          [id, ?after],
        ),
      );
}
