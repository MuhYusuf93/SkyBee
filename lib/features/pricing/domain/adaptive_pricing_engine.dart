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

    final baseline = {
      for (final item in items) item.sku: _normal(item, item.units, category),
    };
    final baseTotal = priceSum(baseline.values.map((part) => part.net));
    var bestTotal = baseTotal;
    var best = baseline.map((sku, part) => MapEntry(sku, [part]));
    final leaves = <String, PriceAllocation Function(int)>{};
    for (final item in items) {
      final productRules = rules
          .where(
            (rule) =>
                !rule.package &&
                rule.kind != AdaptivePromoKind.minimum &&
                item.saleable &&
                rule.covers(item),
          )
          .toList();
      final cached = <int, PriceAllocation>{};
      leaves[item.sku] = (units) => cached.putIfAbsent(units, () {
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
        return best;
      });
    }
    final packages = <_Package>[];
    final suggestions = <({String sku, int units, String label})>[];
    for (final rule in rules.where((rule) => rule.package)) {
      final recipe = rule.recipe;
      if (rule.kind == AdaptivePromoKind.buyGet &&
          rule.components.entries.every(
            (entry) =>
                bySku[entry.key]?.saleable == true &&
                bySku[entry.key]!.units >= entry.value,
          )) {
        final gift = rule.giftSku!;
        final missing = recipe[gift]! - (bySku[gift]?.units ?? 0);
        if (missing > 0) {
          suggestions.add((sku: gift, units: missing, label: rule.name));
        }
      }
      if (!recipe.entries.every(
        (entry) =>
            bySku[entry.key]?.saleable == true &&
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
      for (final item in items) item.sku: [leaves[item.sku]!(item.units)],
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
                leaves[skus[j]]!(qty[j]).net,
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
        if (units > 0) parts.add(leaves[sku]!(units));
        productScenario[sku] = parts;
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
      final scope = {
        for (final item in items)
          if (item.saleable && rule.covers(item))
            item.sku: baseline[item.sku]!.net,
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
      if (baseTotal - discount >= bestTotal) continue;
      final split = allocatePrice(discount, scope);
      bestTotal = baseTotal - discount;
      best = {
        for (final item in items)
          item.sku: [
            if ((split[item.sku] ?? 0) == 0)
              baseline[item.sku]!
            else
              _part(
                item.units,
                baseline[item.sku]!.net - split[item.sku]!,
                AdaptivePriceSource.transaction,
                rule,
              ),
          ],
      };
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
    PricingCategory? category,
  ) {
    final retail = priceMultiply(item.retail, qty);
    var best = PriceAllocation(qty, retail, AdaptivePriceSource.retail);
    if (!item.saleable) return best;
    for (final tier in item.tiers) {
      if (qty >= tier.minimum) {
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
    if (category == null) return best;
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
    return net >= best.net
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
