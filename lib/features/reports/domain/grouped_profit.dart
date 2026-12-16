import '../../../core/domain/value_types.dart';
import 'report_models.dart';

enum ProfitGrouping { product, category, supplier }

typedef GroupProfitScope = ({
  ReportFilter filter,
  ProfitGrouping grouping,
  String search,
});

typedef GroupProfitCursor = ({
  GroupProfitScope scope,
  int revision,
  String sortName,
  String id,
});

final class GroupProfitRow {
  const GroupProfitRow(
    this.id,
    this.name,
    this.revenueMinor,
    this.costMicros,
    this.coverage,
  );
  final String id;
  final String? name;
  final int revenueMinor;
  final int? costMicros;
  final ReportCostCoverage coverage;
  BigInt? get grossProfitMicros => grossProfitOf(revenueMinor, costMicros);
}

final class GroupProfitPage {
  const GroupProfitPage(this.currency, this.items, this.next);
  final CurrencyPolicy currency;
  final List<GroupProfitRow> items;
  final GroupProfitCursor? next;
}
