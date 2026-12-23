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

  String changeText(AnalyticsChange value) {
    return switch (value.state) {
      AnalyticsChangeState.comparable =>
        '${money(value.absolute)} · ${percent(value.basisPoints)}',
      AnalyticsChangeState.zeroBase =>
        '${money(value.absolute)} · ${name('zeroBase')}',
      AnalyticsChangeState.signed =>
        '${money(value.absolute)} · ${name('signed')}',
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

  AnalyticsTextRow ratio(String key, BigInt? basis, {String? label}) => (
    kind: 'basis_points',
    key: key,
    label: label ?? name(key),
    display: percent(basis),
    micros: null,
    state: basis == null ? 'unknown' : 'recorded',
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
    if (snapshot.view == AnalyticsView.cash ||
        snapshot.view == AnalyticsView.obligations) {
      final credit = snapshot.extra['creditSales'];
      final sales = snapshot.row(BusinessMetric.sales)?.micros;
      yield ratio(
        'creditShare',
        snapshot.current.crossesCutover ||
                credit == null ||
                sales == null ||
                credit.isNegative
            ? null
            : analyticsPercent(credit, sales),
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
      for (final group in snapshot.current.groups) {
        yield value(
          'group_total',
          '${group.metric.name}/${group.account ?? ''}/${group.category ?? ''}/${group.seed ?? ''}',
          '${report.metric(group.metric)} · ${report.category(group.name, group.seed)} · ${snapshot.current.accounts[group.account] ?? '—'}',
          group.micros,
        );
      }
    }
    for (final provider in snapshot.providers) {
      yield value(
        'provider_pending',
        provider.key,
        provider.name,
        provider.pendingKnown ? provider.pending : null,
      );
      yield value(
        'provider_received',
        provider.key,
        provider.name,
        provider.received,
      );
      yield value('provider_fee', provider.key, provider.name, provider.fees);
      yield value(
        'provider_fee_basis',
        provider.key,
        provider.name,
        provider.supportedFeeBasis,
      );
      yield ratio(
        provider.key,
        analyticsPercent(provider.supportedFees, provider.supportedFeeBasis),
        label: '${provider.name} · ${name('feeRatio')}',
      );
    }
  }
}
