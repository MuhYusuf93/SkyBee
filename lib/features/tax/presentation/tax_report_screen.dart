import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../reports/domain/report_models.dart';
import '../../reports/presentation/financial_filters.dart';
import '../../reports/presentation/report_export_screen.dart';
import '../../sale_history/presentation/sale_detail_screen.dart';
import '../../cashier/presentation/sale_return_detail_screen.dart';
import '../application/tax_store.dart';
import '../application/tax_report.dart';
import 'tax_settings_screen.dart';

class TaxReportScreen extends StatefulWidget {
  const TaxReportScreen(this.filter, this.zone, {super.key});
  final ReportFilter filter;
  final String zone;
  @override
  State<TaxReportScreen> createState() => _ReportState();
}

class _ReportState extends State<TaxReportScreen> {
  late final app = context.read<AppServices>();
  late final owner = TaxSettings(app.paymentSettings);
  late ReportFilter filter = widget.filter;
  TaxRow? group;
  late Future<List<TaxRow>> rows = load();
  Future<List<TaxRow>> load([TaxRow? after]) => owner.read(
    (db) => group == null
        ? TaxReport.summary(db, filter)
        : TaxReport.page(db, filter, group: group, after: after),
  );
  String t(String key) => tr(context, key);
  String day(int at) => app.management.clock.dateAt(at, widget.zone).iso;
  String title(TaxRow row) {
    final name = row['classification'];
    if (name == 'unknown' || name == 'disabled') {
      return t(name == 'unknown' ? 'taxUnknown' : 'taxDisabled');
    }
    final k = TaxKind.values.byName(name as String);
    final r = TaxRule(
      row['rule_id'] as String,
      row['label'] as String,
      k,
      row['bps'] as int,
      numerator: row['numerator'] as int,
      denominator: row['denominator'] as int,
    );
    return '${ruleText(context, r)} · #${row["revision"]}';
  }

  void select(TaxRow? row) => setState(() {
    group = row;
    rows = load();
  });
  Future<void> dates() async {
    final range = await chooseFinancialDates(
      context,
      zone: widget.zone,
      start: filter.start,
      end: filter.end,
    );
    if (!mounted || range == null) return;
    try {
      filter = await app.reports.period(
        range.$1,
        range.$2,
        customerId: filter.customerId,
        section: filter.section,
      );
      if (mounted) select(null);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t('m4InvalidPeriod'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(t('taxReport'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(t('taxRecorded')),
            OutlinedButton(
              onPressed: dates,
              child: Text(
                '${day(filter.start.milliseconds)} – ${day(filter.end.milliseconds - 1)}',
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.download_outlined),
              label: const Text('CSV'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReportExportScreen(filter: filter),
                ),
              ),
            ),
            if (group != null)
              TextButton(
                onPressed: () => select(null),
                child: Text('← ${t("taxAll")} · ${title(group!)}'),
              ),
            FutureBuilder<List<TaxRow>>(
              future: rows,
              builder: (context, s) {
                if (s.hasError) {
                  return TextButton(
                    onPressed: () => select(group),
                    child: Text(t('tryAgain')),
                  );
                }
                if (s.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                final list = s.data!;
                if (list.isEmpty) return Text(t('taxNoData'));
                String money(int n, TaxRow r) => moneyLabel(
                  context,
                  n,
                  currency: CurrencyPolicy.forCode(r['currency'] as String),
                );
                Widget breakdown(TaxRow r) {
                  String m(String k) =>
                      r[k] == null ? '—' : money(r[k] as int, r);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        [
                          if (r['recorded'] == null) ...[
                            '${t("taxRecordedProceeds")} ${m("merchandise_proceeds")}',
                            t('taxRecordedNetOnly'),
                          ] else ...[
                            for (final (prefix, label) in [
                              ('merchandise', 'taxSales'),
                              ('admin', 'taxFee'),
                            ])
                              if (r['${prefix}_before_rounding'] != null) ...[
                                t(label),
                                '${t("taxBeforeRounding")} ${m("${prefix}_before_rounding")}',
                                '${t("taxReduction")} ${m("${prefix}_rounding")}',
                                '${t("taxAfterRounding")} ${m("${prefix}_proceeds")}',
                              ],
                            '${t("taxBase")} ${m("dpp")} · ${t("taxIncluded")} ${m("included")} · ${t("taxAdded")} ${m("added")}',
                            '${t("taxNet")} ${m("recorded")}',
                          ],
                        ].join('\n'),
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (group case final selected?) breakdown(selected),
                    if (group == null)
                      for (final code in list.map((e) => e['currency']).toSet())
                        Builder(
                          builder: (_) {
                            final known = list.where(
                              (r) =>
                                  r['currency'] == code &&
                                  r['recorded'] != null,
                            );
                            String sum(String k) => money(
                              known.fold<int>(0, (v, r) => v + (r[k] as int)),
                              known.first,
                            );
                            return known.isEmpty
                                ? const SizedBox.shrink()
                                : Card(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer,
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        '${t("taxGross")}  ${sum("gross")}\n${t("taxReversed")}  ${sum("corrections")}\n${t("taxNet")}  ${sum("recorded")}',
                                      ),
                                    ),
                                  );
                          },
                        ),
                    for (final r in list)
                      Builder(
                        builder: (_) {
                          String m(String k) => r[k] == null
                              ? '—'
                              : money(
                                  (r[k] as int) * (r['sign'] as int? ?? 1),
                                  r,
                                );
                          final detail = r['event_id'] != null;
                          final direction = switch (r['direction']) {
                            'return' => t('m54SaleReturnStock'),
                            'cancel' => t('m4Cancelled'),
                            _ => t('m4SaleEvent'),
                          };
                          return Card(
                            child: ListTile(
                              title: Text(
                                detail
                                    ? '${day(r["at_ms"] as int)} · $direction · ${(r["event_id"] as String).substring(0, 8)}'
                                    : title(r),
                              ),
                              subtitle: Text(
                                [
                                  if (detail)
                                    '${day(r["sold_ms"] as int)} · ${r["sale_id"]} · ${r["component"]}',
                                  if (!detail)
                                    '${t("taxSales")} ${m("merchandise_proceeds")}',
                                  if (!detail &&
                                      r['admin_before_rounding'] != null)
                                    '${t("taxFee")} · ${t("taxAfterRounding")} ${m("admin_proceeds")}',
                                  if (detail &&
                                      r['net_before_rounding'] != null) ...[
                                    if (r['component'] == 'admin') t('taxFee'),
                                    '${t("taxBeforeRounding")} ${m("net_before_rounding")}',
                                    '${t("taxReduction")} ${m("rounding")}',
                                    '${t("taxAfterRounding")} ${m("proceeds")}',
                                    '${t("taxPayable")} ${m("payable")}',
                                  ],
                                  if (r['recorded'] == null &&
                                      r['included'] == null)
                                    '${t("taxRecordedProceeds")} ${detail ? m("proceeds") : m("merchandise_proceeds")}\n${t("taxRecordedNetOnly")}',
                                  if (detail && r['included'] != null)
                                    '${t("taxBase")} ${m("dpp")} · ${t("taxIncluded")} ${m("included")} · ${t("taxAdded")} ${m("added")}',
                                  if (!detail && r['recorded'] != null)
                                    '${t("taxNet")} ${m("recorded")}',
                                ].join('\n'),
                              ),
                              onTap: () {
                                if (!detail) {
                                  select(r);
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => r['direction'] == 'return'
                                        ? SaleReturnDetailScreen(
                                            id: EntityId(
                                              r['event_id'] as String,
                                            ),
                                          )
                                        : SaleDetailScreen(
                                            id: EntityId(
                                              r['sale_id'] as String,
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    if (group != null && list.length == 50)
                      TextButton(
                        onPressed: () => setState(() => rows = load(list.last)),
                        child: Text(t('taxNext')),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
