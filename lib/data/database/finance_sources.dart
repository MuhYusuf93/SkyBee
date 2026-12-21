import 'finance_schema.dart';

/// A source writer reaches this trigger only once its operational facts exist.
/// All projections seal inside that writer's SQLite transaction, including LAN.
class FinanceSource {
  const FinanceSource(
    this.kind,
    this.table,
    this.key,
    this.context,
    this.lines, {
    this.when = '1',
  });

  final String kind, table, key, context, when;
  final List<String> lines;

  /// Rebuild the expected source lines using the mapping epoch frozen when the
  /// entry was written. Only immutable operational snapshots are consulted.
  String get invalidEntries => invalidEntriesFor();

  String invalidEntriesFor([String scope = '1']) {
    final source = context.replaceAll('NEW.', 'n.');
    final condition = when.replaceAll('NEW.', 'n.');
    final identity = key.replaceAll('NEW.', 'n.');
    final projection = lines
        .join('\nUNION ALL\n')
        .replaceAll(
          'ORDER BY m.epoch',
          'AND m.epoch<=e.mapping_epoch ORDER BY m.epoch',
        );
    return '''
      SELECT 1 FROM finance_entries e WHERE e.kind='$kind' AND ($scope) AND NOT EXISTS(
        SELECT 1 FROM $table n WHERE ($identity)=e.source_id AND ($condition)
          AND EXISTS(
            WITH c AS ($source), expected AS ($projection),
              nonzero AS (SELECT * FROM expected WHERE minor<>0 OR residual<>0),
              posted AS (SELECT leg,account_key,minor,residual FROM finance_lines WHERE entry_id=e.id)
            SELECT 1 FROM c WHERE related IS e.related_id AND instant=e.source_at
              AND code=e.currency_code AND scale=e.currency_scale AND flags=e.coverage
              AND (zone IS NULL OR zone=e.time_zone)
              AND NOT EXISTS(SELECT * FROM nonzero EXCEPT SELECT * FROM posted)
              AND NOT EXISTS(SELECT * FROM posted EXCEPT SELECT * FROM nonzero)
          )
      ) LIMIT 1''';
  }

  String get trigger => postingTrigger();

  String postingTrigger({bool attest = false}) {
    final id = "'$kind:'||($key)";
    return '''CREATE TRIGGER finance_post_$kind AFTER INSERT ON $table
      WHEN ($when) AND EXISTS(SELECT 1 FROM finance_opening)
      BEGIN
        INSERT INTO finance_lines(entry_id,leg,account_key,account_id,minor,residual)
        SELECT $id,l.leg,l.account,
          CASE WHEN length(l.account)=36 THEN l.account END,l.minor,l.residual
        FROM (
          WITH c AS ($context)
          ${lines.join('\nUNION ALL\n')}
        ) l WHERE l.minor<>0 OR l.residual<>0;
        INSERT INTO finance_entries(id,kind,source_id,related_id,source_at,time_zone,
          currency_code,currency_scale,mapping_epoch,coverage)
        SELECT $id,'$kind',$key,c.related,c.instant,
          COALESCE(c.zone,(SELECT time_zone FROM store_settings WHERE id=1)),
          c.code,c.scale,(SELECT COALESCE(MAX(epoch),0) FROM finance_mappings),c.flags
        FROM ($context) c;
        SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM finance_entries WHERE id=$id)
          THEN RAISE(ABORT,'finance_source_missing') END;${attest ? '''
        INSERT INTO finance_source_postings(entry_id,mapping_epoch,time_zone)
          SELECT id,mapping_epoch,time_zone FROM finance_entries WHERE id=$id;''' : ''}
      END''';
  }

  // Some triggers wait for the final audit/provenance write. Check the
  // business document independently so deleting that witness cannot hide it.
  (String, String, String) get _authoritativeSource => switch (kind) {
    'sale' => ('sale_transactions', 'n.id', '1'),
    'saleReturn' => ('sale_returns', 'n.id', '1'),
    'saleReversal' => ('sale_transaction_reversals', 'n.id', '1'),
    'refund' => ('sale_return_refunds', 'n.id', '1'),
    'collection' => ('receivable_payment_links', 'n.payment_id', '1'),
    'paymentReversal' => ('payments', 'n.id', "n.kind='reversal'"),
    _ => (table, key.replaceAll('NEW.', 'n.'), when.replaceAll('NEW.', 'n.')),
  };

  String preexisting({bool migration = false}) {
    final (table, identity, eligible) = _authoritativeSource;
    final id = "'$kind:'||($identity)";
    return '''INSERT INTO finance_source_exemptions(entry_id)
    SELECT $id FROM $table n WHERE ($eligible)
      ${migration ? 'AND NOT EXISTS(SELECT 1 FROM finance_entries e WHERE e.id=$id)' : ''}''';
  }

  String get missingEntries {
    final (table, identity, eligible) = _authoritativeSource;
    final id = "'$kind:'||($identity)";
    return '''SELECT 1 FROM $table n WHERE ($eligible)
    AND NOT EXISTS(SELECT 1 FROM finance_source_exemptions x WHERE x.entry_id=$id)
    AND NOT EXISTS(SELECT 1 FROM finance_entries e WHERE e.id=$id) LIMIT 1''';
  }

  /// V73 SQL text is part of the supported archive format. Keep its trigger
  /// and validator intact and install the new projection only at V74.
  FinanceSource get corrected {
    final drawerFact = financeDrawerEvidence[kind];
    if (drawerFact == null) return this;
    return FinanceSource(
      kind,
      table,
      key,
      context.replaceFirst(
        'SELECT ',
        'SELECT (${drawerFact.$2}) AS financial_drawer, ',
      ),
      [
        for (final line in lines)
          line.replaceAll(drawerFact.$1, 'c.financial_drawer=1'),
      ],
      when: when,
    );
  }
}

/// V74 financial source assertions independent of physical denominations. In
/// supplier reversals the attested correction reverses the original source.
const financeDrawerEvidence = <String, (String, String)>{
  'sale': ('c.drawer_event IS NOT NULL', "d.source='drawer'"),
  'collection': ('c.drawer_event IS NOT NULL', "NEW.source='drawer'"),
  'paymentReversal': ('c.drawer_event IS NOT NULL', "NEW.source='drawer'"),
  'refund': ('c.event_id IS NOT NULL', "f.method='cash'"),
  'supplierPayment': ('c.tracked_cash=1', "s.source='drawer'"),
  'supplierPaymentReversal': (
    'c.tracked_cash=1',
    "EXISTS(SELECT 1 FROM supplier_payments original WHERE original.id=s.payment_id AND original.source='drawer')",
  ),
  'supplierRefund': ('c.tracked_cash=1', "s.destination='drawer'"),
  'supplierRefundReversal': (
    'c.tracked_cash=1',
    "EXISTS(SELECT 1 FROM supplier_credit_refunds original WHERE original.id=s.refund_id AND original.destination='drawer')",
  ),
};

String _line(
  String leg,
  String account,
  String value, {
  bool micros = false,
  String from = 'c',
  String where = '',
  String? accountExpression,
  String? legExpression,
}) {
  final minor = micros ? '($value)/1000000' : value;
  final residual = micros ? '($value)%1000000' : '0';
  return '''SELECT ${legExpression ?? "'$leg'"} AS leg,
    ${accountExpression ?? "'$account'"} AS account,$minor AS minor,$residual AS residual
    FROM $from $where''';
}

String _pairAccount(String method, {String? drawer}) {
  final actual = drawer == null
      ? "$method<>'cash'"
      : "(($method='cash' AND $drawer) OR ($method<>'cash'))";
  return '''COALESCE((SELECT m.account_id FROM finance_mappings m
    JOIN payment_methods p ON p.id=m.method_id
    WHERE m.method_id=$method AND ($actual)
    ORDER BY m.epoch DESC LIMIT 1),'unassigned')''';
}

String _drawerAccount(String condition) =>
    _pairAccount("'cash'", drawer: condition);

List<String> _pair(
  String debit,
  String credit,
  String amount, {
  bool micros = false,
}) => [
  _line('debit', debit, '($amount)', micros: micros),
  _line('credit', credit, '-($amount)', micros: micros),
];

String _snapshot({
  String at = 's.created_at',
  String code = 's.currency_code',
  String scale = 's.currency_scale',
  String related = 'NULL',
  String zone = 'NULL',
  String flags = '0',
}) =>
    '$at AS instant,$code AS code,$scale AS scale,$related AS related,$zone AS zone,$flags AS flags';

const _saleTaxFlags = '(s.tax_revision IS NULL)*$financeUnknownTax';
const _receiptFees =
    '''COALESCE((SELECT MAX(e.fee_status='unknown')*$financeUnknownFee
  + MAX(e.fee_status='estimated')*$financeEstimatedFee FROM payment_events e
  WHERE e.payment_id=p.id),0)''';
const _paymentLinesFrom =
    'c JOIN payment_events e ON e.payment_id=c.payment_id';

String _paymentEventLine() => _line(
  '',
  '',
  'e.amount_minor',
  from: _paymentLinesFrom,
  accountExpression: _pairAccount(
    'e.method_id',
    drawer: 'c.drawer_event IS NOT NULL',
  ),
  legExpression: "'instrument:'||e.ordinal",
);

const _saleNets = '''
  (SELECT COALESCE(SUM(i.total_rupiah),0) FROM sale_transaction_items i
    WHERE i.sale_transaction_id=s.id)
  - (SELECT COALESCE(SUM(t.included),0) FROM sale_taxes t
    WHERE t.sale_transaction_id=s.id AND t.item_id IS NOT NULL) AS goods,
  COALESCE((SELECT a.amount_minor-a.rounding_minor FROM administration_charges a
    WHERE a.sale_transaction_id=s.id),0)
  - COALESCE((SELECT t.included FROM sale_taxes t
    WHERE t.sale_transaction_id=s.id AND t.component='admin'),0) AS admin,
  (SELECT COALESCE(SUM(t.included+t.added),0) FROM sale_taxes t
    WHERE t.sale_transaction_id=s.id) AS tax,
  (SELECT COALESCE(SUM(CASE WHEN i.stock_tracking_snapshot<>0 THEN i.cost_micros ELSE 0 END),0)
    FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id) AS tracked_cost
''';

List<String> _saleValues(int direction) => [
  _line('goods', 'goods', '${-direction}*c.goods'),
  _line('admin', 'admin', '${-direction}*c.admin'),
  _line('tax', 'tax', '${-direction}*c.tax'),
  _line('inventory', 'inventory', '${-direction}*c.tracked_cost', micros: true),
  _line(
    'cost_basis',
    'costBasis',
    '${-direction}*(c.cost_micros-c.tracked_cost)',
    micros: true,
  ),
  // Separate the paired amounts so a fractional carry cannot unbalance a leg.
  _line('cogs_tracked', 'cogs', '$direction*c.tracked_cost', micros: true),
  _line(
    'cogs_reference',
    'cogs',
    '$direction*(c.cost_micros-c.tracked_cost)',
    micros: true,
  ),
];

FinanceSource _supplier(
  String kind,
  String table,
  List<String> lines, {
  String join = '',
  String related = 'NULL',
  String code = 's.currency_code',
  String scale = 's.currency_scale',
  String columns = 's.amount_minor AS amount',
}) => FinanceSource(
  kind,
  table,
  'NEW.id',
  '''SELECT $columns,${_snapshot(related: related, code: code, scale: scale)}
     FROM $table s $join WHERE s.id=NEW.id''',
  lines,
);

List<String> _supplierFunds(String obligation, {required bool incoming}) => [
  _line('obligation', obligation, incoming ? '-c.amount' : 'c.amount'),
  _line(
    'funds',
    '',
    incoming ? 'c.amount' : '-c.amount',
    accountExpression: _drawerAccount('c.tracked_cash=1'),
  ),
];

/// The source table, event discriminator and line mapping are shared by the
/// migration and archive validator. Operational tables still own all amounts.
final financeSources = [
  FinanceSource(
    'sale',
    'audit_log',
    'NEW.entity_id',
    '''SELECT s.id,s.total_rupiah,s.cost_micros,
      p.id AS payment_id,COALESCE(p.amount_rupiah,0) AS paid, d.event_id AS drawer_event,
      $_saleNets,${_snapshot(related: 'p.id', flags: '((s.cost_complete=0)*$financeUnknownCost)|$_saleTaxFlags|$_receiptFees')}
      FROM sale_transactions s LEFT JOIN checkout_payment_links l ON l.sale_transaction_id=s.id
      LEFT JOIN payments p ON p.id=l.payment_id LEFT JOIN payment_cash_sources d ON d.payment_id=p.id
      WHERE s.id=NEW.entity_id''',
    [
      ..._saleValues(1),
      _line('debt', 'receivable', 'c.total_rupiah-c.paid'),
      _paymentEventLine(),
    ],
    when: "NEW.action='checkout_completed'",
  ),
  FinanceSource(
    'collection',
    'payment_cash_sources',
    'NEW.payment_id',
    '''SELECT p.id AS payment_id,p.amount_rupiah AS paid,NEW.event_id AS drawer_event,
      ${_snapshot(code: 'p.currency_code', scale: 'p.currency_scale', at: 'p.created_at', flags: _receiptFees)}
      FROM payments p WHERE p.id=NEW.payment_id''',
    [_line('debt', 'receivable', '-c.paid'), _paymentEventLine()],
    when:
        '''EXISTS(SELECT 1 FROM receivable_payment_links WHERE payment_id=NEW.payment_id)''',
  ),
  FinanceSource(
    'paymentReversal',
    'payment_cash_sources',
    'NEW.payment_id',
    '''SELECT p.amount_rupiah AS amount,NEW.event_id AS drawer_event,
      ${_snapshot(code: 'p.currency_code', scale: 'p.currency_scale', at: 'p.created_at', related: 'p.reverses_payment_id')}
      FROM payments p WHERE p.id=NEW.payment_id''',
    [
      _line('debt', 'receivable', 'c.amount'),
      _line(
        'funds',
        '',
        '-c.amount',
        accountExpression: _drawerAccount('c.drawer_event IS NOT NULL'),
      ),
    ],
    when:
        "EXISTS(SELECT 1 FROM payments WHERE id=NEW.payment_id AND kind='reversal')",
  ),
  FinanceSource(
    'saleReversal',
    'audit_log',
    'NEW.entity_id',
    '''SELECT s.total_rupiah,s.cost_micros,$_saleNets,
      ${_snapshot(at: 'r.created_at', related: 's.id', flags: '((s.cost_complete=0)*$financeUnknownCost)|$_saleTaxFlags')}
      FROM sale_transaction_reversals r JOIN sale_transactions s ON s.id=r.sale_transaction_id
      WHERE r.id=NEW.entity_id''',
    [..._saleValues(-1), _line('debt', 'receivable', '-c.total_rupiah')],
    when: "NEW.action='sale_cancelled'",
  ),
  FinanceSource(
    'saleReturn',
    'audit_log',
    'NEW.entity_id',
    '''SELECT r.net_minor,r.debt_reduction_minor,r.refund_due_minor,r.cost_micros,r.write_down_micros,
      COALESCE((SELECT a.amount_minor FROM administration_returns a WHERE a.sale_return_id=r.id),0)
      - COALESCE((SELECT t.included FROM return_taxes t WHERE t.sale_return_id=r.id AND t.component='admin'),0) AS admin,
      (SELECT COALESCE(SUM(t.included+t.added),0) FROM return_taxes t WHERE t.sale_return_id=r.id) AS tax,
      (SELECT COALESCE(SUM(i.cost_micros),0) FROM sale_return_items i
        JOIN sale_transaction_items origin ON origin.id=i.sale_transaction_item_id
        WHERE i.sale_return_id=r.id AND i.condition='good' AND origin.stock_tracking_snapshot<>0) AS tracked_cost,
      ${_snapshot(at: 'r.created_at', related: 's.id', flags: '((r.cost_complete=0)*$financeUnknownCost)|$_saleTaxFlags')}
      FROM sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id WHERE r.id=NEW.entity_id''',
    [
      _line('goods', 'goods', 'c.net_minor-c.admin-c.tax'),
      _line('admin', 'admin', 'c.admin'),
      _line('tax', 'tax', 'c.tax'),
      _line('debt', 'receivable', '-c.debt_reduction_minor'),
      _line('refund_due', 'refundPayable', '-c.refund_due_minor'),
      _line('inventory', 'inventory', 'c.tracked_cost', micros: true),
      _line('loss', 'stockAdjustment', 'c.write_down_micros', micros: true),
      _line(
        'reference',
        'costBasis',
        'c.cost_micros-c.tracked_cost-c.write_down_micros',
        micros: true,
      ),
      _line('cogs_tracked', 'cogs', '-c.tracked_cost', micros: true),
      _line('cogs_loss', 'cogs', '-c.write_down_micros', micros: true),
      _line(
        'cogs_reference',
        'cogs',
        '-(c.cost_micros-c.tracked_cost-c.write_down_micros)',
        micros: true,
      ),
    ],
    when: "NEW.action='sale_return_posted'",
  ),
  FinanceSource(
    'refund',
    'audit_log',
    'NEW.entity_id',
    '''SELECT f.amount_minor AS amount,f.event_id,
      CASE WHEN i.historical=1 OR i.method_kind IN ('qris','debitCard','creditCard')
        THEN NULL ELSE i.method_id END AS method_id,
      ${_snapshot(at: 'f.created_at', related: 'r.id', flags: "(f.method<>'cash')*$financeUnknownFee")}
      FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
      JOIN sale_transactions s ON s.id=r.sale_transaction_id
      JOIN refund_instruments i ON i.refund_id=f.id WHERE f.id=NEW.entity_id''',
    [
      _line('refund_due', 'refundPayable', 'c.amount'),
      _line(
        'funds',
        '',
        '-c.amount',
        accountExpression: _pairAccount(
          'c.method_id',
          drawer: 'c.event_id IS NOT NULL',
        ),
      ),
    ],
    when: "NEW.action='sale_refund_settled'",
  ),
  FinanceSource(
    'refundFee',
    'refund_fee_observations',
    'NEW.audit_id',
    '''SELECT COALESCE(NEW.amount_minor,0)-COALESCE((
        SELECT prior.amount_minor FROM refund_fee_observations prior
        WHERE prior.refund_id=NEW.refund_id AND prior.revision=NEW.revision-1),0) AS delta,
      ${_snapshot(at: 'a.created_at', related: 'NEW.refund_id', flags: '(NEW.amount_minor IS NULL)*$financeUnknownFee')}
      FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
      JOIN sale_transactions s ON s.id=r.sale_transaction_id
      JOIN audit_log a ON a.id=NEW.audit_id WHERE f.id=NEW.refund_id''',
    _pair('providerCost', 'providerClearing', 'c.delta'),
  ),
  FinanceSource(
    'stock',
    'stock_history',
    'NEW.id',
    '''SELECT s.value_delta_micros AS value,
      CASE WHEN s.stock_receipt_id IS NOT NULL THEN 'inventoryFunding'
        ELSE 'stockAdjustment' END AS counterpart,
      ${_snapshot(related: 'COALESCE(s.reverses_history_id,s.stock_receipt_id,s.inventory_operation_id)', flags: '(s.cost_complete=0)*$financeUnknownCost')}
      FROM stock_history s WHERE s.id=NEW.id''',
    [
      _line('value', 'inventory', 'c.value', micros: true),
      _line(
        'counterpart',
        '',
        '-c.value',
        micros: true,
        accountExpression: 'c.counterpart',
      ),
    ],
    when: '''NEW.sale_transaction_id IS NULL AND NEW.sale_return_item_id IS NULL
       AND NEW.sale_transaction_reversal_id IS NULL''',
  ),
  _supplier(
    'supplierInvoice',
    'supplier_invoices',
    _pair('inventoryFunding', 'supplierPayable', 'c.amount'),
    related: 's.receipt_id',
    columns: 's.total_minor AS amount',
  ),
  _supplier(
    'supplierVoid',
    'supplier_invoice_voids',
    _pair('supplierPayable', 'inventoryFunding', 'c.amount'),
    related: 's.invoice_id',
    columns: 'i.total_minor AS amount',
    code: 'i.currency_code',
    scale: 'i.currency_scale',
    join: 'JOIN supplier_invoices i ON i.id=s.invoice_id',
  ),
  _supplier(
    'supplierPayment',
    'supplier_payments',
    _supplierFunds('supplierPayable', incoming: false),
    related: 's.invoice_id',
    columns: 's.amount_minor AS amount,s.tracked_cash',
  ),
  _supplier(
    'supplierPaymentReversal',
    'supplier_payment_reversals',
    _supplierFunds('supplierPayable', incoming: true),
    related: 's.payment_id',
    columns: 's.amount_minor AS amount,s.tracked_cash',
  ),
  _supplier(
    'supplierCredit',
    'supplier_credits',
    _pair('supplierCredit', 'inventoryFunding', 'c.amount'),
    related: 's.return_id',
  ),
  _supplier(
    'supplierCreditReversal',
    'supplier_credit_reversals',
    _pair('inventoryFunding', 'supplierCredit', 'c.amount'),
    related: 's.credit_id',
    columns: 'i.amount_minor AS amount',
    code: 'i.currency_code',
    scale: 'i.currency_scale',
    join: 'JOIN supplier_credits i ON i.id=s.credit_id',
  ),
  _supplier(
    'supplierAllocation',
    'supplier_credit_allocations',
    _pair('supplierPayable', 'supplierCredit', 'c.amount'),
    related: 's.credit_id',
  ),
  _supplier(
    'supplierAllocationReversal',
    'supplier_credit_allocation_reversals',
    _pair('supplierCredit', 'supplierPayable', 'c.amount'),
    related: 's.allocation_id',
  ),
  _supplier(
    'supplierRefund',
    'supplier_credit_refunds',
    _supplierFunds('supplierCredit', incoming: true),
    related: 's.credit_id',
    columns: 's.amount_minor AS amount,s.tracked_cash',
  ),
  _supplier(
    'supplierRefundReversal',
    'supplier_credit_refund_reversals',
    _supplierFunds('supplierCredit', incoming: false),
    related: 's.refund_id',
    columns: 's.amount_minor AS amount,s.tracked_cash',
  ),
  FinanceSource(
    'drawer',
    'cash_drawer_events',
    'NEW.id',
    '''SELECT s.cash_in_minor-s.cash_out_minor AS delta,
      ${_snapshot(code: 'd.currency_code', scale: 'd.currency_scale', zone: 'd.time_zone', related: 's.session_id', flags: "(s.kind='reconcile' AND s.difference_minor IS NULL)*$financeUnknownDrawer")}
      FROM cash_drawer_events s JOIN cash_drawer_sessions d ON d.id=s.session_id WHERE s.id=NEW.id''',
    [
      _line('funds', '', 'c.delta', accountExpression: _drawerAccount('1')),
      _line('counterpart', 'drawerCounterpart', '-c.delta'),
    ],
    when:
        "NEW.source_kind IN ('journal_in','journal_out','handover','journal_reversal','reconcile')",
  ),
];
