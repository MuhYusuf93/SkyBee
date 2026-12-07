part of 'inventory_service.dart';

extension ProductGroupInventory on InventoryService {
  /// Catalog readers use inventory authorization. LAN clients keep using their
  /// own read/select API and never receive this management capability.
  Future<ProductGroup> productGroup(EntityId id) =>
      _read((db) => _groupOn(db, id));

  /// Group rows expose SKU counts, never stock totals. Ungrouped SKUs and SKUs
  /// from archived groups still appear at the top level as individual products.
  Future<Page<GroupBrowseEntry, GroupBrowseCursor>> browseProductGroups({
    EntityId? groupId,
    bool groupsOnly = false,
    GroupBrowseCursor? after,
    int pageSize = 30,
  }) => _read((db) async {
    validatePageSize(pageSize);
    final generation = database.generation;
    final revision = database.revision;
    if (after != null &&
        (after.groupId != groupId ||
            after.groupsOnly != groupsOnly ||
            after.generation != generation ||
            after.revision != revision)) {
      throw const AppError('m581GroupChanged');
    }
    if (groupId != null && (await _groupOn(db, groupId)).archived) {
      throw const AppError('m581GroupUnavailable');
    }
    const skuColumns = '''
      p.id, p.name, NULL AS sku_count, v.label AS variant,
      p.product_group_distinction AS distinction,
      p.size_milli, p.size_unit, p.size_ons_milli''';
    const groups = '''SELECT g.id, g.name,
             (SELECT count(*) FROM products p
              WHERE p.product_group_id=g.id AND p.is_deleted=0) AS sku_count,
             NULL AS variant, NULL AS distinction, NULL AS size_milli,
             NULL AS size_unit, NULL AS size_ons_milli
           FROM product_groups g WHERE g.archived=0''';
    final scope = groupId == null
        ? groupsOnly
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
              generation: generation,
              revision: revision,
            ),
    );
  });

  Future<ProductGroup> _groupOn(DatabaseExecutor db, EntityId id) async {
    final rows = await db.query(
      'product_groups',
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (rows.isEmpty) throw const AppError('m581GroupUnavailable');
    return ProductGroup.fromRow(rows.single);
  }

  /// Apply only the selected combinations. Any validation or stock receipt
  /// failure rolls back the group and every SKU in this request. The draft ID
  /// is also the group ID, so uncertain completion can be resolved by lookup.
  Future<EntityId> createProductGroup({
    required EntityId draftId,
    required String name,
    String? attributeLabel,
    List<GroupedProductInput> products = const [],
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
      await dbTxn.insert('product_groups', {
        'id': draftId.value,
        'name': ProductGroup.label(name, limit: 200, required: true),
        'attribute_label': ProductGroup.label(attributeLabel),
      });
      for (final row in selected) {
        await _createOn(
          dbTxn,
          row.product,
          initialQuantity: row.initialQuantity,
          initialPurchase: row.initialPurchase,
          initialInput: row.initialInput,
          confirmedFree: row.confirmedFree,
          unitCost: row.unitCost,
          expiry: row.expiry,
          stockTracking: row.stockTracking,
          referenceCost: row.referenceCost,
          groupValues: await _groupValues(dbTxn, draftId, row.choice),
        );
      }
      await access.audit(
        dbTxn,
        'product_group_created',
        entityId: draftId.value,
      );
      return draftId;
    });
  }

  /// Label changes keep variant IDs. An archived group retains SKU references;
  /// archive does not archive or otherwise change the saleability of its SKUs.
  Future<void> editProductGroup(
    EntityId id, {
    required int expectedRevision,
    required String name,
    String? attributeLabel,
    required bool archived,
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
    await access.audit(dbTxn, 'product_group_edited', entityId: id.value);
  });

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
    await dbTxn.update(
      'products',
      {
        ...await _groupValues(dbTxn, groupId, choice),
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
