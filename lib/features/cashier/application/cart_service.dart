import '../domain/checkout_settlement.dart';
import '../../payments/application/payment_store.dart';
import '../../payments/domain/payment_rules.dart';
import '../domain/cash_tender.dart';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../domain/cashier_models.dart';
import 'cashier_store.dart';
import '../../printer/application/receipt_policy_service.dart';
import '../../pricing/application/pricing_read.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../loyalty/domain/loyalty_models.dart';
import '../../loyalty/application/loyalty_service.dart';
import '../../loyalty/application/loyalty_tiers.dart';
import '../../members/application/member_rules.dart';
import '../../members/domain/member_models.dart';
import '../domain/sale_unit_selection.dart';
import '../../inventory/domain/product_unit.dart';

/// Durable cart mutations; no stock is reserved or removed by a draft.
final class CartService {
  CartService(this.database, this.store)
    : _storeGeneration = database.generation;
  final int _storeGeneration;
  final DatabaseCoordinator database;
  final CashierStore store;
  Future<EntityId> _create(DatabaseExecutor db) async {
    final id = CashierStore.ids.next();
    await db.insert('cart_drafts', {
      'id': id.value,
      'created_at': store.clock.milliseconds,
      'updated_at': store.clock.milliseconds,
      ...store.metadata(store.policy(await store.settings(db))),
    });
    await db.update('cashier_state', {'draft_id': id.value}, where: 'id=1');
    return id;
  }

  /// Recovery follows the pointer even when its draft is completed. UI must
  /// acknowledge the stored receipt before starting another basket.
  Future<CartSnapshot> open() => database.transaction((dbTxn) async {
    final pointer =
        (await dbTxn.query('cashier_state')).single['draft_id'] as String?;
    EntityId? id = pointer == null ? null : EntityId(pointer);
    if (database.schemaVersion >= 36) {
      final pending = await ReceiptPolicyService.pendingOn(dbTxn);
      if (pending != null) {
        final row = (await dbTxn.query(
          'sale_transactions',
          columns: ['draft_id'],
          where: 'id=?',
          whereArgs: [pending],
        )).single;
        id = EntityId(row['draft_id'] as String);
        await dbTxn.update('cashier_state', {
          'draft_id': id.value,
        }, where: 'id=1');
        return store.cart(dbTxn, id);
      }
    }
    if (id == null) {
      final old = await dbTxn.query(
        'cart_drafts',
        where: "state='active'",
        orderBy: 'updated_at DESC,id COLLATE BINARY DESC',
        limit: 1,
      );
      id = old.isEmpty
          ? await _create(dbTxn)
          : EntityId(old.single['id'] as String);
      await dbTxn.update('cashier_state', {
        'draft_id': id.value,
      }, where: 'id=1');
    }
    return store.cart(dbTxn, id);
  }, expectedGeneration: _storeGeneration);
  Future<CartSnapshot> read(EntityId id) =>
      database.read((db) => store.cart(db, id));

  /// Intended after acknowledgement only. Do not silently replace a live draft.
  Future<CartSnapshot> next(EntityId completedId) => store.write(database, (
    dbTxn,
  ) async {
    final pointer = (await dbTxn.query('cashier_state')).single['draft_id'];
    if (pointer != completedId.value) throw const AppError('m3DraftChanged');
    final old = await store.draft(dbTxn, completedId, active: false);
    if (old['state'] != 'completed') throw const AppError('m3DraftUnavailable');
    if (database.schemaVersion >= 36) {
      await ReceiptPolicyService.requireNoPendingOn(dbTxn);
    }
    return store.cart(dbTxn, await _create(dbTxn));
  });
  Future<void> _changed(
    DatabaseExecutor db,
    EntityId id,
    int revision, {
    required bool resetCash,
    bool resetChange = false,
  }) async {
    await db.update(
      'cart_drafts',
      {
        'revision': revision + 1,
        'updated_at': store.clock.milliseconds,
        // An explicit merchandise edit resets the cash editor. External
        // entries survive for reconciliation until the basket is cleared.
        if (resetCash) ...{
          'paid_minor': null,
          if (database.schemaVersion >= 12) ...{
            'cash_input': 1,
            'tender_minor': null,
            'tender_raw': '',
          },
          if (database.schemaVersion >= 21) 'tender_details_json': null,
        },
        if ((resetCash || resetChange) && database.schemaVersion >= 24)
          'change_counts_json': null,
      },
      where: 'id=?',
      whereArgs: [id.value],
    );
  }

  Future<void> _afterEdit(
    DatabaseExecutor db,
    CartSnapshot before, {
    bool resetCash = true,
  }) async {
    final after = await store.cart(db, before.id);
    if (!before.hasSameBasket(after) ||
        before.currentQuoteJson != after.currentQuoteJson) {
      await _changed(
        db,
        before.id,
        before.revision,
        resetCash: resetCash,
        resetChange: true,
      );
    }
  }

  Future<CartSnapshot> add(
    EntityId draftId,
    EntityId productId, {
    void Function()? requireIntent,
    int units = 1,
    ProductUnit? selectedUnit,
  }) => store.write(database, (dbTxn) async {
    final draft = await store.draft(dbTxn, draftId);
    final product = await store.product(
      dbTxn,
      productId,
      schemaVersion: database.schemaVersion,
    );
    if (product.archived) {
      throw const AppError('productIsArchivedRestoreItFirst');
    }
    final rows = await dbTxn.query(
      'cart_draft_items',
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
    Quantity.positive(units);
    final old = rows.firstOrNull;
    final parts = CashierStore.decodeUnitSelections(
      old?['unit_selections_json'],
    );
    if (selectedUnit != null || parts.isNotEmpty) {
      if (database.schemaVersion < 68) {
        throw const AppError('m511UnitsDisabled');
      }
      final currentUnits = await CashierStore.saleUnitsOn(dbTxn, productId);
      if (!parts.every((part) => currentUnits.any(part.matches))) {
        throw const AppError('m511UnitChanged');
      }
      if (selectedUnit != null) {
        final current = currentUnits
            .where((unit) => unit.id == selectedUnit.id)
            .firstOrNull;
        if (current == null) throw const AppError('m511UnitUnavailable');
        if (!SaleUnitSelection(selectedUnit, units).matches(current)) {
          throw const AppError('m511UnitChanged');
        }
        final next = {for (final part in parts) part.unit.id.value: part};
        final previous = next[current.id.value]?.count ?? 0;
        next[current.id.value] = SaleUnitSelection(
          current,
          checkedNonNegative(BigInt.from(previous) + BigInt.from(units)),
        );
        final base =
            (old?['quantity'] as int? ?? 0) -
            parts.fold<int>(0, (sum, part) => sum + part.baseQuantity);
        return _updateComposition(
          dbTxn,
          draftId,
          draft,
          product,
          old,
          base,
          next.values,
        );
      }
    }
    final quantity = checkedNonNegative(
      BigInt.from(rows.firstOrNull?['quantity'] as int? ?? 0) +
          BigInt.from(units),
    );
    if (!product.canSell(quantity)) {
      throw const AppError('insufficientSaleableStock');
    }
    // The product and line are already known inside this transaction. Capture
    // the legacy promotion in the same write as the updated quantity.
    final changes = {
      'quantity': quantity,
      if (database.schemaVersion >= 14)
        'accepted_promo_json': CashierStore.acceptedLegacyPromo(
          product,
          rows.firstOrNull?['pricing_mode'] as String? ??
              PricingMode.retail.name,
          quantity,
        ),
    };
    if (rows.isEmpty) {
      await dbTxn.insert('cart_draft_items', {
        'draft_id': draftId.value,
        'product_id': productId.value,
        ...changes,
        'accepted_price_rupiah': product.price.amountMinor,
        'product_revision': product.revision,
      });
    } else {
      await dbTxn.update(
        'cart_draft_items',
        changes,
        where: 'draft_id=? AND product_id=?',
        whereArgs: [draftId.value, productId.value],
      );
    }
    await _changed(dbTxn, draftId, draft['revision'] as int, resetCash: true);
    final result = await store.cart(dbTxn, draftId, acceptAdaptive: true);
    result.total; // Validate cap/metadata before committing the mutation.
    return result;
  }, requireIntent: requireIntent);
  Future<CartSnapshot> quantity(
    EntityId draftId,
    EntityId productId,
    int quantity,
  ) => store.write(database, (dbTxn) async {
    Quantity.positive(quantity);
    await store.draft(dbTxn, draftId);
    final before = await store.cart(dbTxn, draftId);
    if (before.lines.any(
      (line) => line.product.id == productId && line.unitSelections.isNotEmpty,
    )) {
      throw const AppError('m511UnitChanged');
    }
    final product = await store.product(dbTxn, productId);
    if (!product.canSell(quantity)) {
      throw const AppError('insufficientSaleableStock');
    }
    final changed = await dbTxn.update(
      'cart_draft_items',
      {'quantity': quantity},
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
    if (changed != 1) throw const AppError('m3DraftChanged');
    await store.acceptLinePromo(dbTxn, draftId, productId);
    await _afterEdit(dbTxn, before);
    final result = await store.cart(dbTxn, draftId, acceptAdaptive: true);
    result.total;
    return result;
  });

  /// Replaces one SKU's unit mix explicitly. Resolve all identities and guard
  /// the basket revision before changing aggregate stock or payment inputs.
  Future<CartSnapshot> setComposition(
    EntityId draftId,
    EntityId productId,
    int expectedRevision,
    int base,
    List<SaleUnitSelection> parts,
  ) => store.write(database, (dbTxn) async {
    if (database.schemaVersion < 68) throw const AppError('m511UnitsDisabled');
    final draft = await store.draft(dbTxn, draftId);
    if (draft['revision'] != expectedRevision) {
      throw const AppError('m3DraftChanged');
    }
    final product = await store.product(
      dbTxn,
      productId,
      schemaVersion: database.schemaVersion,
    );
    final rows = await dbTxn.query(
      'cart_draft_items',
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
    final current = await CashierStore.saleUnitsOn(dbTxn, productId);
    final matched = <SaleUnitSelection>[];
    final seen = <EntityId>{};
    for (final part in parts) {
      Quantity.positive(part.count);
      final live = current.where(part.matches).firstOrNull;
      if (live == null || !seen.add(live.id)) {
        throw const AppError('m511UnitChanged');
      }
      matched.add(SaleUnitSelection(live, part.count));
    }
    return _updateComposition(
      dbTxn,
      draftId,
      draft,
      product,
      rows.firstOrNull,
      base,
      matched,
    );
  });

  Future<CartSnapshot> _updateComposition(
    Transaction db,
    EntityId draftId,
    Map<String, Object?> draft,
    CashierProduct product,
    Map<String, Object?>? previous,
    int base,
    Iterable<SaleUnitSelection> selections,
  ) async {
    final parts = selections.toList()
      ..sort((a, b) => a.unit.id.value.compareTo(b.unit.id.value));
    final total = checkedNonNegative(
      parts.fold(
        BigInt.from(Quantity(base).value),
        (sum, part) => sum + BigInt.from(part.baseQuantity),
      ),
    );
    Quantity.positive(total);
    if (!product.canSell(total)) {
      throw const AppError('insufficientSaleableStock');
    }
    final changes = {
      'quantity': total,
      'unit_selections_json': parts.isEmpty
          ? null
          : jsonEncode(parts.map((part) => part.toJson()).toList()),
      'pricing_mode': PricingMode.retail.name,
      'accepted_promo_json': CashierStore.acceptedLegacyPromo(
        product,
        PricingMode.retail.name,
        total,
      ),
      'accepted_price_rupiah': product.price.amountMinor,
      'product_revision': product.revision,
    };
    if (previous == null) {
      await db.insert('cart_draft_items', {
        'draft_id': draftId.value,
        'product_id': product.id.value,
        ...changes,
      });
    } else {
      await db.update(
        'cart_draft_items',
        changes,
        where: 'draft_id=? AND product_id=?',
        whereArgs: [draftId.value, product.id.value],
      );
    }
    await _changed(db, draftId, draft['revision'] as int, resetCash: true);
    final result = await store.cart(db, draftId, acceptAdaptive: true);
    result.total;
    return result;
  }

  /// Explicit manual mode selection applies to the whole product line. Never
  /// fall back from a removed wholesale price; cashier must choose retail/remove.
  Future<CartSnapshot> pricing(
    EntityId draftId,
    EntityId productId,
    PricingMode mode,
  ) => store.write(database, (dbTxn) async {
    await store.draft(dbTxn, draftId);
    final before = await store.cart(dbTxn, draftId);
    final product = await store.product(dbTxn, productId);
    if (before.adaptive) throw const AppError('m3PricesChanged');
    final price = mode == PricingMode.wholesale
        ? product.wholesalePrice
        : product.price;
    if (price == null) throw const AppError('m31WholesaleUnavailable');
    final changed = await dbTxn.update(
      'cart_draft_items',
      {
        'pricing_mode': mode.name,
        'accepted_price_rupiah': price.amountMinor,
        'product_revision': product.revision,
      },
      where: 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, productId.value],
    );
    if (changed != 1) throw const AppError('m3DraftChanged');
    await store.acceptLinePromo(dbTxn, draftId, productId);
    await _afterEdit(dbTxn, before, resetCash: false);
    final result = await store.cart(dbTxn, draftId);
    result.total;
    return result;
  });

  /// Store the price preference independently of the physical SKU composition.
  Future<CartSnapshot> priceChoice(
    EntityId id,
    EntityId productId,
    CartPriceChoice choice, {
    bool wholesale = false,
  }) => store.write(database, (dbTxn) async {
    final draft = await store.draft(dbTxn, id);
    final before = await store.cart(dbTxn, id);
    final line = before.lines
        .where((line) => line.product.id == productId)
        .firstOrNull;
    if (line == null) throw const AppError('m3DraftChanged');
    final price =
        wholesale &&
            before.legacyWholesale &&
            choice == CartPriceChoice.automatic
        ? line.product.wholesalePrice
        : wholesale
        ? null
        : line.product.price;
    if (price == null) throw const AppError('m31WholesaleUnavailable');
    final legacyMode = wholesale ? PricingMode.wholesale : PricingMode.retail;
    if (line.priceChoice == choice && line.pricingMode == legacyMode) {
      return before;
    }
    await dbTxn.update(
      'cart_draft_items',
      {
        'price_choice': choice.name,
        'pricing_mode': legacyMode.name,
        'accepted_price_rupiah': price.amountMinor,
        'product_revision': line.product.revision,
      },
      where: 'draft_id=? AND product_id=?',
      whereArgs: [id.value, productId.value],
    );
    await store.acceptLinePromo(dbTxn, id, productId);
    await _changed(
      dbTxn,
      id,
      draft['revision'] as int,
      resetCash: false,
      resetChange: true,
    );
    return store.cart(dbTxn, id, acceptAdaptive: true);
  }, expectedGeneration: _storeGeneration);

  Future<CartSnapshot> redeem(
    EntityId id,
    int revision,
    int points,
  ) => store.write(database, (dbTxn) async {
    if (points < 0 || points > maxLoyaltyPoints) throw unavailableRedemption;
    final draft = await store.draft(dbTxn, id);
    if (draft['revision'] != revision) throw const AppError('m3DraftChanged');
    final before = await store.cart(dbTxn, id);
    if (points > 0 && (before.priceChanged || before.loyalty?.member == null)) {
      throw unavailableRedemption;
    }
    if (draft['redeem_points'] == points) return before;
    await dbTxn.update(
      'cart_drafts',
      {'redeem_points': points},
      where: 'id=?',
      whereArgs: [id.value],
    );
    await _changed(dbTxn, id, revision, resetCash: false, resetChange: true);
    final updated = await store.cart(dbTxn, id, acceptAdaptive: true);
    if (updated.loyalty?.blocked == true) throw unavailableRedemption;
    return updated;
  }, expectedGeneration: _storeGeneration);

  Future<(CartSnapshot, CartUndo)> remove(
    EntityId draftId, {
    EntityId? productId,
  }) => store.write(database, (dbTxn) async {
    final draft = await store.draft(dbTxn, draftId);
    final rows = await dbTxn.query(
      'cart_draft_items',
      where: 'draft_id=?',
      whereArgs: [draftId.value],
    );
    final removed = await dbTxn.delete(
      'cart_draft_items',
      where: productId == null ? 'draft_id=?' : 'draft_id=? AND product_id=?',
      whereArgs: [draftId.value, if (productId != null) productId.value],
    );
    final revision = draft['revision'] as int;
    if (removed > 0) {
      await _changed(dbTxn, draftId, revision, resetCash: true);
      if (removed == rows.length && database.schemaVersion >= 44) {
        await dbTxn.update(
          'cart_drafts',
          {
            'noncash_method': null,
            'noncash_minor': null,
            if (database.schemaVersion >= 70) 'payment_events_json': null,
          },
          where: 'id=?',
          whereArgs: [draftId.value],
        );
      }
    }
    return (
      await store.cart(dbTxn, draftId, acceptAdaptive: true),
      CartUndo(
        draftId,
        removed > 0 ? revision + 1 : -1,
        store.clock.elapsedMilliseconds + 5000,
        List.unmodifiable(rows.map(Map<String, Object?>.unmodifiable)),
      ),
    );
  });
  Future<CartSnapshot> undo(CartUndo token) =>
      store.write(database, (dbTxn) async {
        final draft = await store.draft(dbTxn, token.draftId);
        if (draft['revision'] != token.expectedRevision ||
            store.clock.elapsedMilliseconds > token.expiresAt) {
          throw const AppError('m3UndoExpired');
        }
        await dbTxn.delete(
          'cart_draft_items',
          where: 'draft_id=?',
          whereArgs: [token.draftId.value],
        );
        for (final row in token.lines) {
          await dbTxn.insert('cart_draft_items', row);
        }
        await _changed(
          dbTxn,
          token.draftId,
          token.expectedRevision,
          resetCash: true,
        );
        // Restored accepted prices stay unchanged; current stock/price warnings
        // accompany the draft, and checkout always revalidates independently.
        return store.cart(dbTxn, token.draftId);
      });

  /// Show the same merchandise, administration and tax calculation used by
  /// acceptance without changing the draft or authorizing a payment.
  Future<CartSnapshot> previewPrices(EntityId id, int revision) => store.read(
    database,
    (db) => store.cart(
      db,
      id,
      previewPrices: true,
      expectedActiveRevision: revision,
    ),
  );

  Future<CartSnapshot> acceptPrices(
    EntityId id,
    int expectedRevision, {
    String? expectedQuote,
    CartSnapshot? reviewed,
  }) => store.write(database, (dbTxn) async {
    final draft = await store.draft(dbTxn, id);
    if (draft['revision'] != expectedRevision) {
      throw const AppError('m3DraftChanged');
    }
    final at = store.clock.milliseconds;
    final current = await store.cart(dbTxn, id, at: at);
    if (expectedQuote != null && expectedQuote != current.currentQuoteJson) {
      throw const AppError('m3PricesChanged');
    }
    for (final line in current.lines) {
      if (line.unitsChanged) throw const AppError('m511UnitChanged');
      if (line.product.archived) {
        throw const AppError('productIsArchivedRestoreItFirst');
      }
      if (reviewed != null && line.unavailable) {
        throw const AppError('insufficientSaleableStock');
      }
      await dbTxn.update(
        'cart_draft_items',
        {
          'accepted_price_rupiah': line
              .reviewedBasePrice(adaptive: current.adaptive)
              .amountMinor,
          'product_revision': line.product.revision,
        },
        where: 'draft_id=? AND product_id=?',
        whereArgs: [id.value, line.product.id.value],
      );
      await store.acceptLinePromo(dbTxn, id, line.product.id);
    }

    final result = await store.cart(dbTxn, id, at: at, acceptAdaptive: true);
    if (reviewed != null && !reviewed.matchesPriceReview(result)) {
      throw const AppError('m3PricesChanged');
    }
    if (!current.priceChanged && current.hasSameBasket(result)) return result;
    // Tender is evidence entered by the cashier. The new revision invalidates
    // old external review; change composition belongs to the previous total.
    await _changed(
      dbTxn,
      id,
      current.revision,
      resetCash: false,
      resetChange: true,
    );
    return store.cart(dbTxn, id, at: at);
  }, expectedGeneration: _storeGeneration);

  /// Preserve the identity on the existing draft and reprice before payment.
  Future<CartSnapshot> selectMember(EntityId id, CustomerChoice choice) =>
      store.write(database, (dbTxn) async {
        final row = await store.draft(dbTxn, id);
        if (!choice.prepared &&
            row['customer_id'] == choice.id?.value &&
            row['member_intent'] == (choice.id != null ? 1 : 0)) {
          return store.cart(dbTxn, id);
        }
        final member = choice.id == null
            ? null
            : (await dbTxn.query(
                'customers',
                where: 'id=? AND is_deleted=0',
                whereArgs: [choice.id!.value],
              )).firstOrNull;
        if (choice.id != null && member == null) {
          throw const AppError('m571SelectMember');
        }
        final prepared = choice.prepared && choice.id == null
            ? await MemberRules.prepareOn(
                dbTxn,
                MemberInput(
                  name: choice.name,
                  phone: choice.phone,
                  address: choice.address,
                ),
                (await store.settings(dbTxn))['phone_region'] as String,
              )
            : null;
        await dbTxn.update(
          'cart_drafts',
          {
            'customer_id': choice.id?.value,
            'customer_name': prepared?.name ?? member?['name'] ?? '',
            'customer_phone': prepared?.phone ?? member?['phone_number'] ?? '',
            'customer_address': prepared?.address ?? member?['address'] ?? '',
            'member_intent': member != null || prepared != null ? 1 : 0,
            'member_opt_in': member != null || prepared != null ? 1 : 0,
            'member_prepared': prepared == null ? 0 : 1,
            if (database.schemaVersion >= 69) 'redeem_points': 0,
          },
          where: 'id=?',
          whereArgs: [id.value],
        );
        if (database.schemaVersion >= 69 && choice.id != null) {
          final program = await LoyaltyService.programOn(dbTxn);
          if (program.tiers.enabled) {
            final zone = (await store.settings(dbTxn))['time_zone'] as String;
            await LoyaltyTiers.evaluate(
              dbTxn,
              program,
              choice.id!.value,
              store.clock.milliseconds,
              zone,
              persist: true,
            );
          }
        }
        await _changed(
          dbTxn,
          id,
          row['revision'] as int,
          resetCash: false,
          resetChange: true,
        );
        return store.cart(dbTxn, id, acceptAdaptive: true);
      }, expectedGeneration: _storeGeneration);

  /// Persist canonical payment input BEFORE checkout. Invalid text remains in
  /// the form controller; a failed SQL checkout cannot discard its valid input.
  Future<void> saveInput(
    EntityId id,
    int revision,
    CheckoutInput input, {
    void Function()? onLeaseAcquired,
  }) => store.write(
    database,
    (dbTxn) async {
      final draft = await store.draft(dbTxn, id, active: false);
      if (draft['revision'] != revision) throw const AppError('m3DraftChanged');
      if (draft['state'] == 'completed') return;
      if (draft['state'] != 'active') {
        throw const AppError('m3DraftUnavailable');
      }

      final previousMember = draft['customer_id'] as String?;
      final nextMember = input.customer.id?.value;
      String? updatedQuote;
      if (draft['adaptive_quote_json'] case final String saved
          when previousMember != nextMember) {
        if ((draft['redeem_points'] as int? ?? 0) > 0 ||
            (jsonDecode(saved) as Map)['loyalty'] != null ||
            (database.schemaVersion >= 69 &&
                nextMember != null &&
                await LoyaltyService.programOn(
                  dbTxn,
                ).then((p) => p.points.enabled || p.tiers.enabled)) ||
            await PricingRead.memberCategoryOn(dbTxn, previousMember) != null ||
            await PricingRead.memberCategoryOn(dbTxn, nextMember) != null) {
          throw const AppError('m3PricesChanged');
        }
        // A general member does not affect totals or allocation. Retain the
        // accepted commercial facts for legacy callers that save payment input.
        final facts = jsonDecode(saved) as Map<String, dynamic>;
        updatedQuote = jsonEncode({...facts, 'customer': nextMember});
      }
      final policy = store.policy(draft);
      final parts = input.externalPayments;
      if (parts.length > 8 ||
          parts.length > 1 && input.nonCash == null ||
          parts.any(
            (part) =>
                part.amount.currencyCode != policy.code ||
                part.amount.scale != policy.scale ||
                part.amount.amountMinor <= 0,
          ) ||
          database.schemaVersion < 70 &&
              (parts.length > 1 ||
                  parts.any((part) => part.instrumentId != null))) {
        throw const AppError('m3InvalidPayment');
      }
      final external = input.nonCash;
      if (database.schemaVersion >= 70 &&
          parts.any((part) => part.method == NonCashMethod.qris) &&
          !(await PaymentStore.capabilities(dbTxn)).qris) {
        final previous = NonCashTender.decode(
          draft['payment_events_json'],
          policy,
        );
        final sameLegacy =
            parts.length == 1 &&
            external?.id == 'qris' &&
            (previous.length == 1 &&
                    previous.single.id == 'qris' &&
                    previous.single.amount.amountMinor ==
                        external?.amount.amountMinor ||
                draft['noncash_method'] == 'qris' &&
                    draft['noncash_minor'] == external?.amount.amountMinor);
        if (!sameLegacy) throw paymentChanged;
      }
      if (external != null &&
          (!input.cash ||
              database.schemaVersion < 44 ||
              external.amount.currencyCode != policy.code ||
              external.amount.scale != policy.scale ||
              external.amount.amountMinor <= 0)) {
        throw const AppError('m3InvalidPayment');
      }
      if (database.schemaVersion >= 22 &&
          (input.customer.address.length > 4096 ||
              input.customer.phone.length > 128 ||
              input.customer.name.length > 200)) {
        throw const AppError('m53MemberFieldsInvalid');
      }
      if (input.paid != null &&
          (input.paid!.currencyCode != policy.code ||
              input.paid!.scale != policy.scale)) {
        throw const AppError('currencyMismatch');
      }
      if (input.cash) {
        final digits = TenderDigits(policy, input.tenderRaw);
        if (input.tender != null &&
            (input.tender!.currencyCode != policy.code ||
                input.tender!.scale != policy.scale ||
                digits.money?.amountMinor != input.tender!.amountMinor)) {
          throw const AppError('m3InvalidPayment');
        }
      }
      if (input.tenderDetails != null) {
        final details = input.tenderDetails!;
        if (!input.cash ||
            details.currency.code != policy.code ||
            details.currency.scale != policy.scale ||
            details.raw != input.tenderRaw ||
            details.money?.amountMinor != input.tender?.amountMinor) {
          throw const AppError('m3InvalidPayment');
        }
      }
      if (input.changePieces != null) {
        if (!input.cash) throw const AppError('m3InvalidPayment');
        Money(
          0,
          policy.code,
          policy.scale,
        ).compatible(input.changePieces!.total);
      }
      if (input.drawerSessionId != null && !input.cash) {
        throw const AppError('m3InvalidPayment');
      }
      if (input.drawerSessionId != null && database.schemaVersion >= 24) {
        final rows = await dbTxn.query(
          'cash_drawer_sessions',
          columns: ['currency_code', 'currency_scale'],
          where: 'id=?',
          whereArgs: [input.drawerSessionId!.value],
          limit: 2,
        );
        if (rows.length != 1 ||
            rows.single['currency_code'] != policy.code ||
            rows.single['currency_scale'] != policy.scale) {
          throw const AppError('currencyMismatch');
        }
      }
      await dbTxn.update(
        'cart_drafts',
        {
          'adaptive_quote_json': ?updatedQuote,
          if (database.schemaVersion >= 72) 'tax_review': input.taxReview,
          if (database.schemaVersion >= 70)
            'payment_events_json': NonCashTender.encode(parts),
          if (database.schemaVersion >= 44) ...{
            'noncash_method':
                external?.instrumentId == null && parts.length == 1
                ? external?.method.name
                : null,
            'noncash_minor': external?.instrumentId == null && parts.length == 1
                ? external?.amount.amountMinor
                : null,
          },
          if (database.schemaVersion >= 21)
            'tender_details_json': input.tenderDetails?.encode(),
          if (database.schemaVersion >= 24) ...{
            'drawer_session_id': input.drawerSessionId?.value,
            'change_counts_json': input.changePieces?.encode(),
          },
          if (database.schemaVersion >= 22) ...{
            'member_intent': input.memberIntent ? 1 : 0,
            'member_opt_in': (input.memberOptIn ?? input.memberIntent) ? 1 : 0,
            'customer_address': input.customer.address.trim(),
            if (database.schemaVersion >= 62)
              'member_prepared': input.memberPrepared ? 1 : 0,
          },
          if (database.schemaVersion >= 12) ...{
            'cash_input': input.cash ? 1 : 0,
            'tender_minor': input.tender?.amountMinor,
            'tender_raw': input.tenderRaw,
            'tender_input_mode': input.quickMode ? 'quick' : 'numpad',
          },
          'payment_mode': input.mode.name,
          'paid_minor': input.paid?.amountMinor,
          'customer_id': input.customer.id?.value,
          'customer_name': input.customer.name.trim(),
          'customer_phone': input.customer.phone.trim(),
        },
        where: 'id=?',
        whereArgs: [id.value],
      );
    },
    expectedGeneration: _storeGeneration,
    onLeaseAcquired: onLeaseAcquired,
  );
}
