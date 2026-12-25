import '../../../core/domain/value_types.dart';
import 'business_report_models.dart';

enum InvestorRole {
  owner(1),
  capitalPartner(2),
  managingPartner(4),
  lender(8);

  const InvestorRole(this.bit);
  final int bit;
  static const equityRoles = 7;
}

enum InvestorAgreementKind { ownership, profit }

enum InvestorAllocationMethod { ownership, profit, manual }

enum InvestorBasis { recorded, external }

enum InvestorMovement { initial, additional, capitalReturn, payment }

enum InvestorReport {
  summary,
  capital,
  ownership,
  distributions,
  unpaid,
  individual,
}

typedef InvestorPolicy = ({
  bool enabled,
  bool active,
  bool hasHistory,
  bool? override,
});
typedef InvestorPage = ({
  List<Map<String, Object?>> rows,
  ({String name, String id})? next,
  int generation,
  int revision,
});
typedef InvestorSourcePage = ({
  List<Map<String, Object?>> rows,
  ({int time, String id})? next,
});
typedef InvestorReportCursor = ({int time, String role, String id});
typedef InvestorReportPage = ({
  List<Map<String, Object?>> rows,
  InvestorReportCursor? next,
});
typedef InvestorShare = ({String id, String name, int basisPoints});
typedef InvestorReportSnapshot = ({
  InvestorReport scope,
  BusinessPeriod period,
  CurrencyPolicy currency,
  String store,
  String zone,
  int start,
  int end,
  int generated,
  int? cutover,
  int generation,
  int revision,
  int session,
  String? participant,
  String? participantName,
  bool? archived,
  bool exportEnabled,
  Map<String, BigInt> amounts,
  int? count,
});
typedef InvestorWrite = ({String id, int generation, int revision});

final class InvestorDecision {
  const InvestorDecision({
    required this.period,
    required this.day,
    required this.basis,
    required this.method,
    required this.approved,
    required this.retained,
    required this.source,
    required this.evidence,
    this.agreement,
    this.manual = const {},
  });

  final BusinessPeriod period;
  final CalendarDate day;
  final InvestorBasis basis;
  final InvestorAllocationMethod method;
  final Money approved, retained;
  final String source, evidence;
  final String? agreement;
  final Map<String, int> manual;
}

typedef InvestorDecisionPreview = ({
  InvestorDecision input,
  Map<String, int> allocations,
  Map<String, String> names,
  Map<String, int> profileRevisions,
  Map<String, String> historicalChanges,
  BusinessReportSnapshot report,
  int? suggestedMinor,
  BigInt committed,
  bool available,
  InvestorWrite write,
  String? agreementDay,
  ({String first, String last, BusinessMetricRow result})? priorClose,
});

/// Largest remainder in minor units. Stable participant IDs break exact ties.
Map<String, int> allocateInvestorAmount(int total, Map<String, int> points) {
  if (total < 0 ||
      points.isEmpty ||
      points.values.any((points) => points < 0 || points > 10000) ||
      points.values.fold(0, (sum, value) => sum + value) != 10000) {
    throw ArgumentError('Invalid investor allocation');
  }
  return _apportion(
    total,
    points.map((id, value) => MapEntry(id, BigInt.from(value))),
  );
}

Map<String, int> investorCapitalProposal(Map<String, BigInt> capital) =>
    _apportion(10000, capital);

Map<String, int> _apportion(int total, Map<String, BigInt> weights) {
  final weight = weights.values.fold(BigInt.zero, (sum, value) => sum + value);
  if (weight <= BigInt.zero ||
      weights.values.any((value) => value.isNegative)) {
    throw ArgumentError('Invalid capital weight');
  }
  int remainder = total;
  final portions = <String, int>{};
  final residuals = <(String, BigInt)>[];
  for (final entry in weights.entries) {
    final scaled = BigInt.from(total) * entry.value;
    final units = (scaled ~/ weight).toInt();
    portions[entry.key] = units;
    remainder -= units;
    residuals.add((entry.key, scaled % weight));
  }
  residuals.sort((a, b) {
    final result = b.$2.compareTo(a.$2);
    return result == 0 ? a.$1.compareTo(b.$1) : result;
  });
  for (final (id, _) in residuals.take(remainder)) {
    portions[id] = portions[id]! + 1;
  }
  return Map.unmodifiable(portions);
}
