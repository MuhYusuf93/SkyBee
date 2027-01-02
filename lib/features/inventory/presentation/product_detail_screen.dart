import '../../product_photos/presentation/product_photo_view.dart';
import '../../tax/presentation/tax_settings_screen.dart';
import '../../pricing/presentation/pricing_controls.dart';
import '../../management/domain/management_role.dart';
import 'whole_quantity_formatter.dart';
import 'stocktake_screen.dart';
import 'package:kasir_app/l10n/localized_notice.dart';
import '../../../core/money/money_field.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import 'package:flutter/material.dart';
import 'product_attributes_view.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../domain/inventory_models.dart';
import '../domain/stock_rules.dart';
import '../domain/stock_input.dart';
import '../domain/stocktake_draft.dart';
import '../../../data/database/business_integrity_schema.dart';
import 'stock_input_fields.dart';
import 'confirm_free_cost.dart';
import 'product_detail_provider.dart';
import 'product_form.dart';
import 'valuation_reconciliation_screen.dart';
import 'stock_tracking_screen.dart';
import 'inventory_history_screen.dart';
import 'purchase_history_screen.dart';
import 'receipt_line_editor.dart';
import '../../labels/presentation/product_label_screen.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.id});
  final EntityId id;
  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: ChangeNotifierProvider(
      create: (_) =>
          ProductDetailProvider(context.read<AppServices>().inventory, id)
            ..load(),
      child: const _DetailBody(),
    ),
  );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody();
  Future<void> _tracking(
    BuildContext parent,
    ProductDetailProvider state,
  ) async {
    await Navigator.push<bool>(
      parent,
      MaterialPageRoute<bool>(
        builder: (_) => StockTrackingScreen(product: state.product!),
      ),
    );
    await state.load();
  }

  Future<void> _operation(
    BuildContext parent,
    ProductDetailProvider state,
    String kind, {
    StockBatch? batch,
  }) async {
    if (kind == 'receive') {
      final services = parent.read<AppServices>();
      await Navigator.of(parent).push<bool>(
        MaterialPageRoute(
          builder: (_) => ReceiptLineEditor(
            product: state.product!,
            allowAdditionalParts: true,
            onSaveFunded: (line, funding, proof) =>
                services.inventory.receiveInput(
                  line.productId,
                  line.stock,
                  line.cost,
                  expectedRevision: line.expectedRevision,
                  expectedStockRevision: line.expectedStockRevision,
                  operationKey: line.operationKey,
                  confirmedFree: line.confirmedFree,
                  supplierId: line.supplierId,
                  expiry: line.expiry,
                  funding: funding,
                  fundingProof: proof,
                ),
            onSave: (line) async {
              if (line.additionalParts.isNotEmpty) {
                await services.inventory.receiveParts(
                  line.productId,
                  [
                    StockAcquisitionPart(
                      line.stock,
                      line.cost,
                      confirmedFree: line.confirmedFree,
                      expiry: line.expiry,
                    ),
                    ...line.additionalParts,
                  ],
                  expectedRevision: line.expectedRevision,
                  expectedStockRevision: line.expectedStockRevision,
                  operationKey: line.operationKey,
                  supplierId: line.supplierId,
                );
                return;
              }
              await services.inventory.receiveInput(
                line.productId,
                line.stock,
                line.cost,
                expectedRevision: line.expectedRevision,
                expectedStockRevision: line.expectedStockRevision,
                operationKey: line.operationKey,
                confirmedFree: line.confirmedFree,
                supplierId: line.supplierId,
                expiry: line.expiry,
              );
            },
          ),
        ),
      );
      if (parent.mounted) await state.load();
      return;
    }
    final policy = await parent.read<AppServices>().settings.featurePolicy();
    if (!parent.mounted) return;
    final stockInput = StockInputController(
      packSize: state.product!.packSize,
      packLabel: state.product!.packLabel,
      count: kind == 'count' ? state.product!.quantity.toString() : '',
    );
    final quantity = TextEditingController(
          text: kind == 'count' ? state.product!.quantity.toString() : '',
        ),
        cost = MoneyEditingController(),
        reason = TextEditingController();
    String? error;
    bool busy = false;
    StocktakeCause? cause;
    final canClassify =
        parent.read<AppServices>().database.schemaVersion >=
        businessIntegrityVersion;
    int change() {
      if (kind != 'count') return -(int.tryParse(quantity.text) ?? 0);
      try {
        return stockInput.parse().quantityBase - state.product!.quantity;
      } catch (_) {
        return 0;
      }
    }

    final key = const IdGenerator().next().value;
    await showManagedDialog<void>(
      context: parent,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => ProtectedDialog(
          capability: ManagementCapability.inventory,
          child: AlertDialog(
            title: Text(switch (kind) {
              'count' => tr(context, 'stockCount'),
              'reverse' => tr(context, 'reverseLatestReceipt'),
              _ => tr(context, 'removeStock'),
            }),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (kind == 'count')
                    StockInputFields(
                      controller: stockInput,
                      enabled: !busy,
                      quantityLabel: tr(context, 'currentPhysicalQuantity'),
                      onUnitChanged: () => setState(() {}),
                    ),
                  if (kind != 'reverse' && kind != 'count')
                    ManagedTextField(
                      controller: quantity,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [WholeQuantityFormatter()],
                      decoration: InputDecoration(
                        labelText: kind == 'count'
                            ? tr(context, 'currentPhysicalQuantity')
                            : tr(context, 'unitQuantity'),
                      ),
                    ),
                  if (policy.cost && (kind == 'count' || kind == 'valuation'))
                    MoneyField(
                      controller: cost,
                      enabled: !busy,
                      label: tr(
                        context,
                        kind == 'valuation'
                            ? 'm53PoolTotalCost'
                            : 'purchasePriceWhenStockIsEmpty',
                      ),
                    ),
                  ManagedTextField(
                    controller: reason,
                    decoration: InputDecoration(
                      labelText: tr(context, 'correctionReason'),
                    ),
                  ),
                  if (canClassify && kind != 'reverse')
                    ValueListenableBuilder(
                      valueListenable: kind == 'count'
                          ? stockInput.quantity
                          : quantity,
                      builder: (context, _, _) {
                        final delta = change();
                        if (delta == 0) return const SizedBox.shrink();
                        final options = StocktakeCause.values.where(
                          (cause) =>
                              (cause == StocktakeCause.found) == (delta > 0),
                        );
                        return DropdownButtonFormField<StocktakeCause>(
                          key: ValueKey(delta.isNegative),
                          initialValue: options.contains(cause) ? cause : null,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: AppLocalizations.of(
                              context,
                            )!.stocktakeCauseTitle,
                          ),
                          items: [
                            DropdownMenuItem(
                              child: Text(
                                tr(context, 'businessReportState_unknown'),
                              ),
                            ),
                            for (final option in options)
                              DropdownMenuItem(
                                value: option,
                                child: Text(
                                  tr(context, 'stocktakeCause_${option.name}'),
                                ),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (value) => setState(() => cause = value),
                        );
                      },
                    ),
                  if (kind == 'reverse')
                    Text(tr(context, 'aReceiptCanBeReversedOnlyIf')),
                  if (error != null) Text(message(context, error!)),
                ],
              ),
            ),
            actions: [
              const LanguageButton(),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialogContext),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        CostAmount? enteredCost;
                        if (policy.cost && cost.text.isNotEmpty) {
                          try {
                            enteredCost = CostAmount.fromMoney(
                              cost.parseMoney(finish: true),
                            );
                          } catch (_) {
                            setState(
                              () => error = 'enterAValidAmountQuantityAndYyyy',
                            );
                            return;
                          }
                        }
                        var confirmedFree = false;
                        if (enteredCost?.micros == 0) {
                          confirmedFree = await confirmFreeCost(context, 0);
                          if (!confirmedFree || !context.mounted) return;
                        }
                        setState(() => busy = true);
                        final success = await state.run(() async {
                          final service = state.service;
                          switch (kind) {
                            case 'count':
                              await service.adjustInput(
                                state.id,
                                stockInput.parse(),
                                operationKey: key,
                                reason: reason.text,
                                unitCost: enteredCost,
                                confirmedFree: confirmedFree,
                                cause:
                                    (cause == StocktakeCause.found) ==
                                        (change() > 0)
                                    ? cause
                                    : null,
                              );
                            case 'reverse':
                              await service.reverseReceipt(
                                state.receipt!,
                                operationKey: key,
                                reason: reason.text,
                              );
                            default:
                              await service.waste(
                                batch!.id,
                                parseWholeQuantity(
                                  quantity.text,
                                  positive: true,
                                ),
                                operationKey: key,
                                reason: reason.text,
                                cause: cause,
                              );
                          }
                        });
                        if (!dialogContext.mounted) return;
                        if (success) {
                          Navigator.pop(dialogContext);
                          await state.load();
                        } else {
                          setState(() => error = state.error);
                        }
                        if (dialogContext.mounted) setState(() => busy = false);
                      },
                child: Text(tr(context, 'save')),
              ),
            ],
          ),
        ),
      ),
    );
    stockInput.dispose();
    for (final c in [quantity, cost, reason]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<ProductDetailProvider>(
    builder: (context, state, _) {
      final product = state.product;
      final hasStockToArchive =
          product != null &&
          !product.isDeleted &&
          product.stockTracked &&
          product.quantity > 0;
      return Scaffold(
        appBar: AppBar(
          actions: const [LanguageButton()],
          title: Text(product?.displayName ?? tr(context, 'productDetails')),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (state.busy)
                LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
              if (state.error != null) Text(message(context, state.error!)),
              if (product == null && !state.busy)
                FilledButton(
                  onPressed: state.load,
                  child: Text(tr(context, 'tryAgain')),
                ),
              if (product != null) ...[
                Center(
                  child: ProductPhotoView(
                    product.id.value,
                    size: 160,
                    detail: true,
                  ),
                ),
                if (product.stockTracked)
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: ListTile(
                      title: Text(tr(context, 'm56Saleable')),
                      subtitle: Text(
                        '${product.saleable} ${product.baseUnit}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ProductAttributesView(
                  attributes: product.attributes,
                  currency: CurrencyPolicy.forCode(
                    product.row['currency_code'] as String,
                  ),
                ),
                ProductTaxTile(product.id.value),
                if (product.packLabel != null && product.packSize != null)
                  Text(
                    '${tr(context, 'm31PackLabel')}: ${product.packLabel} · ${product.packSize} ${product.baseUnit}',
                  ),
                Text(
                  AppLocalizations.of(context)!.sellingPriceAmount(
                    operationalMoneyLabel(
                      context,
                      product.priceMinor,
                      currency: CurrencyPolicy.forCode(
                        product.row['currency_code'] as String,
                      ),
                    ),
                  ),
                ),
                Text(
                  product.stockTracked
                      ? '${tr(context, 'm31BaseStock')}: ${product.quantity} ${product.baseUnit}'
                      : tr(context, 'm52Untracked'),
                ),
                if (context.read<AppServices>().database.schemaVersion >= 66 &&
                    context.read<AppServices>().management.role?.name ==
                        'owner')
                  TextButton(
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WholesaleTierScreen(product: product),
                        ),
                      );
                      if (result == true && context.mounted) {
                        await context.read<ProductDetailProvider>().load();
                      }
                    },
                    child: Text(tr(context, 'm510TieredWholesale')),
                  ),
                if (product.wholesaleMinor != null)
                  Text(
                    '${tr(context, 'm31WholesalePrice')}: ${operationalMoneyLabel(context, product.wholesaleMinor!)}',
                  ),
                for (final warning in wholesaleWarnings(
                  Money.fromStoredMinor(
                    product.priceMinor,
                    product.row['currency_code'] as String,
                    product.row['currency_scale'] as int,
                  ),
                  product.wholesaleMinor == null
                      ? null
                      : Money.fromStoredMinor(
                          product.wholesaleMinor!,
                          product.row['currency_code'] as String,
                          product.row['currency_scale'] as int,
                        ),
                  product.quantity,
                  product.valueMicros,
                ))
                  Text(tr(context, warning)),
                if (product.stockTracked &&
                    (product.expiryVisible || product.expired > 0))
                  Text(
                    AppLocalizations.of(context)!.stockSummary(
                      product.quantity,
                      product.saleable,
                      product.expired,
                    ),
                  ),
                if (product.held > 0)
                  Text(
                    '${tr(context, 'm56Held')}: ${product.held} ${product.baseUnit}',
                  ),
                if (product.expiryVisible && product.undated > 0)
                  Text(tr(context, 'someStockHasNoRecordedExpiryDate')),
                if (product.stockTracked)
                  Text(
                    AppLocalizations.of(context)!.averageCostAmount(
                      operationalMoneyCostLabel(
                        context,
                        product.valueMicros == null
                            ? null
                            : averageCost(
                                product.quantity,
                                product.valueMicros!,
                              ),
                        currency: CurrencyPolicy.forCode(
                          product.row['currency_code'] as String,
                        ),
                      ),
                    ),
                  ),
                if (!product.stockTracked) ...[
                  Text('${tr(context, 'm4InventoryValue')}: —'),
                  Text(
                    '${tr(context, 'm52ReferenceCost')}: ${operationalMoneyCostLabel(context, product.referenceCostMicros, currency: CurrencyPolicy.forCode(product.row['currency_code'] as String))}',
                  ),
                  if ((product.expiryVisible || product.referenceExpired) &&
                      product.row['reference_expiry_date'] != null)
                    Text(
                      '${tr(context, 'trackExpiry')}: ${product.row['reference_expiry_date']}',
                    ),
                ],
                Text(AppLocalizations.of(context)!.storeCodeValue(product.sku)),
                if (product.barcode != null)
                  Text(
                    AppLocalizations.of(
                      context,
                    )!.barcodeValue(product.barcode!),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (!product.isDeleted) ...[
                      FilledButton(
                        onPressed: state.busy || !product.stockTracked
                            ? null
                            : () => _operation(context, state, 'receive'),
                        child: Text(tr(context, 'receiveStock')),
                      ),
                      OutlinedButton(
                        onPressed: state.busy
                            ? null
                            : () async {
                                final result = await Navigator.push<Object>(
                                  context,
                                  MaterialPageRoute<Object>(
                                    builder: (_) => ProductForm(
                                      product: product,
                                      canOpenReceiving: true,
                                    ),
                                  ),
                                );
                                if (result == ProductFormAction.receive &&
                                    context.mounted) {
                                  await _operation(context, state, 'receive');
                                }
                                await state.load();
                                if (result is UndoToken && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      duration: const Duration(seconds: 5),
                                      content: LocalizedNotice(
                                        messageKey: 'priceSaved',
                                        onUndo: () async {
                                          final success = await state.run(
                                            () => state.service.undo(result),
                                          );
                                          if (!success && context.mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: LocalizedNotice(
                                                  messageKey:
                                                      state.error ??
                                                      'cannotUndo',
                                                ),
                                              ),
                                            );
                                          }
                                          await state.load();
                                        },
                                      ),
                                    ),
                                  );
                                }
                              },
                        child: Text(tr(context, 'editProduct')),
                      ),
                    ],
                  ],
                ),
                if (!product.stockTracked && !product.isDeleted)
                  Text(tr(context, 'm52UntrackedNote')),
                ExpansionTile(
                  title: Text(tr(context, 'm56StockActions')),
                  children: [
                    if (!product.isDeleted) ...[
                      OutlinedButton(
                        onPressed: state.busy
                            ? null
                            : () => _tracking(context, state),
                        child: Text(tr(context, 'm52TrackingChange')),
                      ),
                      if (product.stockTracked && product.quantity > 0)
                        OutlinedButton(
                          onPressed: state.busy
                              ? null
                              : () async {
                                  await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute<bool>(
                                      builder: (_) =>
                                          ValuationReconciliationScreen(
                                            product: product,
                                          ),
                                    ),
                                  );
                                  await state.load();
                                },
                          child: Text(tr(context, 'm53ReconcileValuation')),
                        ),
                      OutlinedButton(
                        onPressed: state.busy || !product.stockTracked
                            ? null
                            : () async {
                                await openProductStocktake(context, product.id);
                                await state.load();
                              },
                        child: Text(tr(context, 'stockCount')),
                      ),
                      if (state.receipt != null)
                        OutlinedButton(
                          onPressed: state.busy
                              ? null
                              : () => _operation(context, state, 'reverse'),
                          child: Text(tr(context, 'correctLatestReceipt')),
                        ),
                    ],
                    OutlinedButton(
                      onPressed: state.busy || hasStockToArchive
                          ? null
                          : () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text(
                                    product.isDeleted
                                        ? tr(context, 'restoreProduct')
                                        : tr(context, 'archiveProduct'),
                                  ),
                                  actions: [
                                    const LanguageButton(),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: Text(tr(context, 'cancel')),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      child: Text(
                                        tr(context, 'continueAction'),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm != true) return;
                              UndoToken? token;
                              final saved = await state.run(() async {
                                token = await state.service.archive(
                                  state.id,
                                  product.revision,
                                  restore: product.isDeleted,
                                );
                              });
                              if (!context.mounted) return;
                              if (!saved) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      message(
                                        context,
                                        state.error ?? 'm3OperationFailed',
                                      ),
                                    ),
                                  ),
                                );
                                return;
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 5),
                                  content: LocalizedNotice(
                                    messageKey: 'productStatusUpdated',
                                    onUndo: () async {
                                      final undone = await state.run(
                                        () => state.service.undo(token!),
                                      );
                                      if (undone) {
                                        await state.load();
                                      } else if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              message(
                                                context,
                                                state.error ??
                                                    'm3OperationFailed',
                                              ),
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              );
                              await state.load();
                            },
                      child: Text(
                        product.isDeleted
                            ? tr(context, 'restore')
                            : tr(context, 'archive'),
                      ),
                    ),
                  ],
                ),
                if (hasStockToArchive)
                  Text(tr(context, 'stockRemainsHandleBeforeArchive')),
                const SizedBox(height: 24),
                ExpansionTile(
                  title: Text(tr(context, 'm56HistoryActions')),
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.qr_code),
                      label: Text(tr(context, 'm53Labels')),
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductLabelScreen(product: product.id),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PurchaseHistoryScreen(productId: state.id),
                        ),
                      ),
                      child: Text(tr(context, 'm54PurchaseHistory')),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              InventoryHistoryScreen(productId: state.id),
                        ),
                      ),
                      child: Text(tr(context, 'stockAndPriceHistory')),
                    ),
                  ],
                ),
                Text(tr(context, 'stockByReceipt')),
                for (final batch in state.batchPage?.items ?? <StockBatch>[])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      product.expiryVisible
                          ? AppLocalizations.of(context)!.batchUnits(
                              batch.remaining,
                              batch.expiry?.iso ??
                                  tr(context, 'dateNotRecorded'),
                            )
                          : '${batch.remaining} ${product.baseUnit}'
                                '${batch.expiry == null ? '' : ' · ${batch.expiry!.iso}'}',
                    ),
                    subtitle: Text(
                      '${tr(context, 'm574Batch')} ${batch.id.value.substring(0, 8)}',
                    ),
                    trailing: product.isDeleted || batch.remaining == 0
                        ? null
                        : IconButton(
                            tooltip: tr(
                              context,
                              product.expiryVisible
                                  ? 'recordDamagedOrExpiredStock'
                                  : 'm574StockRemoval',
                            ),
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: state.busy
                                ? null
                                : () => _operation(
                                    context,
                                    state,
                                    'waste',
                                    batch: batch,
                                  ),
                          ),
                  ),
                if (state.batchPage?.hasMore ?? false)
                  TextButton(
                    onPressed: state.busy ? null : state.nextBatches,
                    child: Text(tr(context, 'nextReceipts')),
                  ),
                TextButton(
                  onPressed: state.busy ? null : state.load,
                  child: Text(tr(context, 'reloadDetails')),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
