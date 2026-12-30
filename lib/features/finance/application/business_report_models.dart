import '../../../core/domain/value_types.dart';
import '../../reports/domain/report_models.dart';

enum BusinessReport { overview, profit, cash, position, income, obligations }

enum BusinessReportOption {
  details(1),
  position(2),
  export(4);

  const BusinessReportOption(this.bit);
  final int bit;

  static int defaults(String? preset) => switch (preset) {
    'growing' => 5,
    'advanced' || 'custom' => 7,
    _ => 0,
  };
}

typedef BusinessReportPolicy = ({int flags, int defaults, int? override});

enum BusinessMetric {
  operationalSales,
  sales,
  knownSales,
  unknownSales,
  cost,
  writeDown,
  stockLoss,
  unclassifiedStock,
  unresolvedReceiptFunding,
  gross,
  administration,
  income,
  expense,
  fee,
  result,
  funds,
  operating,
  investing,
  financing,
  transfer,
  boundaryTransfer,
  adjustment,
  netMovement,
  receivable,
  supplierPayable,
  pending,
  payout,
  supplierCredit,
  loan,
  refundPayable,
  investorDistributionPayable,
  payrollPayable,
  employeeAdvanceReceivable,
  payrollOverpaid,
  payrollOtherPayable,
  providerClearing,
  businessAsset,
  tax,
  taxOverpaid,
  inventory,
  unassigned,
  recordedResources,
  recordedObligations,
  recordedPosition,
  supportedDifference,
  unsupportedGross,
  observed,
}

enum BusinessValueState { recorded, empty, partial, unknown }

typedef BusinessPeriod = ({CalendarDate first, CalendarDate last});
typedef BusinessCoverage = ({
  ReportProfitStatus status,
  BigInt knownActivityMinor,
  BigInt activityMinor,
  int? coverageTenths,
});
typedef BusinessFilter = ({
  String? account,
  String? category,
  String? kind,
  String? status,
});
const emptyBusinessFilter = (
  account: null,
  category: null,
  kind: null,
  status: null,
);

typedef BusinessMetricRow = ({
  BusinessMetric metric,
  BigInt? micros,
  BusinessValueState state,
  int count,
});

typedef BusinessBalance = ({
  String key,
  String name,
  String kind,
  bool archived,
  bool openingKnown,
  bool closingKnown,
  BigInt opening,
  BigInt inflow,
  BigInt outflow,
  BigInt adjustment,
  BigInt closing,
});

typedef BusinessGroup = ({
  BusinessMetric metric,
  String? category,
  String? name,
  String? seed,
  String? account,
  int count,
  BigInt micros,
});

bool businessAvailableFundsKind(String kind) =>
    const {'drawer', 'reserve', 'bank', 'wallet'}.contains(kind);

typedef BusinessDetailCursor = ({int at, String id, String leg});
typedef BusinessDetail = ({
  BusinessDetailCursor cursor,
  String source,
  String? related,
  String kind,
  String? account,
  String? accountName,
  String? category,
  String? categoryName,
  String? categorySeed,
  String status,
  BigInt? micros,
});

const businessDrillMetrics = {
  BusinessMetric.operationalSales,
  BusinessMetric.sales,
  BusinessMetric.knownSales,
  BusinessMetric.unknownSales,
  BusinessMetric.cost,
  BusinessMetric.writeDown,
  BusinessMetric.stockLoss,
  BusinessMetric.unclassifiedStock,
  BusinessMetric.unresolvedReceiptFunding,
  BusinessMetric.administration,
  BusinessMetric.income,
  BusinessMetric.expense,
  BusinessMetric.fee,
  BusinessMetric.funds,
  BusinessMetric.operating,
  BusinessMetric.investing,
  BusinessMetric.financing,
  BusinessMetric.transfer,
  BusinessMetric.boundaryTransfer,
  BusinessMetric.adjustment,
  BusinessMetric.netMovement,
  BusinessMetric.receivable,
  BusinessMetric.supplierPayable,
  BusinessMetric.pending,
  BusinessMetric.payout,
  BusinessMetric.supplierCredit,
  BusinessMetric.loan,
  BusinessMetric.refundPayable,
  BusinessMetric.investorDistributionPayable,
  BusinessMetric.payrollPayable,
  BusinessMetric.employeeAdvanceReceivable,
  BusinessMetric.payrollOverpaid,
  BusinessMetric.payrollOtherPayable,
  BusinessMetric.providerClearing,
  BusinessMetric.businessAsset,
  BusinessMetric.tax,
  BusinessMetric.inventory,
  BusinessMetric.unassigned,
  BusinessMetric.supportedDifference,
  BusinessMetric.unsupportedGross,
  BusinessMetric.observed,
};

final class BusinessReportSnapshot {
  const BusinessReportSnapshot({
    required this.report,
    required this.period,
    required this.filter,
    required this.start,
    required this.end,
    required this.generated,
    required this.cutover,
    required this.zone,
    required this.store,
    required this.currency,
    required this.generation,
    required this.session,
    required this.revision,
    required this.flags,
    required this.rows,
    required this.balances,
    required this.groups,
    required this.categories,
    required this.accounts,
    required this.coverage,
    required this.matchedTransfers,
    this.closeId,
    this.closeBasis = 1,
  });

  final BusinessReport report;
  final BusinessPeriod period;
  final BusinessFilter filter;
  final int start, end, generated, generation, session, revision, flags;
  final int? cutover;
  final String zone, store;
  final CurrencyPolicy currency;
  final List<BusinessMetricRow> rows;
  final List<BusinessBalance> balances;
  final List<BusinessGroup> groups;
  final Map<String, String> categories, accounts;
  final BusinessCoverage? coverage;
  final BigInt matchedTransfers;
  final String? closeId;
  final int closeBasis;

  bool get activeAtCutoff => cutover != null && cutover! < end;
  bool get crossesCutover => activeAtCutoff && start < cutover!;
  bool get exportEnabled => flags & BusinessReportOption.export.bit != 0;
}
