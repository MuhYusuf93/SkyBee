part of 'inventory_service.dart';

const expiryReviewLimit = 30;
typedef _ExpiryContext = ({
  String zone,
  String today,
  String currency,
  bool costs,
  int days,
  int revision,
  int catalogueEpoch,
});
typedef _WasteStep = ({
  ExpiryRemovalLine line,
  Map<String, Object?> batch,
  Map<String, Object?> product,
});
typedef _ExpiryPlan = ({ExpiryRemovalReview review, List<_WasteStep> steps});

/// Local inventory use cases. LAN exposes its own allowlisted host endpoints.
extension ExpiryHandlingService on InventoryService {
  Future<T> _readExpiry<T>(Future<T> Function(Database db) read) async {
    final generation = access.generation;
    final result = await _read(read);
    if (generation != access.generation) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    return result;
  }

  Future<_ExpiryContext> _expiryContext(DatabaseExecutor db) async {
    final policy = await SettingsService.policyOn(db);
    if (!policy.expiry ||
        database.schemaVersion < Schema.expiryHandlingVersion) {
      throw const AppError('m574TrackingDisabled');
    }
    final store = (await db.query(
      'store_settings',
      columns: ['time_zone', 'currency_code'],
    )).single;
    final zone = store['time_zone'] as String;
    return (
      zone: zone,
      today: access.clock.today(zone).iso,
      currency: store['currency_code'] as String,
      costs: access.role == ManagementRole.owner,
      days: (await expiryPreferencesOn(db)).days,
      revision: policy.revision,
      catalogueEpoch:
          (await db.query(
                'cashier_search_versions',
                columns: ['catalogue_epoch'],
              )).single['catalogue_epoch']
              as int,
    );
  }

  static const _batchFields = '''
      b.id,b.product_id,b.expiry_date,b.remaining_quantity,b.received_at,
      p.name,COALESCE(p.sku,'') AS code,p.base_unit_label,
      (SELECT COALESCE(SUM(r.quantity),0) FROM supplier_return_reservations r
        WHERE r.batch_id=b.id) AS reserved''';

  ExpiryLot _expiryLot(Map<String, Object?> row, String today) {
    final expiry = CalendarDate(row['expiry_date'] as String);
    final physical = row['remaining_quantity'] as int?;
    return ExpiryLot(
      id: row['id'] == null ? null : EntityId(row['id'] as String),
      productId: EntityId(row['product_id'] as String),
      name: row['name'] as String,
      code: row['code'] as String,
      unit: row['base_unit_label'] as String,
      expiry: expiry,
      daysRemaining: expiryDaysRemaining(expiry, today),
      physical: physical,
      available: physical == null ? 0 : physical - (row['reserved'] as int),
      receivedAt: row['received_at'] as int?,
      supplierId: row['supplier'] == null
          ? null
          : EntityId(row['supplier'] as String),
      showEstimate: physical != null && row['cost_complete'] != null,
      estimateMicros: physical != null && row['cost_complete'] == 1
          ? _removal(row, physical)
          : null,
    );
  }

  /// Bounded keyset rows and a separate full-scope summary. Reference dates
  /// participate in ordering and search, without creating synthetic lot stock.
  Future<ExpiryLotsPage> expiryLots(
    ExpiryWorklist list, {
    String query = '',
    ExpiryBatchCursor? after,
    int limit = expiryReviewLimit,
  }) => _readExpiry((db) async {
    validatePageSize(limit);
    final context = await _expiryContext(db);
    final term = normalizeName(query);
    final cutoff = expiryThrough(context.today, context.days);
    final scope = jsonEncode([
      list.name,
      term,
      context.zone,
      context.today,
      context.days,
      context.revision,
      context.catalogueEpoch,
      database.generation,
    ]);
    if (after != null && after.scope != scope) {
      throw const AppError('stockChangedRetryWithCurrentData');
    }
    final expired = list == ExpiryWorklist.expired;
    String boundary(String column) =>
        expired ? '$column<=?' : '$column>? AND $column<=?';
    final bounds = [context.today, if (!expired) cutoff];
    final search = term.isEmpty
        ? ''
        : '''
      AND (instr(p.normalized_name,?)>0 OR
        instr(lower(COALESCE(p.sku,'')),?)>0 OR
        instr(lower(COALESCE(p.barcode,'')),?)>0 OR EXISTS(
          SELECT 1 FROM product_units u WHERE u.product_id=p.id
          AND u.active=1 AND u.purchase_enabled=1 AND instr(lower(u.barcode),?)>0))''';
    final searchArgs = List.filled(term.isEmpty ? 0 : 4, term);
    final batchWhere = '''b.remaining_quantity>0 AND b.expiry_date IS NOT NULL
      AND p.is_deleted=0 AND p.stock_tracking_enabled=1
      AND ${boundary('b.expiry_date')} $search''';
    final referenceWhere = '''p.is_deleted=0 AND p.stock_tracking_enabled=0
      AND p.expiry_enabled=1 AND p.reference_expiry_date IS NOT NULL
      AND ${boundary('p.reference_expiry_date')} $search''';
    final cursorSql = after == null ? '' : 'AND (expiry_date,sort_id)>(?,?)';
    final cursorArgs = after == null ? [] : [after.date, after.id];
    final mayReturn = await SettingsService.profileAllowsOn(
      db,
      database.schemaVersion,
      StoreProfileFeature.supplierFinance,
    );
    final costFields = context.costs
        ? 'p.stock_quantity,p.inventory_value_micros,p.cost_complete'
        : 'NULL AS stock_quantity,NULL AS inventory_value_micros,NULL AS cost_complete';
    final supplier = mayReturn
        ? '''(SELECT s.id FROM stock_receipt_items i
        JOIN stock_receipts r ON r.id=i.stock_receipt_id JOIN suppliers s ON s.id=r.supplier_id
        WHERE i.id=b.stock_receipt_item_id AND s.is_deleted=0)'''
        : 'NULL';
    final rows = await db.rawQuery(
      '''
      SELECT * FROM (
        SELECT $_batchFields, b.id AS sort_id, $costFields,$supplier AS supplier
        FROM stock_batches b JOIN products p ON p.id=b.product_id
        WHERE $batchWhere $cursorSql
        UNION ALL
        SELECT NULL AS id,p.id AS product_id,p.reference_expiry_date AS expiry_date,
          NULL AS remaining_quantity,NULL AS received_at,p.name,
          COALESCE(p.sku,'') AS code,p.base_unit_label,0 AS reserved,
          p.id AS sort_id,NULL,NULL,NULL,NULL
        FROM products p WHERE $referenceWhere $cursorSql
      ) ORDER BY expiry_date,sort_id LIMIT ?
      ''',
      [
        ...bounds,
        ...searchArgs,
        ...cursorArgs,
        ...bounds,
        ...searchArgs,
        ...cursorArgs,
        limit + 1,
      ],
    );
    final pageRows = rows.take(limit).toList();
    final last = pageRows.lastOrNull;
    return (
      page: Page(
        items: pageRows.map((r) => _expiryLot(r, context.today)).toList(),
        nextCursor: rows.length > limit
            ? (
                date: last!['expiry_date'] as String,
                id: last['sort_id'] as String,
                scope: scope,
              )
            : null,
      ),
      totals: after == null
          ? await _expiryTotals(db, batchWhere, [
              ...bounds,
              ...searchArgs,
            ], context.costs && expired)
          : null,
      currency: context.currency,
      zone: context.zone,
      warningDays: context.days,
    );
  });

  Future<ExpiryTotals> _expiryTotals(
    Database db,
    String where,
    List<Object?> args,
    bool showCost,
  ) async {
    const source = 'FROM stock_batches b JOIN products p ON p.id=b.product_id';
    final counts = (await db.rawQuery('''
      SELECT count(*) AS batches,count(DISTINCT p.id) AS products
      $source WHERE $where''', args)).single;
    var known = BigInt.zero;
    var unknown = 0;
    if (showCost) {
      var after = '';
      while (true) {
        final pools = await db.rawQuery(
          '''
          SELECT p.id,p.stock_quantity,p.inventory_value_micros,p.cost_complete,
            SUM(b.remaining_quantity) AS expired
          $source WHERE $where AND p.id>?
          GROUP BY p.id ORDER BY p.id LIMIT 200''',
          [...args, after],
        );
        for (final pool in pools) {
          if (_complete(pool)) {
            known += BigInt.from(_removal(pool, pool['expired'] as int));
          } else {
            unknown++;
          }
        }
        if (pools.length < 200) break;
        after = pools.last['id'] as String;
      }
    }
    return (
      batches: counts['batches'] as int,
      products: counts['products'] as int,
      knownMicros: showCost ? known : null,
      unknownProducts: unknown,
    );
  }

  /// Refresh chosen batches before defaulting inputs to current removable
  /// quantities. The same snapshot rule and posting sequence drive both review
  /// and commit, including rounding across several batches of one product.
  Future<ExpiryRemovalReview> reviewExpiryRemoval(
    List<EntityId> batches, {
    List<ExpiryRemovalInput>? inputs,
  }) => _readExpiry(
    (db) async => (await _expiryPlan(db, batches, inputs)).review,
  );

  Future<_ExpiryPlan> _expiryPlan(
    DatabaseExecutor db,
    List<EntityId> batches,
    List<ExpiryRemovalInput>? inputs,
  ) async {
    final sorted = batches.toList()..sort((a, b) => a.value.compareTo(b.value));
    if (sorted.isEmpty ||
        sorted.length > expiryReviewLimit ||
        sorted.toSet().length != sorted.length) {
      throw const AppError('m574InvalidSelection');
    }
    final quantities = {
      for (final input in inputs ?? <ExpiryRemovalInput>[])
        input.batch: input.quantity,
    };
    if (inputs != null &&
        (inputs.length != sorted.length ||
            quantities.length != sorted.length ||
            !quantities.keys.toSet().containsAll(sorted))) {
      throw const AppError('m574InvalidSelection');
    }
    final context = await _expiryContext(db);
    final proof = <Object?>[
      context.zone,
      context.today,
      context.revision,
      context.costs,
    ];
    final products = <EntityId, Map<String, Object?>>{};
    final steps = <_WasteStep>[];
    for (final batch in sorted) {
      final rows = await db.rawQuery(
        '''
        SELECT $_batchFields FROM stock_batches b JOIN products p ON p.id=b.product_id
        WHERE b.id=? AND p.is_deleted=0 AND p.stock_tracking_enabled=1
          AND b.expiry_date IS NOT NULL AND b.expiry_date<=? AND b.remaining_quantity>0
        ''',
        [batch.value, context.today],
      );
      if (rows.isEmpty) {
        throw const AppError('stockChangedRetryWithCurrentData');
      }
      final lot = _expiryLot(rows.single, context.today);
      if (!lot.selectable) {
        throw const AppError('stockChangedRetryWithCurrentData');
      }
      final quantity = quantities[batch] ?? lot.available;
      Quantity.positive(quantity);
      if (quantity > lot.available) {
        throw const AppError('insufficientBatchQuantity');
      }
      final old = products[lot.productId] ?? await _product(db, lot.productId);
      final cost = _removal(old, quantity);
      final nextQuantity = (old['stock_quantity'] as int) - quantity;
      if (nextQuantity < 0) throw const AppError('insufficientStock');
      proof.add([
        batch.value,
        lot.productId.value,
        lot.expiry.iso,
        lot.physical,
        lot.available,
        quantity,
        old['revision'],
        old['stock_revision'],
      ]);
      final line = (
        lot: lot,
        quantity: quantity,
        valueMicros: context.costs && _complete(old) ? cost : null,
      );
      steps.add((line: line, batch: rows.single, product: old));
      products[lot.productId] = {
        ...old,
        'stock_quantity': nextQuantity,
        'inventory_value_micros': (old['inventory_value_micros'] as int) - cost,
        'stock_revision': (old['stock_revision'] as int) + 1,
        'revision': (old['revision'] as int) + 1,
      };
    }
    return (
      steps: steps,
      review: ExpiryRemovalReview(
        lines: steps.map((step) => step.line).toList(),
        proof: await _hash(proof),
        currency: context.currency,
        zone: context.zone,
        costVisible: context.costs,
      ),
    );
  }

  /// Replays return the original operation ID. All allocations are verified
  /// before writing the header or any inventory/finance ledger rows.
  Future<EntityId> removeExpiredLots(
    List<ExpiryRemovalInput> inputs, {
    required String proof,
    required String operationKey,
    required String reason,
    required bool physicalConfirmed,
  }) {
    final sorted = inputs.toList()
      ..sort((a, b) => a.batch.value.compareTo(b.batch.value));
    return _write((dbTxn) async {
      if (!physicalConfirmed) throw const AppError('m574PhysicalConfirmation');
      if (reason.trim().isEmpty || reason.trim().length > 300) {
        throw const AppError('m574RemovalReason');
      }
      if (operationKey.trim().isEmpty) {
        throw const AppError('invalidOperationIdentifier');
      }
      if (database.schemaVersion < Schema.expiryHandlingVersion) {
        throw const AppError('m574TrackingDisabled');
      }
      final hash = await _hash([
        'expiry_removal',
        proof,
        reason.trim(),
        for (final item in sorted) [item.batch.value, item.quantity],
      ]);
      final prior = await dbTxn.query(
        'expiry_removals',
        where: 'operation_key=?',
        whereArgs: [operationKey],
        limit: 1,
      );
      if (prior.isNotEmpty) {
        if (prior.single['payload_hash'] != hash) {
          throw const AppError(
            'operationIdentifierAlreadyUsedForDifferentData',
          );
        }
        return EntityId(prior.single['id'] as String);
      }
      final plan = await _expiryPlan(
        dbTxn,
        sorted.map((item) => item.batch).toList(),
        sorted,
      );
      if (plan.review.proof != proof) {
        throw const AppError('stockChangedRetryWithCurrentData');
      }
      final id = InventoryService._ids.next();
      final recordedAt = access.clock.milliseconds;
      await dbTxn.insert('expiry_removals', {
        'id': id.value,
        'operation_key': operationKey,
        'payload_hash': hash,
        'actor': access.role!.name,
        'created_at': recordedAt,
      });
      for (final step in plan.steps) {
        final batch = step.line.lot.id!;
        await _postWaste(
          dbTxn,
          batch,
          step.batch,
          step.line.lot.productId,
          step.product,
          step.line.quantity,
          operationKey: 'expiry/${id.value}/${batch.value}',
          hash: hash,
          reason: reason.trim(),
          cause: StocktakeCause.expired,
          expiryRemoval: id,
          recordedAt: recordedAt,
        );
      }
      await access.audit(dbTxn, 'expired_stock_removed', entityId: id.value);
      return id;
    });
  }

  /// One entry per confirmation. Historical individual waste remains sourced
  /// from stock_history and its recorded finance classification.
  Future<Page<ExpiryHistoryEntry, ExpiryHistoryCursor>> expiryHistory({
    ExpiryHistoryCursor? after,
    int limit = expiryReviewLimit,
  }) => _readExpiry((db) async {
    final context = await _expiryContext(db);
    validatePageSize(limit);
    final cursorArgs = after == null ? [] : [after.at, after.id];
    final rows = await db.rawQuery(
      '''
      SELECT * FROM (
        SELECT e.id,e.created_at,e.actor,1 AS collective,
          (SELECT count(*) FROM inventory_operations o WHERE o.expiry_removal_id=e.id) AS batches,
          (SELECT h.reason FROM inventory_operations o JOIN stock_history h
            ON h.inventory_operation_id=o.id WHERE o.expiry_removal_id=e.id LIMIT 1) AS reason
        FROM expiry_removals e
        ${after == null ? '' : 'WHERE (e.created_at,e.id)<(?,?)'}
        UNION ALL
        SELECT h.id,h.created_at,c.actor,0 AS collective,1 AS batches,h.reason
        FROM stock_history h JOIN inventory_operations o ON o.id=h.inventory_operation_id
        JOIN finance_stock_causes c ON c.operation_id=o.id AND c.cause='expired'
        WHERE h.kind='waste' AND h.stock_batch_id IS NOT NULL AND o.expiry_removal_id IS NULL
        ${after == null ? '' : 'AND (h.created_at,h.id)<(?,?)'}
      ) ORDER BY created_at DESC,id DESC LIMIT ?
      ''',
      [...cursorArgs, ...cursorArgs, limit + 1],
    );
    final items = rows
        .take(limit)
        .map(
          (row) => (
            id: EntityId(row['id'] as String),
            collective: row['collective'] == 1,
            at: row['created_at'] as int,
            zone: context.zone,
            actor: row['actor'] as String,
            reason: row['reason'] as String,
            batches: row['batches'] as int,
          ),
        )
        .toList();
    return Page(
      items: items,
      nextCursor: rows.length > limit
          ? (at: items.last.at, id: items.last.id.value)
          : null,
    );
  });

  Future<ExpiryHistoryDetail> expiryHistoryDetail(
    EntityId id, {
    required bool collective,
  }) => _readExpiry((db) async {
    final context = await _expiryContext(db);
    final rows = await db.rawQuery(
      '''
      SELECT h.stock_batch_id,h.product_id,p.name,b.expiry_date,h.quantity_delta,
        COALESCE(i.base_unit_snapshot,p.base_unit_label) AS unit,
        ${context.costs ? 'c.value_micros' : 'NULL'} AS value_micros
      FROM inventory_operations o JOIN stock_history h ON h.inventory_operation_id=o.id
      JOIN finance_stock_causes c ON c.operation_id=o.id AND c.cause='expired'
      JOIN stock_batches b ON b.id=h.stock_batch_id
      JOIN products p ON p.id=h.product_id
      LEFT JOIN stock_receipt_items i ON i.id=b.stock_receipt_item_id
      WHERE h.kind='waste' AND ${collective ? 'o.expiry_removal_id=?' : 'h.id=? AND o.expiry_removal_id IS NULL'}
      ORDER BY p.normalized_name,b.expiry_date,b.id
      ''',
      [id.value],
    );
    if (rows.isEmpty) throw const AppError('m574HistoryUnavailable');
    return (
      currency: context.currency,
      costVisible: context.costs,
      lines: rows
          .map(
            (row) => (
              batch: EntityId(row['stock_batch_id'] as String),
              product: EntityId(row['product_id'] as String),
              name: row['name'] as String,
              unit: row['unit'] as String,
              expiry: row['expiry_date'] == null
                  ? null
                  : CalendarDate(row['expiry_date'] as String),
              quantity: -(row['quantity_delta'] as int),
              valueMicros: row['value_micros'] as int?,
            ),
          )
          .toList(),
    );
  });
}
