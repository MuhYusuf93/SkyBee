import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';
import '../../cashier/domain/sale_unit_selection.dart';
import '../../inventory/domain/product_unit.dart';
import '../domain/pricing_models.dart';

/// Restore checks commercial facts before the staged workspace can be promoted.
abstract final class PricingRestoreValidation {
  static const invalid = FormatException('backupPromotionSnapshotInvalid');

  static Map<String, dynamic> _decode(Object? text, {int max = 65536}) {
    if (text is! String || text.length > max) throw invalid;
    return jsonDecode(text) as Map<String, dynamic>;
  }

  static Future<void> validateRules(DatabaseExecutor db) async {
    String? id;
    int? version;
    while (true) {
      final rows = await db.query(
        'pricing_promotion_versions',
        columns: ['id', 'version', 'definition'],
        where: id == null ? null : '(id,version)>(?,?)',
        whereArgs: id == null ? null : [id, version],
        orderBy: 'id,version',
        limit: 100,
      );
      if (rows.isEmpty) return;
      for (final row in rows) {
        try {
          final definition = AdaptivePromotion.fromJson(
            _decode(row['definition']),
          );
          definition.validate();
          if (definition.id != row['id'] ||
              definition.version != row['version']) {
            throw invalid;
          }
        } catch (_) {
          throw invalid;
        }
      }
      id = rows.last['id'] as String;
      version = rows.last['version'] as int;
    }
  }

  static bool validatePosted(Map<String, Object?> row) {
    final raw = row['adaptive_price_json'];
    if (raw == null) return false;
    final facts = _decode(raw);
    final parts = (facts['allocations'] as List).cast<Map<String, dynamic>>();
    final net = facts['net'] as int;
    final gross = facts['gross'] as int;
    final normal = facts['normal'] as int;
    final units = (facts['units'] as List?)?.cast<Map<String, dynamic>>();
    if (parts.isEmpty ||
        parts.length > (units == null ? 25 : 1024) ||
        gross != row['gross_minor'] ||
        gross - net != row['discount_minor'] ||
        normal < 0 ||
        normal > gross ||
        net < 0 ||
        net > gross ||
        facts['currency'] != row['pricing_currency'] ||
        facts['scale'] != row['pricing_scale'] ||
        facts['at'] is! int ||
        facts['costWarningReviewed'] is! bool) {
      throw invalid;
    }
    for (final part in parts) {
      if ((part['units'] as int) <= 0 ||
          (part['settled'] as int) < 0 ||
          (part['net'] as int) < (part['settled'] as int)) {
        throw invalid;
      }
      AdaptivePriceSource.values.byName(part['source'] as String);
    }
    if (units != null) {
      final remaining = <String?, BigInt>{
        null: BigInt.from(Quantity(facts['baseCount'] as int).value),
      };
      ProductUnit.validateLabel(facts['baseLabel'] as String);
      for (final raw in units) {
        final unit = SaleUnitSelection.fromJson(raw);
        final id = unit.unit.id.value;
        if (remaining.containsKey(id) ||
            unit.unit.revision < 0 ||
            (unit.unit.priceMinor ?? 0) < 0) {
          throw invalid;
        }
        ProductUnit.validateLabel(unit.unit.label);
        remaining[id] = BigInt.from(unit.baseQuantity);
      }
      for (final part in parts) {
        final id = part['unit'] as String?;
        if (!remaining.containsKey(id)) throw invalid;
        remaining.update(
          id,
          (count) => count - BigInt.from(part['units'] as int),
        );
      }
      if (remaining.values.any((count) => count != BigInt.zero)) throw invalid;
    }
    if (priceSum(parts.map((part) => part['units'] as int)) !=
            row['quantity'] ||
        priceSum(parts.map((part) => part['settled'] as int)) !=
            row['total_rupiah'] ||
        priceSum(parts.map((part) => part['net'] as int)) != net) {
      throw invalid;
    }
    return true;
  }
}
