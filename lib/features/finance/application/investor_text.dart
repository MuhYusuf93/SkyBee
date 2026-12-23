import '../../../core/time/store_clock.dart';
import '../../../l10n/localization.dart';
import 'business_report_text.dart';
import 'investor_models.dart';

final class InvestorText {
  const InvestorText(this.labels, this.clock, this.snapshot);
  final AppLocalizations labels;
  final StoreClock clock;
  final InvestorReportSnapshot snapshot;

  String t(String key) => localizedMessage(labels, key);
  String get title => t('investorReport_${snapshot.scope.name}');
  bool get individual => snapshot.scope == InvestorReport.individual;
  String get totalScope => t(
    individual ? 'investorIndividualTotals' : 'investorWholeBusinessTotals',
  );
  String get detailStatus => switch (snapshot.archived) {
    true => 'archived',
    false => 'active',
    null => 'all',
  };
  String get detailScope =>
      '${t('investorDetailStatus')} · ${t(switch (snapshot.archived) {
        true => 'investorStatusArchived',
        false => 'investorStatusActive',
        null => 'investorStatusAll',
      })}';
  String money(BigInt minor) => businessAmount(
    minor * BigInt.from(1000000),
    snapshot.currency,
    labels.localeName,
  );
  String get range =>
      '${snapshot.period.first.iso} – ${snapshot.period.last.iso}';
  String utc(int timestamp) => DateTime.fromMillisecondsSinceEpoch(
    timestamp,
    isUtc: true,
  ).toIso8601String();
  String get coverage =>
      snapshot.cutover == null || snapshot.cutover! >= snapshot.end
      ? t('investorPreCutover')
      : '${t('financeCutoff')} ${clock.displayTime(snapshot.cutover!, snapshot.zone)}. ${t('investorCoverage')}';

  Map<String, Object?> get metadata => {
    'scope': snapshot.scope.name,
    'store': snapshot.store,
    'participant_id': snapshot.participant,
    'participant': snapshot.participantName,
    'first_day': snapshot.period.first.iso,
    'last_day': snapshot.period.last.iso,
    'period_start_utc': utc(snapshot.start),
    'end_exclusive_utc': utc(snapshot.end),
    'generated_utc': utc(snapshot.generated),
    'cutover_utc': snapshot.cutover == null ? null : utc(snapshot.cutover!),
    'zone': snapshot.zone,
    'coverage': coverage,
    'cutoff_total_scope': individual
        ? 'selected_participant'
        : 'all_participants',
    if (!individual) 'detail_status_filter': detailStatus,
    if (!individual) 'detail_status_basis': 'current_participant_status',
    if (snapshot.count != null) 'active_participants': snapshot.count,
  };

  Iterable<String> get header sync* {
    if (snapshot.store.isNotEmpty) yield snapshot.store;
    if (snapshot.participantName case final name?) yield name;
    yield '$range · ${snapshot.zone} · ${snapshot.currency.code} (${snapshot.currency.scale})';
    yield '${t('businessReportGenerated')} ${clock.displayTime(snapshot.generated, snapshot.zone)}';
    yield '${t('businessReportEndExclusive')} ${utc(snapshot.end)}';
    yield coverage;
    yield totalScope;
    if (snapshot.count case final count?) {
      yield '${t('investorActiveCount')} $count';
    }
    if (snapshot.cutover != null && snapshot.cutover! < snapshot.end) {
      for (final entry in snapshot.amounts.entries) {
        yield '${t('investorMetric_${entry.key}')} · ${money(entry.value)}';
      }
    }
  }

  String row(Map<String, Object?> item) => [
    t('investorRow_${item['role']}'),
    item['name'],
    if (item['bps'] case final int points)
      '${points ~/ 100}${labels.localeName == 'id' ? ',' : '.'}${(points % 100).toString().padLeft(2, '0')}%'
    else
      money(BigInt.from(item['amount'] as int)),
    clock.displayTime(item['at'] as int, snapshot.zone),
    if (item['first_day'] case final String first)
      item['last_day'] == null ? first : '$first – ${item['last_day']}',
    if (item['method'] case final String method) t('investorMethod_$method'),
    if (item['basis'] case final String basis) t('investorBasis_$basis'),
    if (allocationStatus(item) case final status?) t('investorState_$status'),
    for (final detail in ['paid', 'unpaid', 'approved', 'retained'])
      if (item[detail] case final int amount)
        '${t('investorMetric_$detail')} ${money(BigInt.from(amount))}',
    if (item['reverses'] != null) t('investorCorrection'),
    if (item['account'] != null) item['account'],
    if (item['evidence'] != null) item['evidence'],
    '${t('businessReportSource')} ${item['source']}',
  ].join(' · ');

  String? allocationStatus(Map<String, Object?> item) {
    if (item['role'] != 'determination') return null;
    if (item['reverses'] != null) return 'reversed';
    if (item['unpaid'] == 0) return 'paid';
    if (item['paid'] == 0) return 'determined';
    return 'partial';
  }
}
