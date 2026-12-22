part of 'finance_service.dart';

enum FinanceSettlementCapability {
  settlement,
  batch,
  partial,
  balance,
  matching,
  discrepancy,
  expectation;

  int get bit => 1 << index;

  static int defaults(String? profile) => switch (profile) {
    'growing' => 15,
    'advanced' || 'custom' => 127,
    _ => 0,
  };
}

typedef SettlementAllocation = ({
  String entry,
  String leg,
  int amount,
  int remaining,
});
typedef SettlementCursor = ({int at, int sequence, String leg});
typedef SettlementDeduction = ({String refund, int? feeRevision, int amount});
typedef ProviderFeeCursor = ({int at, String id});

enum ProviderFeeStatus { payable, recoverable, unknown, settled }

/// Persist the normalized request before the owner-confirmed writer runs.
final class FinanceSettlementRequest {
  FinanceSettlementRequest({
    required this.id,
    required this.provider,
    required this.revision,
    required this.destination,
    required this.at,
    required this.zone,
    required this.declared,
    required this.net,
    this.mdr,
    this.otherFee,
    required this.evidence,
    this.reference,
    required List<SettlementAllocation> allocations,
    List<SettlementDeduction> deductions = const [],
  }) : allocations = List.unmodifiable(allocations),
       deductions = List.unmodifiable(deductions),
       reverses = null;

  FinanceSettlementRequest.reverse({
    required this.id,
    required String original,
    required this.evidence,
  }) : reverses = original,
       provider = '',
       revision = 0,
       destination = '',
       at = 0,
       zone = '',
       declared = 0,
       net = 0,
       mdr = null,
       otherFee = null,
       reference = null,
       deductions = const [],
       allocations = const [];

  factory FinanceSettlementRequest._decode(String id, String payload) {
    final a = jsonDecode(payload) as List<dynamic>;
    if (a[0] == 'reverse') {
      return FinanceSettlementRequest.reverse(
        id: id,
        original: a[1] as String,
        evidence: a[2] as String,
      );
    }
    return FinanceSettlementRequest(
      id: id,
      provider: a[1] as String,
      revision: a[2] as int,
      destination: a[3] as String,
      at: a[4] as int,
      zone: a[5] as String,
      declared: a[6] as int,
      net: a[7] as int,
      mdr: a[8] as int?,
      otherFee: a[9] as int?,
      evidence: a[10] as String,
      reference: a[11] as String?,
      allocations: [
        for (final List<dynamic> row in a[12] as List<dynamic>)
          (
            entry: row[0] as String,
            leg: row[1] as String,
            amount: row[2] as int,
            remaining: row[3] as int,
          ),
      ],
      deductions: [
        for (final List<dynamic> row in a[13] as List<dynamic>)
          (
            refund: row[0] as String,
            feeRevision: row[1] as int?,
            amount: row[2] as int,
          ),
      ],
    );
  }

  final String id, provider, destination, zone, evidence;
  final String? reference, reverses;
  final int revision, at, declared, net;
  final int? mdr, otherFee;
  final List<SettlementAllocation> allocations;
  final List<SettlementDeduction> deductions;

  bool get fitsDurablePayload =>
      _payload.length <= financeSettlementPayloadLimit;

  String get _payload => jsonEncode(
    reverses != null
        ? ['reverse', reverses, evidence.trim()]
        : [
            'payout',
            provider,
            revision,
            destination,
            at,
            zone,
            declared,
            net,
            mdr,
            otherFee,
            evidence.trim(),
            _reference,
            [
              for (final row in allocations)
                [row.entry, row.leg, row.amount, row.remaining],
            ],
            [
              for (final row in deductions)
                [row.refund, row.feeRevision, row.amount],
            ],
          ],
  );
  String? get _reference {
    final clean = reference?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }
}

extension FinanceSettlementService on FinanceService {
  bool get _settlement =>
      access.database.schemaVersion >= financeSettlementVersion;
  bool get settlementAuditEnabled =>
      access.database.schemaVersion >= financeSettlementAuditVersion;
  bool get settlementRefinementEnabled =>
      access.database.schemaVersion >= financeSettlementRefinementVersion;
  int get settlementBatchLimit => settlementRefinementEnabled
      ? financeSettlementRefinementBatchLimit
      : settlementAuditEnabled
      ? financeSettlementBatchLimit
      : 100;

  Future<int> _settlementFlagsOn(DatabaseExecutor db) async {
    if (!_settlement) return 0;
    final row = (await db.rawQuery(
      '''SELECT p.flags,f.profile_origin
      FROM finance_settlement_policy p,store_feature_policy f WHERE p.id=1 AND f.id=1''',
    )).single;
    return row['flags'] as int? ??
        FinanceSettlementCapability.defaults(row['profile_origin'] as String?);
  }

  Future<int> settlementFlags() => _read(_settlementFlagsOn);

  Future<void> saveSettlementFlags(
    int? flags, {
    required int expected,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!_settlement || flags != null && (flags < 0 || flags > 127)) {
      throw _invalid;
    }
    if (expected != await _settlementFlagsOn(db)) throw _stale;
    await db.update('finance_settlement_policy', {
      'flags': flags,
    }, where: 'id=1');
    await access.audit(db, 'finance_settlement_policy_saved');
  }, proof: proof);

  Future<List<Map<String, Object?>>> settlementProviders() => _read((db) async {
    if (!_settlement) return [];
    return db.rawQuery(
      '''SELECT p.*,a.name,a.archived,b.name AS destination_name,
      ${settlementRefinementEnabled ? '''EXISTS(SELECT 1 FROM finance_settlement_remaining r
        WHERE r.provider_id=p.account_id AND r.remaining>0 AND r.hard_disputed=0) AS has_obligation,
        EXISTS(SELECT 1 FROM finance_settlements s WHERE s.provider_id=p.account_id)
          OR EXISTS(SELECT 1 FROM finance_remaining_refund f WHERE f.provider_id=p.account_id) AS has_history,''' : ''}
      b.archived AS destination_archived FROM finance_providers p
      JOIN finance_accounts a ON a.id=p.account_id JOIN finance_accounts b ON b.id=p.destination_id
      ORDER BY a.archived,a.normalized_name,a.id''',
    );
  });

  /// One pending account identifies one provider. Mappings continue to capture
  /// the historical owner of each receipt, even after method remapping.
  Future<void> saveSettlementProvider(
    String pending,
    String destination, {
    int? dueDays,
    required int revision,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!_settlement || dueDays != null && (dueDays < 0 || dueDays > 365)) {
      throw _invalid;
    }
    final accounts = await db.query(
      'finance_accounts',
      where: 'id IN(?,?) AND archived=0',
      whereArgs: [pending, destination],
    );
    if (!accounts.any((a) => a['id'] == pending && a['kind'] == 'pending') ||
        !accounts.any(
          (a) =>
              a['id'] == destination && ['bank', 'wallet'].contains(a['kind']),
        )) {
      throw _invalid;
    }
    final previous = (await db.query(
      'finance_providers',
      where: 'account_id=?',
      whereArgs: [pending],
    )).singleOrNull;
    if ((previous?['revision'] ?? 0) != revision) throw _stale;
    final values = {
      'destination_id': destination,
      'due_days': dueDays,
      'revision': revision + 1,
    };
    if (previous == null) {
      await db.insert('finance_providers', {'account_id': pending, ...values});
    } else {
      await db.update(
        'finance_providers',
        values,
        where: 'account_id=?',
        whereArgs: [pending],
      );
    }
    await access.audit(db, 'finance_provider_saved', entityId: pending);
  }, proof: proof);

  Future<({List<Map<String, Object?>> rows, SettlementCursor? next})>
  pendingReceipts(
    String provider, {
    SettlementCursor? after,
    int? from,
    int? through,
    bool includeSettled = false,
    int limit = 25,
  }) => _read((db) async {
    if (!_settlement || limit < 1 || limit > 100) throw _invalid;
    final rows = await db.rawQuery(
      '''SELECT r.* ${settlementRefinementEnabled ? _receiptLabels : ''}
      FROM finance_settlement_remaining r
      WHERE provider_id=? AND (? OR remaining>0)
        AND source_at BETWEEN ? AND ?
        ${after == null ? '' : 'AND (source_at,sequence,leg)<(?,?,?)'}
      ORDER BY source_at DESC,sequence DESC,leg DESC LIMIT ?''',
      [
        provider,
        includeSettled ? 1 : 0,
        from ?? 0,
        through ?? 9007199254740991,
        if (after != null) ...[after.at, after.sequence, after.leg],
        limit + 1,
      ],
    );
    final page = rows.take(limit).toList(growable: false);
    final last = page.lastOrNull;
    return (
      rows: page,
      next: rows.length > limit && last != null
          ? (
              at: last['source_at'] as int,
              sequence: last['sequence'] as int,
              leg: last['leg'] as String,
            )
          : null,
    );
  });

  static const _receiptLabels = ''',
    (SELECT e.source_id FROM finance_entries e WHERE e.id=r.entry_id AND e.kind='sale') AS sale_id,
    (SELECT p.method_name FROM payment_events p WHERE p.payment_id=r.payment_id
      AND r.leg='instrument:'||p.ordinal) AS method_name''';

  Future<List<Map<String, Object?>>> settlementHistory(
    String provider, {
    FinanceCursor? after,
  }) => _read((db) async {
    if (!_settlement) throw _invalid;
    return db.rawQuery(
      '''SELECT s.*,a.name AS destination_name FROM finance_settlement_open_difference s
      JOIN finance_accounts a ON a.id=s.destination_id
      WHERE s.provider_id=? ${after == null ? '' : 'AND (s.source_at,s.sequence)<(?,?)'}
      ORDER BY s.source_at DESC,s.sequence DESC LIMIT 25''',
      [
        provider,
        if (after != null) ...[after.at, after.sequence],
      ],
    );
  });

  Future<Map<String, Object?>> settlementDetail(String id) => _read((db) async {
    if (!_settlement) throw _invalid;
    final row = (await db.query(
      'finance_settlement_open_difference',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (row == null) throw _stale;
    return row;
  });

  /// Read the selected date range up to the durable batch bound.
  Future<
    ({List<Map<String, Object?>> eligible, int skipped, bool exceedsLimit})
  >
  previewSettlementBatch(String provider, int from, int through) =>
      _read((db) async {
        if (!settlementAuditEnabled ||
            from < 0 ||
            through < from ||
            through - from > const Duration(days: 366).inMilliseconds) {
          throw _invalid;
        }
        final eligible = await db.rawQuery(
          '''SELECT r.* ${settlementRefinementEnabled ? _receiptLabels : ''}
      FROM finance_settlement_remaining r WHERE provider_id=? AND source_at BETWEEN ? AND ?
        AND remaining>0 AND disputed=0
      ORDER BY source_at DESC,sequence DESC,leg DESC LIMIT ?''',
          [provider, from, through, settlementBatchLimit + 1],
        );
        final skipped = Sqflite.firstIntValue(
          await db.rawQuery(
            '''SELECT COUNT(*)
      FROM finance_settlement_remaining WHERE provider_id=? AND source_at BETWEEN ? AND ?
        AND (remaining<=0 OR disputed<>0)''',
            [provider, from, through],
          ),
        )!;
        return (
          eligible: eligible.take(settlementBatchLimit).toList(),
          skipped: skipped,
          exceedsLimit: eligible.length > settlementBatchLimit,
        );
      });

  Future<
    ({int count, BigInt amount, int unsupported, BigInt unsupportedAmount})
  >
  settlementDifferences({String? provider}) => _read((db) async {
    if (!settlementAuditEnabled) {
      return (
        count: 0,
        amount: BigInt.zero,
        unsupported: 0,
        unsupportedAmount: BigInt.zero,
      );
    }
    final row = (await db.rawQuery(
      '''SELECT COALESCE(SUM(open_gap>0),0) AS count,
      COALESCE(SUM(open_gap/1000000),0) AS blocks,COALESCE(SUM(open_gap%1000000),0) AS minor,
      COALESCE(SUM(unsupported_gross>0 AND reversed_by IS NULL),0) AS unsupported,
      COALESCE(SUM(CASE WHEN reversed_by IS NULL THEN unsupported_gross/1000000 ELSE 0 END),0) AS unsupported_blocks,
      COALESCE(SUM(CASE WHEN reversed_by IS NULL THEN unsupported_gross%1000000 ELSE 0 END),0) AS unsupported_minor
      FROM finance_settlement_open_difference ${provider == null ? '' : 'WHERE provider_id=?'}''',
      [?provider],
    )).single;
    return (
      count: row['count'] as int,
      amount:
          BigInt.from(row['blocks'] as int) * _unit +
          BigInt.from(row['minor'] as int),
      unsupported: row['unsupported'] as int,
      unsupportedAmount:
          BigInt.from(row['unsupported_blocks'] as int) * _unit +
          BigInt.from(row['unsupported_minor'] as int),
    );
  });

  Future<List<Map<String, Object?>>> settlementReviews(String id) => _read(
    (db) => db.query(
      'finance_settlement_reviews',
      where: 'original_id=?',
      whereArgs: [id],
      orderBy: 'recorded_at DESC,id DESC',
      limit: 25,
    ),
  );

  Future<List<Map<String, Object?>>> settlementFollowups(String id) => _read(
    (db) => db.rawQuery(
      '''
    SELECT b.id,b.reference,b.source_at,b.time_zone,b.net,
      b.net+COALESCE(b.mdr,0)+COALESCE(b.other_fee,0)+b.prior_refund+b.prior_fee
        -COALESCE((SELECT SUM(r.amount) FROM finance_settlement_reviews r WHERE r.followup_id=b.id
          AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=r.original_id)),0) AS available
    FROM finance_settlements a JOIN finance_settlements b ON a.provider_id=b.provider_id AND b.sequence>a.sequence
    WHERE a.id=? AND b.reverses IS NULL AND b.source_at>=a.source_at
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=b.id)
      AND EXISTS(SELECT 1 FROM finance_settlement_allocations x JOIN finance_settlement_allocations y
        ON y.entry_id=x.entry_id AND y.leg=x.leg WHERE x.payout_id=a.id AND y.payout_id=b.id)
      AND NOT EXISTS(SELECT 1 FROM finance_settlement_reviews r WHERE r.original_id=a.id AND r.followup_id=b.id)
      AND available>0 ORDER BY b.source_at DESC,b.sequence DESC LIMIT 25''',
      [id],
    ),
  );

  /// Link independently posted evidence to the unresolved share of a batch.
  /// A review never writes journal legs or clears a difference on its own.
  Future<void> reviewSettlementDifference({
    required String id,
    required String original,
    required String classification,
    required String reason,
    String? followup,
    int? amount,
    required int expectedGap,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    const classifications = {
      'unknown',
      'fee',
      'refund',
      'partial',
      'entry',
      'rounding',
      'other',
    };
    if (!_settlement ||
        id.length != 36 ||
        !classifications.contains(classification) ||
        reason.trim().isEmpty ||
        reason.trim().length > 1000 ||
        (followup == null) != (amount == null) ||
        !settlementAuditEnabled &&
            (await _settlementFlagsOn(db) &
                    FinanceSettlementCapability.discrepancy.bit) ==
                0) {
      throw _invalid;
    }
    final values = {
      'original_id': original,
      'classification': classification,
      'reason': reason.trim(),
      'followup_id': followup,
      'amount': amount,
    };
    final prior = (await db.query(
      'finance_settlement_reviews',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (prior != null) {
      if (values.entries.any((entry) => prior[entry.key] != entry.value)) {
        throw _stale;
      }
      return;
    }
    final source = (await db.query(
      'finance_settlement_open_difference',
      where: 'id=?',
      whereArgs: [original],
    )).singleOrNull;
    final unsupportedReview =
        settlementAuditEnabled &&
        source?['reversed_by'] == null &&
        (source?['unsupported_gross'] as int? ?? 0) > 0 &&
        followup == null;
    if (source?['open_gap'] != expectedGap ||
        expectedGap <= 0 && !unsupportedReview) {
      throw _stale;
    }
    if (amount != null && (amount <= 0 || amount > expectedGap)) throw _invalid;
    await db.insert('finance_settlement_reviews', {
      'id': id,
      ...values,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, settlementReviewAudit, entityId: id);
  }, proof: proof);

  /// Preserve the original offset and its exact fee lineage. Both sides are
  /// checked against the revisions shown to the owner before appending an undo.
  Future<void> reverseProviderFeeOffset({
    required String id,
    required String provider,
    required String original,
    required int creditRevision,
    required int payableRevision,
    required String reason,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!settlementRefinementEnabled ||
        id.length != 36 ||
        reason.trim().isEmpty ||
        reason.trim().length > 1000) {
      throw _invalid;
    }
    final values = {
      'original_id': original,
      'provider_id': provider,
      'credit_revision': creditRevision,
      'payable_revision': payableRevision,
      'reason': reason.trim(),
    };
    final previous = (await db.query(
      'finance_provider_offset_reversals',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (previous != null) {
      if (values.entries.any((row) => previous[row.key] != row.value)) {
        throw _stale;
      }
      return;
    }
    final offset = (await db.rawQuery(
      '''SELECT o.*,
      (SELECT MAX(revision) FROM refund_fee_observations WHERE refund_id=o.credit_refund) AS current_credit,
      (SELECT MAX(revision) FROM refund_fee_observations WHERE refund_id=o.payable_refund) AS current_payable
      FROM finance_provider_offsets o WHERE o.id=? AND o.provider_id=? AND NOT EXISTS(
        SELECT 1 FROM finance_provider_offset_reversals r WHERE r.original_id=o.id)''',
      [original, provider],
    )).singleOrNull;
    if (offset == null ||
        offset['current_credit'] != creditRevision ||
        offset['current_payable'] != payableRevision) {
      throw _stale;
    }
    try {
      await db.insert('finance_provider_offset_reversals', {
        'id': id,
        ...values,
        'offset_boundary': Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT MAX(sequence) FROM finance_provider_offsets',
          ),
        ),
        'payout_boundary': Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COALESCE(MAX(sequence),0) FROM finance_settlements',
          ),
        ),
        'recorded_at': access.clock.milliseconds,
      });
    } on DatabaseException catch (error) {
      if (error.toString().contains('finance_provider_offset_dependency')) {
        throw const AppError('financePayoutDependent');
      }
      rethrow;
    }
    await access.audit(db, financeProviderOffsetReversalAudit, entityId: id);
  }, proof: proof);

  Future<List<Map<String, Object?>>> providerFeeOffsets(
    String provider, {
    int? before,
  }) => _read((db) async {
    if (!settlementRefinementEnabled) return [];
    return db.rawQuery(
      '''SELECT o.*,r.reason AS reversal_reason,
      (SELECT MAX(revision) FROM refund_fee_observations WHERE refund_id=o.credit_refund) AS current_credit,
      (SELECT MAX(revision) FROM refund_fee_observations WHERE refund_id=o.payable_refund) AS current_payable
      FROM finance_provider_offsets o LEFT JOIN finance_provider_offset_reversals r ON r.original_id=o.id
      WHERE o.provider_id=? ${before == null ? '' : 'AND o.sequence<?'}
      ORDER BY o.sequence DESC LIMIT 25''',
      [provider, ?before],
    );
  });

  Future<List<Map<String, Object?>>> settlementDeductionOptions(
    String provider,
    int at,
  ) => _read((db) async {
    if (!_settlement) throw _invalid;
    if (settlementAuditEnabled) {
      final refundOptions = settlementRefinementEnabled
          ? '''SELECT r.id AS refund_id,r.source_at,NULL AS fee_revision,r.remaining AS amount,'refund' AS kind,
            r.amount_minor AS original_amount FROM finance_remaining_refund r
            WHERE r.provider_id=? AND r.source_at<=? AND r.remaining>0'''
          : '''SELECT r.id,r.source_at,NULL,r.amount_minor,'refund',r.amount_minor
            FROM finance_settlement_refund_evidence r WHERE r.provider_id=? AND r.source_at<=?
              AND NOT EXISTS(SELECT 1 FROM finance_settlement_deductions d WHERE d.refund_id=r.id AND d.kind='refund'
                AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=d.payout_id))''';
      return db.rawQuery(
        '''WITH options(refund_id,source_at,fee_revision,amount,kind,original_amount) AS (
        $refundOptions
        UNION ALL SELECT r.id,e.source_at,f.revision,f.amount_minor-COALESCE((
          SELECT SUM(d.amount) FROM finance_settlement_deductions d JOIN finance_settlements p ON p.id=d.payout_id
          WHERE d.refund_id=r.id AND d.kind='observedFee' AND p.source_at<=?
            AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)),0)
          +COALESCE((SELECT SUM(x.delta) FROM finance_provider_offset_effects x
            ${settlementRefinementEnabled ? 'WHERE x.refund_id=r.id AND x.recorded_at<=?' : 'JOIN finance_provider_offsets o ON o.sequence=x.sequence WHERE x.refund_id=r.id AND o.recorded_at<=?'}),0),
          'observedFee',f.amount_minor
        FROM finance_settlement_refund_evidence r JOIN refund_fee_observations f ON f.refund_id=r.id
        JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
        WHERE r.provider_id=? AND e.source_at<=? AND f.revision=(SELECT MAX(x.revision)
          FROM refund_fee_observations x JOIN finance_entries j ON j.id='refundFee:'||x.audit_id
          WHERE x.refund_id=r.id AND j.source_at<=?))
        SELECT * FROM options WHERE amount>0 ORDER BY source_at DESC,refund_id,kind LIMIT 25''',
        [provider, at, at, at, provider, at, at],
      );
    }
    return db.rawQuery(
      '''SELECT * FROM (
      SELECT r.id AS refund_id,r.source_at,NULL AS fee_revision,r.amount_minor AS amount,'refund' AS kind
      FROM finance_settlement_refund_evidence r WHERE r.provider_id=? AND r.source_at<=?
      UNION ALL SELECT r.id,e.source_at,f.revision,f.amount_minor,'observedFee'
      FROM finance_settlement_refund_evidence r JOIN refund_fee_observations f ON f.refund_id=r.id
      JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
      WHERE r.provider_id=? AND e.source_at<=? AND f.amount_minor>0 AND f.revision=(SELECT MAX(x.revision)
        FROM refund_fee_observations x JOIN finance_entries j ON j.id='refundFee:'||x.audit_id
        WHERE x.refund_id=r.id AND j.source_at<=?)) q
      WHERE NOT EXISTS(SELECT 1 FROM finance_settlement_deductions d
        WHERE d.refund_id=q.refund_id AND d.kind=q.kind
          AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=d.payout_id))
      ORDER BY source_at DESC,refund_id,kind LIMIT 25''',
      [provider, at, provider, at, at],
    );
  });

  /// Signed fee obligation after the provider's evidenced deductions. A
  /// negative remainder is a recoverable position while no recovery is proven.
  Future<List<Map<String, Object?>>> settlementFeePositions(
    String provider, {
    ProviderFeeCursor? before,
    ProviderFeeStatus? status,
  }) => _read((db) async {
    if (!settlementAuditEnabled) return [];
    final statusFilter = switch (status) {
      ProviderFeeStatus.payable => 'AND confirmed-deducted+offset_delta>0',
      ProviderFeeStatus.recoverable => 'AND confirmed-deducted+offset_delta<0',
      ProviderFeeStatus.unknown => 'AND confirmed IS NULL',
      ProviderFeeStatus.settled => 'AND confirmed-deducted+offset_delta=0',
      null => '',
    };
    return db.rawQuery(
      '''SELECT * FROM (SELECT r.id AS refund_id,r.source_at,r.method_id,
      (SELECT e.source_at FROM finance_entries e WHERE e.id='sale:'||r.sale_transaction_id) AS sold_at,
      r.sale_transaction_id,f.revision,f.amount_minor AS confirmed,
      COALESCE((SELECT SUM(d.amount) FROM finance_settlement_deductions d
        WHERE d.refund_id=r.id AND d.kind='observedFee' AND NOT EXISTS(
          SELECT 1 FROM finance_settlements v WHERE v.reverses=d.payout_id)),0) AS deducted,
      COALESCE((SELECT SUM(x.delta) FROM finance_provider_offset_effects x WHERE x.refund_id=r.id),0) AS offset_delta
      FROM finance_settlement_refund_evidence r JOIN refund_fee_observations f ON f.refund_id=r.id
      WHERE r.provider_id=? AND f.revision=(SELECT MAX(x.revision) FROM refund_fee_observations x WHERE x.refund_id=r.id)
        ${before == null ? '' : 'AND (r.source_at,r.id)<(?,?)'}) WHERE 1 $statusFilter
      ORDER BY source_at DESC,refund_id DESC LIMIT 25''',
      [
        provider,
        if (before != null) ...[before.at, before.id],
      ],
    );
  });

  /// A proven provider credit offsets a confirmed fee without changing cash
  /// or the total clearing balance. Both obligations retain their lineage.
  Future<void> offsetProviderFee({
    required String id,
    required String provider,
    required String credit,
    required int creditRevision,
    required String payable,
    required int payableRevision,
    required int amount,
    required String evidence,
    required int generation,
    required FreshActionProof proof,
  }) => _write(generation, (db) async {
    if (!settlementAuditEnabled ||
        id.length != 36 ||
        credit == payable ||
        amount <= 0 ||
        amount > manualFinanceLimit ||
        evidence.trim().isEmpty ||
        evidence.trim().length > 1000) {
      throw _invalid;
    }
    final values = {
      'provider_id': provider,
      'credit_refund': credit,
      'credit_revision': creditRevision,
      'payable_refund': payable,
      'payable_revision': payableRevision,
      'amount': amount,
      'evidence': evidence.trim(),
    };
    final existing = (await db.query(
      'finance_provider_offsets',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (existing != null) {
      if (values.entries.any((entry) => existing[entry.key] != entry.value)) {
        throw _stale;
      }
      return;
    }
    final revisions = await db.rawQuery(
      '''SELECT refund_id,MAX(revision) AS revision
      FROM refund_fee_observations WHERE refund_id IN(?,?) GROUP BY refund_id''',
      [credit, payable],
    );
    final byRefund = {
      for (final row in revisions) row['refund_id']: row['revision'],
    };
    if (byRefund[credit] != creditRevision ||
        byRefund[payable] != payableRevision) {
      throw _stale;
    }
    final boundary = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COALESCE(MAX(sequence),0) FROM finance_settlements',
      ),
    )!;
    await db.insert('finance_provider_offsets', {
      'id': id,
      ...values,
      'payout_boundary': boundary,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, financeProviderOffsetAudit, entityId: id);
  }, proof: proof);

  /// Candidate amounts are evidence to review, never proof of a duplicate.
  Future<List<Map<String, Object?>>> payoutPriorMovements(
    String destination,
    int at,
    int net,
    int charges,
  ) => _read((db) {
    if (!settlementAuditEnabled) return Future.value([]);
    return db.rawQuery(
      '''SELECT e.id,e.source_at,e.kind,e.time_zone,l.minor
      FROM finance_journal_lines l JOIN finance_journal_entries e ON e.id=l.entry_id
      WHERE l.account_key=? AND l.residual=0 AND e.source_at BETWEEN ? AND ?
        AND e.kind NOT IN('opening','settlementReversal')
        AND ((?>0 AND l.minor=?) OR (?>0 AND l.minor=-?))
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE 'manual:'||r.reverses=e.id)
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE 'settlement:'||v.reverses=e.id)
      ORDER BY e.source_at DESC,e.sequence DESC LIMIT 25''',
      [
        destination,
        at - const Duration(days: 3).inMilliseconds,
        at + const Duration(days: 3).inMilliseconds,
        net,
        net,
        charges,
        charges,
      ],
    );
  });

  Future<({int count, BigInt amount})> overduePayouts(
    String provider,
    int days,
    String zone,
  ) => _read((db) async {
    if (!_settlement || days < 0 || days > 365) throw _invalid;
    final raw = DateTime.parse(
      '${access.clock.today(zone).iso}T00:00:00Z',
    ).subtract(Duration(days: days));
    final day = CalendarDate(raw.toIso8601String().substring(0, 10));
    final threshold = access.clock.dayStart(day, zone).milliseconds;
    final total = (await db.rawQuery(
      '''SELECT COUNT(*) AS count,
      COALESCE(SUM(remaining/1000000),0) AS blocks,COALESCE(SUM(remaining%1000000),0) AS minor
      FROM finance_settlement_remaining WHERE provider_id=? AND source_at<? AND remaining>0''',
      [provider, threshold],
    )).single;
    return (
      count: total['count'] as int,
      amount:
          BigInt.from(total['blocks'] as int) * _unit +
          BigInt.from(total['minor'] as int),
    );
  });

  Future<({String id, String state, FinanceSettlementRequest request})?>
  settlementRecovery() => _read((db) async {
    if (!_settlement) return null;
    final row = (await db.query(
      'finance_settlement_attempts',
      where: 'acknowledged=0',
    )).singleOrNull;
    if (row == null) return null;
    final id = row['id'] as String;
    return (
      id: id,
      state: row['state'] as String,
      request: FinanceSettlementRequest._decode(id, row['payload'] as String),
    );
  });

  Future<void> prepareSettlement(
    FinanceSettlementRequest request, {
    required int generation,
  }) => _write(generation, (db) async {
    if (!_settlement ||
        request.id.length != 36 ||
        !request.fitsDurablePayload ||
        request.allocations.length > settlementBatchLimit ||
        request.deductions.length > 100 ||
        request.evidence.trim().isEmpty ||
        request.evidence.length > 1000 ||
        (request._reference?.length ?? 0) > 120) {
      throw _invalid;
    }
    final old = (await db.query(
      'finance_settlement_attempts',
      where: 'id=?',
      whereArgs: [request.id],
    )).singleOrNull;
    if (old != null) {
      if (old['payload'] != request._payload || old['state'] == 'retired') {
        throw _stale;
      }
      return;
    }
    if ((await db.query(
      'finance_settlement_attempts',
      where: 'acknowledged=0',
    )).isNotEmpty) {
      throw const AppError('financeRecoveryRequired');
    }
    await db.insert('finance_settlement_attempts', {
      'id': request.id,
      'payload': request._payload,
      'state': 'pending',
    });
  });

  Future<void> _recordPayout(
    Transaction db,
    FinanceSettlementRequest request,
    int now,
  ) async {
    final provider = (await db.rawQuery(
      '''SELECT p.*, b.archived AS destination_archived,b.kind AS destination_kind
      FROM finance_providers p JOIN finance_accounts b ON b.id=? WHERE p.account_id=?''',
      [request.destination, request.provider],
    )).singleOrNull;
    if (provider?['revision'] != request.revision ||
        !settlementAuditEnabled &&
            provider?['destination_id'] != request.destination ||
        provider?['destination_archived'] != 0 ||
        !['bank', 'wallet'].contains(provider?['destination_kind'])) {
      throw _stale;
    }
    final settings = await FinanceService._settings(db);
    final opening = await FinanceService._opening(db);
    if (opening == null ||
        request.zone != settings['time_zone'] ||
        request.at > now ||
        request.at < (opening['cutoff_at'] as int)) {
      throw _invalid;
    }
    final flags = await _settlementFlagsOn(db);
    final restricted =
        settlementRefinementEnabled &&
        (flags & FinanceSettlementCapability.settlement.bit == 0 ||
            flags & FinanceSettlementCapability.batch.bit == 0 &&
                request.allocations.length > 1 ||
            flags & FinanceSettlementCapability.partial.bit == 0 &&
                request.allocations.any((row) => row.amount < row.remaining));
    if ((!settlementAuditEnabled &&
            (flags & FinanceSettlementCapability.settlement.bit == 0 ||
                request.allocations.length > 1 &&
                    flags & FinanceSettlementCapability.batch.bit == 0)) ||
        (restricted && request.allocations.isEmpty)) {
      throw _invalid;
    }
    var refund = BigInt.zero, previousFee = BigInt.zero;
    final deductionKeys = <(String, bool)>{};
    for (final row in request.deductions) {
      if (row.amount < 1 || row.amount > manualFinanceLimit) throw _invalid;
      if (!deductionKeys.add((row.refund, row.feeRevision == null))) {
        throw _invalid;
      }
      if (row.feeRevision == null) {
        if (settlementRefinementEnabled &&
            (await db.rawQuery(
              '''SELECT 1 FROM finance_remaining_refund
          WHERE id=? AND provider_id=? AND source_at<=? AND remaining>=?''',
              [row.refund, request.provider, request.at, row.amount],
            )).isEmpty) {
          throw _stale;
        }
        refund += BigInt.from(row.amount);
      } else {
        if (settlementAuditEnabled) {
          final revision = Sqflite.firstIntValue(
            await db.rawQuery(
              '''SELECT MAX(f.revision) FROM refund_fee_observations f
              JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
              WHERE f.refund_id=? AND e.source_at<=?''',
              [row.refund, request.at],
            ),
          );
          if (revision != row.feeRevision) throw _stale;
        }
        previousFee += BigInt.from(row.amount);
      }
      await db.insert('finance_settlement_deductions', {
        'payout_id': request.id,
        'refund_id': row.refund,
        'fee_revision': row.feeRevision,
        'amount': row.amount,
        'kind': row.feeRevision == null ? 'refund' : 'observedFee',
      });
    }
    final discharged =
        BigInt.from(request.net) +
        BigInt.from(request.mdr ?? 0) +
        BigInt.from(request.otherFee ?? 0) +
        refund +
        previousFee;
    if (request.declared <= 0 ||
        request.declared > manualFinanceLimit ||
        request.net < 0 ||
        (request.mdr ?? 0) < 0 ||
        (request.otherFee ?? 0) < 0 ||
        discharged <= BigInt.zero ||
        discharged > BigInt.from(request.declared) ||
        request.net == 0 && discharged != BigInt.from(request.declared)) {
      throw _invalid;
    }
    final reference = request._reference;
    if (reference != null &&
        (await db.rawQuery(
          '''SELECT 1 FROM finance_settlements s
      WHERE s.provider_id=? AND s.reference=? AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id)''',
          [request.provider, reference],
        )).isNotEmpty) {
      throw const AppError('financePayoutDuplicateReference');
    }
    if (settlementAuditEnabled &&
        reference != null &&
        (await db.rawQuery(
          '''
      SELECT 1 FROM finance_statement_evidence e JOIN finance_statement_match_status m ON m.evidence_id=e.id
      WHERE e.account_id=? AND e.reference=?
        AND (e.amount>0 OR e.amount IN(-?,-?,-(?+?)) AND e.amount<0) AND (
        m.status<>'reopened' OR (
          NOT EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE m.entry_id='manual:'||r.reverses)
          AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE m.entry_id='settlement:'||v.reverses)
          AND NOT EXISTS(SELECT 1 FROM finance_entries v WHERE v.kind='saleReversal' AND m.entry_id='sale:'||v.related_id)
          AND NOT EXISTS(SELECT 1 FROM finance_entries v WHERE v.kind='paymentReversal' AND m.entry_id='collection:'||v.related_id)
        )
      ) LIMIT 1''',
          [
            request.destination,
            reference,
            request.mdr ?? 0,
            request.otherFee ?? 0,
            request.mdr ?? 0,
            request.otherFee ?? 0,
          ],
        )).isNotEmpty) {
      throw const AppError('financePayoutPriorMatched');
    }
    final previewRows = settlementAuditEnabled
        ? await db.rawQuery(
            '''SELECT r.* FROM json_each(?, '\$[12]') j
          JOIN finance_settlement_remaining r
            ON r.entry_id=json_extract(j.value,'\$[0]') AND r.leg=json_extract(j.value,'\$[1]')
          WHERE r.provider_id=?''',
            [request._payload, request.provider],
          )
        : const <Map<String, Object?>>[];
    final previews = {
      for (final row in previewRows) (row['entry_id'], row['leg']): row,
    };
    final inserts = db.batch();
    var total = BigInt.zero, selected = BigInt.zero;
    final chosen = <(String, String)>{};
    for (final allocation in request.allocations) {
      final receipt = settlementAuditEnabled
          ? previews[(allocation.entry, allocation.leg)]
          : (await db.query(
              'finance_settlement_remaining',
              where: 'entry_id=? AND leg=?',
              whereArgs: [allocation.entry, allocation.leg],
            )).singleOrNull;
      if (receipt?['provider_id'] != request.provider ||
          receipt?['remaining'] != allocation.remaining) {
        throw _stale;
      }
      if (!chosen.add((allocation.entry, allocation.leg)) ||
          allocation.amount <= 0 ||
          allocation.amount > allocation.remaining ||
          (receipt!['source_at'] as int) > request.at ||
          settlementRefinementEnabled && receipt['hard_disputed'] != 0 ||
          !settlementAuditEnabled &&
              allocation.amount < allocation.remaining &&
              receipt['remaining'] == receipt['gross'] &&
              (flags & FinanceSettlementCapability.partial.bit) == 0) {
        throw _invalid;
      }
      total += BigInt.from(allocation.amount);
      selected += BigInt.from(allocation.remaining);
      inserts.insert('finance_settlement_allocations', {
        'payout_id': request.id,
        'entry_id': allocation.entry,
        'leg': allocation.leg,
        'amount': allocation.amount,
      });
    }
    if (total != discharged ||
        settlementAuditEnabled && BigInt.from(request.declared) > selected) {
      throw _invalid;
    }
    await inserts.apply(noResult: true);
    await db.insert('finance_settlements', {
      'id': request.id,
      'provider_id': request.provider,
      'destination_id': request.destination,
      'declared': request.declared,
      'net': request.net,
      'mdr': request.mdr,
      'other_fee': request.otherFee,
      'prior_refund': refund.toInt(),
      'prior_fee': previousFee.toInt(),
      'evidence': request.evidence.trim(),
      'reference': reference,
      'source_at': request.at,
      'recorded_at': now,
      'time_zone': request.zone,
    });
  }

  Future<void> _reversePayout(
    Transaction db,
    FinanceSettlementRequest request,
    int now,
  ) async {
    final id = request.reverses!;
    final original = (await db.rawQuery(
      '''SELECT s.* FROM finance_settlements s
      WHERE s.id=? AND s.reverses IS NULL AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id)''',
      [id],
    )).singleOrNull;
    if (original == null) throw _stale;
    final dependent = await db.rawQuery(
      '''SELECT 1 FROM finance_settlement_allocations a
      JOIN finance_settlement_allocations b ON b.entry_id=a.entry_id AND b.leg=a.leg
      JOIN finance_settlements p ON p.id=b.payout_id WHERE a.payout_id=? AND p.sequence>?
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)
      ${settlementRefinementEnabled ? '''UNION ALL SELECT 1 FROM finance_settlement_deductions a
        JOIN finance_settlement_deductions b ON b.refund_id=a.refund_id AND b.kind='refund'
        JOIN finance_settlements p ON p.id=b.payout_id WHERE a.payout_id=? AND a.kind='refund' AND p.sequence>?
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)''' : ''} LIMIT 1''',
      [
        id,
        original['sequence'],
        if (settlementRefinementEnabled) ...[id, original['sequence']],
      ],
    );
    if (dependent.isNotEmpty ||
        settlementAuditEnabled &&
            (await db.rawQuery(
              '''
      SELECT 1 FROM finance_settlement_deductions d JOIN finance_provider_offsets o
        ON d.refund_id IN(o.credit_refund,o.payable_refund)
      WHERE d.payout_id=? AND d.kind='observedFee' AND o.payout_boundary>=?
        ${settlementRefinementEnabled ? 'AND NOT EXISTS(SELECT 1 FROM finance_provider_offset_reversals r WHERE r.original_id=o.id)' : ''}
      LIMIT 1''',
              [id, original['sequence']],
            )).isNotEmpty) {
      throw const AppError('financePayoutDependent');
    }
    await db.insert('finance_settlements', {
      ...Map.of(original)..remove('sequence'),
      'id': request.id,
      'reverses': id,
      'reference': null,
      'recorded_at': now,
      'evidence': request.evidence.trim(),
    });
  }

  /// The source, allocations and durable result are committed together. The
  /// canonical journal projects immutable facts, including exact undo legs.
  Future<String> submitSettlement(
    String id, {
    required int generation,
    required FreshActionProof proof,
  }) async {
    try {
      return await _write(generation, (db) async {
        final row = (await db.query(
          'finance_settlement_attempts',
          where: 'id=?',
          whereArgs: [id],
        )).singleOrNull;
        if (row == null || row['state'] == 'retired') throw _stale;
        if (row['state'] == 'committed') return id;
        final request = FinanceSettlementRequest._decode(
          id,
          row['payload'] as String,
        );
        final now = access.clock.milliseconds;
        if (request.reverses == null) {
          await _recordPayout(db, request, now);
        } else {
          await _reversePayout(db, request, now);
        }
        await db.update(
          'finance_settlement_attempts',
          {'state': 'committed'},
          where: 'id=?',
          whereArgs: [id],
        );
        await access.audit(db, settlementAudit, entityId: id);
        return id;
      }, proof: proof);
    } on Object {
      try {
        await _write(
          generation,
          (db) => db.update(
            'finance_settlement_attempts',
            {'state': 'failed'},
            where: "id=? AND state='pending'",
            whereArgs: [id],
          ),
        );
      } on Object {
        // Pending remains recoverable if the database or authorization changed.
      }
      rethrow;
    }
  }

  Future<void> finishSettlement(
    String id, {
    required int generation,
    required bool discard,
  }) => _write(generation, (db) async {
    final row = (await db.query(
      'finance_settlement_attempts',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    if (row == null) throw _stale;
    if (row['state'] == 'committed' && !discard) {
      await db.update(
        'finance_settlement_attempts',
        {'acknowledged': 1},
        where: 'id=?',
        whereArgs: [id],
      );
    } else if (row['state'] != 'committed' && discard) {
      await db.update(
        'finance_settlement_attempts',
        {'state': 'retired', 'acknowledged': 1},
        where: 'id=?',
        whereArgs: [id],
      );
    } else {
      throw _stale;
    }
  });
}
