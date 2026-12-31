import '../../../core/domain/qwerty_correction.dart';
import '../../../l10n/app_localizations_en.dart';
import '../../../l10n/app_localizations_id.dart';
import '../../../l10n/localization.dart';
import '../domain/settings_registry.dart';

const settingsQueryLimit = 80;
const settingsResultLimit = 12;
final _typoWord = RegExp(r'^[a-z]{3,32}$');
final _spacesAndPunctuation = RegExp(r'[^a-z0-9]+');
const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
};

String normalizeSettingsQuery(String value) {
  final lower = value.toLowerCase();
  final folded = lower
      .split('')
      .map((letter) => _accents[letter] ?? letter)
      .join();
  return folded.replaceAll(_spacesAndPunctuation, ' ').trim();
}

/// A route-local immutable index. Postings contain only translated labels,
/// explicit aliases, and breadcrumb concepts. Availability is a separate
/// predicate so a locale or profile change leaves the text index reusable.
final class SettingsSearchIndex {
  SettingsSearchIndex([Iterable<SettingEntry> entries = settingsEntries])
    : _entries = List.unmodifiable(entries) {
    final byId = {for (final entry in _entries) entry.id: entry};
    final languages = [AppLocalizationsId(), AppLocalizationsEn()];
    for (final (index, entry) in _entries.indexed) {
      final titles = {
        for (final language in languages)
          normalizeSettingsQuery(localizedMessage(language, entry.label)),
      };
      final aliases = entry.aliases.map(normalizeSettingsQuery).toSet();
      final phrases = [...titles, ...aliases]
        ..removeWhere((value) => value.isEmpty);
      _phrases.add(phrases);
      for (final title in titles) {
        _post(_exact, title, index, 16000);
        for (final token in title.split(' ')) {
          _post(_words, token, index, 900);
        }
      }
      for (final alias in aliases) {
        _post(_exact, alias, index, 15000);
        for (final token in alias.split(' ')) {
          _post(_words, token, index, 790);
        }
      }
      for (final language in languages) {
        for (final label in [
          if (entry.group != null) entry.group!.label,
          if (byId[entry.parent] case final parent?) parent.label,
        ]) {
          for (final token in normalizeSettingsQuery(
            localizedMessage(language, label),
          ).split(' ')) {
            _post(_context, token, index, 190);
          }
        }
      }
    }
    for (final word in _words.keys) {
      for (var n = 1; n < word.length; n++) {
        _prefixes.putIfAbsent(word.substring(0, n), () => []).add(word);
      }
      if (word.length >= 3 && word.length <= 32) {
        _lengths.putIfAbsent(word.length, () => []).add(word);
      }
    }
  }

  final List<SettingEntry> _entries;
  final _phrases = <List<String>>[];
  final _exact = <String, Map<int, int>>{};
  final _words = <String, Map<int, int>>{};
  final _context = <String, Map<int, int>>{};
  final _prefixes = <String, List<String>>{};
  final _lengths = <int, List<String>>{};

  static void _post(
    Map<String, Map<int, int>> source,
    String word,
    int entry,
    int weight,
  ) {
    if (word.isEmpty) return;
    final posting = source.putIfAbsent(word, () => {});
    if ((posting[entry] ?? 0) < weight) posting[entry] = weight;
  }

  static void _merge(
    Map<int, int> scores,
    Map<int, int>? posting,
    int subtract,
    bool Function(int) allowed,
  ) {
    if (posting == null) return;
    for (final MapEntry(key: id, value: score) in posting.entries) {
      final next = score - subtract;
      if (next > (scores[id] ?? 0) && allowed(id)) scores[id] = next;
    }
  }

  List<SettingEntry> search(
    String input,
    bool Function(SettingEntry) available,
  ) {
    if (input.length > settingsQueryLimit) return const [];
    final query = normalizeSettingsQuery(input);
    final occurrences = query.split(' ');
    final tokens = occurrences.toSet().toList();
    if (query.isEmpty || tokens.length > 7) return const [];
    final exact = _exact[query];
    bool allowed(int id) =>
        available(_entries[id]) &&
        (!_entries[id].sensitive || exact?.containsKey(id) == true);
    final direct = <int, int>{};
    _merge(direct, exact, 0, allowed);

    final matches = [for (final token in tokens) _matches(token, allowed)];
    final combined = _combine(tokens, matches);
    for (final MapEntry(key: id, value: score) in combined.entries) {
      final phrasePrefix = _phrases[id].any(
        (phrase) => phrase.startsWith(query),
      );
      final rank = 6000 + score + (phrasePrefix ? 1700 : 0);
      if ((direct[id] ?? 0) < rank) direct[id] = rank;
    }

    if (direct.length < 3) {
      final counts = <String, int>{};
      for (final token in occurrences) {
        counts.update(token, (count) => count + 1, ifAbsent: () => 1);
      }
      final fuzzy = _combine(
        tokens,
        matches,
        corrections: [
          for (final token in tokens)
            if (counts[token] == 1) _fuzzy(token, allowed) else const {},
        ],
      );
      for (final MapEntry(key: id, value: score) in fuzzy.entries) {
        direct.putIfAbsent(id, () => 1000 + score ~/ 4);
      }
    }
    final ranked = direct.keys.toList()
      ..sort((a, b) {
        final score = direct[b]!.compareTo(direct[a]!);
        return score != 0 ? score : a.compareTo(b);
      });
    return [for (final id in ranked.take(settingsResultLimit)) _entries[id]];
  }

  Map<int, int> _matches(String token, bool Function(int) allowed) {
    final scores = <int, int>{};
    _merge(scores, _words[token], 0, allowed);
    for (final word in _prefixes[token] ?? const <String>[]) {
      _merge(
        scores,
        _words[word],
        135 + (word.length - token.length).clamp(0, 35),
        allowed,
      );
    }
    if (token.length >= 3) {
      for (final word in _words.keys) {
        if (!word.startsWith(token) && word.contains(token)) {
          // Prefer a distinctive term over a word shared by many titles.
          final posting = _words[word]!;
          _merge(scores, posting, 350 + posting.length, allowed);
        }
      }
    }
    return scores;
  }

  Map<int, int> _combine(
    List<String> tokens,
    List<Map<int, int>> matches, {
    List<Map<int, int>>? corrections,
  }) {
    final combined = <int, int>{};
    final candidates = {
      for (final match in matches) ...match.keys,
      if (corrections != null)
        for (final match in corrections) ...match.keys,
    };
    for (final id in candidates) {
      var sum = 0;
      var usedCorrection = false;
      for (final (i, token) in tokens.indexed) {
        var score = matches[i][id] ?? _context[token]?[id];
        if (score == null && !usedCorrection) {
          score = corrections?[i][id];
          usedCorrection = score != null;
        }
        if (score == null) {
          sum = 0;
          break;
        }
        sum += score;
      }
      if (sum > 0) combined[id] = sum ~/ tokens.length;
    }
    return combined;
  }

  Map<int, int> _fuzzy(String token, bool Function(int) allowed) {
    final size = token.length;
    if (!_typoWord.hasMatch(token)) {
      return const {};
    }
    if (size == 3) {
      // The only three-character correction is an unambiguous adjacent swap.
      final swapped = {
        '${token[1]}${token[0]}${token[2]}',
        '${token[0]}${token[2]}${token[1]}',
      }..remove(token);
      final candidates = swapped.where(_words.containsKey).toList();
      if (candidates.length != 1) return const {};
      final result = <int, int>{};
      _merge(result, _words[candidates.single], 620, allowed);
      return result.length == 1 ? result : const {};
    }
    final scores = <int, int>{};
    var checked = 0;
    for (var length = size - 1; length <= size + 1; length++) {
      for (final word in _lengths[length] ?? const <String>[]) {
        if (++checked > 520) return scores;
        if (isKeyboardCorrection(token, word)) {
          _merge(scores, _words[word], 595, allowed);
        }
      }
    }
    return scores;
  }
}
