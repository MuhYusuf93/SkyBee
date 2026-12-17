import 'value_types.dart';

/// Exact vocabulary expansion for labels registered on a SKU. These terms
/// select search candidates and never identify a package without its SKU.
List<String> unitSearchAlternatives(String input) {
  final term = normalizeName(input);
  for (final words in const [
    ['dus', 'karton', 'carton', 'case'],
    ['pak', 'pack'],
    ['kotak', 'box'],
  ]) {
    if (words.contains(term)) return words;
  }
  return [term];
}

bool unitNameMatches(List<String> terms, String label, String? alias) {
  final name = normalizeName(label);
  final family = name.replaceFirst(RegExp(r' \d+$'), '');
  return terms.contains(name) ||
      terms.contains(family) ||
      alias != null && terms.contains(normalizeName(alias));
}

Iterable<({String prefix, String unit})> unitSearchSplits(String input) sync* {
  final value = normalizeName(input);
  if (value.isEmpty || value.length > 200) return;
  final parts = value.split(' ');
  for (var length = 1; length <= 3 && length <= parts.length; length++) {
    final start = parts.length - length;
    yield (
      prefix: parts.take(start).join(' '),
      unit: parts.skip(start).join(' '),
    );
  }
}
