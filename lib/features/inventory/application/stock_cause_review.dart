part of 'inventory_service.dart';

const _stockCauseReviewError = AppError('stockCauseReviewInvalid');

extension StockCauseReviews on InventoryService {
  /// A review applies to the net posted operation. It changes how the same
  /// canonical cost is reported, leaving the stock, journal and prior facts intact.
  Future<void> reviewStockCause({
    required EntityId operation,
    required EntityId request,
    required int expectedRevision,
    required StocktakeCause? cause,
    required String reason,
    required FreshActionProof proof,
  }) async {
    try {
      await _write(
        (db) async {
          final note = reason.trim();
          if (database.schemaVersion < businessIntegrityVersion ||
              note.isEmpty ||
              note.length > 300 ||
              expectedRevision < 0) {
            throw _stockCauseReviewError;
          }
          final key = cause?.name ?? 'unclassified';
          final existing = await db.query(
            'finance_stock_cause_reviews',
            where: 'id=?',
            whereArgs: [request.value],
          );
          if (existing.isNotEmpty) {
            final row = existing.single;
            if (row['operation_id'] == operation.value &&
                row['cause'] == key &&
                row['revision'] == expectedRevision + 1 &&
                row['reason'] == note) {
              return;
            }
            throw _stockCauseReviewError;
          }
          final source = await _stockCauseReviewSource(db, operation);
          final delta = source?['delta'] as int?;
          if (delta == null ||
              delta == 0 ||
              source!['revision'] != expectedRevision ||
              access.clock.milliseconds < (source['last_change'] as int) ||
              (cause != null &&
                  (cause == StocktakeCause.found) != (delta > 0))) {
            throw _stockCauseReviewError;
          }
          if (stockEvidenceSupported &&
              (await db.query(
                'finance_stock_evidence_current',
                columns: ['id'],
                where: 'operation_id=?',
                whereArgs: [operation.value],
                limit: 1,
              )).isNotEmpty) {
            throw _stockCauseReviewError;
          }
          await db.insert('finance_stock_cause_reviews', {
            'id': request.value,
            'operation_id': operation.value,
            'revision': expectedRevision + 1,
            'cause': key,
            'reason': note,
            'recorded_at': access.clock.milliseconds,
          });
          await access.audit(
            db,
            'stock_cause_reviewed',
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

  Future<Map<String, Object?>?> stockCauseReviewSource(EntityId operation) =>
      _read(
        (db) => database.schemaVersion < businessIntegrityVersion
            ? Future<Map<String, Object?>?>.value()
            : _stockCauseReviewSource(db, operation),
        capability: ManagementCapability.owner,
      );

  Future<Map<String, Object?>?> _stockCauseReviewSource(
    DatabaseExecutor db,
    EntityId operation,
  ) async => (await db.rawQuery(
    '''
      SELECT s.*,coalesce(r.revision,0) AS revision,r.cause,r.reason,
        coalesce(r.recorded_at,s.created_at) AS last_change,
        (SELECT group_concat(c.cause,',') FROM finance_stock_causes c
          WHERE c.operation_id=s.id) AS original_causes
      FROM finance_stock_review_source s LEFT JOIN finance_stock_cause_reviews r
        ON r.operation_id=s.id AND r.revision=(SELECT max(n.revision)
          FROM finance_stock_cause_reviews n WHERE n.operation_id=s.id)
      WHERE s.id=? AND s.delta<>0
      ''',
    [operation.value],
  )).firstOrNull;
}
