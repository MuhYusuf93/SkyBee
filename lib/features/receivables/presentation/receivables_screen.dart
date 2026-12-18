import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/contact_output_link.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../../core/money/money_field.dart';
import '../../../core/money/money.dart';
import '../../../l10n/localization.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../cashier/presentation/receipt_view.dart';
import '../../settings/presentation/language_button.dart';
import 'receivables_provider.dart';
import '../../cash_drawer/domain/cash_drawer_models.dart';
import '../../cash_drawer/presentation/cash_payment_screen.dart';
import '../application/receivables_service.dart';

class ReceivablesScreen extends StatelessWidget {
  const ReceivablesScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) =>
        ReceivablesProvider(context.read<AppServices>().receivables)..load(),
    child: const _DebtList(),
  );
}

class _DebtList extends StatefulWidget {
  const _DebtList();

  @override
  State<_DebtList> createState() => _DebtListState();
}

class _DebtListState extends State<_DebtList> {
  final search = TextEditingController();
  Timer? debounce;

  void submit(String query) {
    debounce?.cancel();
    context.read<ReceivablesProvider>().load(search: query);
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReceivablesProvider>();
    final theme = Theme.of(context);
    String amount(BigInt minor, [CurrencyPolicy? currency]) {
      final codec = moneyCodec(context, currency: currency);
      final text = codec.formatSignedMinor(minor);
      return codec.policy.code == 'IDR'
          ? 'Rp${text.replaceFirst(RegExp(r'^IDR[\s ]*'), '')}'
          : text;
    }

    final customers = state.customers;
    final balance = customers.fold(
      BigInt.zero,
      (sum, customer) => sum + BigInt.from(customer.balance.amountMinor),
    );
    final currency = customers.isEmpty
        ? null
        : CurrencyPolicy.forCode(customers.first.balance.currencyCode);
    final messages = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'debts')),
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
                      ListenableBuilder(
                        listenable: search,
                        builder: (context, _) => ManagedTextField(
                          controller: search,
                          textInputAction: TextInputAction.search,
                          onChanged: (query) {
                            debounce?.cancel();
                            debounce = Timer(
                              const Duration(milliseconds: 260),
                              () => submit(query),
                            );
                          },
                          onSubmitted: submit,
                          decoration: InputDecoration(
                            labelText: tr(context, 'm56SearchDebt'),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: tr(context, 'selectionClear'),
                                    onPressed: () {
                                      search.clear();
                                      submit('');
                                    },
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        color: theme.colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(context, 'm56ActiveDebt'),
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                amount(balance, currency),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(messages.m56CustomerCount(customers.length)),
                            ],
                          ),
                        ),
                      ),
                      if (state.busy) const LinearProgressIndicator(),
                      if (state.error case final error?) ...[
                        Text(tr(context, error)),
                        OutlinedButton(
                          onPressed: state.busy ? null : () => state.load(),
                          child: Text(tr(context, 'tryAgain')),
                        ),
                      ] else if (!state.busy && customers.isEmpty)
                        Text(tr(context, 'm3NoDebt')),
                    ],
                  ),
                  SliverList.builder(
                    itemCount: customers.length,
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      final text = amount(
                        BigInt.from(customer.balance.amountMinor),
                        CurrencyPolicy.forCode(customer.balance.currencyCode),
                      );
                      final words = customer.name
                          .trim()
                          .split(RegExp(r'\s+'))
                          .where((word) => word.isNotEmpty);
                      final initials = words
                          .take(2)
                          .map((word) => word.characters.first)
                          .join()
                          .toUpperCase();
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(initials),
                          ),
                          title: Text(
                            customer.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(customer.phone ?? tr(context, 'm3NoPhone')),
                              Text(messages.m56VisitCount(customer.visits)),
                              if (customer.needsReview)
                                Text(tr(context, 'm53MemberRepairRequired')),
                              if (customer.archived)
                                Text(tr(context, 'm53ArchivedMembers')),
                              if (MediaQuery.sizeOf(context).width < 345 ||
                                  MediaQuery.textScalerOf(context).scale(16) >
                                      24)
                                _DebtAmount(text),
                            ],
                          ),
                          trailing:
                              MediaQuery.sizeOf(context).width >= 345 &&
                                  MediaQuery.textScalerOf(context).scale(16) <=
                                      24
                              ? _DebtAmount(text)
                              : null,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: state,
                                  child: _DebtDetail(customer),
                                ),
                              ),
                            );
                            if (context.mounted) await state.load();
                          },
                        ),
                      );
                    },
                  ),
                  if (state.cursor != null)
                    SliverToBoxAdapter(
                      child: OutlinedButton(
                        onPressed: state.busy
                            ? null
                            : () => state.load(more: true),
                        child: Text(tr(context, 'm3LoadMore')),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DebtAmount extends StatelessWidget {
  const _DebtAmount(this.amount);
  final String amount;

  @override
  Widget build(BuildContext context) => Text(
    amount,
    style: const TextStyle(
      fontWeight: FontWeight.bold,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
  );
}

class _DebtDetail extends StatefulWidget {
  const _DebtDetail(this.customer);
  final CustomerRecord customer;
  @override
  State<_DebtDetail> createState() => _DebtDetailState();
}

class _DebtDetailState extends State<_DebtDetail> {
  final amount = MoneyEditingController();
  ReceivableHistory? history;
  List<ReceivableEvent> transactions = const [];
  ReceivableHistoryCursor? cursor;
  PaymentPlan? plan;
  CashPaymentIntent? cash;
  String? error;
  int? balance;
  bool busy = false;
  bool processing = false;
  String zone = 'Asia/Jakarta';
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      processing = true;
    });
    try {
      final services = context.read<AppServices>();
      final page = await services.receivables.history(
        widget.customer.id,
        after: more ? cursor : null,
      );
      if (mounted) {
        setState(() {
          history = page;
          transactions = [if (more) ...transactions, ...page.events.items];
          cursor = page.events.nextCursor;
          balance = page.outstanding.amountMinor;
          zone = page.zone;
          error = null;
        });
      }
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          processing = false;
        });
      }
    }
  }

  Future<void> _showSale(ReceivableEvent event) async {
    final services = context.read<AppServices>();
    try {
      final receipt = await services.checkout.receipt(event.saleId!);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(tr(context, 'm3ReceiptNumber'))),
            body: SafeArea(
              child: ReceiptView(
                receipt: receipt,
                time: services.management.clock.displayTime(
                  receipt.createdAt,
                  zone,
                ),
              ),
            ),
          ),
        ),
      );
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    }
  }

  Future<void> pay() async {
    if (busy) return;
    final state = context.read<ReceivablesProvider>();
    setState(() {
      busy = true;
      processing = true;
    });
    try {
      // Keep the same preview/key after an uncertain failure; changing amount
      // explicitly starts a new plan. Idempotency is enforced by the service.
      final requested = amount.parseMoney(finish: true);
      if (plan != null &&
          (plan!.amount.amountMinor != requested.amountMinor ||
              plan!.amount.currencyCode != requested.currencyCode ||
              plan!.amount.scale != requested.scale)) {
        plan = null;
        cash = null;
      }
      plan ??= await state.preview(widget.customer.id, requested);
      if (!mounted) return;
      final savedPlan = plan!;
      // The preview is ready: wait for human confirmation without pretending
      // SQL is still running. Keep the submit guard to block a second attempt.
      setState(() => processing = false);
      // Retain the reviewed declaration with the idempotency key after an
      // uncertain write. Changing the requested amount starts a new plan.
      if (cash == null &&
          context.read<AppServices>().database.schemaVersion >= 24) {
        cash = await Navigator.of(context).push<CashPaymentIntent>(
          MaterialPageRoute(
            builder: (_) => CashPaymentScreen(
              amount: savedPlan.amount,
              chooseInstrument: true,
            ),
          ),
        );
        if (cash == null || !mounted) return;
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          // Include the heading and allocation list in the dialog's scroll
          // area: keyboard insets and large text can leave little vertical room.
          scrollable: true,
          title: Text(tr(context, 'm3PaymentPreview')),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(context, 'm3OldestFirst')),
                Text(moneyLabel(context, savedPlan.amount.amountMinor)),
                SizedBox(
                  // A finite viewport also supplies intrinsic height to the
                  // scrollable dialog without building every allocation.
                  height: 240,
                  child: ListView.builder(
                    itemCount: savedPlan.allocations.length,
                    itemBuilder: (context, index) {
                      final allocation = savedPlan.allocations[index];
                      return ListTile(
                        title: Text(
                          context
                              .read<AppServices>()
                              .management
                              .clock
                              .displayTime(allocation.createdAt, zone),
                        ),
                        subtitle: Text(
                          '${allocation.saleTransactionId.value.substring(0, 8).toUpperCase()} · ${moneyLabel(context, allocation.amountMinor)}',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'm3ConfirmPayment')),
            ),
          ],
        ),
      );
      if (confirm == true && mounted) setState(() => processing = true);
      if (confirm == true &&
          await state.pay(savedPlan, cash: cash) &&
          mounted) {
        plan = null;
        cash = null;
        amount.clear();
        setState(() => error = null);
      } else if (mounted && confirm == true) {
        if (state.error == 'm3PaymentPlanChanged') plan = null;
        if (state.error == 'm513Changed') cash = null;
        setState(() => error = state.error);
      }
    } on AppError catch (e) {
      if (mounted) setState(() => error = e.message);
    } on Object {
      if (mounted) setState(() => error = 'm3InvalidPayment');
    } finally {
      if (mounted) {
        final paymentError = error;
        setState(() {
          busy = false;
          processing = false;
        });
        await load();
        if (mounted && paymentError != null) {
          setState(() => error = paymentError);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: amount,
    builder: (context, _) => FormExitGuard(
      managementProtected: false,
      dirty: amount.text.isNotEmpty || cash != null,
      dirtyCheck: () => amount.text.isNotEmpty || cash != null,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.customer.name),
          actions: const [LanguageButton()],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.customer.phone != null)
                ContactOutputLink.phone(widget.customer.phone!),
              Text(
                '${tr(context, 'm3RemainingDebt')}: ${moneyLabel(context, balance ?? widget.customer.balance.amountMinor)}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (history case final ledger?)
                for (final (key, value) in [
                  ('m571TotalCredit', ledger.credit),
                  ('m571TotalRepayments', ledger.repayments),
                  if (ledger.returns != 0)
                    ('m571CreditReturns', ledger.returns),
                  if (ledger.saleReversals != 0)
                    ('m571CreditVoids', ledger.saleReversals),
                  if (ledger.paymentCorrections != 0)
                    ('m571CreditCorrections', ledger.paymentCorrections),
                ])
                  Text('${tr(context, key)}: ${moneyLabel(context, value)}'),
              if (processing) const LinearProgressIndicator(),
              MoneyField(
                controller: amount,
                label: tr(context, 'm3RepaymentAmount'),
                enabled: !busy,
              ),
              OutlinedButton(
                key: const ValueKey('repayment-all'),
                onPressed: busy || (balance ?? 0) <= 0
                    ? null
                    : () async {
                        final current = await context
                            .read<AppServices>()
                            .receivables
                            .balance(widget.customer.id);
                        if (!context.mounted) return;
                        setState(() {
                          balance = current.amountMinor;
                          plan = null;
                          cash = null;
                        });
                        amount.text = moneyCodec(
                          context,
                        ).format(current, label: false);
                      },
                child: Text(tr(context, 'm52PayAll')),
              ),
              FilledButton(
                key: const ValueKey('repayment-submit'),
                onPressed: busy || balance == 0 ? null : pay,
                child: Text(tr(context, 'm571PayCredit')),
              ),
              if (plan != null && cash != null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final next = await Navigator.of(context)
                              .push<CashPaymentIntent>(
                                MaterialPageRoute(
                                  builder: (_) => CashPaymentScreen(
                                    chooseInstrument: true,
                                    amount: plan!.amount,
                                    initial: cash,
                                  ),
                                ),
                              );
                          if (mounted && next != null) {
                            setState(() => cash = next);
                          }
                        },
                  child: Text(tr(context, 'm53CashPaymentDeclaration')),
                ),
              if (error != null)
                Text(
                  tr(context, error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              for (final event in transactions)
                ListTile(
                  title: Text(
                    '${tr(context, switch (event.kind) {
                      ReceivableEventKind.credit => 'm571CreditEvent',
                      ReceivableEventKind.repayment => 'm571PayCredit',
                      ReceivableEventKind.repaymentReversal => 'm571CreditCorrections',
                      ReceivableEventKind.saleReturn => 'm571CreditReturns',
                      ReceivableEventKind.saleReversal => 'm571CreditVoids',
                    })} · ${moneyLabel(context, event.delta.abs())}',
                  ),
                  subtitle: Text(
                    '${context.read<AppServices>().management.clock.displayTime(event.at, zone)}\n${tr(context, 'm3RemainingDebt')}: ${moneyLabel(context, event.balance)}',
                  ),
                  onTap: event.saleId == null ? null : () => _showSale(event),
                ),
              if (cursor != null)
                OutlinedButton(
                  onPressed: busy ? null : () => load(more: true),
                  child: Text(tr(context, 'm3LoadMore')),
                ),
              OutlinedButton(
                onPressed: busy ? null : load,
                child: Text(tr(context, 'tryAgain')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
