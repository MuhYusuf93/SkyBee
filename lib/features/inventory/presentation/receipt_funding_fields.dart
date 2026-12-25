import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../data/database/business_integrity_schema.dart';
import '../../../l10n/localization.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cash_drawer/presentation/cash_pieces_screen.dart';
import '../../finance/application/finance_service.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../application/inventory_service.dart';

Future<ManualFinanceOptions?> receiptFundingOptions(AppServices app) async {
  if (app.management.role != ManagementRole.owner ||
      app.database.schemaVersion < businessIntegrityVersion ||
      !(await app.finance.businessReportContext()).active) {
    return null;
  }
  return app.finance.businessFundingOptions();
}

final class ReceiptFundingFieldsController {
  ReceiptFundingFieldsController({this.original}) {
    final row = original;
    if (row == null) return;
    kind = ReceiptFundingKind.values.byName(row['kind'] as String);
    account = row['account_id'] as String?;
    expense = row['expense_id'] as String?;
  }

  final Map<String, Object?>? original;
  final additional = <ReceiptFundingFieldsController>[];
  final amount = MoneyEditingController();
  final reference = TextEditingController();
  final operation = const IdGenerator().next().value;
  ReceiptFundingKind? kind;
  String? account, expense;
  CashPieces? pieces;
  ManualFinanceOptions? options;

  bool get drawer =>
      account != null &&
      account == options?.drawer &&
      options?.drawerTracking == true;

  ReceiptFundingInput? read() {
    final kind = this.kind;
    if (kind == null) return null;
    if (reference.text.trim().isEmpty ||
        kind == ReceiptFundingKind.paid && account == null ||
        kind == ReceiptFundingKind.priorExpense && expense == null ||
        drawer && (pieces == null || options?.session == null)) {
      throw const AppError('receiptFundingInvalid');
    }
    return ReceiptFundingInput(
      operation: operation,
      kind: kind,
      amount: original == null
          ? amount.parseMoney(finish: true)
          : Money.fromStoredMinor(
              original!['amount'] as int,
              original!['currency_code'] as String,
              original!['currency_scale'] as int,
            ),
      reference: reference.text,
      account: kind == ReceiptFundingKind.paid ? account : null,
      expense: kind == ReceiptFundingKind.priorExpense ? expense : null,
      pieces: drawer ? pieces : null,
      session: drawer ? options?.session : null,
      reverses: original?['id'] as String?,
    );
  }

  List<ReceiptFundingInput> readPlan() => [
    ?read(),
    for (final fields in additional) ?fields.read(),
  ];

  void dispose() {
    amount.dispose();
    reference.dispose();
    for (final fields in additional) {
      fields.dispose();
    }
  }
}

class ReceiptFundingFields extends StatefulWidget {
  const ReceiptFundingFields({
    super.key,
    required this.app,
    required this.options,
    required this.controller,
    required this.enabled,
    this.allowsMultiple = false,
  });
  final AppServices app;
  final ManualFinanceOptions options;
  final ReceiptFundingFieldsController controller;
  final bool enabled;
  final bool allowsMultiple;

  @override
  State<ReceiptFundingFields> createState() => _ReceiptFundingFieldsState();
}

class _ReceiptFundingFieldsState extends State<ReceiptFundingFields> {
  late Future<List<Map<String, Object?>>> expenses = widget.app.inventory
      .receiptPriorExpenses();

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final state = widget.controller..options = widget.options;
    final currency = widget.options.currency;
    final enabled = widget.enabled;
    final original = state.original;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (original == null)
          DropdownButtonFormField<String>(
            initialValue: state.kind?.name ?? '',
            isExpanded: true,
            decoration: InputDecoration(labelText: labels.receiptFundingTitle),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(labels.receiptFundingUnknown),
              ),
              DropdownMenuItem(
                value: 'paid',
                child: Text(labels.receiptFundingPaid),
              ),
              DropdownMenuItem(
                value: 'priorExpense',
                child: Text(labels.receiptFundingPrior),
              ),
              DropdownMenuItem(
                value: 'capital',
                child: Text(labels.receiptFundingCapital),
              ),
            ],
            onChanged: enabled
                ? (key) => setState(() {
                    state.kind = ReceiptFundingKind.values.asNameMap()[key];
                    state.account = null;
                    state.expense = null;
                    state.pieces = null;
                  })
                : null,
          ),
        if (original == null && state.kind == ReceiptFundingKind.paid)
          DropdownButtonFormField<String>(
            initialValue: state.account,
            isExpanded: true,
            decoration: InputDecoration(labelText: labels.financeAccounts),
            items: [
              for (final account in widget.options.accounts)
                DropdownMenuItem(
                  value: account['id'] as String,
                  child: Text(account['name'] as String),
                ),
            ],
            onChanged: enabled
                ? (value) => setState(() {
                    state.account = value;
                    state.pieces = null;
                  })
                : null,
          ),
        if (original == null && state.kind == ReceiptFundingKind.priorExpense)
          FutureBuilder(
            future: expenses,
            builder: (context, snapshot) => Column(
              children: [
                Text(labels.receiptFundingReclassify),
                if (snapshot.hasError)
                  Text(labels.m3OperationFailed)
                else if (snapshot.data case final rows?)
                  DropdownButtonFormField<String>(
                    initialValue: state.expense,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: labels.receiptFundingPrior,
                    ),
                    items: [
                      for (final row in rows)
                        DropdownMenuItem(
                          value: row['id'] as String,
                          child: Text(
                            '${widget.app.management.clock.displayTime(row['effective_at'] as int, widget.options.zone)} · ${moneyLabel(context, row['amount'] as int, currency: currency)} · ${row['note']}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: enabled
                        ? (value) => state.expense = value
                        : null,
                  )
                else
                  const LinearProgressIndicator(),
              ],
            ),
          ),
        if (state.kind != null) ...[
          if (original == null)
            MoneyField(
              controller: state.amount,
              label: labels.financeManualAmount,
              currency: currency,
              enabled: enabled,
            )
          else
            Text(
              moneyLabel(
                context,
                original['amount'] as int,
                currency: currency,
              ),
            ),
          TextField(
            controller: state.reference,
            enabled: enabled,
            maxLength: 160,
            decoration: InputDecoration(
              labelText: labels.financeTaxSettlementReference,
            ),
          ),
        ],
        if (state.drawer)
          OutlinedButton(
            onPressed: !enabled
                ? null
                : () async {
                    final result = await Navigator.of(context).push<CashPieces>(
                      MaterialPageRoute(
                        builder: (_) => CashPiecesScreen(
                          currency: currency,
                          titleKey: 'm53CashJournalCounts',
                          initial: state.pieces,
                        ),
                      ),
                    );
                    if (mounted && result != null) {
                      setState(() => state.pieces = result);
                    }
                  },
            child: Text(
              state.pieces == null
                  ? labels.m53CashJournalCounts
                  : moneyLabel(
                      context,
                      state.pieces!.total.amountMinor,
                      currency: currency,
                    ),
            ),
          ),
        if (widget.allowsMultiple) ...[
          for (final fields in state.additional)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ReceiptFundingFields(
                key: ValueKey(fields.operation),
                app: widget.app,
                options: widget.options,
                controller: fields,
                enabled: enabled,
              ),
            ),
          if (state.kind != null)
            TextButton(
              onPressed: enabled
                  ? () => setState(
                      () => state.additional.add(
                        ReceiptFundingFieldsController(),
                      ),
                    )
                  : null,
              child: Text(labels.receiptFundingAdd),
            ),
        ],
      ],
    );
  }
}

class ReceiptFundingHistoryScreen extends StatefulWidget {
  const ReceiptFundingHistoryScreen({super.key, required this.receipt});
  final EntityId receipt;

  @override
  State<ReceiptFundingHistoryScreen> createState() =>
      _ReceiptFundingHistoryScreenState();
}

class _ReceiptFundingHistoryScreenState
    extends State<ReceiptFundingHistoryScreen> {
  late final app = context.read<AppServices>();
  late final options = receiptFundingOptions(app);
  final rows = <Map<String, Object?>>[];
  bool busy = false, more = true;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final page = await app.inventory.receiptFundingHistory(
        widget.receipt,
        after: rows.lastOrNull?['sequence'] as int?,
      );
      if (mounted) {
        setState(() {
          rows.addAll(page);
          more = page.length == 30;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(
    ManualFinanceOptions options, {
    Map<String, Object?>? reversal,
  }) async {
    final controller = ReceiptFundingFieldsController(original: reversal);
    final labels = AppLocalizations.of(context)!;
    try {
      final confirmed = await showManagedDialog<bool>(
        context: context,
        builder: (dialog) => ProtectedDialog(
          child: AlertDialog(
            title: Text(
              reversal == null
                  ? labels.receiptFundingTitle
                  : labels.financeName_receiptFundingReversal,
            ),
            scrollable: true,
            content: ReceiptFundingFields(
              app: app,
              options: options,
              controller: controller,
              enabled: true,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(labels.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(labels.m5Confirm),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      final input = controller.read();
      if (input == null ||
          !await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      await app.inventory.recordReceiptFunding(
        widget.receipt,
        input,
        app.management.claimFresh(financePurpose),
      );
      if (mounted) {
        setState(() {
          rows.clear();
          error = null;
        });
        await load();
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(labels.receiptFundingTitle)),
        body: FutureBuilder(
          future: options,
          builder: (context, snapshot) {
            final options = snapshot.data;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (busy) const LinearProgressIndicator(),
                if (!busy && rows.isEmpty) Text(labels.receiptFundingUnknown),
                if (error != null) Text(tr(context, safeError(error!))),
                if (options != null)
                  OutlinedButton(
                    onPressed: busy ? null : () => edit(options),
                    child: Text(labels.receiptFundingTitle),
                  ),
                for (final row in rows)
                  ListTile(
                    title: Text(row['reference'] as String),
                    subtitle: Text(
                      [
                        if (row['reverses'] != null)
                          labels.financeName_receiptFundingReversal,
                        if (row['account_name'] case final String name) name,
                        moneyLabel(
                          context,
                          row['amount'] as int,
                          currency: CurrencyPolicy.forCode(
                            row['currency_code'] as String,
                          ),
                        ),
                      ].join(' · '),
                    ),
                    trailing: row['active'] == 1 && options != null
                        ? IconButton(
                            onPressed: () => edit(options, reversal: row),
                            icon: const Icon(Icons.undo),
                            tooltip: labels.financeName_receiptFundingReversal,
                          )
                        : null,
                  ),
                if (!busy && more)
                  TextButton(
                    onPressed: load,
                    child: Text(labels.businessReportMore),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
