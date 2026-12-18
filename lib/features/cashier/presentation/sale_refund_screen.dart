import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../cash_drawer/domain/cash_drawer_models.dart';
import '../../payments/domain/payment_rules.dart';
import '../application/sale_refund_service.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../cash_drawer/presentation/cash_pieces_screen.dart';
import '../domain/sale_refund_models.dart';

class SaleRefundScreen extends StatefulWidget {
  const SaleRefundScreen({super.key, required this.refund});
  final PendingSaleRefund refund;
  @override
  State<SaleRefundScreen> createState() => _SaleRefundScreenState();
}

class _SaleRefundScreenState extends State<SaleRefundScreen> {
  final operation = const IdGenerator().next().value;
  late final int generation;
  bool modern = false;
  bool loading = false, hasMoreSources = false;
  String? method;
  List<PaymentInstrument> methods = const [];
  static const historicalMethod = 'historical';

  bool get canRefundToArchivedSource =>
      original?.archived == true &&
      original!.availableMinor >= amount.amountMinor;
  OriginalPayment? original;
  List<OriginalPayment> originals = const [];

  @override
  void initState() {
    super.initState();
    final database = context.read<AppServices>().database;
    modern = database.schemaVersion >= 71;
    generation = database.generation;
    loadOptions();
  }

  Future<void> loadOptions({bool more = false}) async {
    if (loading) return;
    final service = context.read<AppServices>().saleRefunds;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final modes = more ? methods : await service.methods();
      final sources = await service.originalMethods(
        widget.refund.id,
        after: more ? originals.last : null,
      );
      if (!mounted) return;
      setState(() {
        methods = modes;
        hasMoreSources =
            modern && sources.length > SaleRefundService.originalPageSize;
        final page = modern
            ? sources.take(SaleRefundService.originalPageSize)
            : sources.where(
                (entry) => entry.availableMinor >= amount.amountMinor,
              );
        originals = [if (more) ...originals, ...page];
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  CashDrawerContext? drawer;
  CashPieces? pieces;
  String? error;
  bool confirmed = false, busy = false;
  Money get amount => widget.refund.amount;
  CurrencyPolicy get currency => CurrencyPolicy.forCode(amount.currencyCode);
  bool get needsPieces =>
      method == SaleRefundMethod.cash.name && drawer?.policy.active == true;

  Future<void> select(String? value) async {
    if (busy || value == null) return;
    setState(() {
      method = value;
      if (!modern) original = null;
      pieces = null;
      drawer = null;
      error = null;
      confirmed = false;
      busy = value == SaleRefundMethod.cash.name;
    });
    if (!busy) return;
    try {
      final next = await context.read<AppServices>().cashDrawer.context();
      if (mounted) setState(() => drawer = next);
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editPieces() async {
    final value = await Navigator.push<CashPieces>(
      context,
      MaterialPageRoute(
        builder: (_) => CashPiecesScreen(
          currency: currency,
          titleKey: 'm53CashCashOut',
          expected: amount,
          initial: pieces,
        ),
      ),
    );
    if (value != null && mounted) {
      setState(() {
        pieces = value;
        confirmed = false;
      });
    }
  }

  Future<void> submit() async {
    final selected = method;
    if (!confirmed || busy || selected == null) return;
    final services = context.read<AppServices>();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (generation != services.database.generation) {
        throw const AppError('m513Changed');
      }
      final choice = methods.where((entry) => entry.id == selected).firstOrNull;
      final refundMethod = SaleRefundMethod.values
          .where((entry) => entry.name == selected)
          .firstOrNull;
      final result = await services.saleRefunds.settle(
        widget.refund.id,
        SaleRefundIntent(
          refundMethod ?? SaleRefundMethod.external,
          original: original,
          instrument: choice == null || refundMethod != null
              ? null
              : (id: choice.id, revision: choice.revision),
          historical: selected == historicalMethod,
          session: needsPieces ? drawer?.session?.id : null,
          outgoing: needsPieces ? pieces : null,
        ),
        operationKey: operation,
      );
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          confirmed = false;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionReady =
        drawer?.session != null && drawer!.session!.closed == false;
    final ready =
        method != null &&
        (method != SaleRefundMethod.cash.name ||
            drawer != null && (!needsPieces || sessionReady && pieces != null));
    return FormExitGuard(
      managementProtected: false,
      dirty: confirmed || pieces != null,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'm54RefundRecord'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                operationalMoneyLabel(
                  context,
                  amount.amountMinor,
                  currency: currency,
                ),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(tr(context, 'm54RefundHelp')),
              if (busy || loading) const LinearProgressIndicator(),
              if (error != null) Text(tr(context, error!)),
              if (modern && methods.isEmpty && !loading && error != null)
                TextButton(
                  onPressed: loadOptions,
                  child: Text(tr(context, 'tryAgain')),
                ),
              if (modern || method == SaleRefundMethod.external.name)
                if (originals.isNotEmpty) ...[
                  DropdownButtonFormField<OriginalPayment>(
                    key: const ValueKey('refund-original-source'),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr(
                        context,
                        modern
                            ? 'm513OriginalPaymentSource'
                            : 'm513RefundOriginal',
                      ),
                    ),
                    initialValue: original,
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(tr(context, 'm513NoOriginalSource')),
                      ),
                      for (final entry in originals)
                        DropdownMenuItem(
                          value: entry,
                          child: Text(
                            '${snapshotLabel(context, entry.methodId, entry.name)} · ${entry.paymentId.split('-').first}/${entry.ordinal + 1}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: busy || loading
                        ? null
                        : (value) => setState(() {
                            original = value;
                            if (method == historicalMethod) method = null;
                            confirmed = false;
                          }),
                  ),
                  if (hasMoreSources)
                    TextButton(
                      onPressed: busy || loading
                          ? null
                          : () => loadOptions(more: true),
                      child: Text(tr(context, 'm3LoadMore')),
                    ),
                ],
              DropdownButtonFormField<String>(
                key: ValueKey(('refund-method', method)),
                initialValue: method,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    modern ? 'm513ActualRefundMethod' : 'm54RefundMethod',
                  ),
                ),
                items: [
                  for (final option in SaleRefundMethod.values)
                    if (!modern ||
                        option == SaleRefundMethod.cash ||
                        option == SaleRefundMethod.external)
                      DropdownMenuItem(
                        value: option.name,
                        child: Text(
                          tr(context, switch (option) {
                            SaleRefundMethod.cash => 'm54RefundCash',
                            SaleRefundMethod.qris => 'm54RefundQris',
                            SaleRefundMethod.transfer => 'm54RefundTransfer',
                            SaleRefundMethod.external =>
                              'm53CashSourceExternal',
                          }),
                        ),
                      ),
                  for (final instrument in methods)
                    DropdownMenuItem(
                      value: instrument.id,
                      child: Text(
                        snapshotLabel(context, instrument.id, instrument.name),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (canRefundToArchivedSource && modern)
                    DropdownMenuItem(
                      value: historicalMethod,
                      child: Text(
                        "${tr(context, 'm513ArchivedOriginal')} · ${original!.name}",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy || loading ? null : select,
              ),
              if (needsPieces && !sessionReady)
                Text(tr(context, 'm53CashSessionRequired')),
              if (needsPieces && sessionReady)
                OutlinedButton(
                  onPressed: busy ? null : editPieces,
                  child: Text(tr(context, 'm53CashCashOut')),
                ),
              if (method == SaleRefundMethod.cash.name && error != null)
                TextButton(
                  onPressed: busy ? null : () => select(method),
                  child: Text(tr(context, 'tryAgain')),
                ),
              CheckboxListTile(
                value: confirmed,
                title: Text(tr(context, 'm54RefundConfirmed')),
                onChanged: busy || !ready
                    ? null
                    : (value) => setState(() => confirmed = value ?? false),
              ),
              FilledButton(
                onPressed: busy || !ready || !confirmed ? null : submit,
                child: Text(tr(context, 'm54RefundRecord')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String snapshotLabel(BuildContext context, String? id, String? name) =>
    switch (id) {
      'cash' => tr(context, 'm54RefundCash'),
      'qris' => tr(context, 'm54RefundQris'),
      'transfer' => tr(context, 'm54RefundTransfer'),
      _ => name ?? tr(context, 'm513Unknown'),
    };
