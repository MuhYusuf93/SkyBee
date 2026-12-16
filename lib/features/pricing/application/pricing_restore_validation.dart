import 'dart:convert';

import 'package:sqflite/sqflite.dart';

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
    if (parts.isEmpty ||
        parts.length > 25 ||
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
