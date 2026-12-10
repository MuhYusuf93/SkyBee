import 'dart:convert';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'product_selection_filter.dart';

enum CatalogFacet { group, variant, size }

/// A caller no longer owns the result of a read-only search request.
final class DeepSearchSuperseded implements Exception {
  const DeepSearchSuperseded();
}

/// Independent route state. A scoped ranking hint never becomes an implicit
/// filter, and switching back to Global can restore the original request.
final class DeepSearchRequest {
  DeepSearchRequest({
    this.query = '',
    this.rankingHint = '',
    this.groupId,
    this.selection = ProductSelectionFilter.none,
    Map<CatalogFacet, Set<String>> facets = const {},
    this.typoBudget = 240,
  }) : facets = Map.unmodifiable({
         for (final entry in facets.entries)
           if (entry.value.isNotEmpty) entry.key: Set.unmodifiable(entry.value),
       }) {
    if (query.length > 200 ||
        rankingHint.length > 200 ||
        (groupId == null && rankingHint.isNotEmpty) ||
        typoBudget < 0 ||
        typoBudget > maxTypoBudget) {
      throw const AppError('selectionInvalid');
    }
    for (final entry in this.facets.entries) {
      if (entry.value.length > 30 ||
          entry.value.any((value) => !_validFacet(entry.key, value))) {
        throw const AppError('selectionInvalid');
      }
    }
  }

  final String query, rankingHint;
  final EntityId? groupId;
  final ProductSelectionFilter selection;
  final Map<CatalogFacet, Set<String>> facets;
  static const maxTypoBudget = 600;
  final int typoBudget;

  static bool _validFacet(CatalogFacet facet, String value) {
    if (value.isEmpty) return true;
    if (facet == CatalogFacet.size) {
      return RegExp(r'^(weight|volume):[1-9][0-9]{0,14}$').hasMatch(value);
    }
    return RegExp(
      r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
    ).hasMatch(value);
  }

  Map<String, Object?> toJson() => {
    'query': query.trim(),
    'hint': rankingHint.trim(),
    'group': groupId?.value,
    'selection': selection.toJson(),
    'budget': typoBudget,
    'facets': {
      for (final entry in facets.entries)
        entry.key.name: entry.value.toList()..sort(),
    },
  };

  factory DeepSearchRequest.fromJson(Map<String, dynamic> json) {
    try {
      final selected = json['facets'] as Map<String, dynamic>;
      return DeepSearchRequest(
        query: json['query'] as String,
        rankingHint: json['hint'] as String,
        groupId: json['group'] == null
            ? null
            : EntityId(json['group'] as String),
        selection: ProductSelectionFilter.fromJson(
          json['selection'] as Map<String, dynamic>?,
        ),
        typoBudget: json['budget'] as int,
        facets: {
          for (final entry in selected.entries)
            CatalogFacet.values.byName(entry.key): (entry.value as List)
                .cast<String>()
                .toSet(),
        },
      );
    } on Object {
      throw const AppError('selectionInvalid');
    }
  }

  String get fingerprint => jsonEncode([
    query.trim(),
    rankingHint.trim(),
    groupId?.value,
    selection.toJson(),
    typoBudget,
    for (final facet in CatalogFacet.values) facets[facet]?.toList()?..sort(),
  ]);
}

final class CatalogFacetOption {
  const CatalogFacetOption(this.id, this.label, this.skuCount, {this.detail});
  final String id, label;
  final String? detail;
  final int skuCount;
}

typedef CatalogFacetCursor = ({String label, String id, String snapshot});

final class CatalogFacetPage {
  const CatalogFacetPage(
    this.options, {
    required this.hasMore,
    this.nextCursor,
  });
  final List<CatalogFacetOption> options;
  final bool hasMore;
  final CatalogFacetCursor? nextCursor;
}

CatalogFacetCursor? catalogFacetPosition(Object? wire) {
  if (wire == null) return null;
  if (wire case [final String label, final String id, final String snapshot]
      when label.length <= 256 &&
          id.length <= 128 &&
          RegExp(r'^[a-f0-9]{64}$').hasMatch(snapshot)) {
    return (label: label, id: id, snapshot: snapshot);
  }
  throw const AppError('selectionInvalid');
}

List<String>? catalogFacetPositionJson(CatalogFacetCursor? cursor) =>
    cursor == null ? null : [cursor.label, cursor.id, cursor.snapshot];
