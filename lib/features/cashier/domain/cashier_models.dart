import '../../tax/domain/adaptive_tax_engine.dart';
import '../../payments/domain/payment_rules.dart';
import 'tender_draft.dart';
import '../../loyalty/application/loyalty_service.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/sale_receipt_code.dart';
import 'checkout_settlement.dart';
import 'cash_tender.dart';
import 'quantity_promotion.dart';
import '../../../core/domain/pricing_mode.dart';
import '../../inventory/domain/product_attributes.dart';
import '../../inventory/domain/product_unit.dart';
import 'sale_unit_selection.dart';
export '../../../core/domain/pricing_mode.dart';

typedef CashierFavoriteSelection = ({
  List<CashierProduct> items,
  bool hasRankedHistory,
});

/// Public cashier snapshots intentionally exclude purchase cost/valuation.
final class CashierProduct {
  CashierProduct(
    Map<String, Object?> row,
    this.saleable, {
    this.expiredStock = 0,
    this.reservedStock = 0,
    this.scannedUnit,
    this.saleUnits = const [],
  }) : row = Map.unmodifiable(row);
  final Map<String, Object?> row;
  final int saleable;
  final int expiredStock, reservedStock;
  final ProductUnit? scannedUnit;
  final List<ProductUnit> saleUnits;
  String get baseUnit => row['base_unit_label'] as String? ?? 'pcs';
  CashierProduct withSelectedUnit(ProductUnit unit) => CashierProduct(
    row,
    saleable,
    expiredStock: expiredStock,
    reservedStock: reservedStock,
    scannedUnit: unit,
    saleUnits: saleUnits,
  );
  int? get physicalStock => stockTracked ? row['stock_quantity'] as int? : null;

  /// Evaluates the requested total in base units using the current snapshot.
  /// Writers still reload availability transactionally before changing a draft.
  bool canSell(int quantity) =>
      !archived && !referenceExpired && (!stockTracked || quantity <= saleable);

  EntityId get id => EntityId(row['id'] as String);
  String get name => row['name'] as String;
  String get displayName => row['group_display_name'] as String? ?? name;
  EntityId? get groupWithAlternatives => row['group_alternatives'] == 1
      ? EntityId(row['product_group_id'] as String)
      : null;
  Money get price => Money.fromStoredMinor(
    row['selling_price_rupiah'] as int,
    row['currency_code'] as String,
    row['currency_scale'] as int,
  );
  Money? get wholesalePrice => row['wholesale_price_minor'] == null
      ? null
      : Money.fromStoredMinor(
          row['wholesale_price_minor'] as int,
          row['currency_code'] as String,
          row['currency_scale'] as int,
        );
  int get revision => row['revision'] as int;
  bool get archived => row['is_deleted'] == 1;
  bool get stockTracked => row['stock_tracking_enabled'] != 0;
  bool get referenceExpired => row['reference_expired'] == 1;
  QuantityPromotion? get promotion =>
      QuantityPromotion.parse(row['promotion_json'] as String?);
  ProductAttributes get attributes => ProductAttributes.fromRow(row);
}

final class CartLine {
  const CartLine(
    this.product,
    this.quantity,
    this.acceptedPrice, {
    this.pricingMode = PricingMode.retail,
    this.acceptedPromoJson,
    this.adaptive = false,
    this.priceChoice = CartPriceChoice.automatic,
    this.adaptiveFacts,
    this.unitSelections = const [],
    this.unitsChanged = false,
  });
  final CashierProduct product;
  final int quantity;
  final Money acceptedPrice;
  final PricingMode pricingMode;
  final String? acceptedPromoJson;
  final bool adaptive;
  final CartPriceChoice priceChoice;
  final Map<String, dynamic>? adaptiveFacts;
  final List<SaleUnitSelection> unitSelections;
  final bool unitsChanged;
  int get baseCount =>
      quantity - unitSelections.fold(0, (sum, part) => sum + part.baseQuantity);
  String get unitSummary => [
    if (baseCount > 0) '$baseCount ${product.baseUnit}',
    for (final part in unitSelections)
      '${part.count} ${part.unit.label} × ${part.unit.factor}',
  ].join(' + ');
  Money? get currentPrice => pricingMode == PricingMode.wholesale
      ? product.wholesalePrice
      : product.price;

  /// Base price column of the accepted proposal. Adaptive allocations carry
  /// the actual selected prices separately, including for explicit units.
  Money reviewedBasePrice({required bool adaptive}) =>
      currentPrice ??
      (adaptive
          ? product.price
          : throw const AppError('m31WholesaleUnavailable'));

  bool hasSameComposition(CartLine other) =>
      quantity == other.quantity &&
      product.baseUnit == other.product.baseUnit &&
      unitSelections.length == other.unitSelections.length &&
      unitSelections.indexed.every((entry) {
        final (index, part) = entry;
        final next = other.unitSelections[index];
        return part.count == next.count && part.matches(next.unit);
      });
  bool get missingWholesale =>
      !adaptive &&
      pricingMode == PricingMode.wholesale &&
      product.wholesalePrice == null;
  Money get gross => adaptiveFacts == null
      ? acceptedPrice.times(Quantity.positive(quantity))
      : Money(
          adaptiveFacts!['gross'] as int,
          acceptedPrice.currencyCode,
          acceptedPrice.scale,
        );
  int? get adaptiveNet => adaptiveFacts?['net'] as int?;
  Set<AdaptivePriceSource> get adaptiveSources => {
    for (final part in (adaptiveFacts?['allocations'] as List? ?? const []))
      AdaptivePriceSource.values.byName(part['source'] as String),
  };
  List<String> get adaptiveLabels => {
    for (final part in (adaptiveFacts?['allocations'] as List? ?? const []))
      if (part['label'] case final String label) label,
  }.toList();
  QuantityPromotion? get currentPromotion =>
      pricingMode == PricingMode.retail &&
          product.promotion != null &&
          quantity >= product.promotion!.minimum
      ? product.promotion
      : null;
  QuantityPromotion? get acceptedPromotion => pricingMode == PricingMode.retail
      ? QuantityPromotion.parse(acceptedPromoJson)
      : null;
  int get discountMinor => adaptiveNet == null
      ? acceptedPromotion?.discount(gross.amountMinor) ?? 0
      : gross.amountMinor - adaptiveNet!;
  Money get total =>
      Money(gross.amountMinor - discountMinor, gross.currencyCode, gross.scale);
  bool get priceChanged =>
      !adaptive &&
      (currentPrice == null ||
          acceptedPrice.amountMinor != currentPrice!.amountMinor ||
          currentPromotion?.snapshot != acceptedPromoJson);
  bool get unavailable => unitsChanged || !product.canSell(quantity);
}

enum PaymentMode { paid, partial, debt }

/// Existing ID selection is explicit; a name never identifies an existing person.
final class CustomerChoice {
  const CustomerChoice({
    this.id,
    this.name = '',
    this.phone = '',
    this.address = '',
    this.prepared = false,
  });
  final bool prepared;
  final EntityId? id;
  final String name;
  final String phone, address;
}

final class CheckoutInput {
  const CheckoutInput({
    this.mode = PaymentMode.paid,
    this.paid,
    this.cash = false,
    this.tender,
    this.tenderRaw = '',
    this.tenderDetails,
    this.quickMode = false,
    this.memberIntent = false,
    this.memberOptIn,
    this.memberPrepared = false,
    this.drawerSessionId,
    this.changePieces,
    this.nonCash,
    this.additionalPayments = const [],
    this.adminReview,
    this.taxReview,
    this.roundingRevision,
    this.roundingMinor,
    this.adaptiveWarning,
    this.customer = const CustomerChoice(),
  });
  final PaymentMode mode;
  final Money? paid;
  final bool cash, quickMode, memberIntent;

  /// Draft view preference only; null preserves intent for non-UI callers.
  /// Implicit credit membership must not become an opt-in merely on reopen.
  final bool? memberOptIn;
  final bool memberPrepared;
  final EntityId? drawerSessionId;
  final CashPieces? changePieces;
  final NonCashTender? nonCash;
  final List<NonCashTender> additionalPayments;
  final String? adminReview, taxReview;
  List<NonCashTender> get externalPayments => [?nonCash, ...additionalPayments];
  final int? roundingRevision, roundingMinor;
  final String? adaptiveWarning;
  final Money? tender;
  final String tenderRaw;
  final TenderSnapshot? tenderDetails;
  final CustomerChoice customer;
}

final class CartSnapshot {
  CartSnapshot({
    required this.id,
    required this.revision,
    required this.lines,
    required this.currency,
    required this.input,
    this.completedId,
    this.adaptiveQuote,
    this.acceptedQuoteJson,
    this.currentQuoteJson,
    this.giftSuggestions = const [],
    this.adaptiveUpgradeEquivalent = false,
    this.loyalty,
    this.showMemberPicker = false,
    this.legacyWholesale = true,
    this.supportsPriceChoice = false,
    this.adminCharge,
    this.tax,
    this.taxBlocked = false,
    this.taxIssue,
  });
  final EntityId id;
  final int revision;
  final List<CartLine> lines;
  final CurrencyPolicy currency;
  final CheckoutInput input;
  final EntityId? completedId;
  final PricingQuote? adaptiveQuote;
  final bool adaptiveUpgradeEquivalent;
  final LoyaltyQuote? loyalty;
  final AdminCharge? adminCharge;
  final TaxQuote? tax;
  final bool taxBlocked;
  final ({String label, String message})? taxIssue;
  final bool showMemberPicker, legacyWholesale, supportsPriceChoice;
  final List<({String sku, int units, String label, String product})>
  giftSuggestions;
  final String? acceptedQuoteJson, currentQuoteJson;
  bool get adaptive => adaptiveQuote != null || acceptedQuoteJson != null;

  /// Price consent additionally expires on any product revision change, even
  /// when it leaves the amount or allocations unchanged.
  bool matchesPriceReview(CartSnapshot proposal) =>
      revision == proposal.revision &&
      currency == proposal.currency &&
      !proposal.taxBlocked &&
      hasSameBasket(proposal) &&
      total.amountMinor == proposal.total.amountMinor &&
      lines.indexed.every((entry) {
        final (index, line) = entry;
        final next = proposal.lines[index];
        return line.product.id == next.product.id &&
            line.hasSameComposition(next) &&
            line.product.revision == next.product.revision;
      });

  /// Compare accepted commercial facts, excluding background product refreshes.
  bool hasSameBasket(CartSnapshot other) {
    if (id != other.id ||
        input.customer.id != other.input.customer.id ||
        input.memberPrepared != other.input.memberPrepared ||
        (input.memberPrepared &&
            input.customer.name != other.input.customer.name) ||
        lines.length != other.lines.length ||
        taxBlocked != other.taxBlocked ||
        tax?.review != other.tax?.review ||
        adminCharge?.review != other.adminCharge?.review ||
        acceptedQuoteJson != other.acceptedQuoteJson) {
      return false;
    }
    final previous = {for (final line in lines) line.product.id: line};
    for (final line in other.lines) {
      final old = previous[line.product.id];
      if (old == null ||
          old.quantity != line.quantity ||
          old.pricingMode != line.pricingMode ||
          old.priceChoice != line.priceChoice ||
          old.acceptedPrice.amountMinor != line.acceptedPrice.amountMinor ||
          old.acceptedPromoJson != line.acceptedPromoJson) {
        return false;
      }
    }
    return true;
  }

  Money get total {
    final merchandise = merchandiseTotal;
    final fee = (adminCharge?.amount ?? 0) + (tax?.added ?? 0);
    return fee == 0
        ? merchandise
        : merchandise + Money(fee, currency.code, currency.scale);
  }

  Money get merchandiseTotal => lines.fold(
    Money(0, currency.code, currency.scale),
    (value, line) => value + line.total,
  );
  bool get priceChanged =>
      completedId == null &&
      lines.isNotEmpty &&
      (adaptive
          ? acceptedQuoteJson != currentQuoteJson && !adaptiveUpgradeEquivalent
          : lines.any((line) => line.priceChanged));
  bool get missingWholesale => lines.any((line) => line.missingWholesale);
  bool get unavailable => lines.any((line) => line.unavailable);
  bool get hasArchivedProducts => lines.any((line) => line.product.archived);
}

final class CartUndo {
  const CartUndo(
    this.draftId,
    this.expectedRevision,
    this.expiresAt,
    this.lines,
  );
  final EntityId draftId;
  final int expectedRevision;
  final int expiresAt;
  final List<Map<String, Object?>> lines;
}

/// Public receipt reads immutable names/prices and current derived paid/balance.
final class SaleReceipt {
  const SaleReceipt({
    required this.id,
    required this.createdAt,
    required this.total,
    required this.paid,
    required this.items,
    this.customerName,
    this.customerPhone,
    this.reversed = false,
    this.cashTender,
    this.code,
    this.debtReductionMinor = 0,
    this.nonCash,
    this.roundingMinor = 0,
    this.paymentNames = const [],
    this.adminLabel,
    this.taxes = const [],
    this.adminAmount = 0,
    this.loyaltyDiscount = 0,
    this.loyaltyRedeemed = 0,
    this.loyaltyEarned = 0,
    this.loyaltyPending = false,
  });
  final EntityId id;
  final int createdAt;
  final Money total;
  final Money paid;
  final List<Map<String, Object?>> items;
  final String? customerName;
  final String? customerPhone;
  final bool reversed;
  final CashTender? cashTender;
  final SaleReceiptCode? code;
  final int debtReductionMinor;
  final NonCashTender? nonCash;
  final int roundingMinor;
  final List<({String id, String name, int amount})> paymentNames;
  final String? adminLabel;
  final List<TaxRow> taxes;
  final int adminAmount;
  final int loyaltyDiscount, loyaltyRedeemed, loyaltyEarned;
  final bool loyaltyPending;
  int get outstanding =>
      reversed ? 0 : total.amountMinor - paid.amountMinor - debtReductionMinor;
  String get number => numberFor(id, createdAt);
  static String numberFor(EntityId id, int createdAt) =>
      '${createdAt.toRadixString(36).toUpperCase()}-${id.value.substring(0, 8).toUpperCase()}';
}

final class CustomerRecord {
  const CustomerRecord(
    this.id,
    this.name,
    this.phone,
    this.balance, {
    this.visits = 0,
    this.needsReview = false,
    this.archived = false,
  });
  final EntityId id;
  final String name;
  final String? phone;
  final Money balance;
  final int visits;
  final bool needsReview, archived;
}

final class CustomerCursor {
  const CustomerCursor(
    this.name,
    this.id,
    this.query, {
    this.activeDebts = true,
    this.visits = 0,
    this.generation,
    this.databaseRevision,
  });
  final String name;
  final EntityId id;
  final String query;
  final bool activeDebts;
  final int visits;
  final int? generation, databaseRevision;
}

final class DebtAllocation {
  const DebtAllocation(
    this.saleTransactionId,
    this.createdAt,
    this.outstandingBefore,
    this.amountMinor,
  );
  final EntityId saleTransactionId;
  final int createdAt;
  final int outstandingBefore;
  final int amountMinor;
}

final class PaymentPlan {
  const PaymentPlan(this.key, this.customerId, this.amount, this.allocations);
  final String key;
  final EntityId customerId;
  final Money amount;
  final List<DebtAllocation> allocations;
}

final class DebtCursor {
  const DebtCursor(this.customerId, this.createdAt, this.id);
  final EntityId customerId;
  final int createdAt;
  final EntityId id;
}
