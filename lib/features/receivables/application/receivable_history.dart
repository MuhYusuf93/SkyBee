part of 'receivables_service.dart';

enum ReceivableEventKind {
  credit,
  repayment,
  repaymentReversal,
  saleReturn,
  saleReversal,
}

typedef ReceivableEvent = ({
  EntityId id,
  EntityId? saleId,
  int at,
  ReceivableEventKind kind,
  int delta,
  int balance,
});

final class ReceivableHistoryCursor {
  const ReceivableHistoryCursor._(
    this.customer,
    this.generation,
    this.revision,
    this.last,
    this.sequence,
  );
  final EntityId customer;
  final int generation, revision;
  final ReceivableEvent last;
  final int sequence;
}

typedef ReceivableHistory = ({
  Money outstanding,
  int credit,
  int repayments,
  int paymentCorrections,
  int returns,
  int saleReversals,
  String zone,
  Page<ReceivableEvent, ReceivableHistoryCursor> events,
});

extension ReceivableHistoryRead on ReceivablesService {
  /// Reconstructs running debt from recorded amounts and allocations. The
  /// window runs over the customer's full ledger before applying the cursor.
  /// Audit insertion order breaks millisecond ties. Older facts without audit
  /// entries use a stable fallback, with credit preceding debt reductions.
  Future<ReceivableHistory> history(
    EntityId customer, {
    ReceivableHistoryCursor? after,
    int pageSize = 50,
  }) => store.read(database, (db) async {
    validatePageSize(pageSize);
    final generation = database.generation, revision = database.revision;
    if (after != null &&
        (after.customer != customer ||
            after.generation != generation ||
            after.revision != revision)) {
      throw const AppError('m3DraftChanged');
    }
    final settings = await store.settings(db);
    final money = store.policy(settings);
    final sql =
        '''WITH customer_sales AS (
      SELECT id,checkout_key,total_rupiah,created_at FROM sale_transactions WHERE customer_id=?
    ), allocations AS (
      SELECT s.id AS sale_id,p.id,p.created_at,p.kind,a.amount_rupiah,
        COALESCE(original.operation_key,p.operation_key)='checkout:'||s.checkout_key AS checkout
      FROM customer_sales s JOIN payment_allocations a ON a.sale_transaction_id=s.id
      JOIN payments p ON p.id=a.payment_id
      LEFT JOIN payments original ON original.id=p.reverses_payment_id
    ), original_debt AS (
      SELECT s.id,s.created_at,s.total_rupiah-COALESCE(SUM(a.amount_rupiah),0) AS delta
      FROM customer_sales s LEFT JOIN allocations a
        ON a.sale_id=s.id AND a.checkout AND a.kind='receipt'
      GROUP BY s.id
    ), events_by_sale AS (
      SELECT id AS sale_id,id,created_at,0 AS kind,delta FROM original_debt WHERE delta>0
      UNION ALL SELECT sale_id,id,created_at,CASE WHEN kind='receipt' THEN 1 ELSE 2 END,
        CASE WHEN kind='receipt' THEN -amount_rupiah ELSE amount_rupiah END
        FROM allocations WHERE NOT checkout
      ${database.schemaVersion < 41 ? '' : '''UNION ALL
        SELECT r.sale_transaction_id,r.id,r.created_at,3,-r.debt_reduction_minor
        FROM sale_returns r JOIN customer_sales s ON s.id=r.sale_transaction_id
        WHERE r.debt_reduction_minor>0'''}
    ), effective AS (
      SELECT e.* FROM events_by_sale e WHERE NOT EXISTS (
        SELECT 1 FROM sale_transaction_reversals v
        WHERE v.sale_transaction_id=e.sale_id AND v.created_at<e.created_at)
      UNION ALL
      SELECT v.sale_transaction_id,v.id,v.created_at,4,-SUM(e.delta)
      FROM sale_transaction_reversals v JOIN events_by_sale e ON e.sale_id=v.sale_transaction_id
        AND e.created_at<=v.created_at GROUP BY v.id HAVING SUM(e.delta)<>0
    ), events AS (
      SELECT id,created_at,kind,CASE WHEN kind IN (1,2) THEN NULL ELSE MIN(sale_id) END AS sale_id,
        SUM(delta) AS delta FROM effective GROUP BY id,created_at,kind
    ), sequenced AS (
      SELECT e.*,COALESCE((SELECT MIN(a.rowid) FROM audit_log a
        WHERE a.entity_id=e.id AND a.action=CASE e.kind
          WHEN 0 THEN 'checkout_completed'
          WHEN 1 THEN 'receivable_payment'
          WHEN 2 THEN 'payment_cancelled'
          WHEN 3 THEN 'sale_return_posted'
          WHEN 4 THEN 'sale_cancelled' END),0) AS sequence
      FROM events e
    ), timeline AS (
      SELECT *,SUM(delta) OVER (ORDER BY created_at,sequence,kind,id COLLATE BINARY) AS balance
      FROM sequenced
    )''';
    final args = [customer.value];
    final totals = (await db.rawQuery('''$sql SELECT
      COALESCE(SUM(CASE WHEN kind=0 THEN delta END),0) AS credit,
      COALESCE(SUM(CASE WHEN kind=1 THEN -delta END),0) AS repayments,
      COALESCE(SUM(CASE WHEN kind=2 THEN delta END),0) AS payment_corrections,
      COALESCE(SUM(CASE WHEN kind=3 THEN -delta END),0) AS returns,
      COALESCE(SUM(CASE WHEN kind=4 THEN -delta END),0) AS sale_reversals
      FROM events''', args)).single;
    final due =
        (await db.rawQuery(
              '''$_debts SELECT COALESCE(SUM(outstanding),0) AS balance
      FROM debts WHERE customer_id=?''',
              args,
            )).single['balance']
            as int;
    final rows = await db.rawQuery(
      '''$sql SELECT * FROM timeline
      ${after == null ? '' : 'WHERE (created_at,sequence,kind,id COLLATE BINARY)<(?,?,?,?)'}
      ORDER BY created_at DESC,sequence DESC,kind DESC,id COLLATE BINARY DESC LIMIT ?''',
      [
        ...args,
        if (after != null) ...[
          after.last.at,
          after.sequence,
          after.last.kind.index,
          after.last.id.value,
        ],
        pageSize + 1,
      ],
    );
    final events = [
      for (final row in rows.take(pageSize))
        (
          id: EntityId(row['id'] as String),
          saleId: row['sale_id'] == null
              ? null
              : EntityId(row['sale_id'] as String),
          at: row['created_at'] as int,
          kind: ReceivableEventKind.values[row['kind'] as int],
          delta: row['delta'] as int,
          balance: row['balance'] as int,
        ),
    ];
    return (
      outstanding: Money.fromStoredMinor(due, money.code, money.scale),
      credit: totals['credit'] as int,
      repayments: totals['repayments'] as int,
      paymentCorrections: totals['payment_corrections'] as int,
      returns: totals['returns'] as int,
      saleReversals: totals['sale_reversals'] as int,
      zone: settings['time_zone'] as String,
      events: Page(
        items: events,
        nextCursor: rows.length > pageSize
            ? ReceivableHistoryCursor._(
                customer,
                generation,
                revision,
                events.last,
                rows[pageSize - 1]['sequence'] as int,
              )
            : null,
      ),
    );
  });
}
