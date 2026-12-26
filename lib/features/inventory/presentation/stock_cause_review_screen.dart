import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../finance/application/finance_service.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../../management/presentation/management_gate.dart';
import '../application/inventory_service.dart';
import '../domain/stocktake_draft.dart';

part 'stock_cause_evidence_screen.dart';

class StockCauseReviewScreen extends StatefulWidget {
  const StockCauseReviewScreen({super.key, required this.operation});

  final EntityId operation;

  @override
  State<StockCauseReviewScreen> createState() => _StockCauseReviewScreenState();
}

class _StockCauseReviewScreenState extends State<StockCauseReviewScreen> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  late final _app = context.read<AppServices>();
  late var _source = _loadSource();
  String? _selection;
  bool _saving = false;
  Object? _error;

  Future<Map<String, Object?>?> _loadSource() async =>
      _app.inventory.stockCauseReviewSource(widget.operation);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save(int revision) async {
    if (!_form.currentState!.validate()) return;
    final reason = _reason.text;
    final cause = StocktakeCause.values
        .where((c) => c.name == _selection)
        .firstOrNull;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      await _app.inventory.reviewStockCause(
        operation: widget.operation,
        request: const IdGenerator().next(),
        expectedRevision: revision,
        cause: cause,
        reason: reason,
        proof: _app.management.claimFresh(financePurpose),
      );
      if (!mounted) return;
      _reason.clear();
      setState(() {
        _selection = null;
        _source = _loadSource();
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _source = _loadSource();
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _label(String key) => tr(context, 'stocktakeCause_$key');

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return ManagementGate(
      capability: ManagementCapability.owner,
      child: Scaffold(
        appBar: AppBar(title: Text(labels.stockCauseReviewTitle)),
        body: SafeArea(
          child: Builder(
            builder: (context) => FutureBuilder(
              future: _source,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final source = snapshot.data;
                if (source == null) {
                  return Center(
                    child: Text(
                      message(
                        context,
                        '${snapshot.error ?? 'stockCauseReviewInvalid'}',
                      ),
                    ),
                  );
                }
                final delta = source['delta'] as int;
                final revision = source['revision'] as int;
                final original =
                    (source['original_causes'] as String?)?.split(',') ?? [];
                final recent = source['cause'] as String?;
                final currency = CurrencyPolicy.forCode(
                  source['currency_code'] as String,
                );
                final value = operationalMoneyCostLabel(
                  context,
                  source['value_micros'] as int?,
                  currency: currency,
                );
                return Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(labels.stockChange(delta, value)),
                      if (original.isNotEmpty)
                        Text(original.map(_label).join(', ')),
                      if (recent != null)
                        Text('${_label(recent)} · ${source['reason']}'),
                      if (_app.inventory.stockEvidenceSupported)
                        OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => _StockCauseEvidenceScreen(
                                      widget.operation,
                                      revision,
                                      delta,
                                    ),
                                  ),
                                ),
                          child: Text(labels.stockEvidenceTitle),
                        ),
                      const SizedBox(height: 12),
                      Text(labels.stockCauseReviewHelp),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _selection,
                        decoration: InputDecoration(
                          labelText: labels.stocktakeCauseTitle,
                        ),
                        items: [
                          for (final key in [
                            'unclassified',
                            for (final cause in StocktakeCause.values)
                              if ((cause == StocktakeCause.found) ==
                                  (delta > 0))
                                cause.name,
                          ])
                            DropdownMenuItem(
                              value: key,
                              child: Text(_label(key)),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _selection = value),
                        validator: (value) => value == null
                            ? labels.stockCauseReviewInvalid
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _reason,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: labels.stockCauseReviewReason,
                        ),
                        maxLength: 300,
                        validator: (value) => value?.trim().isNotEmpty == true
                            ? null
                            : labels.stockCauseReviewInvalid,
                      ),
                      if (_error != null) Text(message(context, '$_error')),
                      FilledButton(
                        onPressed: _saving ? null : () => _save(revision),
                        child: Text(tr(context, 'save')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
