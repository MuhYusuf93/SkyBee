import '../domain/adaptive_tax_engine.dart';

typedef TaxPriceImpact = ({
  String price,
  int amount,
  TaxPart? before,
  TaxPart? after,
});
typedef TaxImpactExample = ({
  String name,
  List<TaxPriceImpact> prices,
  bool admin,
});

/// A prospective boundary has the count across the full catalog and only a
/// few representative examples. Null time identifies the immediate change.
class TaxImpactPeriod {
  TaxImpactPeriod(this.at);
  final int? at;
  int affected = 0;
  final examples = <TaxImpactExample>[];
}

typedef TaxPreview = ({
  int count,
  int affected,
  List<TaxImpactPeriod> periods,
  List<({String name, String? rule, int? at})> issues,
  String currency,
  String proof,
});
