const _radix = 65536;
const _divisors = [1, 65536, 4294967296, 281474976710656];

/// Split signed SQLite INTEGERs before aggregation. Each sum accumulates
/// digits of at most 16 bits. Return decimal text so the Web bridge can
/// transfer summed digits larger than JavaScript's safe integer range.
String exactSqlSum(String name, String column) => [
  for (var i = 0; i < _divisors.length; i++)
    'CAST(COALESCE(SUM((($column)/${_divisors[i]})%$_radix),0) AS TEXT) AS ${name}_$i',
].join(',');

BigInt readExactSqlSum(Map<String, Object?> row, String name) {
  var value = BigInt.zero;
  final radix = BigInt.from(_radix);
  for (var i = _divisors.length - 1; i >= 0; i--) {
    final digit = row['${name}_$i'] as String?;
    value = value * radix + (digit == null ? BigInt.zero : BigInt.parse(digit));
  }
  return value;
}
