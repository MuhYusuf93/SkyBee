import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../domain/report_models.dart';

Color incompleteProfitColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.amber.shade200
    : const Color(0xff775600);

String? profitCoverageLabel(BuildContext context, ReportCostCoverage coverage) {
  final tenths = coverage.coverageTenths;
  if (tenths == null) return null;
  final formatted = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toString(),
  ).format(tenths / 10);
  return AppLocalizations.of(context)!.m573KnownCoverage(formatted);
}

/// Shared status and values for the period hero, table and grouped rows.
class ReportProfitValue extends StatelessWidget {
  const ReportProfitValue({
    super.key,
    required this.coverage,
    required this.totalProfitMicros,
    required this.currency,
    this.disclosure = true,
  });

  final ReportCostCoverage coverage;
  final BigInt? totalProfitMicros;
  final CurrencyPolicy currency;
  final bool disclosure;

  @override
  Widget build(BuildContext context) {
    final codec = moneyCodec(context, currency: currency);
    final percent = profitCoverageLabel(context, coverage);
    final status = coverage.status;
    final amount = status == ReportProfitStatus.partial
        ? coverage.partialProfitMicros
        : totalProfitMicros;
    final String title = switch (status) {
      ReportProfitStatus.complete =>
        disclosure
            ? '${tr(context, 'm4GrossProfit')} · ${codec.formatSignedCost(amount!)}'
            : codec.formatSignedCost(amount!),
      ReportProfitStatus.partial =>
        '${tr(context, 'm573PartialProfit')} · ${codec.formatSignedCost(amount!)}',
      ReportProfitStatus.unknown => tr(context, 'm573UnknownProfit'),
      ReportProfitStatus.noActivity => tr(context, 'm573NoActivity'),
    };
    final incomplete =
        status == ReportProfitStatus.partial ||
        status == ReportProfitStatus.unknown;
    if (!incomplete) return Text(title);
    final color = incompleteProfitColor(context);
    if (!disclosure) {
      return Text(
        status == ReportProfitStatus.partial && percent != null
            ? '$title\n$percent'
            : title,
        style: TextStyle(color: color),
      );
    }
    final amountLabels = [
      if (coverage.knownCostMicros case final int knownCost) ...[
        (
          'm573KnownSales',
          codec.formatSignedMinor(BigInt.from(coverage.knownSalesMinor)),
        ),
        ('m573KnownCogs', codec.formatSignedCost(BigInt.from(knownCost))),
      ],
      (
        'm573UnknownSales',
        codec.formatSignedMinor(BigInt.from(coverage.unknownSalesMinor)),
      ),
      if (coverage.activityMinor !=
          BigInt.from(coverage.knownSalesMinor) +
              BigInt.from(coverage.unknownSalesMinor)) ...[
        (
          'm573KnownActivity',
          codec.formatSignedMinor(coverage.knownActivityMinor),
        ),
        ('m573SalesActivity', codec.formatSignedMinor(coverage.activityMinor)),
      ],
    ];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(title, style: TextStyle(color: color)),
      subtitle: Text(
        percent ?? tr(context, 'm573ProfitDetails'),
        style: TextStyle(color: color),
      ),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in amountLabels)
          Text('${tr(context, label)} · $value'),
        const SizedBox(height: 4),
        Text(tr(context, 'm573PartialExplanation')),
      ],
    );
  }
}
