part of 'inventory_service.dart';

enum StockEvidenceKind { priorCount, openingInput, verifiedFound }

/// Find immutable earlier adjustments for the same product and opposite
/// direction. An owner confirms why the selected source explains this part.
const _stockEvidenceOrigins =
    '''SELECT e.id,e.kind,e.created_at,sum(h.quantity_delta) AS delta
  FROM inventory_operations target JOIN inventory_operations e ON e.product_id=target.product_id
    AND e.stock_revision_after<target.stock_revision_after AND e.created_at<=target.created_at
  JOIN stock_history h ON h.inventory_operation_id=e.id
  WHERE target.id=? AND e.kind IN('initial','adjustment')
  GROUP BY e.id HAVING delta<>0''';

extension EvidenceBasedStockCauses on InventoryService {
  bool get stockEvidenceSupported =>
      database.schemaVersion >= businessRefinementVersion;

  Future<List<Map<String, Object?>>> stockCausePortions(EntityId operation) =>
      _read((db) async {
        if (!stockEvidenceSupported) return [];
        return db.query(
          'finance_stock_cause_restated',
          where: 'operation_id=?',
          whereArgs: [operation.value],
          orderBy: 'cause',
        );
      }, capability: ManagementCapability.owner);

  Future<List<Map<String, Object?>>> stockEvidenceHistory(
    EntityId operation, {
    int? after,
  }) => _read((db) async {
    if (!stockEvidenceSupported) return [];
    return db.rawQuery(
      '''SELECT e.*,EXISTS(SELECT 1 FROM finance_stock_evidence_current c WHERE c.id=e.id) AS active
      FROM finance_stock_cause_evidence e WHERE e.operation_id=?
      ${after == null ? '' : 'AND e.sequence<CAST(? AS INTEGER)'} ORDER BY e.sequence DESC LIMIT 30''',
      [operation.value, ?after],
    );
  }, capability: ManagementCapability.owner);

  Future<List<Map<String, Object?>>> stockEvidenceOrigins(
    EntityId operation, {
    (int, String)? after,
  }) => _read((db) async {
    if (!stockEvidenceSupported) return [];
    return db.rawQuery(
      '''SELECT e.*,settings.time_zone,abs(e.delta)-coalesce((SELECT sum(c.quantity)
      FROM finance_stock_evidence_current c WHERE c.evidence_id=e.id),0) AS available
      FROM ($_stockEvidenceOrigins) e JOIN finance_stock_review_source target ON target.id=?
      CROSS JOIN store_settings settings WHERE settings.id=1 AND (e.delta>0)<>(target.delta>0)
        ${after == null ? '' : 'AND (e.created_at,e.id COLLATE BINARY)<(CAST(? AS INTEGER),?)'}
      ORDER BY e.created_at DESC,e.id COLLATE BINARY DESC LIMIT 30''',
      [
        operation.value,
        operation.value,
        if (after != null) ...[after.$1, after.$2],
      ],
    );
  }, capability: ManagementCapability.owner);

  /// Reclassify only one evidenced portion. An explicit reversal reopens the
  /// same amount and units. Physical stock, costs and journals are unchanged.
  Future<void> recordStockEvidence({
    required EntityId operation,
    required EntityId request,
    required EntityId evidence,
    required String cause,
    required StockEvidenceKind kind,
    required int quantity,
    required int expectedRevision,
    required String reason,
    required FreshActionProof proof,
    String? reverses,
  }) async {
    try {
      await _write(
        (db) async {
          final note = reason.trim();
          if (!stockEvidenceSupported ||
              quantity <= 0 ||
              note.isEmpty ||
              note.length > 300) {
            throw _stockCauseReviewError;
          }
          final data = {
            'operation_id': operation.value,
            'evidence_id': evidence.value,
            'cause': cause,
            'classification': kind.name,
            'quantity': quantity,
            'base_revision': expectedRevision,
            'reason': note,
            'reverses': reverses,
          };
          final prior = (await db.query(
            'finance_stock_cause_evidence',
            where: 'id=?',
            whereArgs: [request.value],
          )).singleOrNull;
          if (prior != null) {
            if (data.entries.any((item) => prior[item.key] != item.value)) {
              throw _stockCauseReviewError;
            }
            return;
          }
          final target = await _stockCauseReviewSource(db, operation);
          final now = access.clock.milliseconds;
          if (target == null ||
              target['revision'] != expectedRevision ||
              now < (target['last_change'] as int)) {
            throw _stockCauseReviewError;
          }
          int? value;
          if (reverses != null) {
            final original = (await db.query(
              'finance_stock_evidence_current',
              where: 'id=?',
              whereArgs: [reverses],
            )).singleOrNull;
            if (original == null ||
                data.entries.any(
                  (item) =>
                      !const {'reason', 'reverses'}.contains(item.key) &&
                      original[item.key] != item.value,
                ) ||
                now < (original['recorded_at'] as int)) {
              throw _stockCauseReviewError;
            }
            value = original['value_micros'] as int?;
          } else {
            final source = (await db.rawQuery(
              '''SELECT e.*,abs(e.delta)-coalesce((SELECT sum(c.quantity)
            FROM finance_stock_evidence_current c WHERE c.evidence_id=e.id),0) AS available
            FROM ($_stockEvidenceOrigins) e WHERE e.id=?''',
              [operation.value, evidence.value],
            )).singleOrNull;
            final delta = target['delta'] as int;
            if (source == null ||
                quantity > (source['available'] as int) ||
                (delta > 0) == ((source['delta'] as int) > 0) ||
                (kind == StockEvidenceKind.verifiedFound) != (delta > 0) ||
                (kind == StockEvidenceKind.openingInput) !=
                    (source['kind'] == 'initial')) {
              throw _stockCauseReviewError;
            }
            final portion = (await db.query(
              'finance_stock_cause_restated',
              where: 'operation_id=? AND cause=?',
              whereArgs: [operation.value, cause],
            )).singleOrNull;
            if (portion == null || quantity > (portion['quantity'] as int)) {
              throw _stockCauseReviewError;
            }
            if (portion['value_micros'] case final int cost) {
              value = removalCost(
                quantity: portion['quantity'] as int,
                valueMicros: cost,
                remove: quantity,
              );
            }
          }
          await db.insert('finance_stock_cause_evidence', {
            'id': request.value,
            ...data,
            'value_micros': value,
            'recorded_at': now,
          });
          await access.audit(
            db,
            'stock_cause_evidence_confirmed',
            entityId: request.value,
          );
        },
        inventoryChanged: false,
        capability: ManagementCapability.owner,
        requireIntent: () => access.requireClaim(proof, financePurpose),
      );
    } finally {
      access.releaseClaim(proof);
    }
  }
}
