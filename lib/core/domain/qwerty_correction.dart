/// Logical SkyBee QWERTY proximity in quarter-key units. Adjacent keys on
/// the same row are four units apart; adjacent rows allow up to five units.
const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
const _offsets = [0, 1, 3];
final _neighbors = List<String>.unmodifiable(_buildNeighbors());

Iterable<String> _buildNeighbors() sync* {
  final keys = {
    for (final (row, letters) in _rows.indexed)
      for (final (column, letter) in letters.split('').indexed)
        letter: (row: row, x: _offsets[row] + column * 4),
  };
  for (final letter in 'abcdefghijklmnopqrstuvwxyz'.split('')) {
    final key = keys[letter]!;
    yield [
      for (final MapEntry(key: other, value: pos) in keys.entries)
        if (pos.row == key.row && (pos.x - key.x).abs() == 4 ||
            (pos.row - key.row).abs() == 1 && (pos.x - key.x).abs() <= 5)
          other,
    ].join();
  }
}

/// Only ASCII letters have neighbors. Input is normalized by each matcher.
String qwertyNeighbors(String letter) {
  if (letter.length != 1) return '';
  final index = letter.codeUnitAt(0) - 97;
  return index < 0 || index >= 26 ? '' : _neighbors[index];
}

final _letters = RegExp(r'^[a-z]+$');

/// Verify exactly one substitution, insertion, deletion or adjacent swap.
/// A common prefix isolates the edit; the entire remaining suffix must match.
bool isKeyboardCorrection(String input, String word) {
  final difference = input.length - word.length;
  if (difference.abs() > 1 ||
      input == word ||
      !_letters.hasMatch(input) ||
      !_letters.hasMatch(word)) {
    return false;
  }
  var i = 0;
  while (i < input.length && i < word.length && input[i] == word[i]) {
    i++;
  }
  if (difference == 1) return input.substring(i + 1) == word.substring(i);
  if (difference == -1) return input.substring(i) == word.substring(i + 1);
  if (input.substring(i + 1) == word.substring(i + 1)) {
    return qwertyNeighbors(input[i]).contains(word[i]);
  }
  return i + 1 < input.length &&
      input[i] == word[i + 1] &&
      input[i + 1] == word[i] &&
      input.substring(i + 2) == word.substring(i + 2);
}
