part of 'inventory_service.dart';

extension ProductGroupInventory on InventoryService {
  /// Catalog readers use inventory authorization. LAN clients keep using their
  /// own read/select API and never receive this management capability.
  Future<ProductGroup> productGroup(EntityId id) =>
      _read((db) => _groupOn(db, id));

  /// Resolve the existing master references copied into an editable SKU draft.
  Future<
    ({
      MasterRecord? category,
      MasterRecord? shelf,
      List<MasterRecord> suppliers,
    })
  >
  groupDraftMasters(ProductInput input) => _read((db) async {
    Future<MasterRecord?> read(MasterKind kind, EntityId? id) async {
      if (id == null) return null;
      final rows = await db.query(
        kind.table,
        columns: ['name', 'is_deleted'],
        where: 'id=?',
        whereArgs: [id.value],
      );
      final row = rows.singleOrNull;
      return row == null
          ? null
          : MasterRecord(
              id: id,
              name: row['name'] as String,
              isDeleted: row['is_deleted'] == 1,
            );
    }

    final supplierIds = [
      ?input.masterSupplierId,
      ...?input.supplierIds?.where((id) => id != input.masterSupplierId),
    ];
    return (
      category: await read(MasterKind.category, input.categoryId),
      shelf: await read(MasterKind.shelf, input.shelfId),
      suppliers: [
        for (final id in supplierIds) ?await read(MasterKind.supplier, id),
      ],
    );
  });

  /// Reuse the bounded warehouse matcher. Selecting a recommendation still
  /// requires explicit variant input and approval before writing metadata.
  Future<List<InventoryProduct>> suggestGroupMembers(EntityId groupId) async {
    final group = await productGroup(groupId);
    if (group.archived) return const [];
    final matches = await warehousePage(
      WarehouseFilter(namePrefix: group.name),
      null,
      pageSize: 30,
      adaptiveSearch: true,
      suggestions: true,
    );
    return matches.items
        .where((item) => item.row['product_group_id'] == null)
        .toList(growable: false);
  }

  Future<GroupPricePreview> previewGroupPrices(
    EntityId groupId,
    Set<EntityId> selected, {
    Money? retail,
    Money? wholesale,
    GroupSkuEdit? attribute,
    bool clearWholesale = false,
  }) {
    final ids = Set<EntityId>.of(selected);
    if (ids.isEmpty ||
        ids.length > 50 ||
        (retail == null &&
            wholesale == null &&
            attribute == null &&
            !clearWholesale)) {
      throw const AppError('m581GroupBatchLimit');
    }
    return _read(
      (db) => db.transaction(
        (dbTxn) => _groupPricesOn(
          dbTxn,
          groupId,
          ids,
          retail,
          wholesale,
          attribute,
          clearWholesale,
        ),
        exclusive: false,
      ),
    );
  }

  /// Re-evaluate authorization, cost, and every chosen SKU before touching
  /// any price. A failed recheck or history insert rolls back the whole batch.
  Future<void> applyGroupPrices(GroupPricePreview preview) => _write((
    dbTxn,
  ) async {
    final ids = preview.lines.map((line) => line.product).toSet();
    if (ids.isEmpty ||
        ids.length > 50 ||
        ids.length != preview.lines.length ||
        (preview.retail == null &&
            preview.wholesale == null &&
            preview.attribute == null &&
            !preview.clearWholesale)) {
      throw const AppError('m581GroupBatchLimit');
    }
    final current = await _groupPricesOn(
      dbTxn,
      preview.group,
      ids,
      preview.retail,
      preview.wholesale,
      preview.attribute,
      preview.clearWholesale,
    );
    if (preview.groupRevision != current.groupRevision) {
      throw const AppError('m581GroupChanged');
    }
    for (var index = 0; index < current.lines.length; index++) {
      final line = current.lines[index];
      final approved = preview.lines[index];
      if (line.product != approved.product ||
          line.revision != approved.revision ||
          line.stockRevision != approved.stockRevision ||
          line.oldRetail.amountMinor != approved.oldRetail.amountMinor ||
          line.oldWholesale?.amountMinor !=
              approved.oldWholesale?.amountMinor ||
          line.attribute != approved.attribute ||
          !listEquals(line.warnings, approved.warnings)) {
        throw const AppError('productChangedReloadBeforeSaving');
      }
    }
    for (final line in current.lines) {
      final retailChanged =
          line.retail.amountMinor != line.oldRetail.amountMinor;
      final wholesaleChanged =
          line.wholesale?.amountMinor != line.oldWholesale?.amountMinor;
      final attributeChanged = line.attribute?.changed ?? false;
      if (!retailChanged && !wholesaleChanged && !attributeChanged) {
        continue;
      }
      final before = attributeChanged
          ? await _product(dbTxn, line.product)
          : null;
      final edit = attributeChanged ? preview.attribute : null;
      final changes = edit == null
          ? const <String, Object?>{}
          : (await _groupSkuAttributeOn(dbTxn, before!, edit)).values;
      final next = line.revision + 1;
      final count = await dbTxn.update(
        'products',
        {
          'selling_price_rupiah': line.retail.amountMinor,
          'wholesale_price_minor': line.wholesale?.amountMinor,
          ...changes,
          'revision': next,
          if (database.schemaVersion >= Schema.warehouseManagedVersion)
            'last_warehouse_managed_at': access.clock.milliseconds,
          'updated_at': access.clock.milliseconds,
        },
        where: 'id=? AND revision=? AND stock_revision=?',
        whereArgs: [line.product.value, line.revision, line.stockRevision],
      );
      if (count != 1) throw const AppError('productChangedReloadBeforeSaving');
      if (edit?.field == GroupSkuField.units) {
        await _writeUnits(
          dbTxn,
          line.product,
          ProductInput(
            name: line.name,
            sellingPrice: line.retail,
            units: await _groupUnitEdits(dbTxn, line.product, edit!.units),
          ),
        );
      }
      if (edit?.field == GroupSkuField.supplier) {
        await _syncProductSuppliers(
          dbTxn,
          line.product,
          ProductInput(
            name: line.name,
            sellingPrice: line.retail,
            masterSupplierId: edit!.master,
          ),
          previousPrimary: before!['master_supplier_id'] as String?,
        );
      }
      if (retailChanged) {
        await _priceHistory(
          dbTxn,
          line.product,
          line.oldRetail.amountMinor,
          line.retail.amountMinor,
          next,
          'priceChange',
        );
      }
      if (wholesaleChanged) {
        await _priceHistory(
          dbTxn,
          line.product,
          line.oldWholesale?.amountMinor,
          line.wholesale?.amountMinor,
          next,
          'm31WholesaleChange',
          kind: 'wholesale',
        );
      }
      await access.audit(dbTxn, 'product_edited', entityId: line.product.value);
    }
  });

  Future<GroupPricePreview> _groupPricesOn(
    DatabaseExecutor db,
    EntityId groupId,
    Set<EntityId> ids,
    Money? retail,
    Money? wholesale,
    GroupSkuEdit? attribute,
    bool clearWholesale,
  ) async {
    if (clearWholesale && wholesale != null) {
      throw const AppError('m31ConflictingInput');
    }
    final group = await _groupOn(db, groupId);
    if (group.archived) throw const AppError('m581GroupUnavailable');
    if (retail != null) await _money(db, retail);
    if (wholesale != null) {
      await _money(db, wholesale);
      if (wholesale.amountMinor <= 0) {
        throw const AppError('m31WholesalePositive');
      }
    }
    final currency = (await _currency(db))['currency_code'] as String;
    final pricePreference = (await db.query(
      'low_price_preferences',
      where: 'currency_code=?',
      whereArgs: [currency],
    )).singleOrNull;
    final threshold =
        pricePreference?['threshold_minor'] as int? ??
        (currency == 'IDR' ? 100 : 1);
    final warnLow = pricePreference?['suppressed'] != 1;
    final lines = <GroupPriceLine>[];
    for (final id in ids) {
      final row = await _product(db, id);
      if (row['product_group_id'] != groupId.value) {
        throw const AppError('m581GroupChanged');
      }
      Money amount(int minor) => Money.fromStoredMinor(
        minor,
        row['currency_code'] as String,
        row['currency_scale'] as int,
      );
      final oldRetail = amount(row['selling_price_rupiah'] as int);
      final oldWholesale = row['wholesale_price_minor'] == null
          ? null
          : amount(row['wholesale_price_minor'] as int);
      final newRetail = retail ?? oldRetail;
      final newWholesale = clearWholesale ? null : wholesale ?? oldWholesale;
      final tracked = row['stock_tracking_enabled'] != 0;
      final units = tracked ? row['stock_quantity'] as int : 1;
      final cost = tracked
          ? (_complete(row) ? row['inventory_value_micros'] as int : null)
          : row['reference_cost_micros'] as int?;
      final errors = masterPriceErrors(
        retail: newRetail,
        wholesale: newWholesale,
        costMicros: cost,
        costQuantity: units,
      );
      if (errors.isNotEmpty) throw AppError(errors.first);
      lines.add((
        product: id,
        name: row['name'] as String,
        revision: row['revision'] as int,
        stockRevision: row['stock_revision'] as int,
        oldRetail: oldRetail,
        oldWholesale: oldWholesale,
        retail: newRetail,
        wholesale: newWholesale,
        attribute: attribute == null
            ? null
            : (await _groupSkuAttributeOn(db, row, attribute)).impact,
        warnings: [
          ...wholesaleWarnings(newRetail, newWholesale, units, cost),
          if (warnLow &&
              (newRetail.amountMinor < threshold ||
                  (newWholesale != null &&
                      newWholesale.amountMinor < threshold)))
            'm52LowPriceBody',
        ],
      ));
    }
    return GroupPricePreview(
      group: groupId,
      groupRevision: group.revision,
      retail: retail,
      wholesale: wholesale,
      lines: lines,
      attribute: attribute,
      clearWholesale: clearWholesale,
    );
  }

  Future<({Map<String, Object?> values, GroupSkuImpact impact})>
  _groupSkuAttributeOn(
    DatabaseExecutor db,
    Map<String, Object?> row,
    GroupSkuEdit edit,
  ) async {
    if (database.schemaVersion < 59) {
      throw const AppError('selectionUnavailable');
    }
    final field = edit.field;
    final capability = switch (field) {
      GroupSkuField.category => StoreProfileFeature.categories,
      GroupSkuField.supplier => StoreProfileFeature.suppliers,
      GroupSkuField.shelf => StoreProfileFeature.shelves,
      _ => null,
    };
    if (capability != null) {
      final (table, column) = switch (field) {
        GroupSkuField.category => ('categories', 'category_id'),
        GroupSkuField.supplier => ('suppliers', 'master_supplier_id'),
        GroupSkuField.shelf => ('shelves', 'shelf_id'),
        _ => throw StateError('Bulk relation field'),
      };
      final previous = row[column] as String?;
      if (edit.master != null &&
          !await SettingsService.profileAllowsOn(
            db,
            database.schemaVersion,
            capability,
          )) {
        throw const AppError('selectionUnavailable');
      }
      if (previous != edit.master?.value) {
        await _relation(db, table, edit.master);
      }
      Future<String?> label(String? id) async => id == null
          ? null
          : (await db.query(
                      table,
                      columns: ['name'],
                      where: 'id=?',
                      whereArgs: [id],
                    )).singleOrNull?['name']
                    as String? ??
                id;
      final oldLabel = await label(previous);
      final newLabel = await label(edit.master?.value);
      return (
        values: {
          column: edit.master?.value,
          if (field == GroupSkuField.shelf) 'shelf_location': newLabel,
        },
        impact: (
          oldValue: field == GroupSkuField.shelf && previous == null
              ? row['shelf_location'] as String?
              : oldLabel,
          newValue: newLabel,
          changed:
              previous != edit.master?.value ||
              (field == GroupSkuField.shelf &&
                  row['shelf_location'] != newLabel),
        ),
      );
    }
    if (field == GroupSkuField.warranty) {
      await _requireWarrantyOn(db, edit.number);
      return (
        values: {'warranty_months': edit.number},
        impact: (
          oldValue: row['warranty_months']?.toString(),
          newValue: edit.number?.toString(),
          changed: row['warranty_months'] != edit.number,
        ),
      );
    }
    if (field == GroupSkuField.units) {
      final edits = await _groupUnitEdits(
        db,
        EntityId(row['id'] as String),
        edit.units,
      );
      for (final unit in edits) {
        if (unit.price case final price?) {
          await _money(db, price);
          if (unit.active && unit.sale) {
            _requireUnitMargin(price, unit.factor, row);
          }
        }
      }
      final original = await db.query(
        'product_units',
        where: 'product_id=? AND legacy=0',
        whereArgs: [row['id']],
        orderBy: 'label COLLATE BINARY,id',
      );
      String display(String label, int factor, int? price) =>
          '$label × $factor${price == null ? '' : ' · $price'}';
      return (
        values: <String, Object?>{},
        impact: (
          oldValue: original
              .map(
                (unit) => display(
                  unit['label'] as String,
                  unit['factor'] as int,
                  unit['price_minor'] as int?,
                ),
              )
              .join(', '),
          newValue: edits
              .map(
                (unit) =>
                    display(unit.label, unit.factor, unit.price?.amountMinor),
              )
              .join(', '),
          changed: edits.isNotEmpty,
        ),
      );
    }
    final label = _optional(edit.packageLabel);
    final units = edit.number;
    if ((label == null) != (units == null)) {
      throw const AppError('m31PackRequired');
    }
    if (units != null) {
      if (!(await SettingsService.policyOn(db)).packaging) {
        throw const AppError('selectionUnavailable');
      }
      Quantity.positive(units);
    }
    String? describe(Object? name, Object? count) =>
        name == null || count == null ? null : '$name × $count';
    return (
      values: {'pack_label': label, 'pack_size': units},
      impact: (
        oldValue: describe(row['pack_label'], row['pack_size']),
        newValue: describe(label, units),
        changed: row['pack_label'] != label || row['pack_size'] != units,
      ),
    );
  }

  Future<List<ProductUnitInput>> _groupUnitEdits(
    DatabaseExecutor db,
    EntityId id,
    List<ProductUnitInput> templates,
  ) async {
    if (database.schemaVersion < 68 ||
        !(await SettingsService.policyOn(db)).packaging) {
      throw const AppError('m511UnitsDisabled');
    }
    if (templates.isEmpty) throw const AppError('m511UnitInvalid');
    final old = await db.query(
      'product_units',
      where: 'product_id=?',
      whereArgs: [id.value],
    );
    final found = <String>{};
    final edits = <ProductUnitInput>[];
    for (final unit in templates) {
      final label = ProductUnit.validateLabel(unit.label);
      final key = normalizeName(label);
      Quantity.positive(unit.factor);
      if (unit.id != null ||
          unit.barcode != null ||
          (!unit.purchase && !unit.sale)) {
        throw const AppError('m511UnitInvalid');
      }
      final candidates = old
          .where((row) => normalizeName(row['label'] as String) == key)
          .toList();
      if (!found.add(key) ||
          candidates.length > 1 ||
          candidates.firstOrNull?['legacy'] == 1) {
        throw const AppError('m511UnitDuplicate');
      }
      final previous = candidates.firstOrNull;
      final id = previous?['id'] as String?;
      edits.add(
        ProductUnitInput(
          id: id == null ? null : EntityId(id),
          label: label,
          factor: unit.factor,
          alias: unit.alias,
          price: unit.price,
          barcode: previous?['barcode'] as String?,
          active: unit.active,
          purchase: unit.purchase,
          sale: unit.sale,
        ),
      );
    }
    return edits;
  }

  /// Group rows expose SKU counts, never stock totals. Ungrouped SKUs and SKUs
  /// from archived groups still appear at the top level as individual products.
  Future<Page<GroupBrowseEntry, GroupBrowseCursor>> browseProductGroups({
    EntityId? groupId,
    bool groupsOnly = false,
    bool archivedOnly = false,
    WarehouseFilter? filter,
    GroupBrowseCursor? after,
    int pageSize = 30,
  }) => _read((db) async {
    validatePageSize(pageSize);
    if (filter != null && !archivedOnly && !groupsOnly) {
      return db.transaction(
        (sql) => _filteredGroupsOn(sql, filter, groupId, after, pageSize),
        exclusive: false,
      );
    }
    final generation = database.generation;
    final revision = database.revision;
    if (after != null &&
        (after.groupId != groupId ||
            after.groupsOnly != groupsOnly ||
            after.archivedOnly != archivedOnly ||
            after.filter != null ||
            after.generation != generation ||
            after.revision != revision)) {
      throw const AppError('m581GroupChanged');
    }
    if (groupId != null) await _groupOn(db, groupId);
    const skuColumns = '''
      p.id, p.name, NULL AS sku_count, v.label AS variant,
      p.product_group_distinction AS distinction,
      p.size_milli, p.size_unit, p.size_ons_milli''';
    final groups = '''SELECT g.id, g.name,
             (SELECT count(*) FROM products p
              WHERE p.product_group_id=g.id AND p.is_deleted=0) AS sku_count,
             NULL AS variant, NULL AS distinction, NULL AS size_milli,
             NULL AS size_unit, NULL AS size_ons_milli
           FROM product_groups g WHERE g.archived=${archivedOnly ? 1 : 0}''';
    final scope = groupId == null
        ? groupsOnly || archivedOnly
              ? groups
              : '''$groups UNION ALL
           SELECT $skuColumns FROM products p
           LEFT JOIN product_groups g ON g.id=p.product_group_id
           LEFT JOIN product_group_variants v ON v.id=p.product_group_variant_id
           WHERE p.is_deleted=0 AND (g.id IS NULL OR g.archived=1)'''
        : '''SELECT $skuColumns FROM products p
           LEFT JOIN product_group_variants v ON v.id=p.product_group_variant_id
           WHERE p.product_group_id=? AND p.is_deleted=0''';
    final rows = await db.rawQuery(
      '''WITH visible AS ($scope)
      SELECT * FROM visible
      ${after == null ? '' : 'WHERE (name COLLATE NOCASE,id COLLATE BINARY)>(?,?)'}
      ORDER BY name COLLATE NOCASE,id COLLATE BINARY LIMIT ?''',
      [
        if (groupId != null) groupId.value,
        if (after != null) ...[after.name, after.id.value],
        pageSize + 1,
      ],
    );
    final entries = rows.take(pageSize).map<GroupBrowseEntry>((row) {
      return (
        id: EntityId(row['id'] as String),
        name: row['name'] as String,
        skuCount: row['sku_count'] as int?,
        variant: row['variant'] as String?,
        distinction: row['distinction'] as String?,
        attributes: ProductAttributes.fromRow(row),
      );
    }).toList();
    return Page(
      items: entries,
      nextCursor: rows.length <= pageSize
          ? null
          : (
              name: entries.last.name,
              id: entries.last.id,
              groupId: groupId,
              groupsOnly: groupsOnly,
              archivedOnly: archivedOnly,
              generation: generation,
              revision: revision,
              filter: null,
              stockDay: null,
              popularityRevision: null,
              sortValues: const [],
            ),
    );
  });

  /// Uses the Warehouse SKU predicates and lifts matches to group rows in SQL.
  /// A group takes the position of its best matching SKU for non-name sorting.
  /// The SKU count reflects the current filter independently of stock amounts.
  Future<Page<GroupBrowseEntry, GroupBrowseCursor>> _filteredGroupsOn(
    Transaction sql,
    WarehouseFilter filter,
    EntityId? groupId,
    GroupBrowseCursor? after,
    int pageSize,
  ) async {
    await validateSelectionOn(sql, filter.selection, database.schemaVersion);
    if (groupId != null) await _groupOn(sql, groupId);
    final context = (await sql.rawQuery('''
      SELECT s.time_zone,v.sale_epoch
      FROM store_settings s CROSS JOIN cashier_search_versions v
      WHERE s.id=1 AND v.id=1
    ''')).single;
    final zone = context['time_zone'] as String;
    final day = access.clock.today(zone).iso;
    final generation = database.generation;
    final revision = database.revision;
    int? popularityRevision;
    if (filter.sort == WarehouseSort.popularity) {
      var window = await ProductPopularityStore.window(sql);
      final now = access.clock.milliseconds;
      final saleEpoch = context['sale_epoch'] as int;
      if (!ProductPopularityStore.fresh(window, now, saleEpoch)) {
        window = await ProductPopularityStore.rebuild(
          sql,
          now,
          saleEpoch,
          schema: database.schemaVersion,
        );
      }
      popularityRevision = window['cache_revision'] as int;
    }
    if (after != null &&
        (after.groupId != groupId ||
            after.filter != filter ||
            after.stockDay != day ||
            after.generation != generation ||
            after.revision != revision ||
            after.popularityRevision != popularityRevision)) {
      throw const AppError('m581GroupChanged');
    }
    final query = warehouseQuery(
      filter,
      null,
      day,
      pageSize,
      useSupplierLinks: true,
      reserveStock: true,
      adaptiveSearch: true,
      groupMetadata: true,
      groupAliases: database.schemaVersion >= 60,
      selectionOnly: true,
      hasManagedTime: database.schemaVersion >= Schema.warehouseManagedVersion,
    );
    final projectGroups = groupId == null;
    final priority = filter.sort == WarehouseSort.stockPriority;
    final sortExpressions = switch (filter.sort) {
      WarehouseSort.stockPriority => ['p.warehouse_rank', '-p.created_at'],
      WarehouseSort.name => [
        if (projectGroups)
          'COALESCE(lower(g.name),p.normalized_name)'
        else
          'p.normalized_name',
      ],
      WarehouseSort.modified => [
        'p.managed_unknown',
        'p.managed_time',
        if (projectGroups)
          'COALESCE(lower(g.name),p.normalized_name)'
        else
          'p.normalized_name',
      ],
      _ => warehouseSortColumns(filter.sort).map((key) => 'p.$key').toList(),
    };
    final includeEmpty =
        projectGroups &&
        !filter.isDeleted &&
        filter.namePrefix.isEmpty &&
        filter.categoryId == null &&
        filter.supplierId == null &&
        filter.shelfId == null &&
        filter.stock == WarehouseStockFilter.all &&
        !filter.selection.active;
    final keys = [for (var i = 0; i < sortExpressions.length; i++) 'k$i'];
    final tuple = '(${[...keys, 'kind', 'id'].join(',')})';
    final direction = !priority && filter.descending ? 'DESC' : 'ASC';
    final operator = direction == 'ASC' ? '>' : '<';
    final order = [
      ...keys,
      'kind',
      'id',
    ].map((key) => '$key $direction').join(', ');
    final keyProjection = List.generate(
      keys.length,
      (i) => '${sortExpressions[i]} AS ${keys[i]}',
    ).join(', ');
    final emptyGroupKeys = switch (filter.sort) {
      WarehouseSort.stockPriority => '2, 0',
      WarehouseSort.name => 'lower(g.name)',
      WarehouseSort.modified => "${filter.descending ? -1 : 1},0,lower(g.name)",
      WarehouseSort.popularity => '0, 0',
    };
    final rows = await sql.rawQuery(
      '''WITH matched AS (${query.sql}), candidates AS (
        SELECT COALESCE(g.id,p.id) AS id,
          CASE WHEN g.id IS NULL THEN 0 ELSE 1 END AS kind,
          COALESCE(g.name,p.name) AS name, v.label AS variant,
          p.product_group_distinction AS distinction,
          p.size_milli,p.size_unit,p.size_ons_milli,$keyProjection
        FROM matched p
        LEFT JOIN product_groups g ON ${projectGroups ? 'p.product_group_id=g.id AND g.archived=0' : '0'}
        LEFT JOIN product_group_variants v ON v.id=p.product_group_variant_id
        ${projectGroups ? '' : 'WHERE p.product_group_id=?'}
        ${includeEmpty ? '''UNION ALL SELECT g.id,2,g.name,NULL,NULL,NULL,NULL,NULL,$emptyGroupKeys
          FROM product_groups g WHERE g.archived=0 AND NOT EXISTS(
            SELECT 1 FROM products p WHERE p.product_group_id=g.id AND p.is_deleted=0)''' : ''}
      ), ranked AS (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY kind,id ORDER BY $order) AS position,
          CASE kind WHEN 0 THEN NULL WHEN 2 THEN 0 ELSE COUNT(*) OVER (PARTITION BY kind,id) END AS sku_count
        FROM candidates
      )
      SELECT * FROM ranked WHERE position=1
      ${after == null ? '' : 'AND $tuple$operator(${List.filled(keys.length + 2, '?').join(',')})'}
      ORDER BY $order LIMIT ?''',
      [
        ...query.arguments,
        ?groupId?.value,
        if (after != null) ...[...after.sortValues, after.id.value],
        pageSize + 1,
      ],
    );
    if (access.clock.today(zone).iso != day) {
      throw const AppError('m581GroupChanged');
    }
    final selected = rows.take(pageSize).toList();
    return Page(
      items: [
        for (final row in selected)
          (
            id: EntityId(row['id'] as String),
            name: row['name'] as String,
            skuCount: row['sku_count'] as int?,
            variant: row['sku_count'] == null
                ? row['variant'] as String?
                : null,
            distinction: row['sku_count'] == null
                ? row['distinction'] as String?
                : null,
            attributes: row['sku_count'] == null
                ? ProductAttributes.fromRow(row)
                : ProductAttributes(),
          ),
      ],
      nextCursor: rows.length <= pageSize
          ? null
          : (
              id: EntityId(selected.last['id'] as String),
              name: selected.last['name'] as String,
              groupId: groupId,
              groupsOnly: false,
              archivedOnly: false,
              generation: generation,
              revision: revision,
              filter: filter,
              stockDay: day,
              popularityRevision: popularityRevision,
              sortValues: [
                for (final key in keys) selected.last[key]!,
                selected.last['kind']!,
              ],
            ),
    );
  }

  Future<ProductGroup> _groupOn(DatabaseExecutor db, EntityId id) async {
    final rows = await db.query(
      'product_groups',
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (rows.isEmpty) throw const AppError('m581GroupUnavailable');
    final aliases = database.schemaVersion < 60
        ? const <Map<String, Object?>>[]
        : await db.query(
            'product_group_aliases',
            columns: ['normalized_alias'],
            where: 'group_id=?',
            whereArgs: [id.value],
            orderBy: 'normalized_alias COLLATE BINARY',
          );
    return ProductGroup.fromRow(
      rows.single,
      aliases: aliases.map((row) => row['normalized_alias'] as String),
    );
  }

  /// Apply only the selected combinations. Any validation or stock receipt
  /// failure rolls back the group and every SKU in this request. The draft ID
  /// is also the group ID, so uncertain completion can be resolved by lookup.
  Future<EntityId> createProductGroup({
    required EntityId draftId,
    required String name,
    String? attributeLabel,
    List<GroupedProductInput> products = const [],
    List<String> searchAliases = const [],
  }) {
    final selected = List<GroupedProductInput>.unmodifiable(products);
    if (selected.length > 50) throw const AppError('m581GroupBatchLimit');
    return _write((dbTxn) async {
      final policy = await SettingsService.policyOn(dbTxn);
      if (!policy.productGroups ||
          (!policy.productVariants &&
              selected.any(
                (row) => ProductGroup.label(row.choice.variant) != null,
              ))) {
        throw const AppError('m581CreationDisabled');
      }
      if (!policy.productMultiSize &&
          selected
                  .map((row) => row.product.attributes?.canonicalSize)
                  .toSet()
                  .length >
              1) {
        throw const AppError('m581CreationDisabled');
      }
      if ((await dbTxn.query(
        'product_groups',
        columns: ['id'],
        where: 'id=?',
        whereArgs: [draftId.value],
      )).isNotEmpty) {
        throw const AppError('m581GroupAlreadySaved');
      }
      await _insertGroupOn(dbTxn, draftId, name, attributeLabel);
      for (final row in selected) {
        await _createOn(
          dbTxn,
          row.product,
          initialQuantity: row.initialQuantity,
          initialPurchase: row.initialPurchase,
          initialInput: row.initialInput,
          initialParts: row.initialParts,
          confirmedFree: row.confirmedFree,
          unitCost: row.unitCost,
          expiry: row.expiry,
          stockTracking: row.stockTracking,
          referenceCost: row.referenceCost,
          groupValues: await _groupValues(dbTxn, draftId, row.choice),
        );
      }
      if (searchAliases.isNotEmpty) {
        await _saveGroupAliasesOn(dbTxn, draftId, searchAliases);
      }
      await access.audit(
        dbTxn,
        'product_group_created',
        entityId: draftId.value,
      );
      return draftId;
    });
  }

  Future<void> _insertGroupOn(
    Transaction dbTxn,
    EntityId id,
    String name,
    String? attributeLabel,
  ) => dbTxn.insert('product_groups', {
    'id': id.value,
    'name': ProductGroup.label(name, limit: 200, required: true),
    'attribute_label': ProductGroup.label(attributeLabel),
  });

  /// Label changes keep variant IDs. An archived group retains SKU references;
  /// archive does not archive or otherwise change the saleability of its SKUs.
  Future<void> editProductGroup(
    EntityId id, {
    required int expectedRevision,
    required String name,
    String? attributeLabel,
    required bool archived,
    List<String>? searchAliases,
  }) => _write((dbTxn) async {
    final changed = await dbTxn.update(
      'product_groups',
      {
        'name': ProductGroup.label(name, limit: 200, required: true),
        'attribute_label': ProductGroup.label(attributeLabel),
        'archived': archived ? 1 : 0,
        'revision': expectedRevision + 1,
      },
      where: 'id=? AND revision=?',
      whereArgs: [id.value, expectedRevision],
    );
    if (changed != 1) throw const AppError('m581GroupChanged');
    if (searchAliases != null) {
      await _saveGroupAliasesOn(dbTxn, id, searchAliases);
    }
    await access.audit(dbTxn, 'product_group_edited', entityId: id.value);
  });

  Future<void> _saveGroupAliasesOn(
    Transaction db,
    EntityId group,
    List<String> input,
  ) async {
    final aliases = input
        .map(normalizeName)
        .where((name) => name.isNotEmpty)
        .toSet();
    if (database.schemaVersion < 60 ||
        aliases.length > 20 ||
        aliases.any(
          (text) =>
              text.length < 2 ||
              text.length > 80 ||
              text.contains(RegExp(r'[\x00-\x1f\x7f]')),
        )) {
      throw const AppError('deepAliasInvalid');
    }
    for (final alias in aliases) {
      final conflict = await db.rawQuery(
        '''
        SELECT 1 FROM products
          WHERE normalized_name=? OR lower(sku)=? OR lower(barcode)=?
        UNION ALL SELECT 1 FROM product_aliases WHERE normalized_alias=?
        UNION ALL SELECT 1 FROM product_groups WHERE lower(trim(name))=? AND id<>?
        UNION ALL SELECT 1 FROM product_group_aliases
          WHERE normalized_alias=? AND group_id<>?
        LIMIT 1
      ''',
        [alias, alias, alias, alias, alias, group.value, alias, group.value],
      );
      if (conflict.isNotEmpty) throw const AppError('deepAliasConflict');
    }
    await db.delete(
      'product_group_aliases',
      where: 'group_id=?',
      whereArgs: [group.value],
    );
    for (final alias in aliases) {
      await db.insert('product_group_aliases', {
        'group_id': group.value,
        'normalized_alias': alias,
      });
    }
  }

  /// The caller must review the current SKU and target group before changing
  /// association. Only metadata and the SKU revision change.
  Future<void> assignProductGroup(
    EntityId productId, {
    required int expectedProductRevision,
    EntityId? groupId,
    int? expectedGroupRevision,
    ProductGroupChoice choice = const ProductGroupChoice(),
  }) => _write((dbTxn) async {
    final product = await _product(dbTxn, productId);
    if (product['revision'] != expectedProductRevision) {
      throw const AppError('productChangedReloadBeforeSaving');
    }
    if (groupId != null) {
      final policy = await SettingsService.policyOn(dbTxn);
      final priorGroup = product['product_group_id'];
      if (!policy.productGroups && priorGroup != groupId.value) {
        throw const AppError('m581CreationDisabled');
      }
      final group = await _groupOn(dbTxn, groupId);
      if (group.archived) throw const AppError('m581GroupUnavailable');
      if (group.revision != expectedGroupRevision) {
        throw const AppError('m581GroupChanged');
      }
      if (!policy.productVariants &&
          ProductGroup.label(choice.variant) != null) {
        final existingVariant = product['product_group_variant_id'];
        final matchesExisting =
            existingVariant != null &&
            priorGroup == groupId.value &&
            (await dbTxn.query(
              'product_group_variants',
              where: 'id=? AND normalized_label=?',
              whereArgs: [existingVariant, normalizeName(choice.variant!)],
              limit: 1,
            )).isNotEmpty;
        if (!matchesExisting) throw const AppError('m581CreationDisabled');
      }
    }
    final fields = await _groupValues(dbTxn, groupId, choice);
    await dbTxn.update(
      'products',
      {
        ...fields,
        if (database.schemaVersion >= Schema.warehouseManagedVersion &&
            fields.entries.any((e) => product[e.key] != e.value))
          'last_warehouse_managed_at': access.clock.milliseconds,
        'revision': expectedProductRevision + 1,
        'updated_at': access.clock.milliseconds,
      },
      where: 'id=? AND revision=?',
      whereArgs: [productId.value, expectedProductRevision],
    );
    await access.audit(
      dbTxn,
      'product_group_assigned',
      entityId: productId.value,
    );
  });

  Future<Map<String, Object?>> _groupValues(
    Transaction dbTxn,
    EntityId? groupId,
    ProductGroupChoice choice,
  ) async {
    final variant = ProductGroup.label(choice.variant);
    final distinction = ProductGroup.label(choice.distinction);
    if (groupId == null && (variant != null || distinction != null)) {
      throw const AppError('m581GroupUnavailable');
    }
    String? variantId;
    if (variant != null) {
      final key = normalizeName(variant);
      final existing = await dbTxn.query(
        'product_group_variants',
        columns: ['id'],
        where: 'group_id=? AND normalized_label=?',
        whereArgs: [groupId!.value, key],
      );
      if (existing.isEmpty) {
        variantId = InventoryService._ids.next().value;
        await dbTxn.insert('product_group_variants', {
          'id': variantId,
          'group_id': groupId.value,
          'label': variant,
          'normalized_label': key,
        });
      } else {
        variantId = existing.single['id'] as String;
      }
    }
    return {
      'product_group_id': groupId?.value,
      'product_group_variant_id': variantId,
      'product_group_distinction': distinction,
      'product_group_distinction_key': distinction == null
          ? null
          : normalizeName(distinction),
    };
  }
}
