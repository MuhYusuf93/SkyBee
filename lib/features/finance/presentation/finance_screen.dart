import 'package:flutter/material.dart';
import '../../../app/skybee_colors.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../app/theme.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../core/presentation/load_failure.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/finance_schema.dart';
import '../../../data/database/finance_settlement_schema.dart';
import '../../../data/database/finance_sources.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../../data/database/manual_finance_recovery_schema.dart';
import '../../../l10n/localization.dart';
import '../../cash_drawer/presentation/cash_drawer_history_screen.dart';
import '../../cash_drawer/presentation/cash_pieces_screen.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cashier/presentation/sale_return_detail_screen.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../../management/application/management_service.dart'
    show FreshActionProof;
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../inventory/presentation/inventory_history_screen.dart';
import '../../inventory/presentation/receipt_funding_fields.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/management_session_provider.dart';
import '../../reports/application/report_destination_service.dart';
import '../../reports/application/report_export_service.dart';
import '../../reports/presentation/financial_filters.dart';
import '../../../core/platform/browser_tools.dart';
import '../../sale_history/presentation/sale_detail_screen.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/domain/store_profile.dart';
import '../../suppliers/presentation/supplier_credits_screen.dart';
import '../../suppliers/presentation/supplier_invoice_screen.dart';
import '../application/finance_service.dart';
import '../application/business_report_export.dart';
import '../application/business_report_models.dart';
import '../application/business_analytics_models.dart';
import '../application/business_analytics_text.dart';
import '../application/business_report_text.dart';
import '../application/investor_models.dart';
import '../application/investor_text.dart';

import '../../payroll/presentation/payroll_screen.dart';
import '../../payroll/application/payroll_service.dart';

part 'finance_forms.dart';
part 'finance_history.dart';
part 'manual_finance_screen.dart';
part 'manual_finance_recovery_screen.dart';
part 'finance_settlement_screen.dart';
part 'finance_provider_fee_screen.dart';
part 'finance_statement_screen.dart';
part 'business_report_screen.dart';
part 'business_report_actions.dart';
part 'tax_settlement_screen.dart';
part 'tax_batch_screen.dart';
part 'business_analytics_screen.dart';
part 'investor_screen.dart';
part 'investor_forms.dart';

class FinanceJournalEntryScreen extends StatelessWidget {
  const FinanceJournalEntryScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) =>
      _FinanceDetail(id, context.read<AppServices>().database.generation);
}

enum FinanceSection {
  summary,
  accounts,
  opening,
  mapping,
  categories,
  policy,
  history,
  manual,
  payouts,
  reconciliation,
  settlementSettings,
  recovery,
}

final _microsUnit = BigInt.from(CostAmount.scale);

String _balance(BuildContext context, BigInt micros, CurrencyPolicy currency) {
  final codec = moneyCodec(context, currency: currency);
  final scale = currency.scale + 6;
  final digits = micros.abs().toString().padLeft(scale + 1, '0');
  final boundary = digits.length - scale;
  final whole = codec.groupDigits(digits.substring(0, boundary));
  var fraction = digits.substring(boundary);
  while (fraction.length > currency.scale && fraction.endsWith('0')) {
    fraction = fraction.substring(0, fraction.length - 1);
  }
  return "${micros.isNegative ? '−' : ''}${currency.code} $whole${fraction.isEmpty ? '' : codec.decimal + fraction}";
}

String _name(BuildContext context, Object? key) =>
    tr(context, 'financeName_$key');

String _error(BuildContext context, Object? error) =>
    tr(context, error is AppError ? error.message : 'm3OperationFailed');

Future<T?> _open<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({
    super.key,
    this.section = FinanceSection.summary,
    this.kind,
  });

  final FinanceSection section;
  final ManualFinanceKind? kind;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  Future<FinanceSummary>? _summary;
  Future<List<Map<String, Object?>>>? _methods;
  Future<FinanceOpeningPreview>? _opening;
  Future<ManualFinancePolicy>? _policy;
  Future<InvestorPolicy>? _investorPolicy;
  Future<_PayoutDifferences>? _payoutDifferences;
  bool _compact = true;

  AppServices get _app => context.read<AppServices>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_summary == null && _usesOverview) _load();
  }

  // Dedicated routes own their reads. Starting the unused summary here can
  // surface an unhandled storage failure before their retry state appears.
  bool get _usesOverview => switch (widget.section) {
    FinanceSection.categories ||
    FinanceSection.policy ||
    FinanceSection.history ||
    FinanceSection.payouts ||
    FinanceSection.reconciliation ||
    FinanceSection.settlementSettings ||
    FinanceSection.recovery => false,
    _ => true,
  };

  void _load() {
    final app = _app;
    _investorPolicy =
        widget.section == FinanceSection.summary &&
            app.finance.investorsSupported
        ? app.finance.investorPolicy()
        : null;
    _policy =
        app.database.schemaVersion >= manualFinanceVersion &&
            (widget.section == FinanceSection.summary ||
                widget.section == FinanceSection.manual)
        ? app.finance.manualPolicy()
        : null;
    _summary = app.finance.summary().then((summary) async {
      if (widget.section == FinanceSection.summary) {
        final profile = await app.settings.storeProfile();
        _compact =
            profile.origin == StoreProfileTemplate.simple ||
            profile.origin == null;
      }
      return summary;
    });
    _methods = widget.section == FinanceSection.mapping
        ? app.finance.mappings()
        : null;
    _opening = null;
    _payoutDifferences =
        widget.section == FinanceSection.summary &&
            app.finance.settlementAuditEnabled
        ? app.finance.settlementDifferences()
        : null;
  }

  void _refresh() => setState(_load);

  Future<void> _navigate(FinanceSection section) async {
    await _open<void>(context, FinanceScreen(section: section));
    if (mounted) _refresh();
  }

  Future<void> _edit(
    FinanceSummary summary, [
    Map<String, Object?>? account,
  ]) async {
    await _open<void>(context, _AccountForm(summary, account));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => switch (widget.section) {
    FinanceSection.categories => const _FinanceCategories(),
    FinanceSection.policy => const _ManualFinancePolicyScreen(),
    FinanceSection.history => const _FinanceHistory(),
    FinanceSection.payouts => const _SettlementScreen(),
    FinanceSection.reconciliation => const _ReconciliationScreen(),
    FinanceSection.settlementSettings => const _SettlementSettings(),
    FinanceSection.recovery => const _ManualRecoveryPage(cashier: false),
    _ => _overview(context),
  };

  Widget _overview(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, switch (widget.section) {
            FinanceSection.summary => 'financeTitle',
            FinanceSection.accounts => 'financeAccounts',
            FinanceSection.opening => 'financeOpening',
            FinanceSection.mapping => 'financeMapping',
            _ => 'financeManualActions',
          }),
        ),
        actions: [
          if (widget.section != FinanceSection.opening)
            IconButton(
              tooltip: tr(context, 'reload'),
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: _summary,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(_error(context, snapshot.error)));
            }
            final data = snapshot.data;
            if (snapshot.connectionState != ConnectionState.done ||
                data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return switch (widget.section) {
              FinanceSection.summary => _buildSummary(data),
              FinanceSection.accounts => _buildAccounts(data),
              FinanceSection.opening => _buildOpening(data),
              FinanceSection.mapping => _buildMapping(data),
              _ => ListView(
                padding: const EdgeInsets.all(16),
                children: [_manualActions(data, only: widget.kind)],
              ),
            };
          },
        ),
      ),
    ),
  );

  Widget _manualActions(
    FinanceSummary data, {
    ManualFinanceKind? only,
  }) => FutureBuilder(
    future: _policy,
    builder: (context, state) {
      if (state.hasError) return Text(_error(context, state.error));
      final policy = state.data;
      if (policy == null) return const SizedBox.shrink();
      final kinds = ManualFinanceKind.values.where(
        (kind) =>
            (only == null || kind == only) && (policy.flags & kind.flag) != 0,
      );
      Widget action(ManualFinanceKind kind) => ListTile(
        leading: Icon(kind.direction > 0 ? Icons.south_west : Icons.north_east),
        title: Text(_manualLabel(context, kind)),
        onTap: () async {
          if (data.opening == null) {
            await _navigate(FinanceSection.opening);
            return;
          }
          await _open<bool>(context, ManualFinanceScreen(kind));
          if (mounted) _refresh();
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (only != null && kinds.isEmpty)
            ListTile(
              title: Text(tr(context, 'financeManualUnavailable')),
              onTap: () => _navigate(FinanceSection.policy),
            ),
          for (final kind in kinds.where(
            (kind) =>
                only != null ||
                kind.categorized ||
                kind == ManualFinanceKind.transfer,
          ))
            action(kind),
          if (only == null &&
              kinds.any(
                (kind) =>
                    !kind.categorized && kind != ManualFinanceKind.transfer,
              ))
            ExpansionTile(
              title: Text(tr(context, 'financeSpecial')),
              children: kinds
                  .where(
                    (kind) =>
                        !kind.categorized && kind != ManualFinanceKind.transfer,
                  )
                  .map(action)
                  .toList(),
            ),
        ],
      );
    },
  );

  Future<void> _resolveResidual(
    FinanceSummary data,
    Map<String, Object?> account,
  ) async {
    final policy = await _policy;
    if (!mounted) return;
    if (policy == null ||
        (policy.flags & ManualFinanceKind.transfer.flag) == 0) {
      await _navigate(FinanceSection.policy);
      return;
    }
    await _open<bool>(
      context,
      ManagementGate(
        child: _ManualFinanceRoute(
          kind: ManualFinanceKind.transfer,
          options: _app.finance.manualOptions(ManualFinanceKind.transfer),
          summary: Future.value(data),
          residual: account,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Widget _balanceRow(
    String label,
    BigInt value,
    CurrencyPolicy currency, {
    String? note,
  }) => ListTile(
    title: Text(label),
    subtitle: Text([_balance(context, value, currency), ?note].join('\n')),
  );

  Widget _buildSummary(FinanceSummary data) {
    final active = data.accounts.where((a) => a['archived'] == 0);
    final available = active.where((a) => a['kind'] != 'pending');
    final pending = active.where((a) => a['kind'] == 'pending');
    final archived = data.archivedResiduals;
    BigInt known(Iterable<Map<String, Object?>> accounts) => accounts
        .where((a) => a['opening_known'] == 1)
        .fold(
          BigInt.zero,
          (sum, a) => sum + (data.balance[a['id']] ?? BigInt.zero),
        );
    final unknown = active.any((a) => a['opening_known'] != 1);
    final displayFrom = data.opening == null
        ? null
        : _app.management.clock.displayTime(
            data.opening!['cutoff_at'] as int,
            data.opening!['time_zone'] as String,
          );
    final controls = [
      if (_app.finance.businessReportsSupported)
        ListTile(
          title: Text(tr(context, 'businessReportSettings')),
          onTap: () =>
              _open<void>(context, const BusinessReportSettingsScreen()),
        ),
      ListTile(
        leading: const Icon(Icons.account_balance_wallet_outlined),
        title: Text(tr(context, 'financeAccounts')),
        onTap: () => _navigate(FinanceSection.accounts),
      ),
      ListTile(
        leading: const Icon(Icons.alt_route),
        title: Text(tr(context, 'financeMapping')),
        onTap: () => _navigate(FinanceSection.mapping),
      ),
      if (_policy != null) ...[
        ListTile(
          title: Text(tr(context, 'financeCategories')),
          onTap: () => _navigate(FinanceSection.categories),
        ),
        ListTile(
          title: Text(tr(context, 'financeManualSettings')),
          onTap: () => _navigate(FinanceSection.policy),
        ),
      ],
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_investorPolicy case final policy?)
          FutureBuilder<InvestorPolicy>(
            future: policy,
            builder: (context, result) {
              final settings = result.data;
              if (settings == null ||
                  !settings.enabled && !settings.hasHistory) {
                return const SizedBox.shrink();
              }
              return ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: Text(tr(context, 'investorTitle')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await _open<void>(context, const InvestorScreen());
                  if (mounted) _refresh();
                },
              );
            },
          ),
        if (_app.finance.businessReportsSupported)
          ListTile(
            leading: const Icon(Icons.assessment_outlined),
            title: Text(tr(context, 'businessReportShortcut')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open<void>(context, const BusinessReportScreen()),
          ),
        if (displayFrom == null)
          ListTile(
            title: Text(tr(context, 'financeSetup')),
            subtitle: Text(tr(context, 'financeSetupHint')),
            onTap: () => _navigate(FinanceSection.opening),
          )
        else ...[
          Text('${tr(context, 'financeCutoff')} $displayFrom'),
          if (available.any((a) => a['opening_known'] == 1))
            _balanceRow(
              tr(context, 'financeAvailable'),
              known(available),
              data.currency,
            ),
          if (pending.any((a) => a['opening_known'] == 1))
            _balanceRow(
              tr(context, 'financePending'),
              known(pending),
              data.currency,
            ),
          if (unknown || active.isEmpty)
            Text(tr(context, 'financePartialBalance')),
          if (archived.isNotEmpty) ...[
            _balanceRow(
              tr(context, 'financeArchivedResidual'),
              data.archivedRecordedTotal,
              data.currency,
              note: tr(context, 'financeArchivedResidualHelp'),
            ),
            for (final account in archived)
              ListTile(
                leading: const Icon(Icons.warning_amber_outlined),
                title: Text(account['name'] as String),
                subtitle: Text(
                  [
                    _balance(
                      context,
                      data.balance[account['id']] ?? BigInt.zero,
                      data.currency,
                    ),
                    if (account['opening_known'] != 1)
                      tr(context, 'financePartialBalance'),
                  ].join('\n'),
                ),
                trailing:
                    _policy != null &&
                        account['kind'] != 'pending' &&
                        account['opening_known'] == 1 &&
                        data.balance[account['id']] != BigInt.zero
                    ? IconButton(
                        tooltip: tr(context, 'financeResolveResidual'),
                        icon: const Icon(Icons.swap_horiz),
                        onPressed: () => _resolveResidual(data, account),
                      )
                    : null,
              ),
          ],
          for (final account in active.where((a) => a['opening_known'] != 1))
            if (data.balance[account['id']] case final movement?)
              _balanceRow(
                account['name'] as String,
                movement,
                data.currency,
                note: tr(context, 'financeNetMovement'),
              ),
          if (data.unresolvedEvents > 0)
            _balanceRow(
              tr(context, 'financeUnassigned'),
              data.unassignedMovement,
              data.currency,
              note:
                  '${data.unresolvedEvents} ${tr(context, 'financeUnassignedEvents')}',
            ),
          for (final key in ['inventoryFunding', 'drawerCounterpart'])
            if (data.balance[key] case final amount?)
              if (amount != BigInt.zero)
                _balanceRow(_name(context, key), amount, data.currency),
          if (data.coverage != 0) ..._coverage(context, data.coverage),
          if (_payoutDifferences case final pending?)
            _PayoutDifferenceTile(
              pending,
              data.currency,
              onTap: () => _navigate(FinanceSection.payouts),
            ),
        ],
        if (_policy != null) _manualActions(data),
        _ManualRecoveryControl(onFinished: _refresh),
        if (_app.database.schemaVersion >= financeSettlementVersion) ...[
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text(tr(context, 'financePayout')),
            onTap: () => _navigate(FinanceSection.payouts),
          ),
          ListTile(
            leading: const Icon(Icons.fact_check_outlined),
            title: Text(tr(context, 'financeReconciliation')),
            onTap: () => _navigate(FinanceSection.reconciliation),
          ),
          ListTile(
            title: Text(tr(context, 'financePayoutPolicy')),
            onTap: () => _navigate(FinanceSection.settlementSettings),
          ),
        ],
        ListTile(
          leading: const Icon(Icons.history),
          title: Text(tr(context, 'financeHistory')),
          onTap: () => _open<void>(context, const _FinanceHistory()),
        ),
        if (_compact)
          ExpansionTile(
            title: Text(tr(context, 'financeControls')),
            children: controls,
          )
        else
          ...controls,
      ],
    );
  }

  Widget _buildAccounts(FinanceSummary data) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      FilledButton.icon(
        onPressed: () => _edit(data),
        icon: const Icon(Icons.add),
        label: Text(tr(context, 'financeNewAccount')),
      ),
      ListTile(
        title: Text(tr(context, 'financeOpening')),
        onTap: () => _navigate(FinanceSection.opening),
      ),
      for (final account in data.accounts)
        ListTile(
          title: Text(account['name'] as String),
          subtitle: Text(
            [
              _name(context, account['kind']),
              if (account['archived'] == 1)
                tr(context, 'financeArchived')
              else if (account['opening_known'] != 1)
                tr(context, 'financeUnknown'),
              if (account['opening_known'] == 1 ||
                  data.balance.containsKey(account['id']))
                _balance(
                  context,
                  data.balance[account['id']] ?? BigInt.zero,
                  data.currency,
                ),
            ].join('\n'),
          ),
          onTap: account['archived'] == 1 ? null : () => _edit(data, account),
        ),
    ],
  );

  Widget _buildOpening(FinanceSummary data) {
    final established = data.opening;
    if (established != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${tr(context, 'financeCutoff')} ${_app.management.clock.displayTime(established['cutoff_at'] as int, established['time_zone'] as String)}',
          ),
          ListTile(
            title: Text(tr(context, 'financeHistory')),
            onTap: () => _open<void>(context, const _FinanceHistory()),
          ),
        ],
      );
    }
    return FutureBuilder(
      future: _opening ??= _app.finance.previewOpening(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(_error(context, snapshot.error)));
        }
        final preview = snapshot.data;
        if (preview == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return _OpeningForm(
          key: ValueKey(preview.operation),
          preview: preview,
          onDone: _refresh,
          onAccounts: () => _navigate(FinanceSection.accounts),
        );
      },
    );
  }

  Widget _buildMapping(FinanceSummary data) => FutureBuilder(
    future: _methods,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text(_error(context, snapshot.error)));
      }
      final methods = snapshot.data;
      if (methods == null) {
        return const Center(child: CircularProgressIndicator());
      }
      final names = {
        for (final row in data.accounts) row['id']: row['name'] as String,
      };
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'financeMappingHint')),
          if (data.accounts.isEmpty)
            ListTile(
              title: Text(tr(context, 'financeAccounts')),
              onTap: () => _navigate(FinanceSection.accounts),
            ),
          for (final method in methods)
            ListTile(
              title: Text(method['name'] as String),
              subtitle: Text(
                names[method['account_id']] ?? tr(context, 'financeUnassigned'),
              ),
              onTap: () async {
                await _open<void>(context, _MappingForm(data, method));
                if (mounted) _refresh();
              },
            ),
        ],
      );
    },
  );
}

List<Widget> _coverage(BuildContext context, int flags) => [
  for (final (flag, label) in [
    (financeUnknownCost, 'financeCostPartial'),
    (financeUnknownTax, 'financeTaxPartial'),
    (financeUnknownFee, 'financeFeeUnknown'),
    (financeEstimatedFee, 'financeFeeEstimated'),
    (financeUnknownDrawer, 'financeDrawerUnknown'),
    (financeUnknownOpening, 'financePartialBalance'),
  ])
    if (flags & flag != 0) Text(tr(context, label)),
];
