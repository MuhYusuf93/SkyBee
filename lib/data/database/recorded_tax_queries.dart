/// The live and restore readers use the same canonical tax changes. Reductions
/// can make a source overpaid. Only a positive settlement consumes capacity.
const recordedTaxSource =
    '''SELECT a.sale_transaction_id AS sale_id,a.component,e.source_at,
  e.time_zone,e.currency_code,e.currency_scale,a.included+a.added AS recognized,
  json_extract(a.snapshot,'\$.rule.id') AS rule_id,
  coalesce(json_extract(a.snapshot,'\$.rule.label'),a.component) AS label
  FROM sale_taxes a JOIN finance_entries e ON e.id='sale:'||a.sale_transaction_id
  WHERE a.included+a.added>0''';

/// Expects a materialized CTE named base with the selected source rows. Changes
/// at the same instant are one accounting boundary, including source reductions.
const recordedTaxEvents = '''
  SELECT b.sale_id,b.component,e.source_at AS at,-(r.included+r.added) AS delta,
    -(r.included+r.added) AS legacy_delta,0 AS positive
  FROM base b JOIN return_taxes r ON r.sale_transaction_id=b.sale_id AND r.component=b.component
  JOIN finance_entries e ON e.id='saleReturn:'||r.sale_return_id
  UNION ALL
  SELECT b.sale_id,b.component,e.source_at,-b.recognized,-b.recognized,0
  FROM base b JOIN sale_transaction_reversals x ON x.sale_transaction_id=b.sale_id
  JOIN finance_entries e ON e.id='saleReversal:'||x.id
  UNION ALL
  SELECT b.sale_id,b.component,t.effective_at,
    CASE WHEN t.reverses IS NULL THEN -t.amount ELSE t.amount END,
    CASE WHEN t.legacy=0 THEN 0 WHEN t.reverses IS NULL THEN -t.amount ELSE t.amount END,
    t.reverses IS NULL
  FROM base b JOIN finance_tax_effects t ON t.sale_id=b.sale_id AND t.component=b.component''';

/// Derives balances and the V83-only comparison at canonical effective
/// boundaries. A later customer return alone never invalidates a payment.
const recordedTaxRunning = '''
  boundary AS (
    SELECT sale_id,component,at,sum(delta) AS delta,sum(legacy_delta) AS legacy_delta,
      max(positive) AS positive FROM events GROUP BY sale_id,component,at
  ), running AS (
    SELECT boundary.*,sum(delta) OVER timeline AS change,
      sum(legacy_delta) OVER timeline AS legacy_change
    FROM boundary WINDOW timeline AS (PARTITION BY sale_id,component ORDER BY at
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
  )''';

/// Available on the requested date, capped by every subsequent payment
/// boundary. A future reduction without a payment can be a real overpayment.
const recordedTaxCapacity =
    '''
  events AS ($recordedTaxEvents), $recordedTaxRunning,
  limits AS (
    SELECT sale_id,component,
      sum(CASE WHEN at<=CAST(?1 AS INTEGER) THEN delta ELSE 0 END) AS at_change,
      sum(CASE WHEN at<=CAST(?2 AS INTEGER) THEN delta ELSE 0 END) AS present_change,
      min(CASE WHEN at>CAST(?1 AS INTEGER) AND positive=1 THEN change END) AS next_change
    FROM running GROUP BY sale_id,component
  ), capacity AS (
    SELECT b.*,b.recognized+min(coalesce(l.at_change,0),
      coalesce(l.next_change,l.at_change,0)) AS available,
      b.recognized+coalesce(l.present_change,0) AS current_balance
    FROM base b LEFT JOIN limits l USING(sale_id,component)
  )''';
