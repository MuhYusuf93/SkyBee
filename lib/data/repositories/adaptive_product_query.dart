import '../../core/domain/product_label_code.dart';
import '../../core/domain/qwerty_correction.dart';
import '../../core/domain/value_types.dart';
import '../../core/domain/unit_search_terms.dart';
import '../database/product_selection_schema.dart';
import 'query_support.dart';

final _words = RegExp(r'[\p{L}\p{N}]+', unicode: true);
final _digits = RegExp(r'\d');
final _onlyDigits = RegExp(r'^\d+$');
final _typoWord = RegExp(r'^[a-z]{4,18}$');
final _substringTerm = RegExp(r'^[a-z]{3,}$');
const _wordSeparators = ['/', '(', ')', '_', '+', '.', ',', '-'];
final _numberUnit = RegExp(
  r'(^|[^\p{L}\p{N}])(\d{1,8}(?:[.,]\d{1,3})?)\s*(ons|kg|mg|ml|g|l)(?=$|[^\p{L}\p{N}])',
  unicode: true,
);
const _unitScale = {
  'mg': 1000,
  'g': 1000000,
  'kg': 1000000000,
  'ons': 100000000,
  'ml': 1000000,
  'l': 1000000000,
};

/// Manual search. Scanner input never enters this matcher. Expressions operate
/// on authoritative rows, so renamed, archived and not-yet-indexed items have
/// the same search visibility as the rest of the catalogue.
final class AdaptiveProductQuery {
  AdaptiveProductQuery(
    String text, {
    this.groupMetadata = false,
    this.groupAliases = false,
    this.unitContext,
  }) : raw = text.trim(),
       phrase = normalizeName(text);

  final String raw, phrase;
  final bool groupMetadata, groupAliases;
  final UnitSearchContext? unitContext;
  String get _unitCode => '''SELECT u.product_id FROM product_units u
    JOIN store_feature_policy f ON f.id=1 AND f.packaging_visible=1
    WHERE u.barcode=? AND u.active=1 AND
    u.${unitContext == UnitSearchContext.sale ? 'sale_enabled' : 'purchase_enabled'}=1''';

  RegExpMatch? get _measure => _numberUnit.firstMatch(phrase);

  Iterable<String> get _occurrences {
    final measure = _measure;
    final words = measure == null
        ? phrase
        : phrase.replaceRange(measure.start, measure.end, ' ');
    return _words.allMatches(words).map((match) => match[0]!);
  }

  List<String> get _tokens => _occurrences.toSet().toList();

  // Normal matching still deduplicates terms. Correcting a repeated spelling
  // would require an edit at each occurrence, which exceeds one query edit.
  Set<String> get _correctable {
    final candidates = <String>{};
    final seen = <String>{};
    for (final word in _occurrences) {
      if (!seen.add(word)) {
        candidates.remove(word);
      } else if (_typoWord.hasMatch(word)) {
        candidates.add(word);
      }
    }
    return candidates;
  }

  /// Checks the typo budget before the caller runs a fallback SQL stage.
  bool get mayCorrect =>
      raw.length <= 200 &&
      ProductLabelCode.productId(raw) == null &&
      _tokens.length <= 3 &&
      _correctable.isNotEmpty;

  /// Pick a bounded set within the caller's hard-filtered scope before edit
  /// verification. Exact, prefix and other strong tiers remain complete.
  SqlQuery? typoCandidates(
    String scope,
    int limit, {
    bool unrestrictedActive = false,
  }) {
    if (limit <= 0 ||
        raw.length > 200 ||
        ProductLabelCode.productId(raw) != null) {
      return null;
    }
    final tokens = _tokens;
    final expandable = _correctable;
    if (tokens.length > 3 || expandable.isEmpty) return null;
    SqlQuery anchors(String field) => _combine('AND', [
      for (final token in expandable) _anchorMatch(field, token),
    ]);
    final names = anchors('p.compact_name');
    final aliases = anchors("replace(a.normalized_alias,' ','')");
    // A broad scope can test the small set of matching alias IDs instead
    // of seeking into the alias index once per catalogue row. Narrow scopes
    // retain the indexed per-SKU lookup.
    final aliasMatch = unrestrictedActive
        ? 'p.id IN(SELECT a.product_id FROM product_aliases a WHERE ${aliases.sql})'
        : 'EXISTS(SELECT 1 FROM product_aliases a '
              'WHERE a.product_id=p.id AND ${aliases.sql})';
    final metadata = groupMetadata
        ? _groupField((field) => anchors("replace($field,' ','')"))
        : null;
    // A sparse anchor can exhaust the name index, fetching a wide encrypted
    // product row for every key in name order. Scan the active global table
    // sequentially and let SQLite retain the same ordered top K instead.
    // Filtered, archived and range queries must keep the caller's scope.
    final source = unrestrictedActive
        ? 'products p NOT INDEXED WHERE p.is_deleted=0 AND'
        : '$scope p WHERE';
    return SqlQuery(
      '''SELECT p.id FROM $source (${names.sql}
       OR $aliasMatch
       ${metadata == null ? '' : 'OR ${metadata.sql}'}
       ) ORDER BY p.normalized_name COLLATE BINARY,p.id COLLATE BINARY LIMIT ?''',
      [
        ...names.arguments,
        ...aliases.arguments,
        ...?metadata?.arguments,
        limit,
      ],
    );
  }

  /// Fast first paint from existing identifier, name and alias indexes.
  /// Broader matching still verifies authoritative rows in a later read.
  SqlQuery indexedActiveCandidates() {
    final label = ProductLabelCode.productId(raw);
    final end = prefixEnd(phrase);
    final includeNames =
        label == null && _numberUnit.firstMatch(phrase) == null;
    final prefix =
        includeNames &&
        end != null &&
        _words.firstMatch(phrase)?.group(0) == phrase &&
        !_digits.hasMatch(phrase);
    final context = unitContext;
    final unitNames = context != null && includeNames && _tokens.length <= 8
        ? _indexedUnitNames(context).toList()
        : const <SqlQuery>[];
    return SqlQuery(
      '''SELECT product_id,MIN(relevance) AS relevance FROM (
        SELECT id AS product_id,0 AS relevance FROM products WHERE barcode=?
        UNION ALL SELECT id,0 FROM products WHERE sku=?
        ${unitContext == null ? '' : 'UNION ALL SELECT product_id,0 FROM ($_unitCode)'}
        ${label == null ? '' : 'UNION ALL SELECT id,0 FROM products WHERE id=?'}
        ${includeNames ? '''UNION ALL SELECT id,1 FROM products WHERE is_deleted=0 AND normalized_name=?
        UNION ALL SELECT product_id,2 FROM product_aliases WHERE normalized_alias=?''' : ''}
        ${prefix ? '''UNION ALL SELECT id,3 FROM products WHERE is_deleted=0
          AND normalized_name COLLATE BINARY>=? AND normalized_name COLLATE BINARY<?''' : ''}
        ${unitNames.map((query) => 'UNION ALL ${query.sql}').join('\n')}
      ) GROUP BY product_id''',
      [
        raw,
        raw,
        if (unitContext != null) raw,
        if (label != null) label.value,
        if (includeNames) ...[phrase, phrase],
        if (prefix) ...[phrase, end],
        for (final query in unitNames) ...query.arguments,
      ],
    );
  }

  /// A named SKU with an exact unit suffix can appear in the first paint.
  /// The name index limits the unit lookup to matching SKU IDs.
  Iterable<SqlQuery> _indexedUnitNames(UnitSearchContext context) sync* {
    final usage = context == UnitSearchContext.sale
        ? 'sale_enabled'
        : 'purchase_enabled';
    for (final split in unitSearchSplits(phrase)) {
      if (split.prefix.isEmpty) continue;
      final variants = unitSearchAlternatives(split.unit);
      final marks = List.filled(variants.length, '?').join(',');
      yield SqlQuery(
        '''SELECT p.id,5 FROM products p
      WHERE p.is_deleted=0 AND p.normalized_name=? AND EXISTS(
        SELECT 1 FROM product_units u JOIN store_feature_policy f ON f.id=1 AND f.packaging_visible=1
        WHERE u.product_id=p.id AND u.active=1 AND u.$usage=1 AND (
          lower(trim(u.label)) IN($marks) OR lower(trim(u.alias)) IN($marks) OR
          (lower(trim(u.label)) GLOB '* [0-9]*' AND
           rtrim(rtrim(lower(trim(u.label)),'0123456789')) IN($marks))
        )
      )''',
        [split.prefix, ...variants, ...variants, ...variants],
      );
    }
  }

  /// Lower tiers win. A single predicate is shared by all catalogue adapters;
  /// a caller supplies its own access check, product scope and final ordering.
  SqlQuery score({
    bool typo = true,
    bool structuredSize = true,
    SqlQuery? typoScope,
  }) {
    if (raw.isEmpty) return const SqlQuery('0', []);
    if (raw.length > 200) return const SqlQuery('NULL', []);
    final label = ProductLabelCode.productId(raw);
    final code = SqlQuery(
      '(p.barcode=? OR p.sku=?${label == null ? '' : ' OR p.id=?'}'
      '${unitContext == null ? '' : ' OR p.id=($_unitCode)'})',
      [raw, raw, if (label != null) label.value, if (unitContext != null) raw],
    );
    final measure = _measure;
    final terms = _tokens;
    if (label != null ||
        terms.length > 8 ||
        (terms.isEmpty && measure == null)) {
      return SqlQuery('CASE WHEN ${code.sql} THEN 0 END', code.arguments);
    }
    SqlQuery alias(SqlQuery match) => SqlQuery(
      'EXISTS(SELECT 1 FROM product_aliases a WHERE a.product_id=p.id AND ${match.sql})',
      match.arguments,
    );
    final tiers = <(SqlQuery, int)>[
      (code, 0),
      if (measure == null) ...[
        (SqlQuery('p.normalized_name=?', [phrase]), 1),
        (alias(SqlQuery('a.normalized_alias=?', [phrase])), 2),
      ],
    ];
    if (measure == null &&
        terms.length == 1 &&
        !_digits.hasMatch(terms.single)) {
      final end = prefixEnd(phrase);
      if (end != null) {
        tiers.add((
          SqlQuery(
            'p.normalized_name COLLATE BINARY>=? AND p.normalized_name COLLATE BINARY<?',
            [phrase, end],
          ),
          3,
        ));
      }
    }
    tiers.add((
      _matching(
        terms,
        measure,
        'p.normalized_name',
        alias,
        structuredSize: structuredSize,
      ),
      4,
    ));
    if (unitContext case final context?) {
      final expanded = _unitMatch(context, structuredSize: structuredSize);
      if (expanded != null) tiers.add((expanded, 5));
    }
    final corrections = typo && terms.length <= 3
        ? _correctable
        : const <String>{};
    if (corrections.isNotEmpty) {
      tiers.add((
        _combine('AND', [
          ?typoScope,
          _matching(
            terms,
            measure,
            'p.normalized_name',
            alias,
            structuredSize: structuredSize,
            corrections: corrections,
          ),
        ]),
        8,
      ));
    }
    return SqlQuery(
      'CASE ${tiers.map((tier) => 'WHEN ${tier.$1.sql} THEN ${tier.$2}').join(' ')} END',
      [for (final tier in tiers) ...tier.$1.arguments],
    );
  }

  SqlQuery _unitSelector(List<String> variants, String usage) {
    final marks = List.filled(variants.length, '?').join(',');
    final selector =
        '''SELECT product_id FROM product_units WHERE active=1 AND $usage=1
        AND lower(trim(label)) IN($marks) UNION ALL
        SELECT product_id FROM product_units WHERE active=1 AND $usage=1 AND alias IS NOT NULL
        AND lower(trim(alias)) IN($marks) UNION ALL
        SELECT product_id FROM product_units WHERE active=1 AND $usage=1 AND lower(trim(label)) GLOB '* [0-9]*'
        AND rtrim(rtrim(lower(trim(label)),'0123456789')) IN($marks)''';
    final arguments = [...variants, ...variants, ...variants];
    return SqlQuery(selector, arguments);
  }

  /// A lossless prefilter for one ASCII word. Normal matches must contain
  /// every letter in order, even across separators and abbreviations. For
  /// short terms the first letter also starts a word. Codes, units, groups,
  /// category matches and the frozen typo budget are independent sources.
  /// UNION deduplicates before fetching wide rows. No LIMIT is allowed here.
  SqlQuery? activeWordIds({String? typoTable}) {
    if (!RegExp(r'^[a-z]{1,18}$').hasMatch(phrase)) return null;
    // UNION may otherwise choose the ID index for its merge order, reading
    // every wide product even when there are no groups. The partial index
    // contains exactly the non-null memberships plus the ID since schema 58.
    final boundary = phrase.length < 3 ? '[ ${_wordSeparators.join()}]' : '';
    final pattern = '*$boundary${phrase.split('').join('*')}*';
    final units = unitContext == null
        ? null
        : _unitSelector(
            unitSearchAlternatives(phrase),
            unitContext == UnitSearchContext.sale
                ? 'sale_enabled'
                : 'purchase_enabled',
          );
    return SqlQuery(
      '''
      SELECT id FROM products WHERE barcode=?
      UNION SELECT id FROM products WHERE sku=?
      UNION SELECT id FROM products INDEXED BY products_catalog
        WHERE is_deleted=0 AND (' '||normalized_name) GLOB ?
      UNION SELECT product_id FROM product_aliases
        WHERE (' '||normalized_alias) GLOB ?
      UNION SELECT id FROM products WHERE category_id IN(
        SELECT id FROM categories WHERE is_deleted=0 AND (' '||normalized_name) GLOB ?)
      ${groupMetadata || groupAliases ? 'UNION SELECT id FROM products INDEXED BY products_group_browse WHERE product_group_id IS NOT NULL' : ''}
      ${units == null ? '' : 'UNION SELECT product_id FROM ($_unitCode) UNION SELECT product_id FROM (${units.sql})'}
      ${typoTable == null ? '' : 'UNION SELECT id FROM $typoTable'}
    ''',
      [
        raw,
        raw,
        pattern,
        pattern,
        pattern,
        if (units != null) ...[raw, ...units.arguments],
      ],
    );
  }

  SqlQuery? _unitMatch(
    UnitSearchContext context, {
    required bool structuredSize,
  }) {
    final choices = <SqlQuery>[];
    final usage = context == UnitSearchContext.sale
        ? 'sale_enabled'
        : 'purchase_enabled';
    for (final split in unitSearchSplits(phrase)) {
      final variants = unitSearchAlternatives(split.unit);
      final marks = List.filled(variants.length, '?').join(',');
      final unit = _unitSelector(variants, usage);
      final selector = unit.sql, arguments = unit.arguments;
      if (split.prefix.isNotEmpty) {
        final prefix = AdaptiveProductQuery(
          split.prefix,
          groupMetadata: groupMetadata,
          groupAliases: groupAliases,
        ).score(typo: false, structuredSize: structuredSize);
        // An indexed existence test rejects absent suffixes once. Inspect a
        // SKU's unit rows only when its product text matches the prefix.
        choices.add(
          SqlQuery(
            '''CASE WHEN EXISTS($selector) THEN CASE
              WHEN (${prefix.sql}) IS NOT NULL THEN EXISTS(
              SELECT 1 FROM product_units u
              WHERE u.product_id=p.id AND u.active=1 AND u.$usage=1
                AND (lower(trim(u.label)) IN($marks) OR lower(trim(u.alias)) IN($marks)
                  OR (lower(trim(u.label)) GLOB '* [0-9]*' AND
                    rtrim(rtrim(lower(trim(u.label)),'0123456789')) IN($marks)))
            ) ELSE 0 END ELSE 0 END''',
            [...arguments, ...prefix.arguments, ...arguments],
          ),
        );
        continue;
      }
      choices.add(SqlQuery('p.id IN($selector)', arguments));
    }
    if (choices.isEmpty) return null;
    final filter = _combine('OR', choices);
    return SqlQuery(
      '''EXISTS(SELECT 1 FROM store_feature_policy f WHERE f.id=1 AND f.packaging_visible=1)
      AND ${filter.sql}''',
      filter.arguments,
    );
  }

  /// Combine stored terms only for SKUs in an active group. Variant IDs are
  /// joined through the same group to preserve attribute identity.
  SqlQuery _groupField(SqlQuery Function(String field) match) {
    final test = match(
      _field(
        "p.normalized_name || ' ' || lower(g.name) || ' ' || "
        "lower(coalesce(g.attribute_label,'')) || ' ' || "
        "coalesce(v.normalized_label,'') || ' ' || "
        "coalesce(p.product_group_distinction_key,'')",
      ),
    );
    return SqlQuery('''
      (p.product_group_id IS NOT NULL AND EXISTS(SELECT 1 FROM product_groups g
        LEFT JOIN product_group_variants v
          ON v.id=p.product_group_variant_id AND v.group_id=g.id
        WHERE g.id=p.product_group_id AND g.archived=0 AND ${test.sql}))
    ''', test.arguments);
  }

  SqlQuery _matching(
    List<String> terms,
    RegExpMatch? measure,
    String nameColumn,
    SqlQuery Function(SqlQuery) alias, {
    required bool structuredSize,
    Set<String> corrections = const {},
  }) {
    final typo = corrections.isNotEmpty;
    final directTerms =
        measure == null && !typo && terms.every(_substringTerm.hasMatch);
    SqlQuery inField(String column, {bool normalized = false}) {
      if (terms.isEmpty) return const SqlQuery('1', []);
      final field = normalized ? column : _field(column);
      SqlQuery direct(String token) {
        if (_digits.hasMatch(token)) {
          return _numericToken(column, token, normalized: normalized);
        }
        if (directTerms || (terms.length > 1 && token.length >= 3)) {
          return SqlQuery('$column GLOB ?', ['*$token*']);
        }
        return _token(field, token);
      }

      final normal = {for (final token in terms) token: direct(token)};
      if (typo && terms.length > 1) {
        // One branch spends the full correction budget on one occurrence.
        // Every other token must match normally in the same searchable field.
        return _combine('OR', [
          for (final corrected in corrections)
            _combine('AND', [
              for (final token in terms)
                if (token != corrected) normal[token]!,
              _wordCorrection(field, corrected),
            ]),
        ]);
      }
      final tokens = _combine('AND', normal.values.toList());
      if (terms.length != 1 || _digits.hasMatch(terms.single)) {
        if (directTerms || normalized) return tokens;
        // Skip normalization on rows without a required literal token.
        final guard = terms.map((_) => 'instr($column,?)>0').join(' AND ');
        return SqlQuery('CASE WHEN $guard THEN ${tokens.sql} ELSE 0 END', [
          ...terms,
          ...tokens.arguments,
        ]);
      }
      final token = terms.single;
      final compact = "replace($field,' ','')";
      final compactCorrection = typo
          ? _fuzzy(compact, token, _edits(token).map((edit) => '$edit*'))
          : const SqlQuery('0', []);
      final alternatives = _combine('OR', [
        if (!directTerms) tokens,
        if (token.length >= 3) SqlQuery('$compact GLOB ?', ['$token*']),
        if (token.length >= 2 && token.length <= 4)
          SqlQuery("' '||$field||' ' GLOB ?", [
            "${token.split('').map((letter) => ' $letter*').join()}*",
          ]),
        if (token.length >= 5 && token.length <= 8)
          _abbreviation(field, token.substring(0, 2), token.substring(2)),
        if (typo) ...[
          _wordCorrection(field, token),
          // Compact prefixes may span words, as in "leminral" for
          // "Le Minerale". A single word must pass the complete word check
          // above so an untyped suffix cannot hide a second correction.
          SqlQuery(
            'CASE WHEN instr($field,\' \') BETWEEN 1 AND ? '
            'THEN ${compactCorrection.sql} ELSE 0 END',
            [token.length - 2, ...compactCorrection.arguments],
          ),
        ],
      ]);
      if (!directTerms) return alternatives;
      // Replacing punctuation can split words and compacting can join them.
      // Either fallback still needs every ASCII letter in order.
      return SqlQuery(
        'CASE WHEN ${tokens.sql} THEN 1 WHEN $column GLOB ? '
        'THEN ${alternatives.sql} ELSE 0 END',
        [
          ...tokens.arguments,
          "*${token.split('').join('*')}*",
          ...alternatives.arguments,
        ],
      );
    }

    SqlQuery groupAlias(String field) {
      final tested = inField(field);
      return SqlQuery(
        '(p.product_group_id IS NOT NULL AND EXISTS(SELECT 1 FROM product_group_aliases a '
        'JOIN product_groups g ON g.id=a.group_id AND g.archived=0 '
        'WHERE g.id=p.product_group_id AND ${tested.sql}))',
        tested.arguments,
      );
    }

    final match = _combine('OR', [
      inField(nameColumn),
      if (terms.isNotEmpty) alias(inField('a.normalized_alias')),
      if (groupMetadata && terms.isNotEmpty)
        _groupField((field) => inField(field, normalized: true)),
      if (groupAliases && terms.isNotEmpty && !typo)
        groupAlias('a.normalized_alias'),
      if (terms.isNotEmpty && !typo && measure == null)
        SqlQuery(
          'EXISTS(SELECT 1 FROM categories c WHERE c.id=p.category_id AND c.is_deleted=0 AND ${inField('c.normalized_name').sql})',
          inField('c.normalized_name').arguments,
        ),
    ]);
    if (measure == null) return match;
    return _combine('AND', [_measureFilter(measure, structuredSize), match]);
  }

  /// Exclude incompatible sizes before ranking or building a typo shortlist.
  /// Exact barcode/SKU input remains eligible even when it resembles a size.
  SqlQuery? get measurementScope {
    final measure = _measure;
    if (measure == null || ProductLabelCode.productId(raw) != null) return null;
    return _combine('OR', [
      SqlQuery(
        '(p.barcode=? OR p.sku=?${unitContext == null ? '' : ' OR p.id=($_unitCode)'})',
        [raw, raw, if (unitContext != null) raw],
      ),
      _measureFilter(measure, true),
    ]);
  }

  SqlQuery _measureFilter(RegExpMatch measure, bool structuredSize) {
    final unit = measure[3]!;
    final magnitude = _magnitude(measure[2]!, _unitScale[unit]!);
    if (magnitude == null) return const SqlQuery('0', []);
    final volume = unit == 'ml' || unit == 'l';
    final dimension = volume ? 'volume' : 'weight';
    final patterns = <String>[];
    final amounts = <String>{};
    for (final entry in _unitScale.entries) {
      if ((entry.key == 'ml' || entry.key == 'l') != volume) continue;
      final amount = _formatAmount(magnitude, entry.value);
      if (amount == null) continue;
      // Match the same separators that _field replaces without rebuilding
      // the normalized name for every legacy SKU and every candidate unit.
      const separator = '[ /()_+-]';
      for (final decimal in {amount, amount.replaceAll('.', ',')}) {
        amounts.add(decimal);
        for (final gap in ['', separator]) {
          patterns.add('*$separator$decimal$gap${entry.key}$separator*');
        }
      }
    }
    final sizePatterns = _glob("' '||p.normalized_name||' '", patterns);
    final amountPresent = amounts.map((_) => 'instr(p.normalized_name,?)>0');
    // Every accepted legacy spelling contains one of these exact numeric
    // substrings. CASE skips the wildcard checks for unrelated names.
    final literalSize = SqlQuery(
      "CASE WHEN ${amountPresent.join(' OR ')} THEN ${sizePatterns.sql} ELSE 0 END",
      [...amounts, ...sizePatterns.arguments],
    );
    // Structured size is authoritative if a value is present; a conflicting
    // number printed in an older product name cannot override that value.
    final constrained = structuredSize
        ? _combine('OR', [
            if (magnitude % 1000 == 0)
              SqlQuery(
                "${selectionDimensionSql('p.')}=? AND ${selectionSizeSql('p.')}=?",
                [dimension, magnitude ~/ 1000],
              ),
            SqlQuery(
              "${selectionDimensionSql('p.')} IS NULL AND ${literalSize.sql}",
              literalSize.arguments,
            ),
          ])
        : literalSize;
    return constrained;
  }
}

enum UnitSearchContext { sale, purchase }

int? _magnitude(String input, int scale) {
  final parts = input.replaceAll(',', '.').split('.');
  final milli =
      int.parse(parts.first) * 1000 +
      (parts.length == 1 ? 0 : int.parse(parts.last.padRight(3, '0')));
  final multiplier = scale ~/ 1000;
  // The indexed size and browser SQLite must agree on an exact integer.
  const maxExactInteger = 9007199254740991;
  if (milli > maxExactInteger ~/ multiplier) return null;
  return milli * multiplier;
}

String? _formatAmount(int magnitude, int scale) {
  final divisor = scale ~/ 1000;
  if (magnitude % divisor != 0) return null;
  final milli = magnitude ~/ divisor;
  if (milli % 1000 == 0) return '${milli ~/ 1000}';
  final fractional = (milli % 1000)
      .toString()
      .padLeft(3, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${milli ~/ 1000}.$fractional';
}

String _field(String column) {
  for (final separator in _wordSeparators) {
    column = "replace($column,'$separator',' ')";
  }
  return column;
}

SqlQuery _token(String field, String token) =>
    _glob("' '||$field||' '", ['* $token*', if (token.length >= 3) '*$token*']);

SqlQuery _wordCorrection(String field, String token) =>
    _fuzzy("' '||$field||' '", token, _edits(token).map((edit) => '* $edit *'));

/// Match numeric word boundaries directly. Normalizing each candidate first
/// runs the same replacements for every accepted spelling of the number.
SqlQuery _numericToken(
  String column,
  String token, {
  required bool normalized,
}) {
  // Keep the hyphen last so SQLite treats it as a literal class member.
  final boundary = normalized ? ' ' : '[ ${_wordSeparators.join()}]';
  return _glob("' '||$column||' '", [
    '*$boundary$token$boundary*',
    if (_onlyDigits.hasMatch(token))
      for (final unit in _unitScale.keys) '*$boundary$token$unit$boundary*',
  ]);
}

/// Keep wildcard verification behind an anchor shared with the shortlist.
SqlQuery _fuzzy(String field, String token, Iterable<String> patterns) {
  final verify = _glob(field, patterns.toSet());
  final gate = _anchorMatch(field, token);
  return SqlQuery("CASE WHEN ${gate.sql} THEN ${verify.sql} ELSE 0 END", [
    ...gate.arguments,
    ...verify.arguments,
  ]);
}

/// An edit leaves a forward pair except when a four-letter word swaps its
/// middle characters. Reversing other pairs admits unrelated rows that can
/// fill the bounded shortlist before the intended SKU.
SqlQuery _anchorMatch(String field, String token) {
  final anchors = {
    if (token.length >= 6)
      for (final start in [0, 2, 4]) token.substring(start, start + 2)
    else ...[
      for (var index = 0; index < token.length - 1; index++)
        token.substring(index, index + 2),
      if (token.length == 4) token[2] + token[1],
    ],
  };
  return SqlQuery(
    "(${anchors.map((_) => 'instr($field,?)>0').join(' OR ')})",
    anchors.toList(),
  );
}

/// One bounded edit or adjacent transposition. Inputs here contain ASCII
/// letters only; no user-supplied wildcard reaches an identifier comparison.
Iterable<String> _edits(String token) sync* {
  for (var i = 0; i < token.length; i++) {
    final before = token.substring(0, i), after = token.substring(i + 1);
    yield '$before[${qwertyNeighbors(token[i])}]$after';
    yield '$before$after';
    yield '$before[a-z]${token.substring(i)}';
    if (i + 1 < token.length && token[i] != token[i + 1]) {
      yield '$before${token[i + 1]}${token[i]}${token.substring(i + 2)}';
    }
  }
  yield '$token[a-z]';
}

SqlQuery _abbreviation(String field, String first, String second) {
  final tail = "ltrim(substr($field,instr($field,' ')+1))";
  return SqlQuery("instr($field,' ')>0 AND $field GLOB ? AND $tail GLOB ?", [
    '$first*',
    '$second*',
  ]);
}

SqlQuery _glob(String field, Iterable<String> patterns) => _combine('OR', [
  for (final pattern in patterns) SqlQuery('$field GLOB ?', [pattern]),
]);

SqlQuery _combine(String operator, List<SqlQuery> parts) => SqlQuery(
  "(${parts.map((part) => part.sql).join(' $operator ')})",
  [for (final part in parts) ...part.arguments],
);
