import '../../tax/presentation/tax_report_screen.dart';
import 'grouped_profit_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../corrections/presentation/correction_dialog.dart';
import '../../management/presentation/management_gate.dart';
import '../../sale_history/presentation/sale_detail_screen.dart';
import '../../cashier/presentation/sale_return_detail_screen.dart';
import '../../settings/presentation/language_button.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/presentation/setup_hint.dart';
import '../domain/report_models.dart';
import 'financial_filters.dart';
import 'refund_fee_screen.dart';
import 'reports_provider.dart';
import 'report_export_screen.dart';
import 'report_profit_section.dart';
import 'report_profit_value.dart';
import 'operational_reports_screen.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../finance/application/finance_service.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) =>
        ReportsProvider(context.read<AppServices>().reports)..initialize(),
    child: const _ReportsBody(),
  );
}

class _ReportsBody extends StatefulWidget {
  const _ReportsBody();
  @override
  State<_ReportsBody> createState() => _ReportsBodyState();
}

class _ReportsBodyState extends State<_ReportsBody> {
  CustomerRecord? selected;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReportsProvider>();
    final filter = state.filter, summary = state.summary;
    final pager = state.pager, clock = state.service.access.clock;
    final rows = <(String, String)>[], balances = <(String, String)>[];
    if (summary != null) {
      final codec = moneyCodec(context, currency: summary.currency);
      rows.addAll([
        (
          'm4NetSales',
          codec.formatSignedMinor(BigInt.from(summary.salesMinor)),
        ),
        (
          'm3CostSnapshot',
          summary.costMicros == null
              ? tr(context, 'm573IncompleteCogs')
              : codec.formatSignedCost(BigInt.from(summary.costMicros!)),
        ),
        if (summary.writeDownMicros != 0)
          (
            'm54ProfitWriteDown',
            summary.writeDownMicros == null
                ? tr(context, 'm53CostIncomplete')
                : codec.formatSignedCost(BigInt.from(summary.writeDownMicros!)),
          ),
        (
          'm4NetPayments',
          codec.formatSignedMinor(BigInt.from(summary.paymentsMinor)),
        ),
        (
          'm4CheckoutPayments',
          codec.formatSignedMinor(BigInt.from(summary.checkoutPaymentsMinor)),
        ),
        (
          'm4Repayments',
          codec.formatSignedMinor(BigInt.from(summary.repaymentsMinor)),
        ),
        if (summary.refundsMinor != 0)
          (
            'm54RefundSettled',
            codec.formatSignedMinor(BigInt.from(summary.refundsMinor)),
          ),
        if (summary.unknownPaymentsMinor != 0)
          (
            'm4UnknownPayments',
            codec.formatSignedMinor(BigInt.from(summary.unknownPaymentsMinor)),
          ),
        ('m4SalesCount', '${summary.saleCount}'),
        ('m4ReturnsCount', '${summary.returnCount}'),
      ]);
      if (summary.paymentFees case final fees?
          when fees.adminCharged != 0 || fees.adminReduced != 0) {
        rows.addAll([
          ('m513Admin', codec.formatSignedMinor(BigInt.from(fees.adminNet))),
          (
            'm513AdminReturned',
            codec.formatSignedMinor(BigInt.from(fees.adminReduced)),
          ),
        ]);
      }
      balances.addAll([
        (
          'm4CurrentReceivables',
          codec.formatSignedMinor(BigInt.from(summary.receivablesMinor)),
        ),
        (
          'm4InventoryValue',
          summary.inventoryMicros == null
              ? tr(context, 'm53CostIncomplete')
              : codec.formatSignedCost(BigInt.from(summary.inventoryMicros!)),
        ),
        (
          'm53IncompleteInventoryProducts',
          '${summary.incompleteInventoryProducts}',
        ),
        ('m4PhysicalStock', '${summary.inventoryQuantity}'),
        ('m52UntrackedCount', '${summary.untrackedProductCount}'),
        if (state.expiryVisible)
          ('m4ExpiredStock', '${summary.expiredQuantity}'),
      ]);
    }
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'm4Reports')),
          actions: const [LanguageButton()],
        ),
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverList.list(
                      children: [
                        if (context
                            .read<AppServices>()
                            .finance
                            .businessAnalyticsSupported)
                          ListTile(
                            key: const ValueKey('reports-open-analytics'),
                            leading: const Icon(Icons.insights_outlined),
                            title: Text(tr(context, 'analyticsTitle')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const BusinessAnalyticsScreen(),
                              ),
                            ),
                          ),
                        if (context
                            .read<AppServices>()
                            .finance
                            .businessReportsSupported)
                          ListTile(
                            key: const ValueKey('reports-open-business'),
                            leading: const Icon(Icons.assessment_outlined),
                            title: Text(tr(context, 'businessReportTitle')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const BusinessReportScreen(),
                              ),
                            ),
                          ),
                        const SetupHintCard(
                          hint: SetupHint.reports,
                          message: 'storeProfileReportTip',
                        ),
                        if (filter != null &&
                            context
                                    .read<AppServices>()
                                    .database
                                    .schemaVersion >=
                                72)
                          ListTile(
                            leading: const Icon(Icons.account_balance_outlined),
                            title: Text(tr(context, 'taxReport')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    TaxReportScreen(filter, state.zone),
                              ),
                            ),
                          ),
                        if (summary?.paymentFees case final fees?
                            when fees.methods.isNotEmpty)
                          _PaymentFeesPanel(summary!, fees),
                        if (filter != null)
                          ListTile(
                            key: const ValueKey('reports-grouped-profit'),
                            title: Text(tr(context, 'm56ProfitCapital')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => GroupedProfitScreen(
                                  filter: filter,
                                  zone: state.zone,
                                ),
                              ),
                            ),
                          ),
                        OutlinedButton(
                          key: const ValueKey('reports-open-operational'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const OperationalReportsScreen(),
                            ),
                          ),
                          child: Text(tr(context, 'm53OperationalReports')),
                        ),
                        if (state.loading || pager?.isLoading == true)
                          const LinearProgressIndicator(),
                        if (filter != null) ...[
                          Text(
                            '${clock.displayTime(filter.start.milliseconds, state.zone).split(' ').first} – ${clock.displayTime(filter.end.milliseconds - 1, state.zone).split(' ').first}',
                          ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () async {
                                  final d = await chooseFinancialDates(
                                    context,
                                    zone: state.zone,
                                    start: filter.start,
                                    end: filter.end,
                                  );
                                  if (d != null) await state.dates(d.$1, d.$2);
                                },
                                child: Text(tr(context, 'm4SelectPeriod')),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  await state.change(
                                    await state.service.currentMonth(),
                                  );
                                  if (mounted) setState(() => selected = null);
                                },
                                child: Text(tr(context, 'm4ThisMonth')),
                              ),
                              OutlinedButton(
                                onPressed: () async {
                                  final c = await chooseFinancialCustomer(
                                    context,
                                  );
                                  if (c != null) {
                                    if (mounted) {
                                      setState(() => selected = c.$1);
                                    }
                                    await state.customer(c.$1?.id);
                                  }
                                },
                                child: Text(
                                  selected == null
                                      ? tr(context, 'm4AllCustomers')
                                      : '${selected!.name} · ${selected!.id.value.substring(0, 8)}',
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (state.error != null)
                          Text(tr(context, state.error!)),
                        if (summary != null) ...[
                          _PeriodHero(
                            rows: rows.take(2).toList(),
                            summary: summary,
                          ),
                          _MetricGrid(
                            title: 'm56PeriodTotals',
                            rows: rows.skip(2).toList(),
                          ),
                          _MetricGrid(
                            title: 'm56CurrentBalances',
                            rows: balances,
                          ),
                        ],
                        ExpansionTile(
                          title: Text(tr(context, 'm56ReportMethod')),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          children: [
                            Text(tr(context, 'm4PeriodPolicy')),
                            if (summary != null &&
                                summary.incompleteSaleEvents > 0)
                              Text(
                                '${tr(context, 'm53IncompleteSaleEvents')} · ${summary.incompleteSaleEvents}',
                              ),
                            Text(tr(context, 'm4CurrentSnapshot')),
                          ],
                        ),
                        if (filter != null)
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReportExportScreen(
                                  filter: filter,
                                  profitPeriod: state.profitPeriod,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.file_download_outlined),
                            label: Text(tr(context, 'm51Export')),
                          ),
                        const SizedBox(height: 16),
                        if (filter != null) ReportProfitSection(state),
                        const SizedBox(height: 16),
                        if (filter != null)
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final section in ReportSection.values)
                                ChoiceChip(
                                  label: Text(
                                    tr(
                                      context,
                                      section == ReportSection.sales
                                          ? 'm4SalesEvents'
                                          : 'm4PaymentLedger',
                                    ),
                                  ),
                                  selected: filter.section == section,
                                  onSelected: (_) => state.section(section),
                                ),
                            ],
                          ),
                        if (pager?.error != null)
                          Text(tr(context, pager!.error!)),
                        if (pager != null &&
                            !pager.isLoading &&
                            pager.items.isEmpty)
                          Text(tr(context, 'noHistoryYet')),
                      ],
                    ),
                    SliverList.builder(
                      itemCount: pager?.items.length ?? 0,
                      itemBuilder: (context, index) {
                        final entry = pager!.items[index];
                        return ListTile(
                          title: Text(
                            moneyCodec(
                              context,
                              currency: entry.currency,
                            ).formatSignedMinor(BigInt.from(entry.amountMinor)),
                            style: const TextStyle(fontFeatures: _numeric),
                          ),
                          subtitle: Text(
                            '${tr(context, entry.isSaleReturn
                                ? 'm54SaleReturnStock'
                                : entry.isSaleRefund
                                ? 'm54RefundSettled'
                                : entry.isReversal
                                ? 'm4Reversal'
                                : filter!.section == ReportSection.sales
                                ? 'm4SaleEvent'
                                : entry.origin == 'checkout'
                                ? 'm4CheckoutPayments'
                                : entry.origin == 'repayment'
                                ? 'm4Repayments'
                                : 'm4UnknownPayments')}\n'
                            '${clock.displayTime(entry.createdAt, state.zone)} · ${entry.id.value.split('-').first}\n'
                            '${entry.customerName ?? tr(context, 'm4NoCustomer')}${entry.reason == null ? '' : '\n${entry.reason}'}${entry.reversed ? '\n${tr(context, 'm4Cancelled')}' : ''}',
                            style: const TextStyle(fontFeatures: _numeric),
                          ),
                          onTap:
                              entry.isSaleRefund &&
                                  entry.saleId != null &&
                                  context
                                          .read<AppServices>()
                                          .database
                                          .schemaVersion >=
                                      71
                              ? () async {
                                  await Navigator.push<void>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => RefundFeeScreen(
                                        refundId: entry.id,
                                        saleId: entry.saleId!,
                                      ),
                                    ),
                                  );
                                  if (context.mounted) await state.refresh();
                                }
                              : entry.isSaleReturn
                              ? () => Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SaleReturnDetailScreen(id: entry.id),
                                  ),
                                )
                              : entry.saleId != null
                              ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        SaleDetailScreen(id: entry.saleId!),
                                  ),
                                )
                              : !entry.isReversal && !entry.reversed
                              ? () => showCorrection(
                                  context,
                                  entry.id,
                                  sale: false,
                                )
                              : null,
                          trailing:
                              entry.saleId == null &&
                                  !entry.isReversal &&
                                  !entry.reversed
                              ? const Icon(Icons.edit_note)
                              : null,
                        );
                      },
                    ),
                    SliverList.list(
                      children: [
                        if (pager?.hasMore == true)
                          OutlinedButton(
                            onPressed: pager!.isLoading ? null : pager.loadMore,
                            child: Text(tr(context, 'm3LoadMore')),
                          ),
                        ExpansionTile(
                          title: Text(tr(context, 'm56ReportRecovery')),
                          childrenPadding: const EdgeInsets.all(12),
                          children: [
                            OutlinedButton(
                              onPressed: state.loading ? null : state.refresh,
                              child: Text(tr(context, 'm4ReloadStart')),
                            ),
                            OutlinedButton(
                              onPressed: state.checking ? null : state.check,
                              child: Text(tr(context, 'm4Reconcile')),
                            ),
                            if (state.checking) const LinearProgressIndicator(),
                            if (state.reconciliation != null) ...[
                              Text(
                                tr(
                                  context,
                                  state.reconciliation!.consistent
                                      ? 'm4Consistent'
                                      : 'm4Inconsistent',
                                ),
                              ),
                              for (final check
                                  in state.reconciliation!.violations.entries)
                                Text(
                                  '${tr(context, check.key)}: ${check.value}',
                                ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _numeric = [FontFeature.tabularFigures()];

class _PeriodHero extends StatelessWidget {
  const _PeriodHero({required this.rows, required this.summary});
  final List<(String, String)> rows;
  final ReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final main = rows.first;
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(context, main.$1), style: theme.textTheme.titleMedium),
            Text(
              main.$2,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontFeatures: _numeric,
              ),
            ),
            const SizedBox(height: 10),
            for (final row in rows.skip(1))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  '${tr(context, row.$1)} · ${row.$2}',
                  style: const TextStyle(fontFeatures: _numeric),
                ),
              ),
            ReportProfitValue(
              coverage: summary.coverage,
              totalProfitMicros: summary.grossProfitMicros,
              currency: summary.currency,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.title, required this.rows});
  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final theme = Theme.of(context);
      final two =
          box.maxWidth >= 296 &&
          MediaQuery.textScalerOf(context).scale(16) < 28;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(tr(context, title), style: theme.textTheme.titleMedium),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final row in rows)
                SizedBox(
                  width: two ? (box.maxWidth - 8) / 2 : box.maxWidth,
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(context, row.$1)),
                          Text(
                            row.$2,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFeatures: _numeric,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );
}

class _PaymentFeesPanel extends StatelessWidget {
  const _PaymentFeesPanel(this.summary, this.fees);
  final ReportSummary summary;
  final PaymentFeeSummary fees;

  @override
  Widget build(BuildContext context) {
    final codec = moneyCodec(context, currency: summary.currency);
    String display(int? amount) => amount == null
        ? tr(context, 'm513Unknown')
        : codec.formatSignedMinor(BigInt.from(amount));
    Widget metric(String key, int? amount) =>
        Text('${tr(context, key)}  ${display(amount)}');
    final profit = summary.profitAfterFeesMicros;
    return ExpansionTile(
      title: Text(tr(context, 'm513FeeReports')),
      childrenPadding: const EdgeInsets.all(12),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              metric('m513Fees', fees.estimatedFee),
              metric('m513FeeCoverage', fees.unknownGross),
              metric('m513Net', fees.estimatedNet),
              Text(
                "${tr(context, 'm513AfterFees')}  ${profit == null ? tr(context, 'm513Unknown') : codec.formatSignedCost(profit)}",
              ),
              Text(tr(context, 'm513AfterFeesHelp')),
              if (fees.hasRefundFees) ...[
                metric('m513ConfirmedRefundFees', fees.confirmedRefundFees),
                Text(
                  "${tr(context, 'm513UnknownRefundFees')}  ${fees.unknownRefundFees}",
                ),
              ],
              if (fees.adminCharged != 0 || fees.adminReduced != 0) ...[
                metric('m513Admin', fees.adminNet),
                metric('m513AdminReturned', fees.adminReduced),
              ],
            ],
          ),
        ),
        for (final method in fees.methods)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(switch (method.id) {
              null => tr(context, 'm513Unknown'),
              'cash' => tr(context, 'm513cash'),
              'transfer' => tr(context, 'm513transfer'),
              _ => method.name,
            }),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                metric('m513Gross', method.gross),
                metric('m513Fees', method.estimatedFee),
                if (method.unknownGross > 0)
                  metric('m513FeeCoverage', method.unknownGross),
                metric('m513Net', method.estimatedNet),
                if (method.refunds > 0)
                  metric('m54RefundSettled', method.refunds),
                if (fees.hasRefundFees && method.refunds > 0) ...[
                  metric('m513ConfirmedRefundFees', method.confirmedRefundFees),
                  Text(
                    "${tr(context, 'm513UnknownRefundFees')}  ${method.unknownRefundFees}",
                  ),
                ],
                if (method.reversals > 0)
                  metric('m513Correction', method.reversals),
              ],
            ),
          ),
      ],
    );
  }
}
