/// Production statements are also consumed by query-plan tests.
final class SqlQuery {
  const SqlQuery(this.sql, this.arguments);
  final String sql;
  final List<Object?> arguments;
}

/// Unicode scalar successor matches SQLite UTF-8 BINARY prefix ordering.
String? prefixEnd(String prefix) {
  final scalars = prefix.runes.toList();
  for (var index = scalars.length - 1; index >= 0; index--) {
    if (scalars[index] < 0x10ffff) {
      var next = scalars[index] + 1;
      if (next == 0xd800) next = 0xe000;
      return String.fromCharCodes([...scalars.take(index), next]);
    }
  }
  return null;
}
