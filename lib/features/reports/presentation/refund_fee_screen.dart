import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../cashier/application/sale_refund_service.dart';
import '../../cashier/domain/sale_refund_models.dart';
import '../../cashier/presentation/sale_refund_screen.dart' show snapshotLabel;
import '../../management/presentation/fresh_authentication.dart';
import '../../management/presentation/management_gate.dart';
import '../../sale_history/presentation/sale_detail_screen.dart';

/// Owner view of a posted payout and its independently audited provider fee.
class RefundFeeScreen extends StatelessWidget {
  const RefundFeeScreen({
    super.key,
    required this.refundId,
    required this.saleId,
  });

  final EntityId refundId, saleId;

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: _RefundFeeForm(refundId: refundId, saleId: saleId),
  );
}

class _RefundFeeForm extends StatefulWidget {
  const _RefundFeeForm({required this.refundId, required this.saleId});

  final EntityId refundId, saleId;

  @override
  State<_RefundFeeForm> createState() => _RefundFeeFormState();
}

class _RefundFeeFormState extends State<_RefundFeeForm> {
  final amount = MoneyEditingController();
  final reason = TextEditingController();
  RefundFeeDetail? detail;
  late int generation;
  bool busy = true, editing = false, known = false;
  String? error;
  ({int? amount, String note, String key})? pending;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amount.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final services = context.read<AppServices>();
    final current = services.database.generation;
    try {
      final result = await services.saleRefunds.feeDetail(widget.refundId);
      if (mounted) {
        setState(() {
          detail = result;
          generation = current;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save(CurrencyPolicy currency) async {
    final current = detail;
    if (busy || current == null) return;
    final Money? confirmed;
    final note = reason.text.trim();
    try {
      if (note.isEmpty) throw const AppError('m513RefundFeeInvalid');
      confirmed = known
          ? moneyCodec(context, currency: currency).parse(amount.text)
          : null;
    } catch (_) {
      setState(() => error = 'm513RefundFeeInvalid');
      return;
    }
    var attempt = pending;
    if (attempt == null ||
        attempt.amount != confirmed?.amountMinor ||
        attempt.note != note) {
      attempt = (
        amount: confirmed?.amountMinor,
        note: note,
        key: const IdGenerator().next().value,
      );
      pending = attempt;
    }
    setState(() {
      busy = true;
      error = null;
    });
    final services = context.read<AppServices>();
    try {
      final accepted = await freshAuthentication(
        context,
        SaleRefundService.feePurpose,
        pinOnly: true,
        waitForExit: true,
      );
      if (!mounted || !accepted) return;
      final proof = services.management.claimFresh(
        SaleRefundService.feePurpose,
      );
      final result = await services.saleRefunds.recordFee(
        widget.refundId,
        confirmed,
        expectedRevision: current.revision,
        expectedGeneration: generation,
        operationKey: attempt.key,
        reason: note,
        proof: proof,
      );
      if (!mounted) return;
      setState(() {
        detail = result;
        pending = null;
        editing = false;
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = detail;
    final receipt = current?.receipt;
    final currency = receipt == null
        ? null
        : CurrencyPolicy.forCode(receipt.amount.currencyCode);
    final codec = currency == null
        ? null
        : moneyCodec(context, currency: currency);
    final actual = receipt?.instrument;
    final original = receipt?.original;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm513RefundFee'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (receipt != null &&
              codec != null &&
              current != null &&
              currency != null) ...[
            ListTile(
              title: Text(tr(context, 'm54RefundSettled')),
              subtitle: Text(codec.format(receipt.amount)),
              trailing: IconButton(
                tooltip: tr(context, 'm4SaleEvent'),
                icon: const Icon(Icons.receipt_long),
                onPressed: busy
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => SaleDetailScreen(id: widget.saleId),
                        ),
                      ),
              ),
            ),
            ListTile(
              title: Text(tr(context, 'm513ActualRefundMethod')),
              subtitle: Text(
                actual == null
                    ? tr(context, 'm513Unknown')
                    : snapshotLabel(context, actual.id, actual.name),
              ),
            ),
            ListTile(
              title: Text(tr(context, 'm513OriginalPaymentSource')),
              subtitle: Text(
                original == null
                    ? tr(context, 'm513NoOriginalSource')
                    : snapshotLabel(context, original.methodId, original.name),
              ),
            ),
            ListTile(
              title: Text(tr(context, 'm513RefundFee')),
              subtitle: Text(
                current.amount == null
                    ? tr(context, 'm513Unknown')
                    : codec.format(current.amount!),
              ),
            ),
            if (current.reason != null)
              ListTile(
                title: Text(tr(context, 'm513RefundFeeReason')),
                subtitle: Text(current.reason!),
              ),
            if (editing) ...[
              Text(tr(context, 'm513RefundFeeHelp')),
              SwitchListTile(
                title: Text(tr(context, 'm513RefundFeeKnown')),
                value: known,
                onChanged: busy
                    ? null
                    : (value) => setState(() => known = value),
              ),
              if (known)
                MoneyField(
                  controller: amount,
                  label: tr(context, 'm513RefundFee'),
                  enabled: !busy,
                  currency: currency,
                ),
              TextField(
                controller: reason,
                enabled: !busy,
                maxLength: 500,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: tr(context, 'm513RefundFeeReason'),
                ),
              ),
              FilledButton(
                onPressed: busy ? null : () => save(currency),
                child: Text(tr(context, 'save')),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        editing = false;
                        pending = null;
                        error = null;
                      }),
                child: Text(tr(context, 'cancel')),
              ),
            ] else
              FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        amount.text = current.amount == null
                            ? ''
                            : codec.format(current.amount!, label: false);
                        reason.clear();
                        setState(() {
                          known = current.amount != null;
                          editing = true;
                        });
                      },
                child: Text(tr(context, 'm513RecordRefundFee')),
              ),
          ],
          if (error != null) Text(tr(context, error!)),
          if (error != null &&
              !busy &&
              (receipt == null || error == 'm513Changed'))
            TextButton(
              onPressed: () {
                setState(() {
                  busy = true;
                  editing = false;
                  pending = null;
                });
                load();
              },
              child: Text(tr(context, 'tryAgain')),
            ),
        ],
      ),
    );
  }
}
