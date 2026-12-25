import '../../management/domain/management_role.dart';
import '../../../core/money/money_field.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/paged_controller.dart';
import '../../management/presentation/management_gate.dart';
import '../domain/change_record.dart';
import 'receipt_funding_fields.dart';
import 'stock_cause_review_screen.dart';
import '../../../data/database/business_integrity_schema.dart';

class InventoryHistoryScreen extends StatelessWidget {
  const InventoryHistoryScreen({super.key, required this.productId});
  final EntityId productId;
  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: ChangeNotifierProvider(
      create: (_) => PagedController<ChangeRecord, ChangeCursor, ChangeKind>(
        filter: ChangeKind.stock,
        load: (kind, after) => context.read<AppServices>().inventory.history(
          productId,
          kind,
          after,
        ),
      )..loadMore(),
      child: Consumer<PagedController<ChangeRecord, ChangeCursor, ChangeKind>>(
        builder: (context, state, _) => Scaffold(
          appBar: AppBar(
            actions: const [LanguageButton()],
            title: Text(tr(context, 'productHistory')),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Wrap(
                  children: [
                    for (final kind in ChangeKind.values)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: ChoiceChip(
                          label: Text(
                            tr(context, switch (kind) {
                              ChangeKind.stock => 'stock',
                              ChangeKind.price => 'price',
                              ChangeKind.valuation => 'm53ValuationHistory',
                              ChangeKind.tracking => 'm53TrackingHistory',
                            }),
                          ),
                          selected: state.filter == kind,
                          onSelected: (_) => state.reset(kind),
                        ),
                      ),
                  ],
                ),
                if (state.isLoading)
                  LinearProgressIndicator(
                    semanticsLabel: tr(context, 'loading'),
                  ),
                if (state.error != null) Text(message(context, state.error!)),
                Expanded(
                  child: ListView.builder(
                    itemCount: state.items.length + (state.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == state.items.length) {
                        return TextButton(
                          onPressed: state.isLoading ? null : state.loadMore,
                          child: Text(tr(context, 'loadMore')),
                        );
                      }
                      final record = state.items[index],
                          row = state.items[index].row;
                      final wholesale = row['price_kind'] == 'wholesale';
                      String priceValue(Object? value) => value == null
                          ? tr(context, 'm31Unavailable')
                          : operationalMoneyLabel(
                              context,
                              value as int,
                              currency: CurrencyPolicy.forCode(
                                row['currency_code'] as String,
                              ),
                            );
                      final detail = state.filter == ChangeKind.tracking
                          ? '${tr(context, row['after_tracked'] == 1 ? 'm52Tracked' : 'm52Untracked')}\n${tr(context, 'currentPhysicalQuantity')}: ${row['before_tracked'] == 0 ? tr(context, 'm52Untracked') : row['before_quantity']} → ${row['after_tracked'] == 0 ? tr(context, 'm52Untracked') : row['reconciled_quantity']}'
                          : state.filter == ChangeKind.valuation
                          ? '${tr(context, 'm53PoolTotalCost')}: ${operationalMoneyCostLabel(context, row['total_micros'] as int, currency: CurrencyPolicy.forCode(row['currency_code'] as String))}\n${tr(context, 'currentPhysicalQuantity')}: ${row['confirmed_quantity']}'
                          : state.filter == ChangeKind.price
                          ? '${tr(context, wholesale ? 'm31Wholesale' : 'm31Retail')}: ${priceValue(wholesale ? row['before_price_minor'] : row['before_rupiah'])} \u2192 ${priceValue(wholesale ? row['after_price_minor'] : row['after_rupiah'])}'
                          : AppLocalizations.of(context)!.stockChange(
                              row['quantity_delta'] as int,
                              row['cost_complete'] == 0
                                  ? tr(context, 'm53CostIncomplete')
                                  : '${(row['value_delta_micros'] as int) < 0 ? '-' : ''}${operationalMoneyCostLabel(context, (row['value_delta_micros'] as int).abs(), currency: CurrencyPolicy.forCode(row['currency_code'] as String))}',
                            );
                      final receipt =
                          row['receipt_input'] as Map<String, Object?>?;
                      String receiptInfo = '';
                      if (receipt != null) {
                        if (receipt['input_unit'] == null) {
                          receiptInfo = '\n${tr(context, 'm31LegacyInput')}';
                        } else {
                          final unit = receipt['input_unit'] == 'pack'
                              ? receipt['pack_label_snapshot']
                              : receipt['base_unit_snapshot'];
                          final currency = CurrencyPolicy.forCode(
                            receipt['currency_code'] as String,
                          );
                          receiptInfo =
                              '\n${tr(context, 'm31ReceiptInput')}: ${receipt['input_quantity']} $unit'
                              '${receipt['input_unit'] == 'pack' ? ' \u00d7 ${receipt['pack_size_snapshot']} ${receipt['base_unit_snapshot']} = ${receipt['quantity']} ${receipt['base_unit_snapshot']}' : ''}'
                              '\n${tr(context, 'm31InputPrice')}: ${operationalMoneyCostLabel(context, receipt['cost_complete'] == 0 ? null : receipt['input_unit_cost_micros'] as int, currency: currency)} / $unit'
                              '\n${tr(context, 'm31ReceiptValue')}: ${operationalMoneyCostLabel(context, receipt['cost_complete'] == 0 ? null : receipt['total_cost_micros'] as int, currency: currency)}';
                        }
                      }
                      final app = context.read<AppServices>();
                      final receiptId = row['stock_receipt_id'] as String?;
                      final operationId =
                          row['inventory_operation_id'] as String?;
                      final canReviewStock =
                          operationId != null &&
                          row['can_review_cause'] == 1 &&
                          app.management.role == ManagementRole.owner &&
                          app.database.schemaVersion >=
                              businessIntegrityVersion;
                      final canReview =
                          receiptId != null &&
                          row['kind'] == 'receipt' &&
                          app.management.role == ManagementRole.owner &&
                          app.database.schemaVersion >=
                              businessIntegrityVersion;
                      return ListTile(
                        title: Text(
                          row['reason_key'] == null
                              ? row['reason'] as String
                              : tr(context, row['reason_key'] as String),
                        ),
                        subtitle: Text(
                          '${record.localTime}\n$detail$receiptInfo',
                        ),
                        isThreeLine: true,
                        trailing: canReviewStock
                            ? IconButton(
                                icon: const Icon(Icons.rule_outlined),
                                tooltip: AppLocalizations.of(
                                  context,
                                )!.stockCauseReviewTitle,
                                onPressed: () =>
                                    Navigator.of(context).push<void>(
                                      MaterialPageRoute(
                                        builder: (_) => StockCauseReviewScreen(
                                          operation: EntityId(operationId),
                                        ),
                                      ),
                                    ),
                              )
                            : !canReview
                            ? null
                            : IconButton(
                                icon: const Icon(
                                  Icons.account_balance_wallet_outlined,
                                ),
                                tooltip: AppLocalizations.of(
                                  context,
                                )!.receiptFundingTitle,
                                onPressed: () =>
                                    Navigator.of(context).push<void>(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ReceiptFundingHistoryScreen(
                                              receipt: EntityId(receiptId),
                                            ),
                                      ),
                                    ),
                              ),
                      );
                    },
                  ),
                ),
                if (state.items.isEmpty && !state.isLoading)
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(tr(context, 'noHistoryYet')),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
