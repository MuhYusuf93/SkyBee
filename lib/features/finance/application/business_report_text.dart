import '../../../core/domain/value_types.dart';
import '../../../core/money/money_codec.dart';
import '../../../core/time/store_clock.dart';
import '../../../l10n/localization.dart';
import 'business_report_models.dart';

typedef BusinessBalanceComponent = ({
  String field,
  String label,
  BusinessValueState state,
  BigInt? micros,
});

bool businessAsOfMetric(BusinessMetric metric) =>
    metric.index >= BusinessMetric.funds.index &&
    !const {
      BusinessMetric.operating,
      BusinessMetric.investing,
      BusinessMetric.financing,
      BusinessMetric.transfer,
      BusinessMetric.boundaryTransfer,
      BusinessMetric.adjustment,
      BusinessMetric.netMovement,
      BusinessMetric.payout,
      BusinessMetric.observed,
    }.contains(metric);

/// Shared report labels and exact display form for the screen and PDF.
final class BusinessReportText {
  const BusinessReportText(this.labels, this.clock, this.snapshot);

  final AppLocalizations labels;
  final StoreClock clock;
  final BusinessReportSnapshot snapshot;

  String t(String key) => localizedMessage(labels, key);
  String get title => t('businessReport_${snapshot.report.name}');
  String get period => snapshot.report == BusinessReport.position
      ? snapshot.period.last.iso
      : '${snapshot.period.first.iso} – ${snapshot.period.last.iso}';
  String get generated => clock.displayTime(snapshot.generated, snapshot.zone);
  String get basis => snapshot.closeId == null
      ? labels.businessPeriodCurrent
      : '${labels.businessPeriodAtClose} · $generated';
  String metric(BusinessMetric metric, {BusinessValueState? state}) =>
      metric == BusinessMetric.gross && state == BusinessValueState.partial
      ? t('businessReportPartialGross')
      : t('businessReportMetric_${metric.name}');
  String state(BusinessValueState state) =>
      t('businessReportState_${state.name}');
  String amount(BigInt? value) => value == null
      ? state(BusinessValueState.unknown)
      : businessAmount(value, snapshot.currency, labels.localeName);
  String row(BusinessMetricRow row) {
    if (row.metric == BusinessMetric.unclassifiedStock ||
        row.metric == BusinessMetric.unresolvedReceiptFunding) {
      return '${row.count}';
    }
    final value = row.metric == BusinessMetric.observed
        ? row.count.toString()
        : amount(row.micros);
    return row.state == BusinessValueState.recorded || row.micros == null
        ? value
        : '$value · ${state(row.state)}';
  }

  String category(String? name, String? seed) =>
      seed == null ? name ?? '—' : t('financeSeed_$seed');

  String account(BusinessBalance balance) => balance.kind == 'position'
      ? metric(BusinessMetric.values.firstWhere((x) => x.name == balance.name))
      : [
          if (snapshot.report == BusinessReport.overview)
            t('financeName_${balance.kind}'),
          balance.name,
          if (balance.archived) t('financeArchived'),
        ].join(' · ');

  Iterable<BusinessBalance> get _eligibleFunds =>
      snapshot.balances.where((b) => businessAvailableFundsKind(b.kind));

  /// The screen and exports use the same values and coverage. Unknown
  /// balances have no numeric value. Recorded period movements are independent.
  List<BusinessBalanceComponent> balanceComponents(BusinessBalance b) {
    final aggregate = b.kind == 'aggregate';
    final openingPartial =
        aggregate && _eligibleFunds.any((a) => !a.openingKnown);
    final closingPartial =
        aggregate &&
        snapshot.rows
                .singleWhere((r) => r.metric == BusinessMetric.funds)
                .state ==
            BusinessValueState.partial;
    final compact =
        snapshot.report == BusinessReport.position ||
        snapshot.report == BusinessReport.overview;
    BusinessBalanceComponent component(
      String field,
      String key,
      BigInt? value, {
      bool partial = false,
    }) => (
      field: field,
      label: t(key),
      micros: value,
      state: value == null
          ? BusinessValueState.unknown
          : partial
          ? BusinessValueState.partial
          : BusinessValueState.recorded,
    );
    final movement = b.inflow - b.outflow;
    return [
      if (!compact) ...[
        component(
          'opening',
          'businessReportOpening',
          b.openingKnown ? b.opening : null,
          partial: openingPartial,
        ),
        component('increase', 'businessReportIncrease', b.inflow),
        component('decrease', 'businessReportDecrease', b.outflow),
      ],
      if (b.adjustment != BigInt.zero && (!compact || !b.closingKnown))
        component(
          'opening_adjustment',
          'businessReportOpeningAdjustment',
          b.adjustment,
        ),
      component(
        'closing',
        'businessReportClosing',
        b.closingKnown ? b.closing : null,
        partial: closingPartial,
      ),
      if (!compact ||
          !b.closingKnown &&
              (b.inflow != BigInt.zero || b.outflow != BigInt.zero))
        component('net_movement', 'businessReportPeriodMovement', movement),
    ];
  }

  List<String> balanceLines(BusinessBalance b) => [
    for (final component in balanceComponents(b))
      '${component.label} ${amount(component.micros)}'
          '${component.state == BusinessValueState.partial ? ' · ${state(component.state)}' : ''}',
  ];

  List<BusinessBalance> get shownBalances => switch (snapshot.report) {
    BusinessReport.overview => _eligibleFunds.toList(growable: false),
    BusinessReport.cash => [
      ?aggregateFunds,
      ...snapshot.balances.where(
        (b) => b.kind != 'pending' && b.kind != 'other',
      ),
    ],
    BusinessReport.position => snapshot.balances,
    BusinessReport.obligations =>
      snapshot.balances
          .where((b) => b.kind == 'position' || b.kind == 'pending')
          .toList(growable: false),
    _ => const [],
  };

  BusinessBalance? get aggregateFunds {
    final accounts = _eligibleFunds;
    if (accounts.isEmpty) return null;
    final closing = snapshot.rows.singleWhere(
      (r) => r.metric == BusinessMetric.funds,
    );
    BigInt sum(BigInt Function(BusinessBalance) amount) =>
        accounts.fold(BigInt.zero, (v, b) => v + amount(b));
    final paired = snapshot.matchedTransfers;
    return (
      key: '',
      kind: 'aggregate',
      name: metric(BusinessMetric.funds),
      archived: false,
      openingKnown: accounts.any((a) => a.openingKnown),
      closingKnown: closing.micros != null,
      opening: sum((a) => a.openingKnown ? a.opening : BigInt.zero),
      inflow: sum((a) => a.inflow) - paired,
      outflow: sum((a) => a.outflow) - paired,
      adjustment: sum((a) => a.adjustment),
      closing: closing.micros ?? BigInt.zero,
    );
  }

  List<BusinessMetricRow> get rows =>
      [...snapshot.rows]
        ..sort((a, b) => a.metric.index.compareTo(b.metric.index));

  List<String> get notes => [
    if (!snapshot.activeAtCutoff) t('businessReportInactive'),
    if (snapshot.cutover case final at?)
      '${t('businessReportCutover')} ${clock.displayTime(at, snapshot.zone)}',
    if (snapshot.crossesCutover) t('businessReportCutoverGap'),
    if (snapshot.coverage case final coverage?) ...[
      if (coverage.coverageTenths case final n?)
        '${t('businessReportCoverage')} ${n ~/ 10}${labels.localeName == 'id' ? ',' : '.'}${n % 10}%',
      t('businessReportCostHelp'),
      if (snapshot.rows.any(
        (row) =>
            row.metric == BusinessMetric.fee &&
            (row.state == BusinessValueState.partial ||
                row.state == BusinessValueState.unknown),
      ))
        labels.businessReportFeePending,
    ],
    if (snapshot.activeAtCutoff) ...[
      if (snapshot.report == BusinessReport.overview ||
          snapshot.report == BusinessReport.position) ...[
        t('businessReportFundsHelp'),
      ],
      if (snapshot.rows.any(
        (r) =>
            r.metric == BusinessMetric.funds &&
            r.state != BusinessValueState.recorded,
      ))
        t('businessReportFundsCoverageHelp'),
      t(switch (snapshot.report) {
        BusinessReport.overview ||
        BusinessReport.profit => 'businessReportProfitHelp',
        BusinessReport.cash => 'businessReportCashHelp',
        BusinessReport.position => 'businessReportPositionHelp',
        BusinessReport.income => 'businessReportIncomeHelp',
        BusinessReport.obligations => 'businessReportObligationHelp',
      }),
    ],
    t('businessReportExact'),
  ];
}

String businessAmount(BigInt value, CurrencyPolicy currency, String locale) {
  final codec = MoneyCodec(currency, locale == 'id' ? 'id_ID' : 'en_US');
  final scale = currency.scale + 6;
  final digits = value.abs().toString().padLeft(scale + 1, '0');
  final boundary = digits.length - scale;
  final whole = codec.groupDigits(digits.substring(0, boundary));
  var fraction = digits.substring(boundary);
  while (fraction.length > currency.scale && fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  return "${value.isNegative ? '−' : ''}${currency.code} $whole${fraction.isEmpty ? '' : codec.decimal + fraction}";
}
