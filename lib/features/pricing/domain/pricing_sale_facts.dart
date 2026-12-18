import 'dart:convert';
import 'dart:math' as math;

import '../../cashier/domain/cashier_models.dart';
import '../../loyalty/domain/loyalty_models.dart';
import 'adaptive_pricing_engine.dart';
import 'pricing_models.dart';

/// Compares ordinary applications per line and a virtual package as a whole.
/// The stock service provides actual removal cost. Unknown cost cannot certify
/// a margin and never becomes a known zero.
bool adaptiveBelowCost(List<CartLine> lines, List<int?> costMicros) {
  final groups = <String, ({BigInt net, BigInt cost, bool known})>{};
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final parts = line.adaptiveFacts!['allocations'] as List;
    final known = costMicros[i] != null;
    final cost = BigInt.from(costMicros[i] ?? 0);
    int offset = 0;
    for (final part in parts.cast<Map<String, dynamic>>()) {
      final int units = part['units'] as int;
      final source = AdaptivePriceSource.values.byName(
        part['source'] as String,
      );
      final key = source == AdaptivePriceSource.package
          ? 'package:${part['id']}:${part['version']}'
          : 'line:$i';
      final before =
          groups[key] ?? (net: BigInt.zero, cost: BigInt.zero, known: true);
      BigInt prefix(int count) =>
          cost * BigInt.from(count) ~/ BigInt.from(line.quantity);
      groups[key] = (
        net: before.net + BigInt.from(part['net'] as int),
        cost: before.cost + prefix(offset + units) - prefix(offset),
        known: before.known && known,
      );
      offset += units;
    }
  }
  return groups.values.any(
    (group) => group.known && group.net * BigInt.from(1000000) < group.cost,
  );
}

/// Persist allocations after cash rounding as well as their original amounts.
/// Order is stable by package rule and SKU, with the highest fractional minor
/// units consumed first within each bucket when physical units are returned.
String pricingSaleFacts(
  Map<String, dynamic> facts,
  PricingCategory? category,
  int at,
  String currency,
  int scale,
  int rounding,
  bool reviewed,
) {
  final parts = (facts['allocations'] as List).cast<Map<String, dynamic>>();
  final roundingParts = allocatePrice(rounding, {
    for (var i = 0; i < parts.length; i++)
      i.toString().padLeft(4, '0'): parts[i]['net'] as int,
  });
  return jsonEncode({
    ...facts,
    'category': category?.id,
    'categoryLabel': category?.name,
    'categoryVersion': category?.revision,
    'at': at,
    'currency': currency,
    'scale': scale,
    'costWarningReviewed': reviewed,
    'allocations': [
      for (var i = 0; i < parts.length; i++)
        {
          ...parts[i],
          'settled':
              (parts[i]['net'] as int) -
              roundingParts[i.toString().padLeft(4, '0')]!,
        },
    ],
  });
}

int adaptiveReturnShare(
  String snapshot,
  int returned,
  int quantity, {
  bool beforeRedemption = false,
}) {
  final facts = jsonDecode(snapshot) as Map<String, dynamic>;
  final allocations = (facts['allocations'] as List)
      .cast<Map<String, dynamic>>();
  int offset = 0;
  int refund = 0;
  for (final part in allocations) {
    final int units = part['units'] as int;
    final amount = beforeRedemption
        ? (part['net'] as int) + (part['loyaltyDiscount'] as int? ?? 0)
        : part['settled'] as int;
    final int start = math.max(0, returned - offset);
    final int end = math.min(units, returned + quantity - offset);
    if (start < end) {
      final int remainder = amount % units;
      refund +=
          (amount ~/ units) * (end - start) +
          math.min<int>(end, remainder) -
          math.min<int>(start, remainder);
    }
    offset += units;
  }
  return refund;
}

/// Maps physical return ranges to their original positions in the redemption.
List<LoyaltyPointRange> adaptiveReturnPoints(
  String? snapshot,
  int returned,
  int quantity,
) {
  if (snapshot == null) return const [];
  final facts = jsonDecode(snapshot) as Map<String, dynamic>;
  final result = <LoyaltyPointRange>[];
  var offset = 0;
  for (final part
      in (facts['allocations'] as List).cast<Map<String, dynamic>>()) {
    final units = part['units'] as int;
    final points = part['loyaltyPoints'] as int? ?? 0;
    final from = math.max(0, returned - offset);
    final to = math.min(units, returned + quantity - offset);
    if (points > 0 && from < to) {
      final start = part['loyaltyStart'] as int;
      int prefix(int n) => (points ~/ units) * n + math.min(n, points % units);
      final first = start + prefix(from), last = start + prefix(to);
      if (first < last) result.add((start: first, end: last));
    }
    offset += units;
  }
  return result;
}

Map<String, Object?> loyaltyExportFields(String snapshot) {
  final facts = jsonDecode(snapshot) as Map<String, dynamic>;
  final parts = (facts['allocations'] as List).cast<Map<String, dynamic>>();
  final discount = parts.fold<int>(
    0,
    (sum, part) => sum + (part['loyaltyDiscount'] as int? ?? 0),
  );
  final points = parts.fold<int>(
    0,
    (sum, part) => sum + (part['loyaltyPoints'] as int? ?? 0),
  );
  return {
    'loyalty_discount_minor': discount.toString(),
    'loyalty_points_redeemed': points.toString(),
  };
}

/// Only display-safe campaign labels leave the transaction service.
Set<String> adaptiveReceiptLabels(String snapshot) {
  final facts = jsonDecode(snapshot) as Map<String, dynamic>;
  return {
    for (final part in facts['allocations'] as List)
      if (part['label'] case final String label
          when part['source'] != AdaptivePriceSource.category.name)
        label,
  };
}

/// Order quantities from the posted sale snapshot. The original item total
/// remains the settled amount and the receipt never looks up the live SKU.
List<String> adaptiveReceiptUnits(String? snapshot) {
  if (snapshot == null) return const [];
  final facts = jsonDecode(snapshot) as Map<String, dynamic>;
  final units = facts['units'] as List?;
  if (units == null) return const [];
  return [
    if ((facts['baseCount'] as int) > 0)
      '${facts['baseCount']} ${facts['baseLabel']}',
    for (final unit in units)
      '${unit['count']} ${unit['label']} × ${unit['factor']}',
  ];
}
