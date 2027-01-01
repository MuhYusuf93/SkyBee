part of 'inventory_service.dart';

extension ProductUnitConfiguration on InventoryService {
  Future<ProductUnit> _purchaseUnitOn(
    DatabaseExecutor db,
    EntityId product,
    EntityId id,
  ) async {
    if (database.schemaVersion < 68 ||
        !(await SettingsService.policyOn(db)).packaging) {
      throw const AppError('m511UnitsDisabled');
    }
    final rows = await db.query(
      'product_units',
      where: 'id=? AND product_id=? AND active=1 AND purchase_enabled=1',
      whereArgs: [id.value, product.value],
    );
    if (rows.isEmpty) throw const AppError('m511UnitUnavailable');
    return ProductUnit.fromRow(rows.single);
  }

  Future<void> _requirePurchaseUnitOn(
    DatabaseExecutor db,
    EntityId product,
    StockInput input,
  ) async {
    final id = input.productUnitId;
    if (id == null) return;
    final configured = await _purchaseUnitOn(db, product, id);
    if (configured.revision != input.productUnitRevision ||
        configured.factor != input.packSize ||
        configured.label != input.packLabel) {
      throw const AppError('m511UnitChanged');
    }
  }

  Future<void> _requireUnusedUnitCode(DatabaseExecutor db, String code) async {
    final found = await db.query(
      'product_units',
      columns: ['id'],
      where: 'barcode=?',
      whereArgs: [code],
      limit: 1,
    );
    if (found.isNotEmpty) throw const AppError('codeOrBarcodeIsAlreadyUsedBy');
  }

  /// Called from the authorized product writer so the SKU revision, unit edits
  /// and the enclosing operation commit together. Legacy writers keep the
  /// original purchase-only box slot and its ID through the migration trigger.
  Future<bool> _writeUnits(
    Transaction dbTxn,
    EntityId productId,
    ProductInput input,
  ) async {
    if (input.units.isEmpty && input.baseUnit == null) return false;
    if (database.schemaVersion < 68 ||
        !(await SettingsService.policyOn(dbTxn)).packaging) {
      throw const AppError('m511UnitsDisabled');
    }
    if (input.units.isEmpty) return false;
    final product = await _product(dbTxn, productId);
    final existing = {
      for (final row in await dbTxn.query(
        'product_units',
        where: 'product_id=?',
        whereArgs: [productId.value],
      ))
        row['id'] as String: row,
    };
    final requested = <String, Map<String, Object?>>{};
    for (final unit in input.units) {
      final id = unit.id?.value ?? InventoryService._ids.next().value;
      final old = existing[id];
      if (requested.containsKey(id) ||
          (unit.id != null && (old == null || old['legacy'] == 1))) {
        throw const AppError('productChangedReloadBeforeSaving');
      }
      final label = ProductUnit.validateLabel(unit.label);
      final alias = _optional(unit.alias);
      final barcode = _optional(unit.barcode);
      if (unit.factor <= 0 || (!unit.purchase && !unit.sale)) {
        throw const AppError('m511UnitInvalid');
      }
      Quantity.positive(unit.factor);
      if (alias != null && alias.length > 80 ||
          barcode != null && barcode.length > 256) {
        throw const AppError('m511UnitInvalid');
      }
      if (barcode != null && RecoveryMnemonic.isRecoveryQr(barcode)) {
        throw const AppError('m54RecoveryOnly');
      }
      if (barcode != null && SaleReceiptCode.isSaleQr(barcode)) {
        throw const AppError('m54SaleReceiptOnly');
      }
      if (barcode != null && ProductLabelCode.productId(barcode) != null) {
        throw const AppError('codeOrBarcodeIsAlreadyUsedBy');
      }
      final price = unit.price;
      if (price != null) {
        await _money(dbTxn, price);
        if (unit.active &&
            unit.sale &&
            (old == null ||
                old['price_minor'] != price.amountMinor ||
                old['factor'] != unit.factor ||
                old['active'] != 1 ||
                old['sale_enabled'] != 1)) {
          _requireUnitMargin(price, unit.factor, product);
        }
      }
      requested[id] = {
        'label': label,
        'alias': alias,
        'factor': unit.factor,
        'price_minor': price?.amountMinor,
        'barcode': barcode,
        'active': unit.active ? 1 : 0,
        'purchase_enabled': unit.purchase ? 1 : 0,
        'sale_enabled': unit.sale ? 1 : 0,
      };
    }

    final all = {...existing, ...requested};
    final codes = <String>{};
    final labels = <String>{};
    for (final unit in all.values) {
      if (unit['barcode'] case final String barcode when !codes.add(barcode)) {
        throw const AppError('codeOrBarcodeIsAlreadyUsedBy');
      }
      if (unit['active'] == 1 &&
          !labels.add(normalizeName(unit['label'] as String))) {
        throw const AppError('m511UnitDuplicate');
      }
    }
    for (final entry in requested.entries) {
      final next = entry.value;
      final previous = existing[entry.key];
      final code = next['barcode'];
      if (code == null || code == previous?['barcode']) continue;
      final conflict = await dbTxn.rawQuery(
        '''SELECT 1 FROM products
        WHERE sku=? OR barcode=? UNION ALL
        SELECT 1 FROM product_units WHERE barcode=? AND product_id<>? LIMIT 1''',
        [code, code, code, productId.value],
      );
      if (conflict.isNotEmpty) {
        throw const AppError('codeOrBarcodeIsAlreadyUsedBy');
      }
    }
    var changed = false;
    // Free old unique keys before updating a pair of units in the same SKU.
    // All detached keys are restored or replaced before the transaction ends.
    for (final entry in requested.entries) {
      final old = existing[entry.key];
      if (old?['barcode'] != null &&
          old!['barcode'] != entry.value['barcode']) {
        await dbTxn.update(
          'product_units',
          {'barcode': null},
          where: 'id=?',
          whereArgs: [entry.key],
        );
      }
    }
    for (final entry in requested.entries) {
      final old = existing[entry.key];
      if (old == null) {
        changed = true;
        await dbTxn.insert('product_units', {
          'id': entry.key,
          'product_id': productId.value,
          ...entry.value,
        });
      } else if (entry.value.entries.any(
        (value) => old[value.key] != value.value,
      )) {
        changed = true;
        await dbTxn.update(
          'product_units',
          {...entry.value, 'revision': (old['revision'] as int) + 1},
          where: 'id=?',
          whereArgs: [entry.key],
        );
      }
    }
    return changed;
  }

  void _requireUnitMargin(
    Money price,
    int factor,
    Map<String, Object?> product,
  ) {
    final tracked = product['stock_tracking_enabled'] != 0;
    final quantity = tracked ? product['stock_quantity'] as int : 1;
    final value = !_complete(product)
        ? null
        : tracked
        ? product['inventory_value_micros'] as int
        : product['reference_cost_micros'] as int?;
    if (value == null || quantity == 0) return;
    if (BigInt.from(value) * BigInt.from(factor) >=
        BigInt.from(price.amountMinor) *
            BigInt.from(CostAmount.scale) *
            BigInt.from(quantity)) {
      throw const AppError('m52PurchaseAboveRetail');
    }
  }
}
