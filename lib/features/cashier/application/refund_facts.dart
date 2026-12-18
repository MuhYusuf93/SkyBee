/// The refund source link is provenance in V71. Archived payouts and the
/// original V70 declarations still use the existing per-event capacity.
abstract final class RefundFacts {
  static const sourceBound = """
    (d.refund_id IS NULL OR d.historical=1)
  """;

  static const feeAction = 'sale_refund_fee_observed';

  /// Existing explicit V70 declarations were recorded as the actual payout.
  /// A V71 row with a null method explicitly represents an unknown payout.
  static String methodId(bool modern) {
    const legacy = "COALESCE(e.method_id,NULLIF(f.method,'external'))";
    return modern
        ? "CASE WHEN d.refund_id IS NULL THEN $legacy ELSE d.method_id END"
        : legacy;
  }

  static String methodName(bool modern) {
    const legacy = """COALESCE(e.method_name,CASE f.method
      WHEN 'cash' THEN 'Tunai' WHEN 'transfer' THEN 'Transfer' WHEN 'qris' THEN 'QRIS' END)""";
    return modern
        ? "CASE WHEN d.refund_id IS NULL THEN $legacy ELSE d.method_name END"
        : legacy;
  }

  static final invalidV71 = [
    """SELECT 1 FROM refund_instruments d JOIN sale_return_refunds f ON f.id=d.refund_id
      LEFT JOIN payment_methods m ON m.id=d.method_id
      LEFT JOIN payment_refund_sources x ON x.refund_id=f.id
      LEFT JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
      WHERE d.historical NOT IN (0,1) OR
      (d.method_id IS NULL AND (f.method<>'external' OR d.method_kind IS NOT NULL OR
        d.method_name IS NOT NULL OR d.method_revision IS NOT NULL OR d.historical<>0)) OR
      (d.method_id IS NOT NULL AND (
        d.method_kind IS NOT m.kind OR typeof(d.method_name)<>'text' OR length(trim(d.method_name)) NOT BETWEEN 1 AND 64 OR
        (f.method<>'external' AND f.method IS NOT d.method_id) OR
        (f.method='external' AND d.method_kind='cash') OR
        (d.method_revision IS NOT NULL AND (typeof(d.method_revision)<>'integer' OR d.method_revision NOT BETWEEN 0 AND m.revision)) OR
        (d.historical=0 AND d.method_revision IS NULL) OR
        (d.historical=1 AND (d.method_kind='cash' OR d.method_id IS NOT e.method_id OR
          d.method_name IS NOT e.method_name OR d.method_revision IS NOT e.method_revision))
      )) LIMIT 1""",
    """SELECT 1 FROM refund_fee_observations v LEFT JOIN audit_log a ON a.id=v.audit_id
      LEFT JOIN refund_fee_observations prior ON prior.refund_id=v.refund_id AND prior.revision=v.revision-1
      WHERE typeof(v.revision)<>'integer' OR v.revision<1 OR (v.revision>1 AND prior.audit_id IS NULL)
        OR (v.amount_minor IS NOT NULL AND (typeof(v.amount_minor)<>'integer' OR v.amount_minor NOT BETWEEN 0 AND 9000000000000))
        OR typeof(v.reason)<>'text' OR length(trim(v.reason)) NOT BETWEEN 1 AND 500
        OR a.action IS NOT '$feeAction' OR a.actor_role IS NOT 'owner' OR a.entity_id IS NOT v.refund_id
      LIMIT 1""",
  ];

  static Iterable<String> invalidSources(bool modern) sync* {
    final join = modern
        ? 'LEFT JOIN refund_instruments d ON d.refund_id=x.refund_id'
        : '';
    final bound = modern ? sourceBound : '1';
    yield """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
      JOIN sale_returns r ON r.id=f.sale_return_id
      JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
      $join WHERE ($bound AND (e.method_id IS NULL OR f.method<>'external' OR e.method_kind='cash')) OR NOT EXISTS(
          SELECT 1 FROM payment_allocations a WHERE a.payment_id=x.payment_id
          AND a.sale_transaction_id=r.sale_transaction_id
          AND (NOT $bound OR a.amount_rupiah>=f.amount_minor))
      LIMIT 1""";
    yield """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
      JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
      $join WHERE $bound
      GROUP BY x.payment_id,x.ordinal HAVING SUM(f.amount_minor)>e.amount_minor LIMIT 1""";
    yield """SELECT 1 FROM payment_refund_sources x JOIN sale_return_refunds f ON f.id=x.refund_id
      JOIN sale_returns r ON r.id=f.sale_return_id
      JOIN payment_allocations a ON a.payment_id=x.payment_id AND a.sale_transaction_id=r.sale_transaction_id
      $join WHERE $bound
      GROUP BY x.payment_id,x.ordinal,r.sale_transaction_id HAVING SUM(f.amount_minor)>a.amount_rupiah LIMIT 1""";
  }
}
