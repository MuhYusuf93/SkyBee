import 'dart:math' as math;

import '../../../core/domain/app_error.dart';
import 'pricing_models.dart';

/// Prices the store's base-SKU cart. All money arithmetic uses minor units.
/// The solver visits quantities, with a deterministic work budget shared by
/// every platform. It refuses oversized searches without settling on a quote.
final class AdaptivePricingEngine {
  const AdaptivePricingEngine();

  PricingQuote quote(
    Iterable<PricingItem> basket,
    Iterable<AdaptivePromotion> promotions, {
    required DateTime localTime,
    PricingCategory? category,
  }) {
    final items = basket.toList()..sort((a, b) => a.sku.compareTo(b.sku));
    final bySku = {for (final item in items) item.sku: item};
    if (bySku.length != items.length) {
      throw ArgumentError('Use one cart line per base SKU');
    }
    final rules =
        promotions
            .where(
              (rule) =>
                  rule.schedule.includes(localTime) &&
                  (rule.customers.isEmpty ||
                      rule.customers.contains(category?.id)),
            )
            .toList()
          ..sort((a, b) {
            final id = a.id.compareTo(b.id);
            return id == 0 ? a.version.compareTo(b.version) : id;
          });

    final normalParts = {
      for (final item in items)
        item.sku: item.choices.isEmpty
            ? [_normal(item, item.units, category)]
            : _mixed(item, item.units, category),
    };
    final baseline = normalParts.map(
      (sku, parts) => MapEntry(
        sku,
        parts.length == 1
            ? parts.single
            : PriceAllocation(
                bySku[sku]!.units,
                _partsTotal(parts),
                AdaptivePriceSource.retail,
              ),
      ),
    );
    final baseTotal = priceSum(baseline.values.map((part) => part.net));
    var bestTotal = baseTotal;
    var best = normalParts;
    final leaves = <String, List<PriceAllocation> Function(int)>{};
    for (final item in items) {
      final productRules = rules
          .where(
            (rule) =>
                !rule.package &&
                rule.kind != AdaptivePromoKind.minimum &&
                item.acceptsPromotion(rule) &&
                rule.covers(item),
          )
          .toList();
      final cached = <int, List<PriceAllocation>>{};
      leaves[item.sku] = (units) => cached.putIfAbsent(units, () {
        if (item.choices.isNotEmpty) {
          var parts = units == item.units
              ? normalParts[item.sku]!
              : _mixed(item, units, category);
          for (final rule in productRules) {
            if (units < rule.minimum) continue;
            final next = _mixed(item, units, category, promotion: rule);
            if (_partsTotal(next) < _partsTotal(parts)) parts = next;
          }
          return parts;
        }
        var best = _normal(item, units, category);
        for (final rule in productRules) {
          if (units < rule.minimum) continue;
          final gross = priceMultiply(item.retail, units);
          final value = switch (rule.kind) {
            AdaptivePromoKind.percent =>
              gross - percentDiscount(gross, rule.value),
            AdaptivePromoKind.amount => priceMultiply(
              math.max(0, item.retail - rule.value),
              units,
            ),
            AdaptivePromoKind.price => priceMultiply(
              math.min(item.retail, rule.value),
              units,
            ),
            _ => throw StateError('Product price kind'),
          };
          if (value < best.net) {
            best = _part(units, value, AdaptivePriceSource.product, rule);
          }
        }
        return [best];
      });
    }
    final packages = <_Package>[];
    final suggestions = <({String sku, int units, String label})>[];
    for (final rule in rules.where((rule) => rule.package)) {
      final recipe = rule.recipe;
      if (rule.kind == AdaptivePromoKind.buyGet &&
          rule.components.entries.every(
            (entry) =>
                bySku[entry.key]?.acceptsPromotion(rule) == true &&
                bySku[entry.key]!.units >= entry.value,
          )) {
        final gift = rule.giftSku!;
        final missing = recipe[gift]! - (bySku[gift]?.units ?? 0);
        if (missing > 0 &&
            (bySku[gift] == null || bySku[gift]!.acceptsPromotion(rule))) {
          suggestions.add((sku: gift, units: missing, label: rule.name));
        }
      }
      if (!recipe.entries.every(
        (entry) =>
            bySku[entry.key]?.acceptsPromotion(rule) == true &&
            bySku[entry.key]!.units >= entry.value,
      )) {
        continue;
      }
      final weights = {
        for (final sku in recipe.keys)
          sku: priceMultiply(bySku[sku]!.retail, recipe[sku]!),
      };
      final gross = priceSum(weights.values);
      final net = rule.kind == AdaptivePromoKind.buyGet
          ? gross - priceMultiply(bySku[rule.giftSku]!.retail, rule.giftUnits)
          : rule.value;
      if (net < gross) {
        packages.add(_Package(rule, recipe, allocatePrice(net, weights)));
      }
    }

    final productScenario = {
      for (final item in items) item.sku: leaves[item.sku]!(item.units),
    };
    var remainingWork = 20000;
    // Solve each connected component independently. Disjoint sets never
    // compete for units and their minimum costs can be summed.
    final pending = packages.toList();
    while (pending.isNotEmpty) {
      final group = [pending.removeAt(0)];
      final skuSet = group.first.recipe.keys.toSet();
      for (var index = 0; index < group.length; index++) {
        for (var other = 0; other < pending.length;) {
          if (pending[other].recipe.keys.any(group[index].recipe.containsKey)) {
            final next = pending.removeAt(other);
            skuSet.addAll(next.recipe.keys);
            group.add(next);
          } else {
            other++;
          }
        }
      }
      if (group.length > 24) throw const AppError('m510PricingTooComplex');
      group.sort((a, b) => a.rule.id.compareTo(b.rule.id));
      final skus = skuSet.toList()..sort();
      final start = [for (final sku in skus) bySku[sku]!.units];
      final costs = group.map((p) => priceSum(p.net.values)).toList();
      final recipes = [
        for (final p in group) [for (final sku in skus) p.recipe[sku] ?? 0],
      ];
      final memo = <String, ({int net, List<int> uses})>{};
      ({int net, List<int> uses}) solve(int at, List<int> qty) {
        final key = '$at:${qty.join(',')}';
        if (memo[key] case final old?) return old;
        if (at == group.length) {
          return (
            net: priceSum([
              for (var j = 0; j < skus.length; j++)
                _partsTotal(leaves[skus[j]]!(qty[j])),
            ]),
            uses: const <int>[],
          );
        }
        final recipe = recipes[at];
        var limit = group[at].rule.maxUses ?? 9007199254740991;
        for (var j = 0; j < skus.length; j++) {
          if (recipe[j] > 0) limit = math.min(limit, qty[j] ~/ recipe[j]);
        }
        if (limit + 1 > remainingWork) {
          throw const AppError('m510PricingTooComplex');
        }
        ({int net, List<int> uses})? winner;
        for (var uses = 0; uses <= limit; uses++) {
          if (--remainingWork < 0) {
            throw const AppError('m510PricingTooComplex');
          }
          final next = [
            for (var j = 0; j < skus.length; j++) qty[j] - recipe[j] * uses,
          ];
          final tail = solve(at + 1, next);
          final total = priceSum([priceMultiply(costs[at], uses), tail.net]);
          if (winner == null || total < winner.net) {
            winner = (net: total, uses: [uses, ...tail.uses]);
          }
        }
        return memo[key] = winner!;
      }

      final result = solve(0, start);
      for (var j = 0; j < skus.length; j++) {
        final sku = skus[j];
        final parts = <PriceAllocation>[];
        var units = start[j];
        for (var k = 0; k < group.length; k++) {
          final used = result.uses[k] * recipes[k][j];
          if (used == 0) continue;
          units -= used;
          parts.add(
            _part(
              used,
              priceMultiply(group[k].net[sku]!, result.uses[k]),
              AdaptivePriceSource.package,
              group[k].rule,
              uses: result.uses[k],
            ),
          );
        }
        final leftovers = units > 0
            ? leaves[sku]!(units)
            : const <PriceAllocation>[];
        productScenario[sku] = [
          ..._assignPromotedUnits(bySku[sku]!, parts, leftovers),
          ...leftovers,
        ];
      }
    }
    final productTotal = priceSum(
      productScenario.values.expand((parts) => parts).map((p) => p.net),
    );
    if (productTotal < bestTotal) {
      bestTotal = productTotal;
      best = productScenario;
    }

    for (final rule in rules.where(
      (rule) => rule.kind == AdaptivePromoKind.minimum,
    )) {
      final transactionBase = {
        for (final item in items)
          item.sku:
              item.acceptsPromotion(rule) &&
                  rule.covers(item) &&
                  item.choices.isNotEmpty
              ? _mixed(item, item.units, category, specialPrices: false)
              : normalParts[item.sku]!,
      };
      final scope = {
        for (final item in items)
          if (item.acceptsPromotion(rule) && rule.covers(item))
            item.sku: _partsTotal(transactionBase[item.sku]!),
      };
      final eligible = priceSum(scope.values);
      if (eligible < rule.minimum) continue;
      final discount = math.min(
        eligible,
        math.min(
          rule.maxDiscount ?? eligible,
          rule.percent ? percentDiscount(eligible, rule.value) : rule.value,
        ),
      );
      final totalBeforeDiscount = priceSum(
        transactionBase.values.map(_partsTotal),
      );
      if (totalBeforeDiscount - discount >= bestTotal) continue;
      final split = allocatePrice(discount, scope);
      bestTotal = totalBeforeDiscount - discount;
      best = {
        for (final item in items)
          item.sku: (split[item.sku] ?? 0) == 0
              ? normalParts[item.sku]!
              : _assignPromotedUnits(item, [
                  _part(
                    item.units,
                    scope[item.sku]! - split[item.sku]!,
                    AdaptivePriceSource.transaction,
                    rule,
                  ),
                ], const []),
      };
      bestTotal = priceSum(best.values.map(_partsTotal));
    }
    return PricingQuote(
      {
        for (final item in items)
          item.sku: PricedItem(
            item,
            baseline[item.sku]!,
            List.unmodifiable(best[item.sku]!),
          ),
      },
      category,
      List.unmodifiable(suggestions),
    );
  }

  PriceAllocation _normal(
    PricingItem item,
    int qty,
    PricingCategory? category, {
    int? wholesaleBasis,
    bool priceFractionalTies = false,
  }) {
    final retail = priceMultiply(item.retail, qty);
    var best = PriceAllocation(qty, retail, AdaptivePriceSource.retail);
    if (!item.saleable || item.choice == CartPriceChoice.retail) return best;
    if (item.legacyWholesale case final price?) {
      return PriceAllocation(
        qty,
        priceMultiply(price, qty),
        AdaptivePriceSource.wholesale,
      );
    }
    for (final tier in item.tiers) {
      if ((wholesaleBasis ?? qty) >= tier.minimum) {
        final net = priceMultiply(math.min(item.retail, tier.price), qty);
        if (net < best.net) {
          best = PriceAllocation(
            qty,
            net,
            AdaptivePriceSource.wholesale,
            id: item.sku,
            version: tier.minimum,
          );
        }
      }
    }
    if (category == null || !_categoryEligible(item, category)) return best;
    final rule = category.sku[item.sku];
    final net = switch (rule?.kind) {
      CategoryPriceKind.excluded => retail,
      CategoryPriceKind.price => priceMultiply(
        math.min(item.retail, rule!.value),
        qty,
      ),
      CategoryPriceKind.percent =>
        retail - percentDiscount(retail, rule!.value),
      null =>
        category.excludedCategories.contains(item.category)
            ? retail
            : retail - percentDiscount(retail, category.basisPoints),
    };
    final percent = _categoryPercent(item, category);
    final fractionalImprovement =
        priceFractionalTies &&
        percent != null &&
        _percentNumerator(retail, percent) <
            BigInt.from(best.net) * BigInt.from(10000);
    return net >= best.net && !fractionalImprovement
        ? best
        : PriceAllocation(
            qty,
            net,
            AdaptivePriceSource.category,
            id: category.id,
            version: category.revision,
            label: category.name,
          );
  }

  bool _categoryEligible(PricingItem item, PricingCategory category) =>
      item.choice == CartPriceChoice.automatic &&
      item.units >= (category.sku[item.sku]?.minimumUnits ?? 0);

  int? _categoryPercent(PricingItem item, PricingCategory? category) {
    if (category == null || !_categoryEligible(item, category)) return null;
    final rule = category.sku[item.sku];
    return switch (rule?.kind) {
      CategoryPriceKind.percent => rule!.value,
      null when !category.excludedCategories.contains(item.category) =>
        category.basisPoints,
      _ => null,
    };
  }

  BigInt _percentNumerator(int gross, int percent) =>
      BigInt.from(gross) * BigInt.from(10000 - percent);

  static int _partsTotal(List<PriceAllocation> parts) =>
      priceSum(parts.map((part) => part.net));

  Map<String, int> _composition(PricingItem item) {
    final counts = <String, int>{};
    var base = BigInt.from(item.units);
    for (final choice in item.choices) {
      if (choice.factor <= 0 ||
          choice.count <= 0 ||
          counts.containsKey(choice.id)) {
        throw ArgumentError('Invalid selling unit composition');
      }
      final converted = BigInt.from(choice.count) * BigInt.from(choice.factor);
      base -= converted;
      if (base < BigInt.zero) {
        throw ArgumentError('Selling units exceed SKU quantity');
      }
      counts[choice.id] = converted.toInt();
    }
    if (base > BigInt.zero) counts[''] = base.toInt();
    return counts;
  }

  /// Evaluate equivalent base pieces, with compact runs for the minor-unit
  /// remainders. In package scenarios the least expensive remainder is kept,
  /// so package uses can cover any of the physical pieces without double pricing.
  List<PriceAllocation> _mixed(
    PricingItem item,
    int qty,
    PricingCategory? category, {
    AdaptivePromotion? promotion,
    bool specialPrices = true,
  }) {
    if (qty == 0) return const [];
    final counts = _composition(item);
    final choices = {for (final choice in item.choices) choice.id: choice};
    final categoryPercent = _categoryPercent(item, category);
    final runs =
        <({int price, int units, String key, PriceAllocation offer})>[];
    for (final entry in counts.entries) {
      final units = entry.value;
      final key = entry.key;
      final selection = choices[key];
      final unitKey = key.isEmpty ? null : key;
      final gross = priceMultiply(item.retail, units);
      var offer = _normal(
        item,
        units,
        category,
        wholesaleBasis: item.units,
        priceFractionalTies: true,
      );
      final startingPercent = offer.source == AdaptivePriceSource.category
          ? categoryPercent
          : null;
      var score = startingPercent == null
          ? BigInt.from(offer.net) * BigInt.from(10000)
          : _percentNumerator(gross, startingPercent);
      if (item.saleable &&
          item.choice != CartPriceChoice.retail &&
          item.legacyWholesale == null &&
          specialPrices &&
          selection?.priceMinor != null) {
        final price = priceMultiply(selection!.priceMinor!, selection.count);
        final unitScore = BigInt.from(price) * BigInt.from(10000);
        if (unitScore < score) {
          score = unitScore;
          offer = PriceAllocation(
            units,
            price,
            AdaptivePriceSource.unit,
            id: key,
          );
        }
      }
      if (promotion != null) {
        final price = switch (promotion.kind) {
          AdaptivePromoKind.percent =>
            gross - percentDiscount(gross, promotion.value),
          AdaptivePromoKind.amount => priceMultiply(
            math.max(0, item.retail - promotion.value),
            units,
          ),
          AdaptivePromoKind.price => priceMultiply(
            math.min(item.retail, promotion.value),
            units,
          ),
          _ => throw StateError('Product price kind'),
        };
        final promotionScore = promotion.kind == AdaptivePromoKind.percent
            ? _percentNumerator(gross, promotion.value)
            : BigInt.from(price) * BigInt.from(10000);
        if (promotionScore < score) {
          offer = _part(units, price, AdaptivePriceSource.product, promotion);
        }
      }
      offer = offer.withAmount(units, offer.net, unit: unitKey);
      final average = offer.net ~/ units;
      final remainder = offer.net % units;
      runs.add((
        price: average,
        units: units - remainder,
        key: key,
        offer: offer,
      ));
      if (remainder > 0) {
        runs.add((
          price: average + 1,
          units: remainder,
          key: key,
          offer: offer,
        ));
      }
    }
    runs.sort((a, b) {
      final price = a.price.compareTo(b.price);
      return price == 0 ? a.key.compareTo(b.key) : price;
    });
    final best = <String, PriceAllocation>{};
    var needed = qty;
    for (final run in runs) {
      if (needed == 0) break;
      final used = math.min(needed, run.units);
      needed -= used;
      final previous = best[run.key];
      best[run.key] = run.offer.withAmount(
        (previous?.units ?? 0) + used,
        priceSum([previous?.net ?? 0, priceMultiply(used, run.price)]),
      );
    }
    // Round each percentage over the covered SKU quantity once, including
    // promoted base pieces inside packs. Distribute the exact discount back
    // to unit facts for checkout, receipts and partial refunds.
    void reconcile(AdaptivePriceSource source, int percent) {
      final gross = {
        for (final entry in best.entries)
          if (entry.value.source == source)
            entry.key: priceMultiply(item.retail, entry.value.units),
      };
      if (gross.isEmpty) return;
      final discounts = allocatePrice(
        percentDiscount(priceSum(gross.values), percent),
        gross,
      );
      for (final key in gross.keys) {
        final part = best[key]!;
        best[key] = part.withAmount(part.units, gross[key]! - discounts[key]!);
      }
    }

    if (categoryPercent != null) {
      reconcile(AdaptivePriceSource.category, categoryPercent);
    }
    if (promotion?.kind == AdaptivePromoKind.percent) {
      reconcile(AdaptivePriceSource.product, promotion!.value);
    }
    final keys = best.keys.toList()..sort();
    return [for (final key in keys) best[key]!];
  }

  List<PriceAllocation> _assignPromotedUnits(
    PricingItem item,
    List<PriceAllocation> parts,
    List<PriceAllocation> remaining,
  ) {
    if (item.choices.isEmpty || parts.isEmpty) return parts;
    final available = _composition(item);
    for (final part in remaining) {
      available.update(part.unit ?? '', (quantity) => quantity - part.units);
    }
    final keys = available.keys.toList()..sort();
    return [
      for (final part in parts) ..._splitPromotedUnits(part, keys, available),
    ];
  }

  List<PriceAllocation> _splitPromotedUnits(
    PriceAllocation part,
    List<String> keys,
    Map<String, int> available,
  ) {
    var left = part.units;
    final used = <String, int>{};
    for (final key in keys) {
      if (left == 0) break;
      final units = math.min(left, available[key]!);
      if (units == 0) continue;
      used[key] = units;
      available[key] = available[key]! - units;
      left -= units;
    }
    if (left != 0) throw StateError('Promotion allocation exceeds basket');
    final amounts = allocatePrice(part.net, used);
    return [
      for (final key in used.keys)
        part.withAmount(
          used[key]!,
          amounts[key]!,
          unit: key.isEmpty ? null : key,
        ),
    ];
  }

  PriceAllocation _part(
    int units,
    int net,
    AdaptivePriceSource source,
    AdaptivePromotion rule, {
    int? uses,
  }) => PriceAllocation(
    units,
    net,
    source,
    id: rule.id,
    version: rule.version,
    label: rule.name,
    uses: uses,
  );
}

final class _Package {
  const _Package(this.rule, this.recipe, this.net);
  final AdaptivePromotion rule;
  final Map<String, int> recipe, net;
}

/// Largest remainder with binary SKU IDs as tie-breaker. All weights are
/// non-negative and allocations sum to the exact requested amount.
Map<String, int> allocatePrice(int amount, Map<String, int> weights) {
  final total = weights.values.fold(
    BigInt.zero,
    (sum, n) => sum + BigInt.from(n),
  );
  if (amount == 0) return {for (final key in weights.keys) key: 0};
  if (total == BigInt.zero) {
    throw ArgumentError('Positive allocation needs weights');
  }
  final fractions = [
    for (final entry in weights.entries)
      (
        key: entry.key,
        numerator: BigInt.from(amount) * BigInt.from(entry.value),
      ),
  ];
  final result = {
    for (final part in fractions)
      part.key: pricingInteger(part.numerator ~/ total),
  };
  final remainder = amount - priceSum(result.values);
  fractions.sort((a, b) {
    final byFraction = (b.numerator % total).compareTo(a.numerator % total);
    return byFraction == 0 ? a.key.compareTo(b.key) : byFraction;
  });
  for (final part in fractions.take(remainder)) {
    result.update(part.key, (value) => value + 1);
  }
  return result;
}
