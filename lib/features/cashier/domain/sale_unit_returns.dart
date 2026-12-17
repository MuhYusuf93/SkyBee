import 'dart:convert';
import 'dart:math' as math;

import '../../../core/domain/app_error.dart';
import 'sale_unit_selection.dart';

typedef SaleUnitRange = ({int start, int end});

/// The allocation order comes from the original sale. Returning a package
/// consumes only the remaining pieces priced for that original unit.
final class SaleUnitReturns {
  SaleUnitReturns._(Map<String, dynamic> facts)
    : selections = (facts['units'] as List)
          .cast<Map<String, dynamic>>()
          .map(SaleUnitSelection.fromJson)
          .toList(),
      _allocations = (facts['allocations'] as List)
          .cast<Map<String, dynamic>>();

  static SaleUnitReturns? read(String? snapshot) {
    if (snapshot == null) return null;
    final facts = jsonDecode(snapshot) as Map<String, dynamic>;
    return facts['units'] == null ? null : SaleUnitReturns._(facts);
  }

  final List<SaleUnitSelection> selections;
  final List<Map<String, dynamic>> _allocations;

  List<SaleUnitRange> plan(
    int quantity,
    String? unitId,
    List<SaleUnitRange> used,
  ) {
    if (unitId != null) {
      final unit = selections
          .where((part) => part.unit.id.value == unitId)
          .singleOrNull;
      if (unit == null || quantity % unit.unit.factor != 0) {
        throw const AppError('m54ReturnQuantity');
      }
    }
    final ranges = <SaleUnitRange>[];
    var offset = 0, needed = quantity, index = 0;
    for (final allocation in _allocations) {
      var cursor = offset;
      offset += allocation['units'] as int;
      if (unitId != null && unitId != allocation['unit']) continue;
      while (cursor < offset && needed > 0) {
        while (index < used.length && used[index].end <= cursor) {
          index++;
        }
        final claimed = index < used.length ? used[index] : null;
        if (claimed != null && claimed.start <= cursor) {
          cursor = claimed.end;
        } else {
          final end = math.min(
            math.min(offset, claimed?.start ?? offset),
            cursor + needed,
          );
          ranges.add((start: cursor, end: end));
          needed -= end - cursor;
          cursor = end;
        }
      }
      if (needed == 0) return merge(ranges);
    }
    throw const AppError('m54ReturnQuantity');
  }

  static List<SaleUnitRange> merge(Iterable<SaleUnitRange> ranges) {
    final sorted = ranges.toList()..sort((a, b) => a.start.compareTo(b.start));
    final joined = <SaleUnitRange>[];
    for (final range in sorted) {
      final last = joined.lastOrNull;
      if (range.start < 0 ||
          range.end <= range.start ||
          (last != null && range.start < last.end)) {
        throw const FormatException('Invalid sale return range');
      }
      if (last != null && range.start == last.end) {
        joined[joined.length - 1] = (start: last.start, end: range.end);
      } else {
        joined.add(range);
      }
    }
    return joined;
  }

  static List<SaleUnitRange> decode(String encoded) => [
    for (final row in (jsonDecode(encoded) as List).cast<List>())
      (start: row[0] as int, end: row[1] as int),
  ];

  static String encode(Iterable<SaleUnitRange> ranges) => jsonEncode([
    for (final range in ranges) [range.start, range.end],
  ]);
}
