import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

enum CartPriceChoice { automatic, general, retail }

enum AdaptivePromoKind { percent, amount, price, buyGet, minimum, bundle }

enum AdaptivePriceSource {
  retail,
  wholesale,
  category,
  unit,
  product,
  package,
  transaction,
}

final class PricingTier {
  const PricingTier(this.minimum, this.price);
  final int minimum, price;
}

enum CategoryPriceKind { percent, price, excluded }

final class CategoryPrice {
  const CategoryPrice(this.kind, this.value, {this.minimumUnits});
  final int? minimumUnits;
  final CategoryPriceKind kind;
  final int value;
}

final class PricingCategory {
  const PricingCategory(
    this.id,
    this.revision,
    this.name,
    this.basisPoints, {
    this.sku = const {},
    this.excludedCategories = const {},
  });
  final String id, name;
  final int revision, basisPoints;
  final Map<String, CategoryPrice> sku;
  final Set<String> excludedCategories;
}

/// One pricing input per base SKU. Explicit selling units partition the base
/// quantity while SKU-level eligibility continues to see the whole row.
final class PricingItem {
  const PricingItem(
    this.sku,
    this.units,
    this.retail, {
    this.group,
    this.category,
    this.saleable = true,
    this.choice = CartPriceChoice.automatic,
    this.legacyWholesale,
    this.tiers = const [],
    this.choices = const [],
  });
  final String sku;
  final String? group, category;
  final int units, retail;
  final bool saleable;
  final CartPriceChoice choice;
  final int? legacyWholesale;

  bool acceptsPromotion(AdaptivePromotion rule) =>
      saleable &&
      choice != CartPriceChoice.retail &&
      (choice != CartPriceChoice.general || rule.customers.isEmpty);

  final List<PricingTier> tiers;
  final List<PricingUnitChoice> choices;
}

final class PricingUnitChoice {
  const PricingUnitChoice(this.id, this.count, this.factor, this.priceMinor);
  final String id;
  final int count, factor;
  final int? priceMinor;
}

final class PricingSchedule {
  const PricingSchedule({
    this.start,
    this.end,
    this.days = 127,
    this.fromMinute,
    this.untilMinute,
  });
  final String? start, end;
  final int days;
  final int? fromMinute, untilMinute;

  void validate() {
    if (start != null) CalendarDate(start!);
    if (end != null) CalendarDate(end!);
    if ((start != null && end != null && start!.compareTo(end!) > 0) ||
        days < 1 ||
        days > 127 ||
        (fromMinute == null) != (untilMinute == null) ||
        (fromMinute != null &&
            (fromMinute! < 0 ||
                fromMinute! >= 1440 ||
                untilMinute! < 0 ||
                untilMinute! >= 1440 ||
                fromMinute == untilMinute))) {
      throw const AppError('m52PromoInvalid');
    }
  }

  /// Inclusive calendar dates and start minute, exclusive end minute. The
  /// weekday of an overnight tail belongs to the day on which it started.
  bool includes(DateTime local) {
    final date = DateTime.utc(local.year, local.month, local.day);
    final iso = date.toIso8601String().substring(0, 10);
    if ((start != null && iso.compareTo(start!) < 0) ||
        (end != null && iso.compareTo(end!) > 0)) {
      return false;
    }
    var weekday = local.weekday;
    final minute = local.hour * 60 + local.minute;
    if (fromMinute case final from?) {
      final until = untilMinute!;
      if (from < until) {
        if (minute < from || minute >= until) return false;
      } else if (minute < until) {
        weekday = weekday == 1 ? 7 : weekday - 1;
        if (start != null &&
            date
                    .subtract(const Duration(days: 1))
                    .toIso8601String()
                    .substring(0, 10)
                    .compareTo(start!) <
                0) {
          return false;
        }
      } else if (minute < from) {
        return false;
      }
    }
    return days & (1 << (weekday - 1)) != 0;
  }

  Map<String, Object?> toJson() => {
    'start': start,
    'end': end,
    'days': days,
    'fromMinute': fromMinute,
    'untilMinute': untilMinute,
  };

  factory PricingSchedule.fromJson(Map<String, dynamic> row) => PricingSchedule(
    start: row['start'] as String?,
    end: row['end'] as String?,
    days: row['days'] as int,
    fromMinute: row['fromMinute'] as int?,
    untilMinute: row['untilMinute'] as int?,
  );
}

final class AdaptivePromotion {
  const AdaptivePromotion(
    this.id,
    this.version,
    this.name,
    this.kind, {
    this.value = 0,
    this.minimum = 1,
    this.percent = false,
    this.maxDiscount,
    this.maxUses,
    this.skus = const {},
    this.groups = const {},
    this.categories = const {},
    this.customers = const {},
    this.components = const {},
    this.giftSku,
    this.giftUnits = 0,
    this.schedule = const PricingSchedule(),
  });
  final String id, name;
  final int version, value, minimum, giftUnits;
  final int? maxDiscount, maxUses;
  final AdaptivePromoKind kind;
  final bool percent;
  final Set<String> skus, groups, categories, customers;
  final Map<String, int> components;
  final String? giftSku;
  final PricingSchedule schedule;

  bool get package =>
      kind == AdaptivePromoKind.buyGet || kind == AdaptivePromoKind.bundle;

  bool covers(PricingItem item) =>
      (skus.isEmpty && groups.isEmpty && categories.isEmpty) ||
      skus.contains(item.sku) ||
      groups.contains(item.group) ||
      categories.contains(item.category);

  Map<String, int> get recipe {
    final result = Map<String, int>.of(components);
    if (giftSku case final gift?) {
      result.update(
        gift,
        (units) => units + giftUnits,
        ifAbsent: () => giftUnits,
      );
    }
    return result;
  }

  void validate() {
    const cap = Money.maxAmountMinor;
    final scopeSize = skus.length + groups.length + categories.length;
    if (name.trim().isEmpty ||
        name.runes.length > 100 ||
        minimum < 1 ||
        minimum > cap ||
        value < 0 ||
        value > cap ||
        scopeSize > 100 ||
        customers.length > 100 ||
        (maxUses != null && (!package || maxUses! < 1 || maxUses! > cap)) ||
        (maxDiscount != null &&
            (kind != AdaptivePromoKind.minimum ||
                maxDiscount! < 1 ||
                maxDiscount! > cap)) ||
        (percent && kind != AdaptivePromoKind.minimum) ||
        ((percent || kind == AdaptivePromoKind.percent) &&
            (value < 1 || value > 10000)) ||
        (!package && kind != AdaptivePromoKind.minimum && scopeSize == 0) ||
        (kind != AdaptivePromoKind.price &&
            kind != AdaptivePromoKind.buyGet &&
            value == 0) ||
        (package &&
            (scopeSize != 0 ||
                components.isEmpty ||
                recipe.length > 8 ||
                components.values.any((q) => q < 1 || q > 1000000))) ||
        (!package && components.isNotEmpty) ||
        (kind == AdaptivePromoKind.buyGet
            ? giftSku == null ||
                  giftUnits < 1 ||
                  giftUnits > 1000000 ||
                  components.length != 1 ||
                  value != 0
            : giftSku != null || giftUnits != 0)) {
      throw const AppError('m52PromoInvalid');
    }
    schedule.validate();
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'version': version,
    'name': name,
    'kind': kind.name,
    'value': value,
    'minimum': minimum,
    'percent': percent,
    'maxDiscount': maxDiscount,
    'maxUses': maxUses,
    'skus': skus.toList()..sort(),
    'groups': groups.toList()..sort(),
    'categories': categories.toList()..sort(),
    'customers': customers.toList()..sort(),
    'components': {
      for (final key in components.keys.toList()..sort()) key: components[key],
    },
    'giftSku': giftSku,
    'giftUnits': giftUnits,
    'schedule': schedule.toJson(),
  };

  factory AdaptivePromotion.fromJson(Map<String, dynamic> row) =>
      AdaptivePromotion(
        row['id'] as String,
        row['version'] as int,
        row['name'] as String,
        AdaptivePromoKind.values.byName(row['kind'] as String),
        value: row['value'] as int,
        minimum: row['minimum'] as int,
        percent: row['percent'] as bool,
        maxDiscount: row['maxDiscount'] as int?,
        maxUses: row['maxUses'] as int?,
        skus: Set<String>.from(row['skus'] as List),
        groups: Set<String>.from(row['groups'] as List),
        categories: Set<String>.from(row['categories'] as List),
        customers: Set<String>.from(row['customers'] as List),
        components: Map<String, int>.from(row['components'] as Map),
        giftSku: row['giftSku'] as String?,
        giftUnits: row['giftUnits'] as int,
        schedule: PricingSchedule.fromJson(
          row['schedule'] as Map<String, dynamic>,
        ),
      );
}

final class PriceAllocation {
  const PriceAllocation(
    this.units,
    this.net,
    this.source, {
    this.id,
    this.version,
    this.label,
    this.uses,
    this.unit,
    this.loyaltyDiscount = 0,
    this.loyaltyPoints = 0,
    this.loyaltyStart = 0,
  });
  final int units, net;
  final AdaptivePriceSource source;
  final String? id, label;
  final int? version, uses;
  final String? unit;
  final int loyaltyDiscount, loyaltyPoints, loyaltyStart;

  Map<String, Object?> toJson() => {
    'units': units,
    'net': net,
    'source': source.name,
    'id': id,
    'version': version,
    'label': label,
    'uses': uses,
    if (unit != null) 'unit': unit,
    if (loyaltyDiscount > 0) 'loyaltyDiscount': loyaltyDiscount,
    if (loyaltyPoints > 0) ...{
      'loyaltyPoints': loyaltyPoints,
      'loyaltyStart': loyaltyStart,
    },
  };

  PriceAllocation withRedemption(int discount, int points, int start) =>
      PriceAllocation(
        units,
        net - discount,
        source,
        id: id,
        label: label,
        version: version,
        uses: uses,
        unit: unit,
        loyaltyDiscount: discount,
        loyaltyPoints: points,
        loyaltyStart: start,
      );

  PriceAllocation withAmount(int units, int net, {String? unit}) =>
      PriceAllocation(
        units,
        net,
        source,
        id: id,
        version: version,
        label: label,
        uses: uses,
        unit: unit ?? this.unit,
      );
}

final class PricedItem {
  const PricedItem(this.item, this.baseline, this.allocations);
  final PricingItem item;
  final PriceAllocation baseline;
  int get normal => baseline.net;
  final List<PriceAllocation> allocations;
  int get gross => priceMultiply(item.retail, item.units);
  int get net => priceSum(allocations.map((part) => part.net));
  int get discount => gross - net;
}

final class PricingQuote {
  const PricingQuote(this.lines, this.category, this.suggestions);
  final Map<String, PricedItem> lines;
  final PricingCategory? category;
  final List<({String sku, int units, String label})> suggestions;
  int get normal => priceSum(lines.values.map((line) => line.normal));
  int get net => priceSum(lines.values.map((line) => line.net));
  int get promoSavings => normal - net;
}

int priceSum(Iterable<int> values) =>
    pricingInteger(values.fold(BigInt.zero, (sum, v) => sum + BigInt.from(v)));

int priceMultiply(int a, int b) =>
    pricingInteger(BigInt.from(a) * BigInt.from(b));

int pricingInteger(BigInt value) {
  if (value > BigInt.from(Money.maxAmountMinor) || value < BigInt.zero) {
    throw const AppError('m510PricingRange');
  }
  return value.toInt();
}

int percentDiscount(int total, int basisPoints) => pricingInteger(
  (BigInt.from(total) * BigInt.from(basisPoints) + BigInt.from(5000)) ~/
      BigInt.from(10000),
);
