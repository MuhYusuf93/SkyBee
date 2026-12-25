import '../../../core/domain/value_types.dart';

enum ReportSection { sales, payments }

BigInt? grossProfitOf(int salesMinor, int? costMicros) => costMicros == null
    ? null
    : BigInt.from(salesMinor) * BigInt.from(CostAmount.scale) -
          BigInt.from(costMicros);

enum ReportProfitStatus { complete, partial, unknown, noActivity }

/// Coverage counts signed sale, reversal and return snapshots. Monetary
/// coverage uses absolute activity per line so opposing events cannot cancel.
final class ReportCostCoverage {
  ReportCostCoverage({
    required bool hasActivity,
    required int knownLines,
    required int unknownLines,
    required this.knownSalesMinor,
    required this.unknownSalesMinor,
    required this.knownCostMicros,
    required this.knownActivityMinor,
    required this.activityMinor,
  }) : status = statusOf(hasActivity, knownLines, unknownLines);

  static ReportProfitStatus statusOf(
    bool hasActivity,
    int knownLines,
    int unknownLines,
  ) => !hasActivity
      ? ReportProfitStatus.noActivity
      : knownLines == 0
      ? ReportProfitStatus.unknown
      : unknownLines == 0
      ? ReportProfitStatus.complete
      : ReportProfitStatus.partial;

  final ReportProfitStatus status;
  final int knownSalesMinor, unknownSalesMinor;
  final int? knownCostMicros;
  final BigInt knownActivityMinor, activityMinor;

  BigInt? get partialProfitMicros => status == ReportProfitStatus.partial
      ? grossProfitOf(knownSalesMinor, knownCostMicros)
      : null;

  /// Rounded to a tenth of a percent. Reserve 100% for full monetary coverage.
  int? get coverageTenths => activityTenths(knownActivityMinor, activityMinor);

  static int? activityTenths(BigInt knownActivityMinor, BigInt activityMinor) {
    if (activityMinor == BigInt.zero) return null;
    if (knownActivityMinor == activityMinor) return 1000;
    final rounded =
        (knownActivityMinor * BigInt.from(1000) +
            (activityMinor ~/ BigInt.two)) ~/
        activityMinor;
    return rounded.toInt().clamp(0, 999);
  }
}

/// Calendar selection is inclusive in the UI; SQL always uses UTC [start,end).
final class ReportFilter {
  const ReportFilter({
    required this.start,
    required this.end,
    this.customerId,
    this.section = ReportSection.sales,
  });
  final UtcInstant start, end;
  final EntityId? customerId;
  final ReportSection section;
  ReportFilter withSection(ReportSection value) => ReportFilter(
    start: start,
    end: end,
    customerId: customerId,
    section: value,
  );
  @override
  bool operator ==(Object other) =>
      other is ReportFilter &&
      start == other.start &&
      end == other.end &&
      customerId == other.customerId &&
      section == other.section;
  @override
  int get hashCode => Object.hash(start, end, customerId, section);
}

final class ReportCursor {
  const ReportCursor(
    this.createdAt,
    this.kind,
    this.id,
    this.upperCreatedAt,
    this.upperKind,
    this.upperId,
    this.filter,
    this.revision,
  );
  final int createdAt, kind, upperCreatedAt, upperKind, revision;
  final String id, upperId;
  final ReportFilter filter;
}

/// Signed period values permit a return-only month. Snapshot cost remains
/// millionths of a minor unit; gross profit never uses display-rounded HPP.
final class ReportSummary {
  const ReportSummary({
    required this.currency,
    required this.salesMinor,
    required this.costMicros,
    required this.saleCount,
    required this.returnCount,
    required this.paymentsMinor,
    required this.checkoutPaymentsMinor,
    required this.repaymentsMinor,
    required this.unknownPaymentsMinor,
    required this.receivablesMinor,
    required this.inventoryQuantity,
    required this.inventoryMicros,
    required this.expiredQuantity,
    required this.productCount,
    required this.coverage,
    this.untrackedProductCount = 0,
    this.incompleteSaleEvents = 0,
    this.incompleteInventoryProducts = 0,
    this.refundsMinor = 0,
    this.writeDownMicros = 0,
    this.paymentFees,
  });
  final int untrackedProductCount,
      incompleteSaleEvents,
      incompleteInventoryProducts;
  final int? costMicros, inventoryMicros, writeDownMicros;
  final CurrencyPolicy currency;
  final ReportCostCoverage coverage;
  final int salesMinor,
      saleCount,
      returnCount,
      paymentsMinor,
      checkoutPaymentsMinor,
      repaymentsMinor,
      unknownPaymentsMinor,
      refundsMinor,
      receivablesMinor,
      inventoryQuantity,
      expiredQuantity,
      productCount;
  final PaymentFeeSummary? paymentFees;
  BigInt? get grossProfitMicros => grossProfitOf(salesMinor, costMicros);
  BigInt? get profitAfterFeesMicros {
    final fees = paymentFees;
    final gross = grossProfitMicros;
    return gross == null || fees == null || fees.unknownGross != 0
        ? null
        : gross -
              BigInt.from(fees.estimatedFee) * BigInt.from(CostAmount.scale);
  }
}

final class PaymentFeeSummary {
  const PaymentFeeSummary(
    this.adminCharged,
    this.adminReduced,
    this.methods, {
    this.refundFeesTracked = false,
  });
  final int adminCharged, adminReduced;
  final List<PaymentMethodTotal> methods;
  final bool refundFeesTracked;
  bool get hasRefundFees =>
      refundFeesTracked && methods.any((method) => method.refunds > 0);
  int get confirmedRefundFees =>
      _sum((method) => BigInt.from(method.confirmedRefundFees));
  int get unknownRefundFees =>
      _sum((method) => BigInt.from(method.unknownRefundFees));
  int get adminNet => checkedReportInteger(
    BigInt.from(adminCharged) - BigInt.from(adminReduced),
  );
  bool get hasItemizedFees =>
      hasRefundFees ||
      adminCharged != 0 ||
      adminReduced != 0 ||
      methods.any((method) => method.id != null && method.id != 'cash');
  int get estimatedFee => _sum((method) => BigInt.from(method.estimatedFee));
  int get unknownGross => _sum((method) => BigInt.from(method.unknownGross));
  int? get estimatedNet => unknownGross > 0
      ? null
      : _sum(
          (method) =>
              BigInt.from(method.gross) - BigInt.from(method.estimatedFee),
        );

  int _sum(BigInt Function(PaymentMethodTotal) select) => checkedReportInteger(
    methods.fold(BigInt.zero, (total, method) => total + select(method)),
  );
}

final class PaymentMethodTotal {
  const PaymentMethodTotal({
    this.id,
    required this.name,
    required this.gross,
    required this.estimatedFee,
    required this.unknownGross,
    required this.refunds,
    required this.reversals,
    this.confirmedRefundFees = 0,
    this.unknownRefundFees = 0,
  });
  final String? id;
  final String name;
  final int gross, estimatedFee, unknownGross, refunds, reversals;
  final int confirmedRefundFees, unknownRefundFees;
  int? get estimatedNet => unknownGross > 0 ? null : gross - estimatedFee;
}

final class ReportEntry {
  ReportEntry(Map<String, Object?> row)
    : id = EntityId(row['id'] as String),
      createdAt = row['created_at'] as int,
      kind = row['kind'] as int,
      saleId = row['sale_id'] == null
          ? null
          : EntityId(row['sale_id'] as String),
      amountMinor = row['amount_minor'] as int,
      costMicros = row['cost_micros'] as int?,
      writeDownMicros = row['write_down_micros'] as int?,
      currency = CurrencyPolicy.forCode(row['currency_code'] as String),
      customerName = row['customer_name'] as String?,
      origin = row['origin'] as String,
      reason = row['reason'] as String?,
      reversed = row['reversed'] == 1;
  final EntityId id;
  final EntityId? saleId;
  final int createdAt, kind, amountMinor;
  final int? costMicros, writeDownMicros;
  final CurrencyPolicy currency;
  final String? customerName, reason;
  final String origin;
  final bool reversed;
  bool get isReversal => kind == 1;
  bool get isSaleReturn => origin == 'sale_return';
  bool get isSaleRefund => origin == 'sale_refund';
}

final class ReconciliationResult {
  ReconciliationResult(Map<String, int> values)
    : violations = Map.unmodifiable(values);
  final Map<String, int> violations;
  bool get consistent => violations.values.every((v) => v == 0);
}
