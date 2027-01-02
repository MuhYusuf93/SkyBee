import '../../tax/application/tax_store.dart';
import '../../payments/application/payment_store.dart';
import '../domain/tender_draft.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cashier_lock/application/cashier_lock_service.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/repositories/product_group_labels.dart';
import 'dart:convert';
import '../../../data/database/installation_identity.dart';
import 'package:cryptography/cryptography.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../domain/cashier_models.dart';
import '../domain/cash_tender.dart';
import '../domain/checkout_settlement.dart';
import '../domain/quantity_promotion.dart';
import '../domain/sale_unit_selection.dart';
import '../../inventory/domain/product_unit.dart';
import 'sale_receipt_codes.dart';
import '../../pricing/application/pricing_read.dart';
import '../../loyalty/application/loyalty_service.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../settings/domain/store_profile.dart';

/// Shared SQL primitives, not screen state. All callers use their own dbTxn.
final class CashierStore {
  CashierStore(this.clock, {this.cashierAccess});
  final CashierLockService? cashierAccess;
  final StoreClock clock;

  /// Read protected sale facts with the same before/after lock proof as writes.
  Future<T> read<T>(
    DatabaseCoordinator database,
    Future<T> Function(DatabaseExecutor db) operation,
  ) => database.read((db) async {
    final proof = await CashierLockService.beginOn(db, cashierAccess);
    final result = await operation(db);
    await CashierLockService.endOn(db, proof);
    return result;
  });

  /// Validate one cashier operation before and after all awaited SQL/stages.
  /// Lock/reconfigure while a draft is committing causes a full rollback.
  /// requireIntent additionally cancels queued input whose receiving route
  /// changed. It grants no authority and runs after the final access proof too.
  Future<T> write<T>(
    DatabaseCoordinator database,
    Future<T> Function(Transaction dbTxn) operation, {
    bool inventoryChanged = false,
    int? expectedGeneration,
    void Function()? requireIntent,
    void Function()? onLeaseAcquired,
  }) => database.transaction(
    (dbTxn) async {
      final proof = await CashierLockService.beginOn(dbTxn, cashierAccess);
      requireIntent?.call();
      final result = await operation(dbTxn);
      await CashierLockService.endOn(dbTxn, proof);
      requireIntent?.call();
      return result;
    },
    inventoryChanged: inventoryChanged,
    expectedGeneration: expectedGeneration,
    onLeaseAcquired: onLeaseAcquired,
  );
  static const ids = IdGenerator();

  // Existing workspaces keep their previous promo behavior until the owner
  // explicitly applies the adaptive preset contract.
  static String _legacyPromoPolicy(int schema) => schema < 66
      ? ''
      : ''' AND EXISTS (SELECT 1 FROM store_feature_policy f WHERE f.id=1
            AND (f.profile_template_version<3 OR
              (f.profile_features & ${1 << StoreProfileFeature.promotions.index})<>0))''';
  Future<Map<String, Object?>> settings(DatabaseExecutor db) async =>
      (await db.query('store_settings', where: 'id=1')).single;
  CurrencyPolicy policy(Map<String, Object?> row) =>
      CurrencyPolicy.forCode(row['currency_code'] as String);
  Map<String, Object?> metadata(CurrencyPolicy currency) => {
    'currency_code': currency.code,
    'currency_scale': currency.scale,
  };
  Future<Map<String, Object?>> draft(
    DatabaseExecutor db,
    EntityId id, {
    bool active = true,
  }) async {
    final rows = await db.query(
      'cart_drafts',
      where: 'id=?',
      whereArgs: [id.value],
    );
    if (rows.isEmpty) throw const AppError('m3DraftUnavailable');
    if (active && rows.single['state'] != 'active') {
      throw const AppError('m3DraftUnavailable');
    }
    return rows.single;
  }

  static List<String> _publicColumns(int schema) => [
    'id',
    'category_id',
    'name',
    'sku',
    'barcode',
    'selling_price_rupiah',
    'wholesale_price_minor',
    'stock_quantity',
    'revision',
    'stock_revision',
    'currency_code',
    'currency_scale',
    'is_deleted',
    if (schema >= 68) 'base_unit_label',
    'expiry_enabled',
    if (schema >= 9) ...[
      'size_milli',
      'size_unit',
      'shelf_location',
      'product_note',
    ],
    if (schema >= 14) ...['stock_tracking_enabled', 'reference_expiry_date'],
    if (schema >= 25) 'size_ons_milli',
    if (schema >= 58) 'product_group_id',
  ];

  /// Reads only the requested SKU's units, with the store's feature gate in
  /// the same snapshot. Direct barcode and draft writes recheck eligibility.
  static Future<List<ProductUnit>> saleUnitsOn(
    DatabaseExecutor db,
    EntityId product, {
    EntityId? unit,
  }) async => List.unmodifiable(
    (await db.rawQuery(
      '''SELECT u.* FROM product_units u
        JOIN store_feature_policy f ON f.id=1 AND f.packaging_visible=1
        WHERE u.product_id=? AND u.active=1 AND u.sale_enabled=1 ${unit == null ? '' : 'AND u.id=?'}
        ORDER BY u.label COLLATE BINARY,u.id COLLATE BINARY''',
      [product.value, if (unit != null) unit.value],
    )).map(ProductUnit.fromRow),
  );

  static List<SaleUnitSelection> decodeUnitSelections(Object? value) =>
      value == null
      ? const []
      : List.unmodifiable(
          (jsonDecode(value as String) as List)
              .cast<Map<String, dynamic>>()
              .map(SaleUnitSelection.fromJson),
        );

  /// Ranked pages fetch at most 200 public products in a few platform calls.
  /// The exact same whitelist is used by single-product reads; costs never enter
  /// a public search DTO. The caller owns one transaction and store-date proof.
  Future<List<CashierProduct>> publicProductPage(
    DatabaseExecutor db,
    List<EntityId> ids, {
    required String today,
    required int schema,
    bool includeGroupChoices = false,
    bool includeSaleUnits = false,
  }) async {
    if (ids.isEmpty) return const [];
    if (ids.length > 200) throw RangeError.range(ids.length, 1, 200);
    final values = ids.map((id) => id.value).toList(),
        marks = List.filled(ids.length, '?').join(',');
    // These reads depend only on the requested IDs and the store date. Send
    // them together to keep native round trips out of the cashier lease.
    final batch = db.batch()
      ..query(
        'products',
        columns: _publicColumns(schema),
        where: 'id IN($marks)',
        whereArgs: values,
      )
      ..query(
        'quantity_promotions',
        where:
            'product_id IN($marks) AND active=1 AND is_deleted=0${_legacyPromoPolicy(schema)}',
        whereArgs: values,
      )
      ..rawQuery(_availabilitySql(marks, schema), [today, today, ...values]);
    if (includeSaleUnits && schema >= 68) {
      batch.rawQuery(
        '''SELECT u.* FROM product_units u JOIN store_feature_policy f
        ON f.id=1 AND f.packaging_visible=1 WHERE u.product_id IN($marks)
        AND u.active=1 AND u.sale_enabled=1 ORDER BY u.label COLLATE BINARY,u.id COLLATE BINARY''',
        values,
      );
    }
    final result = await batch.apply();
    final unitsByProduct = <String, List<ProductUnit>>{};
    if (result.length > 3) {
      for (final unit in (result[3] as List).cast<Map<String, Object?>>()) {
        unitsByProduct
            .putIfAbsent(unit['product_id'] as String, () => [])
            .add(ProductUnit.fromRow(unit));
      }
    }
    final rows = (result[0] as List).cast<Map<String, Object?>>();
    final labels = await productGroupLabels(db, rows);
    final alternatives = includeGroupChoices
        ? await activeGroupAlternativesOn(db, rows)
        : const <Object?>{};
    final promotions = (result[1] as List).cast<Map<String, Object?>>();
    final promoByProduct = {
      for (final row in promotions)
        row['product_id'] as String: QuantityPromotion.fromRow(row).snapshot,
    };
    final availability = _availabilityById(
      (result[2] as List).cast<Map<String, Object?>>(),
    );
    final byId = <String, CashierProduct>{};
    for (final source in rows) {
      final row = Map<String, Object?>.of(source), id = source['id'] as String;
      if (labels[id] case final label?) row['group_display_name'] = label;
      if (alternatives.contains(row['product_group_id'])) {
        row['group_alternatives'] = 1;
      }
      row['promotion_json'] = promoByProduct[id];
      final tracked = row['stock_tracking_enabled'] != 0,
          expiry = row['expiry_enabled'] == 1;
      final saleable = _saleableQuantity(
        row,
        availability[id],
        tracked,
        expiry,
      );
      final reference = row['reference_expiry_date'] as String?;
      final expired =
          !tracked &&
          expiry &&
          reference != null &&
          reference.compareTo(today) <= 0;
      row['reference_expired'] = expired ? 1 : 0;
      byId[id] = CashierProduct(
        row,
        expired ? 0 : saleable,
        expiredStock: tracked ? availability[id]?.expired ?? 0 : 0,
        reservedStock: tracked ? availability[id]?.reserved ?? 0 : 0,
        saleUnits: List.unmodifiable(unitsByProduct[id] ?? const []),
      );
    }
    return List.unmodifiable(
      ids.map(
        (id) => byId[id.value] ?? (throw const AppError('productNotFound')),
      ),
    );
  }

  Future<Map<String, ({int eligible, int expired, int reserved})>>
  _availabilityOn(
    DatabaseExecutor db,
    List<String> ids,
    String today,
    int schema,
  ) async {
    final marks = List.filled(ids.length, '?').join(',');
    return _availabilityById(
      await db.rawQuery(_availabilitySql(marks, schema), [
        today,
        today,
        ...ids,
      ]),
    );
  }

  static String _availabilitySql(String marks, int schema) {
    final reserved = schema >= 47 ? 'COALESCE(r.quantity,0)' : '0';
    return '''SELECT b.product_id,
      SUM(CASE WHEN b.expiry_date IS NULL OR b.expiry_date>?
        THEN b.remaining_quantity-$reserved ELSE 0 END) AS eligible,
      SUM(CASE WHEN b.expiry_date<=? THEN b.remaining_quantity ELSE 0 END)
        AS expired,
      SUM($reserved) AS reserved
      FROM stock_batches b
      ${schema >= 47 ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id' : ''}
      WHERE b.product_id IN($marks) GROUP BY b.product_id''';
  }

  static Map<String, ({int eligible, int expired, int reserved})>
  _availabilityById(List<Map<String, Object?>> rows) => {
    for (final row in rows)
      row['product_id'] as String: (
        eligible: row['eligible'] as int,
        expired: row['expired'] as int,
        reserved: row['reserved'] as int,
      ),
  };

  int _saleableQuantity(
    Map<String, Object?> product,
    ({int eligible, int expired, int reserved})? batches,
    bool tracked,
    bool expiry,
  ) {
    final physical = product['stock_quantity'] as int;
    if (!tracked) return physical;
    final unreserved = physical - (batches?.reserved ?? 0);
    if (unreserved <= 0) return 0;
    final eligible = batches?.eligible ?? 0;
    // A legacy observation can have a dated lot even with tracking disabled
    // on the master record. Its physical expiry still limits saleable stock.
    final limitByLot = expiry || (batches?.expired ?? 0) > 0;
    return limitByLot && eligible < unreserved ? eligible : unreserved;
  }

  Future<CashierProduct> product(
    DatabaseExecutor db,
    EntityId id, {
    int? schemaVersion,
  }) async {
    final schema =
        schemaVersion ??
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    final batch = db.batch()
      ..query(
        'products',
        columns: _publicColumns(schema),
        where: 'id=?',
        whereArgs: [id.value],
      );
    if (schema >= 14) {
      batch.query(
        'quantity_promotions',
        where:
            'product_id=? AND active=1 AND is_deleted=0${_legacyPromoPolicy(schema)}',
        whereArgs: [id.value],
        limit: 1,
      );
    }
    final result = await batch.apply();
    final rows = (result[0] as List).cast<Map<String, Object?>>();
    if (rows.isEmpty) throw const AppError('productNotFound');
    final row = Map<String, Object?>.from(rows.single);
    final labels = await productGroupLabels(db, rows);
    if (labels[id.value] case final label?) row['group_display_name'] = label;
    if (schema >= 14) {
      final promo = (result[1] as List).cast<Map<String, Object?>>();
      row['promotion_json'] = promo.isEmpty
          ? null
          : QuantityPromotion.fromRow(promo.single).snapshot;
    }
    final tracked = row['stock_tracking_enabled'] != 0;
    final expiry = row['expiry_enabled'] == 1;
    ({int eligible, int expired, int reserved})? availability;
    if (tracked && (expiry || schema >= 47)) {
      final today = clock
          .today((await settings(db))['time_zone'] as String)
          .iso;
      availability = (await _availabilityOn(
        db,
        [id.value],
        today,
        schema,
      ))[id.value];
    }
    // Expiry is eligibility, independent of whether quantity is tracked. The
    // sentinel must not bypass a retained reference date after mode changes.
    final referenceDate = row['reference_expiry_date'] as String?;
    final referenceExpired =
        row['stock_tracking_enabled'] == 0 &&
        row['expiry_enabled'] == 1 &&
        referenceDate != null &&
        referenceDate.compareTo(
              clock.today((await settings(db))['time_zone'] as String).iso,
            ) <=
            0;
    row['reference_expired'] = referenceExpired ? 1 : 0;
    return CashierProduct(
      row,
      referenceExpired
          ? 0
          : _saleableQuantity(row, availability, tracked, expiry),
      expiredStock: tracked ? availability?.expired ?? 0 : 0,
      reservedStock: tracked ? availability?.reserved ?? 0 : 0,
    );
  }

  Future<CartSnapshot> cart(
    DatabaseExecutor db,
    EntityId id, {
    int? at,
    bool acceptAdaptive = false,
    bool previewPrices = false,
    int? expectedActiveRevision,
    Map<String, Object?>? storeSettings,
  }) async {
    final batch = db.batch()
      ..query('cart_drafts', where: 'id=?', whereArgs: [id.value])
      ..query(
        'cart_draft_items',
        where: 'draft_id=?',
        whereArgs: [id.value],
        orderBy: 'product_id COLLATE BINARY',
      )
      ..rawQuery('PRAGMA user_version');
    if (storeSettings == null) {
      batch.query('store_settings', columns: ['time_zone'], where: 'id=1');
    }
    final result = await batch.apply();
    final drafts = (result[0] as List).cast<Map<String, Object?>>();
    if (drafts.isEmpty) throw const AppError('m3DraftUnavailable');
    final row = drafts.single;
    if (expectedActiveRevision != null) {
      if (row['state'] != 'active') throw const AppError('m3DraftUnavailable');
      if (row['revision'] != expectedActiveRevision) {
        throw const AppError('m3DraftChanged');
      }
    }
    final currency = policy(row);
    final items = (result[1] as List).cast<Map<String, Object?>>();
    final schema = ((result[2] as List).single as Map).values.single as int;
    final instant = at ?? clock.milliseconds;
    final products = <String, CashierProduct>{};
    String? timeZone;
    if (items.isNotEmpty && schema >= 66) {
      final config =
          storeSettings ?? (result[3] as List).single as Map<String, Object?>;
      timeZone = config['time_zone'] as String;
      final today = clock.dateAt(instant, timeZone).iso;
      for (var offset = 0; offset < items.length; offset += 150) {
        final batch = items.skip(offset).take(150);
        for (final current in await publicProductPage(
          db,
          [for (final item in batch) EntityId(item['product_id'] as String)],
          today: today,
          schema: schema,
          includeSaleUnits: row['state'] == 'active',
        )) {
          products[current.id.value] = current;
        }
      }
    }
    final lines = <CartLine>[];
    for (final item in items) {
      final product =
          products[item['product_id']] ??
          await this.product(db, EntityId(item['product_id'] as String));
      final selections = decodeUnitSelections(item['unit_selections_json']);
      lines.add(
        CartLine(
          product,
          item['quantity'] as int,
          Money.fromStoredMinor(
            item['accepted_price_rupiah'] as int,
            currency.code,
            currency.scale,
          ),
          pricingMode: PricingMode.values.byName(
            item['pricing_mode'] as String,
          ),
          acceptedPromoJson: item['accepted_promo_json'] as String?,
          priceChoice: CartPriceChoice.values.byName(
            item['price_choice'] as String? ?? 'automatic',
          ),
          unitSelections: selections,
          unitsChanged:
              row['state'] == 'active' &&
              !selections.every((part) => product.saleUnits.any(part.matches)),
        ),
      );
    }
    final priorQuote = row['adaptive_quote_json'] as String?;
    final customerId = row['customer_id'] as String?;
    final active = row['state'] == 'active';
    final featurePolicy = schema >= 66 && active
        ? (await db.rawQuery(
            '''SELECT f.adaptive_pricing_flags,f.checkout_flags,
            f.wholesale_visible,f.profile_features
            ${schema >= 72 ? ',f.tax_enabled' : ''}
            ${schema >= 69 ? ',l.revision AS loyalty_revision,l.definition AS loyalty_definition' : ''}
            ${schema >= 70 ? ',a.revision AS admin_revision,a.definition AS admin_definition' : ''}
            FROM store_feature_policy f
            ${schema >= 69 ? 'LEFT JOIN loyalty_programs l ON l.revision=(SELECT MAX(revision) FROM loyalty_programs)' : ''}
            ${schema >= 70 ? 'LEFT JOIN administration_rules a ON a.revision=(SELECT MAX(revision) FROM administration_rules)' : ''}
            WHERE f.id=1''',
          )).single
        : null;
    final loyaltyProgram = schema >= 69 && featurePolicy != null
        ? LoyaltyService.programFrom(
            featurePolicy['loyalty_revision'] as int?,
            featurePolicy['loyalty_definition'] as String?,
          )
        : null;
    final loyaltyEnabled =
        loyaltyProgram != null &&
        (loyaltyProgram.points.enabled || loyaltyProgram.tiers.enabled);
    if (loyaltyEnabled && customerId != null && timeZone == null) {
      timeZone = (storeSettings ?? await settings(db))['time_zone'] as String;
    }
    final member = loyaltyProgram != null && customerId != null
        ? await LoyaltyService.memberOn(
            db,
            loyaltyProgram,
            customerId,
            instant,
            timeZone ?? 'Asia/Jakarta',
          )
        : null;
    final requested = row['redeem_points'] as int? ?? 0;
    final price = featurePolicy != null
        ? await const PricingRead().quoteOn(
            db,
            clock,
            lines,
            customerId,
            at: instant,
            timeZone: timeZone,
            policyOn: featurePolicy,
            loyaltyMember: member,
            forceQuote: loyaltyEnabled && member != null || requested > 0,
          )
        : null;
    final loyalty = loyaltyProgram == null
        ? null
        : LoyaltyService.quote(loyaltyProgram, member, price, requested);
    final liveQuote = loyalty?.price ?? price;
    final gifts = <({String sku, int units, String label, String product})>[];
    if (liveQuote != null && liveQuote.suggestions.isNotEmpty) {
      final ids = liveQuote.suggestions.map((s) => s.sku).toSet();
      final today = clock.dateAt(instant, timeZone!).iso;
      final products = <String, CashierProduct>{};
      final idList = ids.toList();
      for (var offset = 0; offset < idList.length; offset += 150) {
        final page = await publicProductPage(
          db,
          idList.skip(offset).take(150).map(EntityId.new).toList(),
          today: today,
          schema: schema,
        );
        products.addEntries(page.map((item) => MapEntry(item.id.value, item)));
      }
      for (final suggestion in liveQuote.suggestions) {
        final product = products[suggestion.sku];
        final quantity = liveQuote.lines[suggestion.sku]?.item.units ?? 0;
        if (product != null && product.canSell(quantity + suggestion.units)) {
          gifts.add((
            sku: suggestion.sku,
            units: suggestion.units,
            label: suggestion.label,
            product: product.displayName,
          ));
        }
      }
    }
    final live = liveQuote == null
        ? null
        : jsonEncode({
            ...quoteFacts(liveQuote, customerId),
            if (loyaltyEnabled && member != null || requested > 0)
              'loyalty': loyalty!.facts,
            if (lines.any((line) => line.unitSelections.isNotEmpty))
              'units': {
                for (final line in lines.where(
                  (line) => line.unitSelections.isNotEmpty,
                ))
                  line.product.id.value: [
                    line.product.baseUnit,
                    line.baseCount,
                    ...line.unitSelections.map((part) => part.toJson()),
                  ],
              },
          });
    if (acceptAdaptive && (priorQuote != null || live != null)) {
      await db.update(
        'cart_drafts',
        {'adaptive_quote_json': live},
        where: 'id=?',
        whereArgs: [id.value],
      );
    }
    final accepted = acceptAdaptive || previewPrices ? live : priorQuote;
    // A previously accepted retail-only basket can enter adaptive mode with
    // identical commercial facts. Any member, legacy mode, or changed price
    // still requires the normal review and payment invalidation.
    final equivalent =
        priorQuote == null &&
        liveQuote != null &&
        liveQuote.category == null &&
        !(loyaltyEnabled && member != null) &&
        requested == 0 &&
        lines.every(
          (line) =>
              line.pricingMode == PricingMode.retail &&
              line.acceptedPrice.amountMinor ==
                  line.product.price.amountMinor &&
              line.acceptedPromoJson == null &&
              liveQuote.lines[line.product.id.value]!.allocations.every(
                (part) => part.source == AdaptivePriceSource.retail,
              ),
        );
    final acceptedFacts = accepted == null
        ? equivalent
              ? quoteFacts(liveQuote, customerId)
              : null
        : jsonDecode(accepted) as Map<String, dynamic>;
    final acceptedLines = acceptedFacts?['lines'] as Map<String, Object?>?;
    final adaptive = accepted != null || live != null;
    final acceptedCartLines = <CartLine>[
      for (final line in lines)
        if (adaptive)
          CartLine(
            line.product,
            line.quantity,
            previewPrices
                ? line.reviewedBasePrice(adaptive: true)
                : line.acceptedPrice,
            pricingMode: line.pricingMode,
            priceChoice: line.priceChoice,
            acceptedPromoJson: accepted == null ? line.acceptedPromoJson : null,
            adaptive: true,
            unitSelections: line.unitSelections,
            unitsChanged: line.unitsChanged,
            adaptiveFacts:
                acceptedLines?[line.product.id.value] as Map<String, dynamic>?,
          )
        else if (previewPrices)
          CartLine(
            line.product,
            line.quantity,
            line.reviewedBasePrice(adaptive: false),
            pricingMode: line.pricingMode,
            priceChoice: line.priceChoice,
            acceptedPromoJson: line.currentPromotion?.snapshot,
            unitSelections: line.unitSelections,
            unitsChanged: line.unitsChanged,
          )
        else
          line,
    ];
    final admin = PaymentStore.adminFrom(
      featurePolicy?['admin_revision'],
      featurePolicy?['admin_definition'],
    );
    final administration =
        PaymentStore.quote(admin, currency, acceptedCartLines, {
          if (admin?.enabled == true)
            for (final line in acceptedCartLines)
              line.product.id.value:
                  (line.adaptiveFacts?['allocations'] as List? ?? const [])
                      .fold<int>(
                        0,
                        (sum, allocation) =>
                            sum + (allocation['loyaltyDiscount'] as int? ?? 0),
                      ),
        });
    TaxQuote? tax;
    var taxBlocked = false;
    ({String label, String message})? taxIssue;
    if (featurePolicy?['tax_enabled'] == 1 && acceptedCartLines.isNotEmpty) {
      try {
        tax = await TaxStore.quote(
          db,
          acceptedCartLines,
          administration?.amount,
          instant,
          currency.code,
        );
      } on TaxCheckoutIssue catch (e) {
        taxBlocked = true;
        taxIssue = (label: e.label, message: e.message);
      } on AppError catch (e) {
        if (e.message != invalidTax.message) rethrow;
        taxBlocked = true;
      }
    }
    final draftPayments = NonCashTender.decode(
      row['payment_events_json'],
      currency,
    );
    return CartSnapshot(
      adminCharge: administration,
      tax: tax,
      taxBlocked: taxBlocked,
      taxIssue: taxIssue,
      adaptiveQuote: liveQuote,
      loyalty: loyalty,
      showMemberPicker:
          loyaltyEnabled ||
          (featurePolicy != null &&
              (((featurePolicy['adaptive_pricing_flags'] as int) & 2) != 0 ||
                  ((featurePolicy['checkout_flags'] as int) & 16) != 0)),
      supportsPriceChoice: schema >= 69,
      legacyWholesale:
          featurePolicy == null ||
          (featurePolicy['adaptive_pricing_flags'] == 0 &&
              featurePolicy['wholesale_visible'] == 1),
      adaptiveUpgradeEquivalent: equivalent,
      giftSuggestions: List.unmodifiable(gifts),
      acceptedQuoteJson: accepted,
      currentQuoteJson: live,
      id: id,
      revision: row['revision'] as int,
      lines: List.unmodifiable(acceptedCartLines),
      currency: currency,
      completedId: row['completed_sale_transaction_id'] == null
          ? null
          : EntityId(row['completed_sale_transaction_id'] as String),
      input: CheckoutInput(
        taxReview: row["tax_review"] as String?,
        additionalPayments: draftPayments.skip(1).toList(growable: false),
        nonCash:
            draftPayments.firstOrNull ??
            (row['noncash_method'] == null
                ? null
                : NonCashTender(
                    NonCashMethod.values.byName(
                      row['noncash_method'] as String,
                    ),
                    Money.fromStoredMinor(
                      row['noncash_minor'] as int,
                      currency.code,
                      currency.scale,
                    ),
                  )),
        mode: PaymentMode.values.byName(row['payment_mode'] as String),
        paid: row['paid_minor'] == null
            ? null
            : Money.fromStoredMinor(
                row['paid_minor'] as int,
                currency.code,
                currency.scale,
              ),
        cash: row['cash_input'] == 1,
        tender: row['tender_minor'] == null
            ? null
            : Money(row['tender_minor'] as int, currency.code, currency.scale),
        tenderRaw: row['tender_raw'] as String? ?? '',
        tenderDetails: row['tender_details_json'] == null
            ? null
            : TenderSnapshot.decode(
                currency,
                row['tender_details_json'] as String,
              ),
        quickMode: row['tender_input_mode'] == 'quick',
        memberIntent: row['member_intent'] == 1,
        memberOptIn: row['member_opt_in'] == 1,
        memberPrepared: row['member_prepared'] == 1,
        drawerSessionId: row['drawer_session_id'] == null
            ? null
            : EntityId(row['drawer_session_id'] as String),
        changePieces: row['change_counts_json'] == null
            ? null
            : CashPieces.decode(currency, row['change_counts_json'] as String),
        customer: CustomerChoice(
          id: row['customer_id'] == null
              ? null
              : EntityId(row['customer_id'] as String),
          name: row['customer_name'] as String? ?? '',
          phone: row['customer_phone'] as String? ?? '',
          address: row['customer_address'] as String? ?? '',
        ),
      ),
    );
  }

  Future<String> fingerprint(Object payload) async => (await Sha256().hash(
    utf8.encode(jsonEncode(payload)),
  )).bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();

  /// Explicit quantity/mode changes accept the newly displayed line promo.
  /// A passive refresh never updates this snapshot: checkout still requires
  /// acceptance if a rule changed while the basket was open.
  Future<void> acceptLinePromo(
    DatabaseExecutor db,
    EntityId draftId,
    EntityId productId,
  ) async {
    if ((await db.rawQuery('PRAGMA user_version')).single.values.single as int <
        14) {
      return;
    }
    final rows = await db.query(
      'cart_draft_items',
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
    if (rows.isEmpty) return;
    final row = rows.single;
    final productNow = await product(db, productId);
    await db.update(
      'cart_draft_items',
      {
        'accepted_promo_json': acceptedLegacyPromo(
          productNow,
          row['pricing_mode'] as String,
          row['quantity'] as int,
        ),
      },
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
  }

  static String? acceptedLegacyPromo(
    CashierProduct product,
    String pricingMode,
    int quantity,
  ) {
    final promo = product.promotion;
    return pricingMode == PricingMode.retail.name &&
            promo != null &&
            quantity >= promo.minimum
        ? promo.snapshot
        : null;
  }

  /// Cashier audit contains installation/action only, no PIN/customer payload.
  Future<void> audit(DatabaseExecutor db, String action, String entity) async {
    final installation = await InstallationIdentity.current(
      db,
      clock.milliseconds,
    );
    await db.insert('audit_log', {
      'id': ids.next().value,
      'installation_id': installation,
      'mode': 'cashier',
      'action': action,
      'entity_id': entity,
      'created_at': clock.milliseconds,
    });
  }

  static const _paid = '''COALESCE((SELECT SUM(CASE WHEN p.kind='receipt' THEN
    a.amount_rupiah ELSE -a.amount_rupiah END) FROM payment_allocations a
    JOIN payments p ON p.id=a.payment_id WHERE a.sale_transaction_id=s.id),0)''';

  /// Debt reduction is a separate fact. It changes the balance without
  /// rewriting how much the customer actually paid on the original sale.
  static String saleBalancesSqlFor(int schema) {
    final adjustment = schema < 41
        ? '0'
        : '''COALESCE((SELECT SUM(r.debt_reduction_minor)
      FROM sale_returns r WHERE r.sale_transaction_id=s.id),0)''';
    return '''SELECT s.*, $_paid AS paid, $adjustment AS debt_reduction,
      s.total_rupiah-$_paid-$adjustment AS outstanding FROM sale_transactions s''';
  }

  static String debtSqlFor(int schema) =>
      '''${saleBalancesSqlFor(schema)} WHERE NOT EXISTS(
    SELECT 1 FROM sale_transaction_reversals r WHERE r.sale_transaction_id=s.id)''';

  Future<SaleReceipt> receipt(DatabaseExecutor db, EntityId id) async {
    final schema =
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    // Recovered checkout retries and protected history must still read a
    // cancelled original. It never becomes a new sale or an active debt.
    final base = saleBalancesSqlFor(schema);
    final batch = db.batch()..rawQuery('$base WHERE s.id=?', [id.value]);
    batch.query(
      'sale_transaction_reversals',
      columns: ['id'],
      where: 'sale_transaction_id=?',
      whereArgs: [id.value],
      limit: 1,
    );
    batch.query(
      'sale_transaction_items',
      columns: [
        'product_name_snapshot',
        'pricing_mode',
        'quantity',
        'unit_price_rupiah',
        'total_rupiah',
        if (schema >= 66) 'adaptive_price_json',
        if (schema >= 68) 'base_unit_snapshot',
        if (schema >= 9) ...[
          'size_milli_snapshot',
          'size_unit_snapshot',
          'shelf_location_snapshot',
          'product_note_snapshot',
        ],
        if (schema >= 25) 'size_ons_milli_snapshot',
        if (schema >= 44) 'rounding_minor',
        if (schema >= 39) ...[
          'warranty_months_snapshot',
          'warranty_started_on',
          'warranty_until',
          'warranty_time_zone',
        ],
        if (schema >= 14) ...[
          'promo_snapshot_json',
          'gross_minor',
          'discount_minor',
          'stock_tracking_snapshot',
        ],
      ],
      where: 'sale_transaction_id=?',
      whereArgs: [id.value],
      orderBy: 'id COLLATE BINARY',
    );
    if (schema >= 12) {
      batch.query(
        'checkout_tenders',
        where: 'sale_transaction_id=?',
        whereArgs: [id.value],
      );
    }
    if (schema >= 44) {
      batch
        ..query(
          'checkout_manual_payments',
          where: 'sale_transaction_id=?',
          whereArgs: [id.value],
        )
        ..query(
          'checkout_rounding',
          columns: ['discount_minor'],
          where: 'sale_transaction_id=?',
          whereArgs: [id.value],
        );
    }
    if (schema >= 69) {
      batch.query(
        'loyalty_sales',
        where: 'sale_transaction_id=?',
        whereArgs: [id.value],
      );
    }
    if (schema >= 70) {
      batch.rawQuery(
        """SELECT e.method_id,e.method_name,e.amount_minor FROM checkout_payment_links l
        JOIN payment_events e ON e.payment_id=l.payment_id
        WHERE l.sale_transaction_id=? AND e.method_kind<>'cash' ORDER BY e.ordinal""",
        [id.value],
      );
      batch.query(
        'administration_charges',
        columns: ['label', 'amount_minor'],
        where: 'sale_transaction_id=?',
        whereArgs: [id.value],
      );
    }
    final results = await batch.apply();
    List<Map<String, Object?>> rows(int index) =>
        (results[index] as List).cast<Map<String, Object?>>();
    final sales = rows(0);
    if (sales.isEmpty) throw const AppError('m3SaleUnavailable');
    final row = sales.single;
    final currency = policy(row);
    final reversed = rows(1).isNotEmpty;
    final items = rows(2);
    final tenderRows = schema >= 12 ? rows(3) : const <Map<String, Object?>>[];
    final manual = schema >= 44 ? rows(4).firstOrNull : null;
    final rounding = schema >= 44 ? rows(5).firstOrNull : null;
    final totalMinor = row['total_rupiah'] as int;
    final externalMinor = tenderRows.firstOrNull?['noncash_minor'] as int? ?? 0;
    final loyalty = schema >= 69 ? rows(6).firstOrNull : null;
    final admin = schema >= 70 ? rows(8).firstOrNull : null;
    return SaleReceipt(
      paymentNames: schema < 70 || manual != null
          ? const []
          : [
              for (final part in rows(7))
                (
                  id: part['method_id'] as String,
                  name: part['method_name'] as String,
                  amount: part['amount_minor'] as int,
                ),
            ],
      taxes: (row['tax_revision'] as int? ?? 0) > 0
          ? await db.query(
              'sale_taxes',
              where: 'sale_transaction_id=?',
              whereArgs: [id.value],
              orderBy: 'component',
            )
          : const [],
      adminLabel: admin?['label'] as String?,
      adminAmount: admin?['amount_minor'] as int? ?? 0,
      loyaltyDiscount: loyalty?['discount_minor'] as int? ?? 0,
      loyaltyRedeemed: loyalty?['redeemed'] as int? ?? 0,
      loyaltyEarned: loyalty?['initial_points'] as int? ?? 0,
      loyaltyPending: loyalty?['initially_pending'] == 1,
      nonCash: manual == null
          ? null
          : NonCashTender(
              NonCashMethod.values.byName(manual['method'] as String),
              Money.fromStoredMinor(
                externalMinor,
                currency.code,
                currency.scale,
              ),
            ),
      roundingMinor: rounding?['discount_minor'] as int? ?? 0,
      debtReductionMinor: row['debt_reduction'] as int,
      code: schema >= 40 ? await SaleReceiptCodes.readOn(db, id) : null,
      cashTender: tenderRows.isEmpty
          ? null
          : CashTender(
              Money(totalMinor - externalMinor, currency.code, currency.scale),
              Money(
                tenderRows.single['received_minor'] as int,
                currency.code,
                currency.scale,
              ),
            ),
      id: id,
      createdAt: row['created_at'] as int,
      total: Money.fromStoredMinor(
        row['total_rupiah'] as int,
        currency.code,
        currency.scale,
      ),
      paid: Money.fromStoredMinor(
        row['paid'] as int,
        currency.code,
        currency.scale,
      ),
      customerName: row['customer_name_snapshot'] as String?,
      customerPhone: row['customer_phone_snapshot'] as String?,
      reversed: reversed,
      items: List.unmodifiable(items.map(Map<String, Object?>.unmodifiable)),
    );
  }
}
