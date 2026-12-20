import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../sale_history/presentation/sale_detail_screen.dart';
import '../../tax/domain/tax_summary.dart';
import '../domain/sale_return_models.dart';

/// Reports reopen the committed return even after the original rule expires.
class SaleReturnDetailScreen extends StatefulWidget {
  const SaleReturnDetailScreen({super.key, required this.id});
  final EntityId id;
  @override
  State<SaleReturnDetailScreen> createState() => _SaleReturnDetailState();
}

class _SaleReturnDetailState extends State<SaleReturnDetailScreen> {
  late final app = context.read<AppServices>();
  late Future<SaleReturnDetail> request = app.saleReturns.detail(widget.id);

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'taxHistoricalReturn'))),
      body: SafeArea(
        child: FutureBuilder(
          future: request,
          builder: (context, state) {
            if (state.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(
                    () => request = app.saleReturns.detail(widget.id),
                  ),
                  child: Text(tr(context, 'tryAgain')),
                ),
              );
            }
            final detail = state.data;
            if (detail == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = detail.receipt;
            final currency = CurrencyPolicy.forCode(r.net.currencyCode);
            String money(int value) =>
                moneyLabel(context, value, currency: currency);
            String fact(String key, int value) =>
                '${tr(context, key)}  ${money(value)}';
            final clock = app.management.clock;
            final id = Localizations.localeOf(context).languageCode == 'id';
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${clock.displayTime(r.createdAt, detail.zone)} · ${r.id.value.substring(0, 8)}',
                ),
                Text(r.reason),
                TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SaleDetailScreen(id: r.saleId),
                    ),
                  ),
                  child: Text(
                    '${tr(context, "taxOriginalSale")} ${detail.saleReference}\n${clock.displayTime(detail.soldAt, detail.zone)}',
                  ),
                ),
                Text(fact('m54ReturnAmount', r.net.amountMinor)),
                Text(
                  fact('m54ReturnDebtReduction', r.debtReduction.amountMinor),
                ),
                Text(fact('taxReturnPaid', detail.refunded)),
                Text(
                  fact(
                    'taxReturnRemaining',
                    r.refundDue.amountMinor - detail.refunded,
                  ),
                ),
                const Divider(),
                for (final line in detail.lines)
                  Text(
                    '${line["quantity"]} × ${line["name"]} · ${money(line["net_minor"] as int)}',
                  ),
                if (r.taxes.isNotEmpty) ...[
                  const Divider(),
                  Text(tr(context, 'taxCorrection')),
                  for (final row in r.taxes)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        (row['name'] as String?) ?? tr(context, 'm513Admin'),
                      ),
                      subtitle: Text(
                        taxLines([row], id, (n) => money(-n)).join('\n'),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}
