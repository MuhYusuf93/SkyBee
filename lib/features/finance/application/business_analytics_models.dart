import '../../../core/domain/value_types.dart';
import 'business_report_models.dart';

enum AnalyticsDate {
  today,
  yesterday,
  week,
  month,
  previousMonth,
  year,
  custom,
}

enum AnalyticsView {
  overview,
  profitability,
  expenses,
  cash,
  obligations,
  targets,
}

enum AnalyticsGrouping { product, category, productGroup }

enum AnalyticsRank { sales, quantity, gross, margin, loss }

typedef AnalyticsProfitRow = ({
  String key,
  String? label,
  String? unit,
  BigInt? quantity,
  BigInt sales,
  BigInt knownSales,
  BigInt? knownCost,
  BigInt? gross,
  int? coverageTenths,
  bool partial,
  BigInt? margin,
});

typedef AnalyticsProfitCursor = ({
  BigInt? numerator,
  BigInt denominator,
  String key,
});
typedef AnalyticsProfitPage = ({
  List<AnalyticsProfitRow> rows,
  AnalyticsProfitCursor? next,
});

enum AnalyticsOption {
  details(1),
  targets(2),
  budget(4),
  projection(8),
  hidden(16);

  const AnalyticsOption(this.bit);
  final int bit;

  static int defaults(String? profile) => switch (profile) {
    'growing' => details.bit,
    'advanced' || 'custom' => details.bit | targets.bit | budget.bit,
    _ => 0,
  };

  bool inFlags(int flags) => flags & bit != 0;
}

typedef AnalyticsPolicy = ({int flags, int defaults, int? override});

enum AnalyticsTarget {
  sales(BusinessMetric.sales, AnalyticsOption.targets),
  gross(BusinessMetric.gross, AnalyticsOption.targets),
  expenses(BusinessMetric.expense, AnalyticsOption.budget),
  funds(BusinessMetric.funds, AnalyticsOption.targets);

  const AnalyticsTarget(this.metric, this.option);
  final BusinessMetric metric;
  final AnalyticsOption option;
  bool get allowsZero => this == expenses || this == funds;
}

CalendarDate analyticsCalendar(DateTime date) =>
    CalendarDate(date.toIso8601String().substring(0, 10));

DateTime _date(CalendarDate value) => DateTime.parse('${value.iso}T00:00:00Z');

typedef AnalyticsPeriods = ({
  BusinessPeriod current,
  BusinessPeriod selected,
  BusinessPeriod? prior,
  bool excludedToday,
  bool unequalCalendarPeriods,
});

/// Calendar arithmetic works on date labels. The report resolves each label
/// in the shop zone when constructing the actual half-open query interval.
AnalyticsPeriods analyticsPeriods(
  CalendarDate today,
  AnalyticsDate preset, {
  BusinessPeriod? custom,
  bool priorYear = false,
}) {
  final now = _date(today);
  const day = Duration(days: 1);
  final yesterday = now.subtract(day);
  final first = switch (preset) {
    AnalyticsDate.today => now,
    AnalyticsDate.yesterday => yesterday,
    AnalyticsDate.week => now.subtract(Duration(days: now.weekday - 1)),
    AnalyticsDate.month => DateTime.utc(now.year, now.month),
    AnalyticsDate.previousMonth => DateTime.utc(now.year, now.month - 1),
    AnalyticsDate.year => DateTime.utc(now.year),
    AnalyticsDate.custom => _date(custom!.first),
  };
  final requestedLast = switch (preset) {
    AnalyticsDate.yesterday => yesterday,
    AnalyticsDate.previousMonth => DateTime.utc(now.year, now.month, 0),
    AnalyticsDate.custom => _date(custom!.last),
    _ => now,
  };
  if (first.isAfter(requestedLast) || first.isAfter(now)) {
    throw ArgumentError('Invalid analytics dates');
  }
  final includesToday = !requestedLast.isBefore(now);
  final hasCompletedDays = first.isBefore(now);
  final last = includesToday
      ? (hasCompletedDays ? yesterday : now)
      : requestedLast;
  final days = last.difference(first).inDays + 1;
  BusinessPeriod period(DateTime start, DateTime end) =>
      (first: analyticsCalendar(start), last: analyticsCalendar(end));
  final selected = period(first, last);
  if (includesToday && !hasCompletedDays) {
    return (
      current: selected,
      selected: selected,
      prior: null,
      excludedToday: false,
      unequalCalendarPeriods: false,
    );
  }
  final priorMonth = DateTime.utc(first.year, first.month - 1);
  final previousYearDate = DateTime.utc(first.year - 1, first.month, first.day);
  final priorFirst = priorYear
      ? previousYearDate.month != first.month
            ? DateTime.utc(first.year - 1, first.month + 1, 0)
            : previousYearDate
      : switch (preset) {
          AnalyticsDate.month || AnalyticsDate.previousMonth => priorMonth,
          AnalyticsDate.year => DateTime.utc(first.year - 1),
          AnalyticsDate.week => first.subtract(const Duration(days: 7)),
          _ => first.subtract(Duration(days: days)),
        };
  if (preset == AnalyticsDate.previousMonth) {
    final priorLast = DateTime.utc(priorFirst.year, priorFirst.month + 1, 0);
    return (
      current: selected,
      selected: selected,
      prior: period(priorFirst, priorLast),
      excludedToday: false,
      unequalCalendarPeriods:
          priorLast.difference(priorFirst).inDays + 1 != days,
    );
  }
  final priorLimit = switch (preset) {
    AnalyticsDate.month => DateTime.utc(priorFirst.year, priorFirst.month + 1),
    AnalyticsDate.year => DateTime.utc(priorFirst.year + 1),
    _ => priorYear ? DateTime.utc(first.year, first.month, first.day) : first,
  };
  final available = priorLimit.difference(priorFirst).inDays;
  final aligned = days <= available ? days : available;
  return (
    current: period(first, first.add(Duration(days: aligned - 1))),
    selected: selected,
    prior: period(priorFirst, priorFirst.add(Duration(days: aligned - 1))),
    excludedToday: includesToday,
    unequalCalendarPeriods: false,
  );
}

List<BusinessPeriod> analyticsBuckets(BusinessPeriod period) {
  final first = _date(period.first), last = _date(period.last);
  final length = last.difference(first).inDays + 1;
  final result = <BusinessPeriod>[];
  final monthCount =
      (last.year - first.year) * 12 + last.month - first.month + 1;
  final monthsPerBucket = (monthCount + 23) ~/ 24;
  for (var start = first; !start.isAfter(last);) {
    final end = length <= 31
        ? start.add(const Duration(days: 1))
        : length <= 112
        ? start.add(const Duration(days: 7))
        : DateTime.utc(start.year, start.month + monthsPerBucket);
    final included = end.subtract(const Duration(days: 1));
    result.add((
      first: analyticsCalendar(start),
      last: analyticsCalendar(included.isAfter(last) ? last : included),
    ));
    start = end;
  }
  return result;
}

/// Exact, rounded basis points. Negative and absent denominators are not a
/// meaningful basis for the displayed percentage.
BigInt? analyticsPercent(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) return null;
  final absolute = numerator.abs() * BigInt.from(10000);
  final rounded =
      (absolute * BigInt.two + denominator) ~/ (denominator * BigInt.two);
  return numerator.isNegative ? -rounded : rounded;
}

enum AnalyticsChangeState { comparable, zeroBase, signed, incomplete }

enum AnalyticsCreditState { supported, cutover, returns, unsupported, basis }

typedef AnalyticsCreditShare = ({
  BigInt? credit,
  BigInt? gross,
  AnalyticsCreditState state,
});

BigInt? analyticsShare(BigInt? numerator, BigInt? denominator) =>
    numerator == null ||
        denominator == null ||
        numerator < BigInt.zero ||
        numerator > denominator
    ? null
    : analyticsPercent(numerator, denominator);

typedef AnalyticsGroupComparison = ({
  BusinessGroup group,
  BusinessGroup? currentGroup,
  BusinessGroup? priorGroup,
  BusinessMetricRow? current,
  BusinessMetricRow? prior,
  AnalyticsChange change,
});

typedef AnalyticsChange = ({
  BigInt? absolute,
  BigInt? basisPoints,
  AnalyticsChangeState state,
});

AnalyticsChange analyticsChange(
  BusinessMetricRow? current,
  BusinessMetricRow? prior,
) {
  final a = current?.micros, b = prior?.micros;
  if (a == null ||
      b == null ||
      current!.state == BusinessValueState.partial ||
      prior!.state == BusinessValueState.partial) {
    return (
      absolute: null,
      basisPoints: null,
      state: AnalyticsChangeState.incomplete,
    );
  }
  final state = a.isNegative || b.isNegative
      ? AnalyticsChangeState.signed
      : b == BigInt.zero
      ? AnalyticsChangeState.zeroBase
      : AnalyticsChangeState.comparable;
  return (
    absolute: a - b,
    basisPoints: state == AnalyticsChangeState.comparable
        ? analyticsPercent(a - b, b)
        : null,
    state: state,
  );
}

typedef AnalyticsProjection = ({
  BigInt micros,
  int observedDays,
  int monthDays,
});

AnalyticsProjection? analyticsProjection({
  required BigInt? sales,
  required CalendarDate today,
  required BusinessPeriod completed,
  required bool covered,
}) {
  final now = _date(today);
  final days = now.day - 1;
  if (!covered ||
      sales == null ||
      sales.isNegative ||
      days < 7 ||
      _date(completed.first) != DateTime.utc(now.year, now.month) ||
      _date(completed.last) != now.subtract(const Duration(days: 1))) {
    return null;
  }
  final total = DateTime.utc(now.year, now.month + 1, 0).day;
  final divisor = BigInt.from(days);
  final scaled = sales * BigInt.from(total);
  return (
    micros: (scaled + divisor ~/ BigInt.two) ~/ divisor,
    observedDays: days,
    monthDays: total,
  );
}

enum AnalyticsAging {
  future,
  dueWithinWeek,
  dueToday,
  lateWeek,
  lateMonth,
  lateOlder,
  missing,
}

AnalyticsAging analyticsAge(CalendarDate cutoff, CalendarDate? due) {
  if (due == null) return AnalyticsAging.missing;
  return switch (_date(cutoff).difference(_date(due)).inDays) {
    < -7 => AnalyticsAging.future,
    < 0 => AnalyticsAging.dueWithinWeek,
    0 => AnalyticsAging.dueToday,
    <= 7 => AnalyticsAging.lateWeek,
    <= 30 => AnalyticsAging.lateMonth,
    _ => AnalyticsAging.lateOlder,
  };
}

typedef AnalyticsTrendPoint = ({
  BusinessPeriod period,
  BusinessMetricRow sales,
  BusinessMetricRow gross,
  BigInt? cashIn,
  BigInt? cashOut,
  BigInt? cashNet,
  int? coverageTenths,
});

typedef AnalyticsProvider = ({
  String key,
  String name,
  BigInt pending,
  bool pendingKnown,
  BigInt received,
  BigInt fees,
  BigInt supportedFeeBasis,
  BigInt supportedFees,
  int excludedPayouts,
  BigInt? delayTenthsDays,
  BigInt expectedDateUnknown,
});

typedef AnalyticsTargetProgress = ({
  BigInt? actual,
  BigInt target,
  BigInt? remaining,
  BigInt? basisPoints,
  BusinessValueState state,
});

enum AnalyticsInsight {
  risingSalesFallingResult,
  salesChange,
  marginDecline,
  expenseIncrease,
  operatingCash,
  overdueSuppliers,
  discrepancy,
  coverage,
  budget,
}

final class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.view,
    required this.periods,
    required this.today,
    required this.policy,
    required this.current,
    required this.summary,
    required this.prior,
    required this.priorSummary,
    required this.trend,
    required this.targets,
    required this.targetMonth,
    required this.projection,
    required this.aging,
    required this.providers,
    required this.creditShare,
    required this.extra,
    required this.profit,
    required this.grouping,
    required this.rank,
    required this.search,
    required this.unit,
    required this.enabled,
  });

  final AnalyticsView view;
  final AnalyticsPeriods periods;
  final CalendarDate today;
  final AnalyticsPolicy policy;
  final BusinessReportSnapshot current, summary;
  final BusinessReportSnapshot? prior, priorSummary;
  final List<AnalyticsTrendPoint> trend;
  final Map<AnalyticsTarget, AnalyticsTargetProgress> targets;
  final String? targetMonth;
  final AnalyticsProjection? projection;
  final Map<AnalyticsAging, BigInt> aging;
  final List<AnalyticsProvider> providers;
  final AnalyticsCreditShare? creditShare;
  final Map<String, BigInt?> extra;
  final AnalyticsProfitPage? profit;
  final AnalyticsGrouping grouping;
  final AnalyticsRank rank;
  final String search;
  final String? unit;
  final bool enabled;

  Iterable<AnalyticsGroupComparison> get groupComparisons {
    (BusinessMetric, String?, String?, String?, String?) key(BusinessGroup g) =>
        (g.metric, g.account, g.category, g.name, g.seed);
    final previous = {
      for (final g in prior?.groups ?? const <BusinessGroup>[]) key(g): g,
    };
    final present = {for (final g in current.groups) key(g): g};
    BusinessMetricRow? amount(
      BusinessReportSnapshot? report,
      BusinessMetric metric,
      BusinessGroup? group,
    ) {
      if (report?.activeAtCutoff != true) return null;
      final partial = report!.crossesCutover;
      return (
        metric: metric,
        micros: group?.micros ?? (partial ? null : BigInt.zero),
        count: group?.count ?? 0,
        state: partial
            ? BusinessValueState.partial
            : group == null
            ? BusinessValueState.empty
            : BusinessValueState.recorded,
      );
    }

    final comparisons = <AnalyticsGroupComparison>[];
    for (final entry in {...previous, ...present}.entries) {
      final g = entry.value;
      final currentGroup = present[entry.key], priorGroup = previous[entry.key];
      final a = amount(current, g.metric, currentGroup),
          b = amount(prior, g.metric, priorGroup);
      comparisons.add((
        group: g,
        currentGroup: currentGroup,
        priorGroup: priorGroup,
        current: a,
        prior: b,
        change: analyticsChange(a, periods.unequalCalendarPeriods ? null : b),
      ));
    }
    // Sort the largest supported changes first. SQL's stable group order is
    // retained for rows with the same change magnitude.
    final ordered = comparisons.indexed.toList();
    ordered.sort((a, b) {
      final magnitude = (b.$2.change.absolute?.abs() ?? BigInt.zero).compareTo(
        a.$2.change.absolute?.abs() ?? BigInt.zero,
      );
      return magnitude == 0 ? a.$1.compareTo(b.$1) : magnitude;
    });
    return ordered.map((item) => item.$2);
  }

  BusinessMetricRow? row(BusinessMetric metric, {bool previous = false}) {
    final snapshot = previous ? prior : current;
    final overview = previous ? priorSummary : summary;
    return snapshot?.rows.where((r) => r.metric == metric).firstOrNull ??
        overview?.rows.where((r) => r.metric == metric).firstOrNull;
  }

  AnalyticsChange change(BusinessMetric metric) {
    if (metric != BusinessMetric.operationalSales &&
        (current.crossesCutover || prior?.crossesCutover == true)) {
      return (
        absolute: null,
        basisPoints: null,
        state: AnalyticsChangeState.incomplete,
      );
    }
    return analyticsChange(row(metric), row(metric, previous: true));
  }

  AnalyticsChange get costChange =>
      analyticsChange(costs(), costs(previous: true));

  BusinessMetricRow? costs({bool previous = false}) {
    final expense = row(BusinessMetric.expense, previous: previous);
    final fee = row(BusinessMetric.fee, previous: previous);
    if (expense?.micros == null ||
        fee?.micros == null ||
        (previous ? prior : current)?.crossesCutover != false) {
      return null;
    }
    return (
      metric: BusinessMetric.expense,
      micros: expense!.micros! + fee!.micros!,
      count: expense.count + fee.count,
      state: BusinessValueState.recorded,
    );
  }

  BigInt? ratio(BusinessMetric metric, {bool previous = false}) {
    final data = previous ? priorSummary : summary;
    if (data == null || data.crossesCutover) return null;
    final amount = row(metric, previous: previous);
    final value = amount?.micros;
    if (value == null ||
        (amount!.state == BusinessValueState.partial &&
            metric != BusinessMetric.gross)) {
      return null;
    }
    final denominator = row(
      amount.state == BusinessValueState.partial
          ? BusinessMetric.knownSales
          : BusinessMetric.sales,
      previous: previous,
    )?.micros;
    return denominator == null ? null : analyticsPercent(value, denominator);
  }

  BigInt? get marginChange {
    final a = ratio(BusinessMetric.gross),
        b = ratio(BusinessMetric.gross, previous: true);
    if (a == null ||
        b == null ||
        row(BusinessMetric.gross)?.state == BusinessValueState.partial ||
        row(BusinessMetric.gross, previous: true)?.state ==
            BusinessValueState.partial) {
      return null;
    }
    return a - b;
  }

  List<AnalyticsInsight> get insights {
    final sales = change(BusinessMetric.sales),
        result = change(BusinessMetric.result);
    final expense = change(BusinessMetric.expense), margin = marginChange;
    final salesRise = (sales.absolute?.sign ?? 0) > 0;
    final marginFalls = (margin?.sign ?? 0) < 0;
    final falling =
        salesRise && ((result.absolute?.sign ?? 0) < 0 || marginFalls);
    bool material(AnalyticsChange c) =>
        (c.basisPoints?.abs() ?? BigInt.zero) >= BigInt.from(1000) &&
        (c.absolute?.abs() ?? BigInt.zero) >=
            BigInt.from(100 * CostAmount.scale);
    final detailed = AnalyticsOption.details.inFlags(policy.flags);
    return [
      if (falling) AnalyticsInsight.risingSalesFallingResult,
      if (!falling && material(sales)) AnalyticsInsight.salesChange,
      if (!falling && detailed && margin != null && margin <= BigInt.from(-300))
        AnalyticsInsight.marginDecline,
      if (detailed && material(expense) && expense.absolute!.sign > 0)
        AnalyticsInsight.expenseIncrease,
      if (detailed &&
          !summary.crossesCutover &&
          ((row(BusinessMetric.operating)?.micros ?? extra['operatingCash'])
                      ?.sign ??
                  0) <
              0)
        AnalyticsInsight.operatingCash,
      if (detailed &&
          [
            AnalyticsAging.lateWeek,
            AnalyticsAging.lateMonth,
            AnalyticsAging.lateOlder,
          ].any((age) => (aging[age]?.sign ?? 0) > 0))
        AnalyticsInsight.overdueSuppliers,
      if (detailed &&
          (row(BusinessMetric.supportedDifference)?.micros?.sign ?? 0) > 0)
        AnalyticsInsight.discrepancy,
      if (summary.crossesCutover ||
          !summary.activeAtCutoff ||
          row(BusinessMetric.gross)?.state == BusinessValueState.partial ||
          row(BusinessMetric.funds)?.state == BusinessValueState.partial)
        AnalyticsInsight.coverage,
      if ((targets[AnalyticsTarget.expenses]?.remaining?.sign ?? 0) < 0)
        AnalyticsInsight.budget,
    ].take(5).toList(growable: false);
  }
}
