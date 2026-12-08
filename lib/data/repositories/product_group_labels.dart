import 'package:sqflite/sqflite.dart';

import '../../core/domain/value_types.dart';
import '../../features/inventory/domain/product_attributes.dart';

Future<String> productGroupLabel(
  DatabaseExecutor db,
  Map<String, Object?> product,
) async =>
    (await productGroupLabels(db, [product]))[product['id']] ??
    product['name'] as String;

/// Loads public catalog labels in one bounded query, only for grouped results.
/// The stored product name remains the authority for matching and editing.
Future<Map<String, String>> productGroupLabels(
  DatabaseExecutor db,
  List<Map<String, Object?>> products,
) async {
  final ids = products
      .where((row) => row['product_group_id'] != null)
      .map((row) => row['id'])
      .toList(growable: false);
  if (ids.isEmpty) return const {};
  final placeholders = List.filled(ids.length, '?').join(',');
  final rows = await db.rawQuery(
    '''SELECT p.id,p.name,g.name AS group_name,v.label AS variant,
       p.product_group_distinction,p.size_milli,p.size_unit,p.size_ons_milli
       FROM products p JOIN product_groups g ON g.id=p.product_group_id
       LEFT JOIN product_group_variants v ON v.id=p.product_group_variant_id
       WHERE p.id IN ($placeholders)''',
    ids,
  );
  return {for (final row in rows) row['id'] as String: _label(row)};
}

/// One bounded lookup for displayed SKUs. Archived siblings do not make an
/// active Layers action available.
Future<Set<Object?>> activeGroupAlternativesOn(
  DatabaseExecutor db,
  Iterable<Map<String, Object?>> products,
) async {
  final groups = products
      .map((row) => row['product_group_id'])
      .nonNulls
      .toSet();
  if (groups.isEmpty) return const {};
  final result = await db.rawQuery('''
    SELECT g.id FROM product_groups g
    WHERE g.archived=0 AND g.id IN (${List.filled(groups.length, '?').join(',')})
      AND EXISTS(SELECT 1 FROM products p
        WHERE p.product_group_id=g.id AND p.is_deleted=0
        LIMIT 1 OFFSET 1)
  ''', groups.toList());
  return result.map((row) => row['id']).toSet();
}

final _nameSize = RegExp(
  r'(?:^|[^\p{L}\p{N}])([0-9]{1,9}(?:[.,][0-9]{1,3})?)\s*(ons|kg|ml|g|l)(?![\p{L}\p{N}])',
  caseSensitive: false,
  unicode: true,
);

String _label(Map<String, Object?> row) {
  final name = row['name'] as String;
  final group = row['group_name'] as String;
  final parts = <String>[name];
  bool includes(String value) {
    final text = normalizeName(parts.join(' '));
    return RegExp(
      r'(?:^|[^\p{L}\p{N}])' +
          RegExp.escape(normalizeName(value)) +
          r'(?![\p{L}\p{N}])',
      unicode: true,
    ).hasMatch(text);
  }

  if (!includes(group)) parts.insert(0, group);
  if (row['variant'] case final String variant when !includes(variant)) {
    parts.add(variant);
  }
  final attributes = ProductAttributes.fromRow(row);
  final canonical = attributes.canonicalSize;
  if (canonical != null &&
      !_nameSize.allMatches(parts.join(' ')).any((match) {
        final value = match[1]!.replaceAll(',', '.');
        if (!RegExp(r'[1-9]').hasMatch(value)) return false;
        return ProductAttributes(
              sizeMilli: ProductAttributes.parseSize(value, language: 'en'),
              unit: match[2]!.toLowerCase(),
            ).canonicalSize ==
            canonical;
      })) {
    parts.add('${attributes.sizeText('en')} ${attributes.unit}');
  }
  if (row['product_group_distinction'] case final String distinction
      when !includes(distinction)) {
    parts.add(distinction);
  }
  return parts.join(' · ');
}
