import 'dart:convert';

import '../../../core/time/store_clock.dart';
import '../../../l10n/localization.dart';
import 'business_analytics_models.dart';
import 'business_report_models.dart';
import 'business_report_text.dart';

typedef AnalyticsTextRow = ({
  String kind,
  String key,
  String label,
  String display,
  BigInt? micros,
  String? state,
  Object? exact,
  BusinessMetric? metric,
});

/// UI and export use the same amount formatting, financial vocabulary and
/// coverage states. Export also keeps exact numerators in machine-readable rows.
final class AnalyticsText {
  AnalyticsText(this.labels, StoreClock clock, this.snapshot)
    : report = BusinessReportText(labels, clock, snapshot.current);

  final AppLocalizations labels;
  final AnalyticsSnapshot snapshot;
  final BusinessReportText report;

  String t(String key) => localizedMessage(labels, key);
  String name(String key) => key == 'operatingCash'
      ? report.metric(BusinessMetric.operating)
      : t('analytics${key[0].toUpperCase()}${key.substring(1)}');
  String datePeriod(BusinessPeriod dates) =>
      '${dates.first.iso} – ${dates.last.iso}';
  String money(BigInt? amount) => report.amount(amount);
  String percent(BigInt? basis) => basis == null
      ? report.state(BusinessValueState.unknown)
      : '${fraction(basis, 2)}%';
  String fraction(BigInt amount, int decimals) {
    final digits = amount.abs().toString().padLeft(decimals + 1, '0');
    final separator = labels.localeName.startsWith('id') ? ',' : '.';
    return '${amount.isNegative ? '-' : ''}${digits.substring(0, digits.length - decimals)}'
        '$separator${digits.substring(digits.length - decimals)}';
  }

  String change(BusinessMetric metric) {
    return changeText(snapshot.change(metric));
  }

  String changeText(AnalyticsChange value, {bool showSign = false}) {
    final amount =
        '${showSign && (value.absolute?.sign ?? 0) > 0 ? '+' : ''}${money(value.absolute)}';
    final percentage =
        '${showSign && (value.basisPoints?.sign ?? 0) > 0 ? '+' : ''}${percent(value.basisPoints)}';
    return switch (value.state) {
      AnalyticsChangeState.comparable => '$amount · $percentage',
      AnalyticsChangeState.zeroBase => '$amount · ${name('zeroBase')}',
      AnalyticsChangeState.signed => '$amount · ${name('signed')}',
      AnalyticsChangeState.incomplete => name('noComparison'),
    };
  }

  AnalyticsTextRow value(
    String kind,
    String key,
    String label,
    BigInt? amount, {
    BusinessValueState? state,
    BusinessMetric? metric,
  }) => (
    kind: kind,
    key: key,
    label: label,
    display:
        amount != null && state != null && state != BusinessValueState.recorded
        ? '${money(amount)} · ${report.state(state)}'
        : money(amount),
    micros: amount,
    state: state?.name ?? (amount == null ? 'unknown' : 'recorded'),
    exact: null,
    metric: metric,
  );

  AnalyticsTextRow ratio(
    String key,
    BigInt? basis, {
    String? label,
    String kind = 'basis_points',
    bool partial = false,
  }) => (
    kind: kind,
    key: key,
    label: label ?? name(key),
    display: percent(basis),
    micros: null,
    state: basis == null
        ? 'unknown'
        : partial
        ? 'partial'
        : 'recorded',
    exact: basis,
    metric: null,
  );

  AnalyticsTextRow metricRow(BusinessMetric metric, {bool prior = false}) {
    final row = snapshot.row(metric, previous: prior);
    return value(
      prior
          ? 'prior_total'
          : businessAsOfMetric(metric)
          ? 'as_of_total'
          : 'period_total',
      metric.name,
      report.metric(metric, state: row?.state),
      row?.micros,
      state: row?.state,
      metric: metric,
    );
  }

  List<BusinessMetric> get metrics {
    if (!snapshot.summary.activeAtCutoff) {
      return const [BusinessMetric.operationalSales];
    }
    return switch (snapshot.view) {
      AnalyticsView.overview => [
        BusinessMetric.sales,
        BusinessMetric.gross,
        BusinessMetric.result,
        BusinessMetric.funds,
        if (AnalyticsOption.details.inFlags(snapshot.policy.flags)) ...[
          BusinessMetric.expense,
          BusinessMetric.fee,
          BusinessMetric.pending,
          BusinessMetric.receivable,
          BusinessMetric.supplierPayable,
        ],
      ],
      AnalyticsView.profitability => const [
        BusinessMetric.sales,
        BusinessMetric.cost,
        BusinessMetric.gross,
      ],
      AnalyticsView.expenses => const [
        BusinessMetric.expense,
        BusinessMetric.fee,
        BusinessMetric.income,
        BusinessMetric.result,
      ],
      AnalyticsView.cash => const [
        BusinessMetric.operating,
        BusinessMetric.investing,
        BusinessMetric.financing,
        BusinessMetric.netMovement,
        BusinessMetric.funds,
        BusinessMetric.pending,
        BusinessMetric.receivable,
        BusinessMetric.transfer,
        BusinessMetric.boundaryTransfer,
        BusinessMetric.adjustment,
        BusinessMetric.unassigned,
      ],
      AnalyticsView.obligations => const [
        BusinessMetric.receivable,
        BusinessMetric.supplierPayable,
        BusinessMetric.supplierCredit,
        BusinessMetric.pending,
        BusinessMetric.payout,
        BusinessMetric.fee,
        BusinessMetric.supportedDifference,
        BusinessMetric.unsupportedGross,
        BusinessMetric.observed,
      ],
      AnalyticsView.targets => const [],
    };
  }

  Iterable<AnalyticsTextRow> get ratios sync* {
    if (snapshot.view == AnalyticsView.overview ||
        snapshot.view == AnalyticsView.profitability ||
        snapshot.view == AnalyticsView.expenses) {
      yield ratio(
        'grossMargin',
        snapshot.ratio(BusinessMetric.gross),
        label:
            snapshot.row(BusinessMetric.gross)?.state ==
                BusinessValueState.partial
            ? name('partialGrossMargin')
            : null,
      );
      if (snapshot.marginChange case final points?) {
        yield (
          kind: 'percentage_points',
          key: 'marginPoints',
          label: name('marginPoints'),
          display: fraction(points, 2),
          micros: null,
          state: 'recorded',
          exact: points,
          metric: null,
        );
      }
    }
    if (snapshot.view == AnalyticsView.expenses) {
      yield ratio(
        'expenseRatio',
        snapshot.current.filter == emptyBusinessFilter
            ? snapshot.ratio(BusinessMetric.expense)
            : null,
      );
      yield ratio('resultRatio', snapshot.ratio(BusinessMetric.result));
    }
    if (creditScope) {
      yield* creditRows;
    }
  }

  bool get creditScope =>
      snapshot.view == AnalyticsView.cash ||
      snapshot.view == AnalyticsView.obligations;

  Iterable<AnalyticsTextRow> get creditRows sync* {
    final basis = snapshot.creditShare;
    final state = basis?.state ?? AnalyticsCreditState.cutover;
    final share = state == AnalyticsCreditState.supported
        ? analyticsShare(basis?.credit, basis?.gross)
        : null;
    final row = ratio('creditShare', share);
    yield state == AnalyticsCreditState.supported
        ? row
        : (
            kind: row.kind,
            key: row.key,
            label: row.label,
            display:
                '${row.display} · ${name('credit${state.name[0].toUpperCase()}${state.name.substring(1)}')}',
            micros: row.micros,
            state: row.state,
            exact: row.exact,
            metric: row.metric,
          );
    yield value(
      'ratio_numerator',
      'creditShare',
      name('creditNumerator'),
      basis?.credit,
    );
    yield value(
      'ratio_denominator',
      'creditShare',
      name('creditDenominator'),
      basis?.gross,
    );
  }

  String groupLabel(BusinessGroup group) {
    final account =
        snapshot.current.accounts[group.account] ??
        snapshot.prior?.accounts[group.account];
    return [
      report.metric(group.metric),
      report.category(group.name, group.seed),
      ?account,
    ].join(' · ');
  }

  /// The JSON tuple preserves NULL and exact historical group identity even
  /// when two labels or the current catalog name happen to match.
  Iterable<AnalyticsTextRow> groupRows(AnalyticsGroupComparison item) sync* {
    final g = item.group;
    final key = jsonEncode([
      g.metric.name,
      g.account,
      g.category,
      g.name,
      g.seed,
    ]);
    final label = groupLabel(g);
    yield value(
      'group_total',
      key,
      '$label · ${name('current')}',
      item.current?.micros,
      state: item.current?.state,
    );
    yield value(
      'group_prior',
      key,
      '$label · ${name('prior')}',
      item.prior?.micros,
      state: item.prior?.state,
    );
    yield (
      kind: 'group_change',
      key: key,
      label: '$label · ${name('change')}',
      display: changeText(item.change, showSign: true),
      micros: item.change.absolute,
      state: item.change.state.name,
      exact: item.change.basisPoints,
      metric: null,
    );
  }

  Iterable<AnalyticsTextRow> providerRows(
    AnalyticsProvider provider, {
    bool inline = false,
  }) sync* {
    String label(String metric) =>
        inline ? metric : '${provider.name} · $metric';
    final key = provider.key;
    yield value(
      'provider_pending',
      key,
      label(report.metric(BusinessMetric.pending)),
      provider.pendingKnown ? provider.pending : null,
    );
    yield value(
      'provider_received',
      key,
      label(report.metric(BusinessMetric.payout)),
      provider.received,
    );
    yield value('provider_fee', key, label(name('feeRecorded')), provider.fees);
    yield value(
      'provider_fee_numerator',
      key,
      label(name('feeNumerator')),
      provider.supportedFees,
    );
    yield value(
      'provider_fee_basis',
      key,
      label(name('feeDenominator')),
      provider.supportedFeeBasis,
    );
    yield ratio(
      key,
      analyticsShare(provider.supportedFees, provider.supportedFeeBasis),
      label: label(name('feeRatio')),
      partial: provider.excludedPayouts > 0,
    );
    yield (
      kind: 'provider_fee_excluded',
      key: key,
      label: label(name('feeExcluded')),
      display: provider.excludedPayouts.toString(),
      micros: null,
      state: 'recorded',
      exact: provider.excludedPayouts,
      metric: null,
    );
    yield (
      kind: 'provider_delay',
      key: key,
      label: label(name('delay')),
      display: provider.delayTenthsDays == null
          ? report.state(BusinessValueState.unknown)
          : fraction(provider.delayTenthsDays!, 1),
      micros: null,
      state: provider.delayTenthsDays == null ? 'unknown' : 'recorded',
      exact: provider.delayTenthsDays,
      metric: null,
    );
    yield value(
      'provider_pending_no_date',
      key,
      label(name('pendingWithoutDate')),
      provider.pendingKnown ? provider.expectedDateUnknown : null,
    );
  }

  Iterable<({String key, String label, String display, String exact})>
  get exportContext sync* {
    if (creditScope) {
      yield (
        key: 'credit_share_basis',
        label: name('creditShare'),
        display: name('creditShareNote'),
        exact: name('creditShareNote'),
      );
      final state = snapshot.creditShare?.state ?? AnalyticsCreditState.cutover;
      if (state != AnalyticsCreditState.supported) {
        yield (
          key: 'credit_share_availability',
          label: name('creditShare'),
          display: name(
            'credit${state.name[0].toUpperCase()}${state.name.substring(1)}',
          ),
          exact: state.name,
        );
      }
    }
    if (snapshot.view == AnalyticsView.obligations) {
      yield (
        key: 'provider_fee_scope',
        label: name('feeRatio'),
        display: name('feeUnsupported'),
        exact: name('feeUnsupported'),
      );
    }
    if (snapshot.view != AnalyticsView.profitability) return;
    yield (
      key: 'profit_summary_scope',
      label: name('exportSummary'),
      display: name('profitSummaryScope'),
      exact: 'whole_period_unfiltered',
    );
    yield (
      key: 'profit_grouping',
      label: name('profitGrouping'),
      display: name(snapshot.grouping.name),
      exact: snapshot.grouping.name,
    );
    yield (
      key: 'profit_rank',
      label: name('profitRank'),
      display: name('${snapshot.rank.name}Rank'),
      exact: snapshot.rank.name,
    );
    yield (
      key: 'profit_search',
      label: name('profitSearch'),
      display: snapshot.search.isEmpty ? '—' : snapshot.search,
      exact: snapshot.search,
    );
    if (snapshot.rank == AnalyticsRank.quantity) {
      final unit = snapshot.unit ?? 'pcs';
      yield (
        key: 'profit_base_unit',
        label: name('unitFilter'),
        display: unit,
        exact: unit,
      );
    }
    if (snapshot.grouping != AnalyticsGrouping.product) {
      yield (
        key: 'profit_classification',
        label: name('profitGrouping'),
        display: name('currentClassification'),
        exact: 'current_catalog',
      );
    }
  }

  Iterable<AnalyticsTextRow> get combinedCosts sync* {
    if (!const {
          AnalyticsView.overview,
          AnalyticsView.expenses,
        }.contains(snapshot.view) ||
        !AnalyticsOption.details.inFlags(snapshot.policy.flags)) {
      return;
    }
    final costs = snapshot.costs();
    if (costs == null) return;
    yield value('period_total', 'recordedCosts', name('costs'), costs.micros);
    final previous = snapshot.costs(previous: true);
    if (previous != null) {
      yield value(
        'prior_total',
        'recordedCosts',
        '${name('costs')} · ${name('prior')}',
        previous.micros,
      );
      final change = snapshot.costChange;
      yield (
        kind: 'change',
        key: 'recordedCosts',
        label: name('change'),
        display: changeText(change),
        micros: change.absolute,
        state: change.state.name,
        exact: change.basisPoints,
        metric: null,
      );
    }
  }

  Iterable<AnalyticsTextRow> get comparison sync* {
    for (final metric in metrics.where(
      (metric) => metric != BusinessMetric.observed,
    )) {
      final previous = snapshot.row(metric, previous: true);
      if (previous == null) continue;
      yield metricRow(metric, prior: true);
      final difference = snapshot.change(metric);
      yield (
        kind: 'change',
        key: metric.name,
        label: '${report.metric(metric)} · ${name('change')}',
        display: change(metric),
        micros: difference.absolute,
        state: difference.state.name,
        exact: difference.basisPoints,
        metric: metric,
      );
    }
  }

  Iterable<AnalyticsTextRow> get targetRows sync* {
    for (final entry in snapshot.targets.entries) {
      final key = entry.key.name, target = entry.value;
      final label = name('target${key[0].toUpperCase()}${key.substring(1)}');
      yield value('target', key, label, target.target);
      yield value(
        'target_actual',
        key,
        report.metric(entry.key.metric),
        target.actual,
        state: target.state,
      );
      yield value(
        'target_remaining',
        key,
        name(
          target.remaining?.isNegative == true
              ? 'targetExceeded'
              : 'targetRemaining',
        ),
        target.remaining?.abs(),
      );
      if (target.basisPoints != null) {
        yield ratio(key, target.basisPoints, label: label);
      }
    }
    if (snapshot.projection case final projection?) {
      yield value(
        'conditional_projection',
        'projection',
        name('projectionOption'),
        projection.micros,
      );
      yield (
        kind: 'projection_basis',
        key: 'days',
        label: name('projectionDays'),
        display:
            '${projection.observedDays} / ${projection.monthDays} · ${name('projectionNote')}',
        micros: null,
        state: null,
        exact: '${projection.observedDays}/${projection.monthDays}',
        metric: null,
      );
    }
  }

  Iterable<AnalyticsTextRow> get exportRows sync* {
    for (final metric in metrics) {
      if (metric == BusinessMetric.observed) {
        final count = snapshot.row(metric)?.count;
        yield (
          kind: 'count',
          key: metric.name,
          label: report.metric(metric),
          display: count?.toString() ?? '—',
          micros: null,
          exact: count,
          state: null,
          metric: null,
        );
      } else {
        yield metricRow(metric);
      }
    }
    yield* comparison;
    yield* ratios;
    yield* combinedCosts;
    for (final row in snapshot.extra.entries) {
      yield value('analytics_total', row.key, name(row.key), row.value);
    }
    yield* targetRows;
    for (final point in snapshot.trend) {
      for (final row in [point.sales, point.gross]) {
        yield value(
          'trend_${row.metric.name}',
          datePeriod(point.period),
          '${datePeriod(point.period)} · ${report.metric(row.metric, state: row.state)}',
          row.micros,
          state: row.state,
        );
      }
      if (snapshot.view == AnalyticsView.cash) {
        yield value(
          'trend_cash',
          datePeriod(point.period),
          '${datePeriod(point.period)} · ${name('cashNet')}',
          point.cashNet,
        );
      }
    }
    for (final entry in snapshot.aging.entries) {
      yield value(
        'supplier_aging',
        entry.key.name,
        name(entry.key.name),
        entry.value,
      );
    }
    if (snapshot.view == AnalyticsView.cash) {
      for (final account in report.shownBalances) {
        for (final component in report.balanceComponents(account)) {
          yield value(
            'balance_component',
            '${account.key}/${component.field}',
            '${report.account(account)} · ${component.label}',
            component.micros,
            state: component.state,
          );
        }
      }
    }
    if (snapshot.view == AnalyticsView.expenses) {
      for (final comparison in snapshot.groupComparisons) {
        yield* groupRows(comparison);
      }
    }
    for (final provider in snapshot.providers) {
      yield* providerRows(provider);
    }
  }
}
