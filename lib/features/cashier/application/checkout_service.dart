import '../../tax/application/tax_store.dart';
import 'dart:convert';
import '../../payments/application/payment_store.dart';
import '../../payments/domain/payment_rules.dart';
import '../../../core/domain/contact_validation.dart';
import '../../../core/domain/warranty_term.dart';
import '../../settings/application/settings_service.dart';
import '../../cash_drawer/application/cash_payment_posting.dart';
import '../../members/application/member_rules.dart';
import '../../settings/domain/store_profile.dart';
import '../../settings/domain/store_ui_preferences.dart';
import '../../members/domain/member_models.dart';
import '../domain/cash_tender.dart';
import '../../pricing/domain/pricing_sale_facts.dart';
import '../../pricing/application/pricing_read.dart';
import '../../loyalty/application/loyalty_service.dart';
import '../../loyalty/domain/loyalty_models.dart';
import '../domain/checkout_settlement.dart';
import 'cash_rounding_service.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/schema.dart';
import '../../inventory/domain/stock_rules.dart';
import '../domain/cashier_models.dart';
import 'cashier_store.dart';
import 'sale_receipt_codes.dart';
import '../../printer/application/receipt_snapshots.dart';
import '../../printer/application/receipt_policy_service.dart';

/// A checkout is one local SQL transaction. Draft identity is the durable
/// checkout key; retry reads immutable result before looking at current stock.
final class CheckoutService {
  CheckoutService(
    this.database,
    this.store, {
    this.testStage,
    this.onSubmitActivity,
  });
  final void Function(bool busy)? onSubmitActivity;
  Future<MemberIdentityMode> memberIdentityMode() =>
      database.read(MemberRules.identityOn);

  Future<(MemberIdentityMode, StoreUiPreferences)> memberOptions() =>
      database.read((db) async {
        final row = (await db.query(
          'store_feature_policy',
          columns: ['member_identity_mode', 'checkout_flags'],
          where: 'id=1',
        )).single;
        return (
          MemberIdentityMode.values.byName(
            row['member_identity_mode'] as String,
          ),
          StoreUiPreferences.fromFlags(
            0,
            checkout: row['checkout_flags'] as int,
          ),
        );
      });

  /// Validate a new member draft without writing a customer. Checkout repeats
  /// the same identity checks inside the sale transaction.
  Future<MemberInput> prepareMember(EntityId draftId, MemberInput input) =>
      store.read(database, (db) async {
        await store.draft(db, draftId);
        final region = (await store.settings(db))['phone_region'] as String;
        return MemberRules.prepareOn(db, input, region);
      });

  final DatabaseCoordinator database;
  final CashierStore store;

  /// Deterministic fault injection for isolated SQL tests, never device work.
  final Future<void> Function(String stage)? testStage;
  Future<void> _stage(String name) async {
    await testStage?.call(name);
  }

  Future<List<PaymentInstrument>> paymentMethods({bool forRepayment = false}) =>
      database.schemaVersion < 70
      ? Future.value([PaymentInstrument.qris, PaymentInstrument.transfer])
      : store.read(
          database,
          (db) => PaymentStore.choicesOn(db, forRepayment: forRepayment),
        );

  Future<SaleReceipt> receipt(EntityId id) =>
      database.read((db) => store.receipt(db, id));

  /// A null result proves that this draft is still active and has no sale.
  /// An unavailable or replaced workspace does not establish an outcome.
  Future<SaleReceipt?> checkoutResult(EntityId draftId, int generation) =>
      store.read(database, (db) async {
        if (database.generation != generation) {
          throw const AppError('m3DraftUnavailable');
        }
        await _stage('checkingResult');
        final draft = await store.draft(db, draftId, active: false);
        final existing = (await db.query(
          'sale_transactions',
          columns: ['id', 'draft_id'],
          where: 'checkout_key=?',
          whereArgs: [draftId.value],
          limit: 1,
        )).singleOrNull;
        final completed = draft['completed_sale_transaction_id'];
        if (draft['state'] == 'active' &&
            existing == null &&
            completed == null) {
          return null;
        }
        if (draft['state'] != 'completed' ||
            existing == null ||
            existing['draft_id'] != draftId.value ||
            existing['id'] != completed) {
          throw const AppError('m3DraftUnavailable');
        }
        return store.receipt(db, EntityId(completed as String));
      });

  /// Scanning resolves a committed local sale without producing an inventory
  /// or financial mutation. A lock transition invalidates the pending read.
  Future<SaleReceipt> receiptFromReference(String code) =>
      store.read(database, (db) async {
        final id = await SaleReceiptCodes.resolveOn(
          db,
          code,
          codesEnabled: database.schemaVersion >= 40,
        );
        return store.receipt(db, id);
      });

  ({String proof, String token})? _pricingWarning;

  Future<String> _hash(
    EntityId draftId,
    int revision,
    CheckoutInput input,
  ) => store.fingerprint([
    if (input.adaptiveWarning != null) ...[
      'pricing-warning-v1',
      input.adaptiveWarning,
    ],
    if (input.taxReview != null) ...['tax-v1', input.taxReview],
    if (input.adminReview != null) ...['administration-v1', input.adminReview],
    if (input.additionalPayments.isNotEmpty ||
        input.nonCash?.instrumentId != null) ...[
      'payment-events-v1',
      NonCashTender.encode(input.externalPayments),
      for (final part in input.additionalPayments) part.reviewed.toString(),
    ],
    if (input.nonCash case final external?) ...[
      'manual-payment-v1',
      external.method.name,
      external.amount.amountMinor,
      external.amount.currencyCode,
      external.amount.scale,
      external.reviewed?.draftId,
      external.reviewed?.revision,
      external.reviewed?.subtotal,
      external.reviewed?.finalTotal,
      external.reviewed?.roundingRevision,
    ],
    if (input.roundingRevision != null) ...[
      'cash-rounding-v1',
      input.roundingRevision,
      input.roundingMinor,
    ],
    if (input.drawerSessionId != null || input.changePieces != null) ...[
      'drawer-v1',
      input.drawerSessionId?.value,
      input.changePieces?.encode(),
    ],
    if (input.memberIntent) ...[
      'member-v1',
      input.customer.id?.value,
      input.customer.name.trim(),
      input.customer.phone.trim(),
      input.customer.address.trim(),
    ],
    if (input.tenderDetails != null) ...[
      'tender-composition-v1',
      input.tenderDetails!.financialValues,
    ],
    if (input.cash) ...[
      'cash-v1',
      input.tender?.amountMinor,
      input.tender?.currencyCode,
      input.tender?.scale,
      input.customer.id?.value,
      input.customer.name.trim(),
      input.customer.phone.trim(),
    ],
    draftId.value,
    revision,
    input.mode.name,
    input.mode == PaymentMode.partial ? input.paid?.amountMinor : null,
    input.mode == PaymentMode.partial ? input.paid?.currencyCode : null,
    input.mode == PaymentMode.partial ? input.paid?.scale : null,
    input.mode == PaymentMode.paid ? null : input.customer.id?.value,
    input.mode == PaymentMode.paid ? '' : input.customer.name.trim(),
    input.mode == PaymentMode.paid ? '' : input.customer.phone.trim(),
  ]);

  /// FEFO allocation streams bounded batches. Dated batches precede undated;
  /// expiry day is excluded in the shop timezone. Undated lots retain FIFO.
  Future<void> _batches(
    Transaction dbTxn,
    Map<String, Object?> product,
    int quantity,
    EntityId itemId,
  ) async {
    final expiry =
        product['expiry_enabled'] == 1 || product['has_dated_stock'] == 1;
    final today = store.clock
        .today((await store.settings(dbTxn))['time_zone'] as String)
        .iso;
    final sort = expiry
        ? "COALESCE(expiry_date,'9999-99-99'),received_at,id"
        : 'received_at,id';
    final reserved = database.schemaVersion >= 47
        ? 'COALESCE(r.quantity,0)'
        : '0';
    List<Object?>? cursor;
    var needed = quantity;
    while (needed > 0) {
      final rows = await dbTxn.rawQuery(
        '''SELECT b.*,$reserved AS reserved_quantity FROM stock_batches b
        ${database.schemaVersion >= 47 ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id' : ''}
        WHERE b.product_id=? AND b.remaining_quantity>$reserved
        ${expiry ? 'AND (expiry_date IS NULL OR expiry_date>?)' : ''}
        ${cursor == null ? '' : 'AND ($sort)>(${List.filled(cursor.length, '?').join(',')})'}
        ORDER BY $sort LIMIT 100''',
        [product['id'], if (expiry) today, ...?cursor],
      );
      if (rows.isEmpty) throw const AppError('insufficientSaleableStock');
      for (final batch in rows) {
        final remaining = batch['remaining_quantity'] as int;
        final available = remaining - (batch['reserved_quantity'] as int);
        final take = needed < available ? needed : available;
        final changed = await dbTxn.update(
          'stock_batches',
          {'remaining_quantity': remaining - take},
          where: 'id=? AND remaining_quantity=?',
          whereArgs: [batch['id'], remaining],
        );
        if (changed != 1) throw const AppError('m3StockChanged');
        await dbTxn.insert('sale_batch_allocations', {
          'id': CashierStore.ids.next().value,
          'sale_transaction_item_id': itemId.value,
          'stock_batch_id': batch['id'],
          'quantity': take,
        });
        needed -= take;
        if (needed == 0) break;
      }
      final last = rows.last;
      cursor = [
        if (expiry) last['expiry_date'] ?? '9999-99-99',
        last['received_at'],
        last['id'],
      ];
    }
  }

  /// Validates price acceptance/revision, currency, stock and payment choice;
  /// SQL failures rollback headers/details/batches/ledger/payment/draft/audit.
  Future<SaleReceipt> submit(
    EntityId draftId,
    int revision,
    CheckoutInput input, {
    void Function()? onWaitingForDatabase,
    void Function()? onLeaseAcquired,
    void Function()? onSaving,
  }) async {
    onSubmitActivity?.call(true);
    try {
      return await _submit(
        draftId,
        revision,
        input,
        onWaitingForDatabase,
        onLeaseAcquired,
        onSaving,
      );
    } finally {
      onSubmitActivity?.call(false);
    }
  }

  Future<SaleReceipt> _submit(
    EntityId draftId,
    int revision,
    CheckoutInput input,
    void Function()? onWaitingForDatabase,
    void Function()? onLeaseAcquired,
    void Function()? onSaving,
  ) async {
    final generation = database.generation;
    final hash = await _hash(draftId, revision, input);
    onWaitingForDatabase?.call();
    final receipt = await store.write(
      database,
      (dbTxn) async {
        final existing = await dbTxn.query(
          'sale_transactions',
          where: 'checkout_key=?',
          whereArgs: [draftId.value],
        );
        if (existing.isNotEmpty) {
          if (existing.single['draft_id'] != draftId.value ||
              existing.single['payload_hash'] != hash) {
            throw const AppError('m3AttemptChanged');
          }
          return store.receipt(
            dbTxn,
            EntityId(existing.single['id'] as String),
          );
        }
        if (database.schemaVersion >= 36) {
          await ReceiptPolicyService.requireNoPendingOn(dbTxn);
        }
        final pricedAt = store.clock.milliseconds;
        final settings = await store.settings(dbTxn);
        final cart = await store.cart(
          dbTxn,
          draftId,
          at: pricedAt,
          expectedActiveRevision: revision,
          storeSettings: settings,
        );
        if (cart.lines.isEmpty) throw const AppError('m3EmptyCart');
        final currency = cart.currency;
        if (input.tenderDetails != null &&
            (!input.cash ||
                input.tenderDetails!.currency.code != currency.code ||
                input.tenderDetails!.currency.scale != currency.scale ||
                input.tenderDetails!.money?.amountMinor !=
                    input.tender?.amountMinor ||
                input.tenderDetails!.raw != input.tenderRaw)) {
          throw const AppError('m3InvalidPayment');
        }

        final current = store.policy(settings);
        if (current.code != currency.code || current.scale != currency.scale) {
          throw const AppError('currencyMismatch');
        }
        // An archived line must be restored or removed before reviewing its
        // price or stock. Keep the draft intact so the cashier can correct it.
        if (cart.hasArchivedProducts) {
          throw const AppError('productIsArchivedRestoreItFirst');
        }
        if (cart.missingWholesale) {
          throw const AppError('m31WholesaleUnavailable');
        }
        if (cart.priceChanged) {
          throw const AppError('m3PricesChanged');
        }
        if (cart.loyalty?.blocked == true) throw unavailableRedemption;
        if (cart.input.customer.id != input.customer.id &&
            ((cart.loyalty?.program.points.enabled == true ||
                        cart.loyalty?.program.tiers.enabled == true) &&
                    (cart.input.customer.id != null ||
                        input.customer.id != null) ||
                cart.adaptive &&
                    (cart.adaptiveQuote?.category != null ||
                        await PricingRead.memberCategoryOn(
                              dbTxn,
                              input.customer.id?.value,
                            ) !=
                            null))) {
          throw const AppError('m3PricesChanged');
        }
        if (cart.adaptiveQuote?.category != null &&
            input.mode == PaymentMode.paid &&
            !input.memberIntent) {
          throw const AppError('m571SelectMember');
        }
        if (cart.lines.any((line) => line.unitsChanged)) {
          throw const AppError('m511UnitChanged');
        }
        if (cart.unavailable) throw const AppError('insufficientSaleableStock');
        final admin = cart.adminCharge;
        if (cart.taxBlocked) throw invalidTax;
        final tax = cart.tax;
        if (input.taxReview != tax?.review) {
          throw const AppError('m3PricesChanged');
        }
        if (input.adminReview != admin?.review) throw paymentChanged;
        final subtotal = cart.total;
        var total = subtotal;
        var paid = total;
        CashTender? cash;
        CheckoutSettlement? settlement;
        final parts = input.externalPayments;
        if (parts.length > 8 ||
            parts.length > 1 && input.nonCash == null ||
            (database.schemaVersion < 70 &&
                (parts.length > 1 ||
                    parts.any((part) => part.instrumentId != null)))) {
          throw invalidPaymentRule;
        }
        final external = input.nonCash;
        final externalMinor = parts.fold<int>(0, (sum, part) {
          if (part.amount.currencyCode != currency.code ||
              part.amount.scale != currency.scale) {
            throw const AppError('currencyMismatch');
          }
          return sum + part.amount.amountMinor;
        });
        if (externalMinor > subtotal.amountMinor) {
          throw const AppError('m54NonCashTooLarge');
        }
        final externalTotal = Money(
          externalMinor,
          currency.code,
          currency.scale,
        );
        final legacy = parts.length == 1 && external?.instrumentId == null
            ? external
            : null;
        final methodEvents = database.schemaVersion < 70
            ? const <PaymentEvent>[]
            : await PaymentStore.resolveOn(
                dbTxn,
                [
                  for (final part in parts)
                    (
                      id: part.id,
                      revision: part.instrumentRevision,
                      amount: part.amount,
                    ),
                ],
                retainedLegacyQris:
                    parts.length == 1 &&
                    cart.input.nonCash?.id == 'qris' &&
                    cart.input.nonCash?.amount.amountMinor ==
                        external?.amount.amountMinor,
              );
        for (final (index, event) in methodEvents.indexed) {
          if (event.instrument.kind.name != parts[index].method.name) {
            throw paymentChanged;
          }
        }
        if ((external != null ||
                input.roundingRevision != null ||
                input.roundingMinor != null) &&
            (!input.cash || database.schemaVersion < 44)) {
          throw const AppError('m3InvalidPayment');
        }
        var roundingStep = 0;
        if (input.cash) {
          if (database.schemaVersion < 12 || input.tender == null) {
            throw const AppError('m51TenderRequired');
          }
          if (input.tender!.currencyCode != currency.code ||
              input.tender!.scale != currency.scale) {
            throw const AppError('currencyMismatch');
          }
          final rounding = database.schemaVersion >= 44
              ? await CashRoundingService.policyOn(dbTxn, currency)
              : CashRoundingPolicy(currency);
          roundingStep = rounding.step;
          if ((roundingStep > 0 || input.roundingRevision != null) &&
              input.roundingRevision != rounding.revision) {
            throw const AppError('m54RoundingChanged');
          }
          settlement = CheckoutSettlement.calculate(
            subtotal,
            input.tender!,
            nonCash: externalTotal,
            step: roundingStep,
          );
          if (parts.any(
            (part) =>
                part.amount.amountMinor <= 0 ||
                !part.matches(
                  draftId,
                  revision,
                  subtotal.amountMinor,
                  settlement!.total.amountMinor,
                  rounding.revision,
                ),
          )) {
            throw const AppError('m54NonCashUnconfirmed');
          }
          if ((input.roundingMinor ?? 0) != settlement.rounding.amountMinor) {
            throw const AppError('m54RoundingChanged');
          }
          cash = settlement.cash;
          total = settlement.total;
          if (input.mode == PaymentMode.debt &&
              (input.tender!.amountMinor != 0 || external != null)) {
            throw const AppError('m3InvalidPayment');
          }
          paid = settlement.paid;
        } else if (input.mode != PaymentMode.paid) {
          if (total.amountMinor == 0) throw const AppError('m3InvalidPayment');
          paid = input.mode == PaymentMode.debt
              ? Money(0, currency.code, currency.scale)
              : input.paid ?? (throw const AppError('m3InvalidPayment'));
          if (paid.currencyCode != currency.code ||
              paid.scale != currency.scale) {
            throw const AppError('currencyMismatch');
          }
          if (input.mode == PaymentMode.partial &&
              (paid.amountMinor <= 0 ||
                  paid.amountMinor >= total.amountMinor)) {
            throw const AppError('m3InvalidPayment');
          }
        }
        final products = <Map<String, Object?>>[];
        final costs = <int>[];
        var totalCost = BigInt.zero;
        for (final line in cart.lines) {
          // Only legacy lots can carry a date while monitoring is off.
          // Resolve this with the product read and keep FIFO for undated stock.
          final product = (await dbTxn.rawQuery(
            '''
            SELECT p.* ${database.schemaVersion >= Schema.expiryHandlingVersion ? ''' ,CASE WHEN p.expiry_enabled=0 AND p.stock_tracking_enabled=1
                  THEN EXISTS(SELECT 1 FROM stock_batches b WHERE b.product_id=p.id
                    AND b.expiry_date IS NOT NULL AND b.remaining_quantity>0)
                  ELSE 0 END AS has_dated_stock''' : ''}
            FROM products p WHERE p.id=?
          ''',
            [line.product.id.value],
          )).single;
          if (product['currency_code'] != currency.code ||
              product['currency_scale'] != currency.scale) {
            throw const AppError('currencyMismatch');
          }
          final cost = product['stock_tracking_enabled'] == 0
              ? checkedNonNegative(
                  BigInt.from(
                        product['reference_cost_micros'] as int? ??
                            (product['cost_complete'] == 0
                                ? 0
                                : throw const AppError(
                                    'm52ReferenceCostRequired',
                                  )),
                      ) *
                      BigInt.from(line.quantity),
                )
              : product['cost_complete'] == 0
              ? (line.quantity == product['stock_quantity']
                    ? product['inventory_value_micros'] as int
                    : 0)
              : removalCost(
                  quantity: product['stock_quantity'] as int,
                  valueMicros: product['inventory_value_micros'] as int,
                  remove: line.quantity,
                );
          totalCost += BigInt.from(cost);
          products.add(product);
          costs.add(cost);
        }
        final cost = checkedNonNegative(totalCost);
        var reviewedPricing = false;
        if (cart.adaptiveQuote != null &&
            adaptiveBelowCost(cart.lines, [
              for (var i = 0; i < products.length; i++)
                products[i]['cost_complete'] == 0 ? null : costs[i],
            ])) {
          final proof = await store.fingerprint([
            generation,
            draftId.value,
            revision,
            cart.acceptedQuoteJson,
            costs,
            [for (final product in products) product['cost_complete']],
            settlement?.rounding.amountMinor,
          ]);
          if (_pricingWarning?.proof != proof ||
              _pricingWarning!.token != input.adaptiveWarning) {
            final token = CashierStore.ids.next().value;
            _pricingWarning = (proof: proof, token: token);
            throw AppError('m510BelowCost', arguments: {'challenge': token});
          }
          reviewedPricing = true;
        }
        onSaving?.call();
        await _stage('validated');
        EntityId? customerId;
        String? customerName, customerPhone;
        final mandatoryMember =
            database.schemaVersion >= 62 &&
            (await dbTxn.rawQuery(
                  'SELECT checkout_flags & 16 AS required FROM store_feature_policy WHERE id=1',
                )).single['required'] !=
                0;
        if (mandatoryMember &&
            input.customer.id == null &&
            !input.memberPrepared) {
          throw const AppError('m571SelectMember');
        }
        if (database.schemaVersion >= 22 &&
            (paid.amountMinor < total.amountMinor ||
                input.memberIntent ||
                (cart.loyalty?.requested ?? 0) > 0 ||
                cart.adaptiveQuote?.category != null ||
                mandatoryMember)) {
          final choice = input.customer;
          final member = choice.id != null
              ? await MemberRules.existingOn(
                  dbTxn,
                  choice.id!,
                  requireComplete: paid.amountMinor < total.amountMinor,
                )
              : await MemberRules.createOn(
                  dbTxn,
                  CashierStore.ids.next(),
                  MemberInput(
                    name: choice.name,
                    phone: choice.phone,
                    address: choice.address,
                  ),
                  (await store.settings(dbTxn))['phone_region'] as String,
                  store.clock.milliseconds,
                );
          customerId = member.id;
          customerName = member.name;
          customerPhone = member.phone;
        } else if (paid.amountMinor < total.amountMinor) {
          customerId = input.customer.id;
          if (customerId != null) {
            final records = await dbTxn.query(
              'customers',
              where: 'id=? AND is_deleted=0',
              whereArgs: [customerId.value],
            );
            if (records.isEmpty) throw const AppError('m3CustomerUnavailable');
            customerName = records.single['name'] as String;
            customerPhone = records.single['phone_number'] as String?;
          } else {
            customerName = input.customer.name.trim();
            customerPhone = ContactValidation.phone(
              input.customer.phone,
              region:
                  (await store.settings(dbTxn))['phone_region'] as String? ??
                  'ID',
            );
            if (customerName.isEmpty) {
              throw const AppError('m3CustomerRequired');
            }
            customerId = CashierStore.ids.next();
            await dbTxn.insert('customers', {
              'id': customerId.value,
              'name': customerName,
              'normalized_name': normalizeName(customerName),
              'phone_number': customerPhone,
              'created_at': store.clock.milliseconds,
            });
          }
        }
        await _stage('customer');
        final saleId = CashierStore.ids.next();
        final now = pricedAt;
        final warrantyEnabled =
            database.schemaVersion >= 39 &&
            (await SettingsService.policyOn(dbTxn)).warranty;
        final warrantyZone = settings['time_zone'] as String;
        final warrantyStart = warrantyEnabled
            ? store.clock.dateAt(now, warrantyZone)
            : null;
        await dbTxn.insert('sale_transactions', {
          'id': saleId.value,
          'checkout_key': draftId.value,
          if (database.schemaVersion >= 72) 'tax_revision': tax?.revision ?? 0,
          'draft_id': draftId.value,
          'customer_id': customerId?.value,
          'customer_name_snapshot': customerName,
          'customer_phone_snapshot': customerPhone,
          'created_at': now,
          'total_rupiah': total.amountMinor,
          'cost_micros': cost,
          if (database.schemaVersion >= 24) 'drawer_version': 1,
          if (database.schemaVersion >= 17)
            'cost_complete': products.every((p) => p['cost_complete'] != 0)
                ? 1
                : 0,
          'payload_hash': hash,
          ...store.metadata(currency),
        });
        if (database.schemaVersion >= 40) {
          await SaleReceiptCodes.issueOn(dbTxn, saleId);
        }
        if (legacy != null) {
          await dbTxn.insert('checkout_manual_payments', {
            'sale_transaction_id': saleId.value,
            'method': legacy.method.name,
            'amount_minor': legacy.amount.amountMinor,
            'confirmed_at': now,
          });
        }
        final roundingMinor = settlement?.rounding.amountMinor ?? 0;
        final merchandise = cart.merchandiseTotal.amountMinor;
        // Cash discounts reduce proceeds only. Allocate across pre-tax net
        // using cumulative differences, leaving the frozen tax unchanged.
        final netMerchandise = merchandise - (tax?.embeddedMerchandise ?? 0);
        final discountCapacity =
            tax?.cashDiscountCapacity ?? subtotal.amountMinor;
        final merchandiseCapacity =
            discountCapacity -
            (tax?.parts['admin']?.cashDiscountCapacity ?? admin?.amount ?? 0);
        int reduction(int prior, int amount) {
          if (roundingMinor == 0) return 0;
          if (tax == null) return settlement!.lineDiscount(prior, amount);
          if (roundingMinor > discountCapacity) throw invalidTax;
          int prefix(int n) =>
              (BigInt.from(n) *
                      BigInt.from(roundingMinor) ~/
                      BigInt.from(discountCapacity))
                  .toInt();
          return prefix(prior + amount) - prefix(prior);
        }

        final adminRounding = admin == null || roundingMinor == 0
            ? 0
            : roundingMinor - reduction(0, merchandiseCapacity);
        if (admin != null) {
          if (tax != null) {
            await TaxStore.post(
              dbTxn,
              saleId.value,
              tax,
              'admin',
              null,
              adminRounding,
            );
          }
          await dbTxn.insert('administration_charges', {
            'sale_transaction_id': saleId.value,
            'rule_revision': admin.rule.revision,
            'label': admin.rule.label,
            'basis_minor': admin.basis,
            'amount_minor': admin.amount,
            'rounding_minor': adminRounding,
            'eligible_json': jsonEncode(admin.eligible),
          });
        }
        if (roundingMinor > 0) {
          await dbTxn.insert('checkout_rounding', {
            'sale_transaction_id': saleId.value,
            'subtotal_minor': subtotal.amountMinor,
            'discount_minor': roundingMinor,
            'step_minor': roundingStep,
          });
        }
        await _stage('sale');
        var subtotalBeforeLine = 0;
        for (var index = 0; index < cart.lines.length; index++) {
          final line = cart.lines[index], product = products[index];
          final netLine =
              tax?.parts[line.product.id.value]?.cashDiscountCapacity ??
              line.total.amountMinor;
          final lineRounding = reduction(subtotalBeforeLine, netLine);
          subtotalBeforeLine += netLine;
          if (product['stock_tracking_enabled'] != 0) {
            final quantity = product['stock_quantity'] as int;
            final value = product['inventory_value_micros'] as int;
            final changed = await dbTxn.update(
              'products',
              {
                'stock_quantity': quantity - line.quantity,
                'inventory_value_micros': value - costs[index],
                if (database.schemaVersion >= 17)
                  'cost_complete':
                      quantity == line.quantity || product['cost_complete'] != 0
                      ? 1
                      : 0,
                'stock_revision': (product['stock_revision'] as int) + 1,
                'updated_at': now,
              },
              where: 'id=? AND stock_revision=? AND stock_quantity>=?',
              whereArgs: [
                product['id'],
                product['stock_revision'],
                line.quantity,
              ],
            );
            if (changed != 1) throw const AppError('m3StockChanged');
          }
          await _stage('stock');
          final itemId = CashierStore.ids.next();
          final warrantyMonths = warrantyEnabled
              ? product['warranty_months'] as int?
              : null;
          await dbTxn.insert('sale_transaction_items', {
            'id': itemId.value,
            'sale_transaction_id': saleId.value,
            'product_id': product['id'],
            'product_name_snapshot': line.product.displayName,
            'sku_snapshot': product['sku'],
            'barcode_snapshot': product['barcode'],
            if (database.schemaVersion >= 68)
              'base_unit_snapshot': line.product.baseUnit,
            if (database.schemaVersion >= 9)
              ...line.product.attributes.toRow(
                suffix: '_snapshot',
                extended: database.schemaVersion >= 25,
              ),
            'quantity': line.quantity,
            'unit_price_rupiah': line.adaptiveNet == null
                ? line.acceptedPrice.amountMinor
                : line.product.price.amountMinor,
            'pricing_mode': line.adaptiveNet == null
                ? line.pricingMode.name
                : 'retail',
            if (line.adaptiveFacts case final facts?)
              'adaptive_price_json': pricingSaleFacts(
                {
                  ...facts,
                  if (line.unitSelections.isNotEmpty) ...{
                    'baseLabel': line.product.baseUnit,
                    'baseCount': line.baseCount,
                    'units': line.unitSelections
                        .map((part) => part.toJson())
                        .toList(),
                  },
                },
                cart.adaptiveQuote?.category,
                pricedAt,
                currency.code,
                currency.scale,
                lineRounding,
                reviewedPricing,
              ),
            'total_rupiah': line.total.amountMinor - lineRounding,
            if (database.schemaVersion >= 44) 'rounding_minor': lineRounding,
            'cost_micros': costs[index],
            if (warrantyMonths != null && warrantyStart != null) ...{
              'warranty_months_snapshot': warrantyMonths,
              'warranty_started_on': warrantyStart.iso,
              'warranty_until': WarrantyTerm.endsOn(
                warrantyStart,
                warrantyMonths,
              ).iso,
              'warranty_time_zone': warrantyZone,
            },
            if (database.schemaVersion >= 17)
              'cost_complete': product['cost_complete'],
            if (database.schemaVersion >= 14) ...{
              'promo_snapshot_json': line.acceptedPromoJson,
              'gross_minor': line.gross.amountMinor,
              'discount_minor': line.discountMinor,
              'stock_tracking_snapshot': line.product.stockTracked ? 1 : 0,
              'reference_cost_micros_snapshot':
                  product['reference_cost_micros'],
            },
          });
          if (tax != null) {
            await TaxStore.post(
              dbTxn,
              saleId.value,
              tax,
              line.product.id.value,
              itemId.value,
              lineRounding,
            );
          }
          await _stage('items');
          if (product['stock_tracking_enabled'] != 0) {
            await _batches(dbTxn, product, line.quantity, itemId);
            await _stage('batches');
            await dbTxn.insert('stock_history', {
              'id': CashierStore.ids.next().value,
              'product_id': product['id'],
              'sale_transaction_id': saleId.value,
              'kind': 'sale',
              'quantity_delta': -line.quantity,
              'value_delta_micros': -costs[index],
              if (database.schemaVersion >= 17)
                'cost_complete': product['cost_complete'],
              'created_at': now,
              'reason': 'sale',
              'reason_key': 'm3SaleMovement',
              ...store.metadata(currency),
            });
          }
          await _stage('history');
        }
        EntityId? paymentId;
        if (paid.amountMinor > 0) {
          paymentId = CashierStore.ids.next();
          final batch = dbTxn.batch()
            ..insert('payments', {
              'id': paymentId.value,
              'operation_key': 'checkout:${draftId.value}',
              'customer_id': customerId?.value,
              'kind': 'receipt',
              'amount_rupiah': paid.amountMinor,
              'created_at': now,
              'payload_hash': hash,
              if (database.schemaVersion >= 24) 'cash_provenance_version': 1,
              ...store.metadata(currency),
            });
          batch.insert('payment_allocations', {
            'id': CashierStore.ids.next().value,
            'payment_id': paymentId.value,
            'sale_transaction_id': saleId.value,
            'amount_rupiah': paid.amountMinor,
          });
          batch.insert('checkout_payment_links', {
            'payment_id': paymentId.value,
            'sale_transaction_id': saleId.value,
          });
          await batch.apply(noResult: true);
          if (database.schemaVersion >= 70) {
            final cashApplied = cash?.applied;
            await PaymentStore.recordOn(dbTxn, paymentId, [
              ...methodEvents,
              if (cashApplied != null && cashApplied.amountMinor > 0)
                PaymentEvent(PaymentInstrument.cash, cashApplied, 0),
            ]);
            if (cash == null) {
              await dbTxn.insert('payment_events', {
                'payment_id': paymentId.value,
                'ordinal': 0,
                'amount_minor': paid.amountMinor,
                'fee_status': 'unknown',
              });
            }
          }
        }
        if (cash != null) {
          await dbTxn.insert('checkout_tenders', {
            'sale_transaction_id': saleId.value,
            'received_minor': cash.received.amountMinor,
            'applied_minor': cash.applied.amountMinor,
            'change_minor': cash.change.amountMinor,
            'debt_minor': cash.debt.amountMinor,
            if (database.schemaVersion >= 44)
              'noncash_minor': externalTotal.amountMinor,
            if (database.schemaVersion >= 21)
              'details_json': input.tenderDetails?.encode(),
            if (database.schemaVersion >= 24)
              'change_counts_json': input.changePieces?.encode(),
          });
        }
        if (database.schemaVersion >= 24) {
          await CashPaymentPosting.checkoutOn(
            dbTxn,
            store,
            sale: saleId,
            payment: paymentId,
            input: input,
            tender: cash,
            paid: paid,
            nonCashMinor: externalTotal.amountMinor,
            currency: currency,
          );
          await _stage('drawer');
        }
        await _stage('payment');
        if (database.schemaVersion >= 69 && customerId != null) {
          await LoyaltyService.checkoutOn(
            dbTxn,
            cart.loyalty,
            saleId.value,
            customerId.value,
            netMerchandise - roundingMinor + adminRounding,
            paid.amountMinor < total.amountMinor,
            now,
            warrantyZone,
          );
          await _stage('loyalty');
        }
        final completed = await dbTxn.update(
          'cart_drafts',
          {
            'state': 'completed',
            'completed_sale_transaction_id': saleId.value,
            'updated_at': now,
            if (database.schemaVersion >= 70)
              'payment_events_json': NonCashTender.encode(parts),
            if (database.schemaVersion >= 44) ...{
              'noncash_method': legacy?.method.name,
              'noncash_minor': legacy?.amount.amountMinor,
            },
            if (database.schemaVersion >= 21)
              'tender_details_json': input.tenderDetails?.encode(),
            if (database.schemaVersion >= 24) ...{
              'drawer_session_id': input.drawerSessionId?.value,
              'change_counts_json': input.changePieces?.encode(),
            },
            if (database.schemaVersion >= 22) ...{
              'member_intent': input.memberIntent ? 1 : 0,
              'member_opt_in': (input.memberOptIn ?? input.memberIntent)
                  ? 1
                  : 0,
              'customer_address': input.customer.address.trim(),
              if (database.schemaVersion >= 62)
                'member_prepared': input.memberPrepared ? 1 : 0,
            },
            if (database.schemaVersion >= 12) ...{
              'cash_input': input.cash ? 1 : 0,
              'tender_minor': input.tender?.amountMinor,
              'tender_raw':
                  input.tenderDetails?.raw ??
                  (input.tender == null
                      ? ''
                      : (TenderDigits(currency)..amount(input.tender!)).raw),
              'tender_input_mode': input.quickMode ? 'quick' : 'numpad',
            },
            'payment_mode': input.mode.name,
            'paid_minor': input.paid?.amountMinor,
            'customer_id': input.customer.id?.value,
            'customer_name': input.customer.name.trim(),
            'customer_phone': input.customer.phone.trim(),
          },
          where: "id=? AND state='active' AND revision=?",
          whereArgs: [draftId.value, revision],
        );
        if (completed != 1) throw const AppError('m3DraftChanged');
        await _stage('draft');
        await store.audit(dbTxn, 'checkout_completed', saleId.value);
        await _stage('audit');
        final receipt = await store.receipt(dbTxn, saleId);
        if (database.schemaVersion >= 8) {
          await ReceiptSnapshots.record(dbTxn, receipt);
        }
        if (database.schemaVersion >= 36) {
          await ReceiptPolicyService.recordOn(dbTxn, saleId, now);
        }
        return receipt;
      },
      inventoryChanged: true,
      expectedGeneration: generation,
      onLeaseAcquired: onLeaseAcquired,
    );
    await _stage('committed');
    return receipt;
  }
}
