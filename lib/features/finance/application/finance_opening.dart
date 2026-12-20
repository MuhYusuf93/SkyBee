part of 'finance_service.dart';

final class FinanceOpeningPreview {
  const FinanceOpeningPreview._(
    this.operation,
    this.generation,
    this.at,
    this.currency,
    this.zone,
    this.accounts,
    this.positions,
  );
  final String operation, zone;
  final int generation, at;
  final CurrencyPolicy currency;
  final List<Map<String, Object?>> accounts;
  final List<FinancePosition> positions;
}

extension FinanceActivation on FinanceService {
  /// The preview is an as-of-now snapshot. Confirmation recomputes and checks
  /// all positions and account revisions under the same writer lease that
  /// prevents a sale or stock receipt from crossing the cutover mid-commit.
  Future<FinanceOpeningPreview> previewOpening() => _read((db) async {
    if (await FinanceService._opening(db) != null) throw _stale;
    final settings = await FinanceService._settings(db);
    return FinanceOpeningPreview._(
      FinanceService._ids.next().value,
      access.database.generation,
      access.clock.milliseconds,
      CurrencyPolicy.forCode(settings['currency_code'] as String),
      settings['time_zone'] as String,
      await _openingAccounts(db),
      await _positions(db),
    );
  });

  Future<int> activate(
    FinanceOpeningPreview preview,
    Map<String, int?> amounts, {
    required FreshActionProof proof,
  }) => _write(preview.generation, (db) async {
    final existing = await FinanceService._opening(db);
    if (existing != null) {
      if (existing['operation_id'] != preview.operation) throw _stale;
      final previous = await db.rawQuery(
        '''SELECT account_key,minor FROM finance_lines
        WHERE leg='position' AND entry_id='opening:'||account_key AND account_id IS NOT NULL''',
      );
      final known = {
        for (final row in previous) row['account_key']: row['minor'],
      };
      _verifyInputs(preview, amounts);
      if (amounts.entries.any((entry) => known[entry.key] != entry.value)) {
        throw _stale;
      }
      return existing['cutoff_at'] as int;
    }
    _verifyInputs(preview, amounts);
    final settings = await FinanceService._settings(db);
    final accounts = await _openingAccounts(db);
    final positions = await _positions(db);
    if (settings['currency_code'] != preview.currency.code ||
        settings['time_zone'] != preview.zone ||
        preview.accounts.length != accounts.length ||
        preview.positions.length != positions.length) {
      throw _stale;
    }
    for (final (i, account) in accounts.indexed) {
      if (account['id'] != preview.accounts[i]['id'] ||
          account['revision'] != preview.accounts[i]['revision']) {
        throw _stale;
      }
    }
    for (final (i, position) in positions.indexed) {
      if (position != preview.positions[i]) throw _stale;
    }
    final cutoff = access.clock.milliseconds;
    if (cutoff < preview.at) throw _stale;
    await db.insert('finance_opening', {
      'id': 1,
      'operation_id': preview.operation,
      'cutoff_at': cutoff,
      'time_zone': preview.zone,
      'currency_code': preview.currency.code,
      'currency_scale': preview.currency.scale,
    });
    final batch = db.batch();
    final epoch = (await db.rawQuery(
      'SELECT COALESCE(MAX(epoch),0) AS epoch FROM finance_mappings',
    )).single['epoch'];
    void line(
      String id,
      String leg,
      String key,
      BigInt value, {
      bool fund = false,
    }) {
      batch.insert('finance_lines', {
        'entry_id': id,
        'leg': leg,
        'account_key': key,
        'account_id': fund ? key : null,
        'minor': (value ~/ _unit).toInt(),
        'residual': (value.remainder(_unit)).toInt(),
      });
    }

    void opening(String key, BigInt? value, int flags, {bool fund = false}) {
      final max = BigInt.from(Money.maxAmountMinor) * _unit;
      var index = 0;
      var remaining = value;
      do {
        final source = index == 0 ? key : '$key/$index';
        final id = 'opening:$source';
        if (remaining != null) {
          final chunk = remaining > max
              ? max
              : remaining < -max
              ? -max
              : remaining;
          line(id, 'position', key, chunk, fund: fund);
          line(id, 'offset', 'openingOffset', -chunk);
          remaining -= chunk;
        }
        batch.insert('finance_entries', {
          'id': id,
          'kind': 'opening',
          'source_id': source,
          'related_id': preview.operation,
          'source_at': cutoff,
          'time_zone': preview.zone,
          'currency_code': preview.currency.code,
          'currency_scale': preview.currency.scale,
          'coverage': flags,
          'mapping_epoch': epoch,
        });
        index++;
      } while (remaining != null && remaining != BigInt.zero);
    }

    for (final position in positions) {
      opening(position.key, position.value, position.coverage);
    }
    for (final item in amounts.entries) {
      final value = item.value;
      opening(
        item.key,
        value == null ? null : BigInt.from(value) * _unit,
        value == null ? financeUnknownOpening : 0,
        fund: true,
      );
    }
    await batch.apply(noResult: true);
    await access.audit(
      db,
      'finance_opening_confirmed',
      entityId: preview.operation,
    );
    return cutoff;
  }, proof: proof);

  static void _verifyInputs(
    FinanceOpeningPreview preview,
    Map<String, int?> amounts,
  ) {
    if (amounts.length != preview.accounts.length ||
        preview.accounts.any((row) => !amounts.containsKey(row['id'])) ||
        amounts.values.any(
          (value) =>
              value != null && (value < 0 || value > Money.maxAmountMinor),
        )) {
      throw _invalid;
    }
  }

  static Future<List<Map<String, Object?>>> _openingAccounts(
    DatabaseExecutor db,
  ) => db.query(
    'finance_accounts',
    columns: ['id', 'name', 'kind', 'revision'],
    where: 'archived=0',
    orderBy: 'normalized_name,id',
  );

  static Future<List<FinancePosition>> _positions(DatabaseExecutor db) async {
    final data = await db.rawQuery('''
      WITH debt AS (${CashierStore.debtSqlFor(73)}),
      invoice AS (
        SELECT i.total_minor
          - COALESCE((SELECT SUM(p.amount_minor) FROM supplier_payments p WHERE p.invoice_id=i.id
            AND NOT EXISTS(SELECT 1 FROM supplier_payment_reversals v WHERE v.payment_id=p.id)),0)
          - COALESCE((SELECT SUM(a.amount_minor) FROM supplier_credit_allocations a WHERE a.invoice_id=i.id
            AND NOT EXISTS(SELECT 1 FROM supplier_credit_allocation_reversals v WHERE v.allocation_id=a.id)
            AND NOT EXISTS(SELECT 1 FROM supplier_credit_reversals v WHERE v.credit_id=a.credit_id)),0) AS balance
        FROM supplier_invoices i WHERE i.status='posted'
      ),
      positions(account_key,minor,residual,flags) AS (
        SELECT 'receivable',outstanding,0,0 FROM debt WHERE outstanding<>0
        UNION ALL SELECT 'supplierPayable',-balance,0,0 FROM invoice WHERE balance<>0
        UNION ALL SELECT 'refundPayable',-r.refund_due_minor,0,0 FROM sale_returns r
          WHERE r.refund_due_minor>0 AND NOT EXISTS(SELECT 1 FROM sale_return_refunds f WHERE f.sale_return_id=r.id)
        UNION ALL SELECT 'inventory',inventory_value_micros/1000000,inventory_value_micros%1000000,
          (cost_complete=0)*$financeUnknownCost FROM products WHERE stock_tracking_enabled<>0 AND stock_quantity>0
        UNION ALL SELECT 'supplierCredit',COALESCE((SELECT e.available_after FROM supplier_credit_events e
          WHERE e.credit_id=c.id ORDER BY sequence DESC LIMIT 1),c.amount_minor),0,0 FROM supplier_credits c
        UNION ALL SELECT 'tax',-t.included-t.added,0,0 FROM sale_taxes t
          WHERE NOT EXISTS(SELECT 1 FROM sale_transaction_reversals r WHERE r.sale_transaction_id=t.sale_transaction_id)
        UNION ALL SELECT 'tax',t.included+t.added,0,0 FROM return_taxes t
        UNION ALL SELECT 'providerClearing',-COALESCE(f.amount_minor,0),0,
          (f.amount_minor IS NULL)*$financeUnknownFee FROM refund_fee_observations f
          WHERE f.revision=(SELECT MAX(old.revision) FROM refund_fee_observations old WHERE old.refund_id=f.refund_id)
      )
      SELECT account_key,SUM(minor/1000000) AS blocks,SUM(minor%1000000) AS minor,
        SUM(residual) AS residual,MAX(flags) AS flags FROM positions GROUP BY account_key
      ''');
    final byRole = {for (final row in data) row['account_key']: row};
    final unknownTax = (await db.rawQuery(
      'SELECT 1 FROM sale_transactions WHERE tax_revision IS NULL LIMIT 1',
    )).isNotEmpty;
    return [
      for (final role in [
        'receivable',
        'supplierPayable',
        'refundPayable',
        'inventory',
        'supplierCredit',
        'tax',
        'providerClearing',
      ])
        (
          key: role,
          value: byRole[role] == null
              ? BigInt.zero
              : BigInt.from(byRole[role]!['blocks'] as int) * _unit * _unit +
                    _micros(byRole[role]!),
          coverage:
              (byRole[role]?['flags'] as int? ?? 0) |
              (role == 'tax' && unknownTax ? financeUnknownTax : 0),
        ),
    ];
  }
}
