import '../../../core/presentation/delayed_operation_status.dart';
import '../../settings/domain/store_profile.dart';
import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../core/presentation/route_input_scope.dart';
import '../../../l10n/localization.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_session_provider.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../settings/presentation/language_button.dart';
import '../application/inventory_service.dart';
import '../domain/inventory_models.dart';
import '../domain/receipt_draft.dart';
import 'product_form.dart';
import 'receipt_line_editor.dart';
import 'receipt_funding_fields.dart';
import '../../management/presentation/fresh_authentication.dart';
import '../../finance/application/finance_service.dart' show financePurpose;
import 'receipt_product_picker.dart';
import 'receipt_photo_screen.dart';
import 'relation_field.dart';
import '../../suppliers/presentation/supplier_billing_screen.dart';
import '../../suppliers/presentation/supplier_invoice_screen.dart';

/// One bounded page of durable drafts. Leaving a document retains its saved
/// lines; only the transient typed code needs the ordinary unsaved-input guard.
class ReceiptDraftsScreen extends StatefulWidget {
  const ReceiptDraftsScreen({super.key});
  @override
  State<ReceiptDraftsScreen> createState() => _ReceiptDraftsScreenState();
}

class _ReceiptDraftsScreenState extends State<ReceiptDraftsScreen> {
  List<Map<String, Object?>> rows = [];
  ReceiptDraftCursor? next;
  String? error;
  bool busy = false, started = false;
  String status = 'draft';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      load();
    }
  }

  Future<void> load({ReceiptDraftCursor? after}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final page = await context.read<AppServices>().inventory.receiptDrafts(
        after: after,
        status: status,
      );
      if (mounted) {
        setState(() {
          rows = page.items;
          next = page.nextCursor;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(EntityId id) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => ReceiptDraftScreen(id: id)));
    if (mounted) await load();
  }

  Future<void> create() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final doc = await context
          .read<AppServices>()
          .inventory
          .createReceiptDraft();
      if (mounted) {
        setState(() => busy = false);
        await open(doc.id);
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'm53ReceiptDrafts')),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        child: ListView(
          children: [
            if (busy) const LinearProgressIndicator(),
            if (error != null) Text(tr(context, error!)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                initialValue: status,
                isExpanded: true,
                itemHeight: null,
                items: [
                  for (final value in ['draft', 'posted', 'cancelled'])
                    DropdownMenuItem(
                      value: value,
                      child: Text(
                        tr(
                          context,
                          value == 'draft'
                              ? 'm53ReceiptDraft'
                              : value == 'posted'
                              ? 'm53ReceiptStatusPosted'
                              : 'm53ReceiptStatusCancelled',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) {
                        if (value != null) {
                          status = value;
                          load();
                        }
                      },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                key: const ValueKey('receipt-draft-create'),
                onPressed: busy ? null : create,
                icon: const Icon(Icons.add),
                label: Text(tr(context, 'm53ReceiptDraftNew')),
              ),
            ),
            for (final row in rows)
              ListTile(
                title: Text(
                  '${tr(context, 'm53ReceiptDraft')} ${row['id'].toString().substring(0, 8)}',
                ),
                subtitle: Text(
                  tr(
                    context,
                    status == 'draft'
                        ? 'm53ReceiptDraft'
                        : status == 'posted'
                        ? 'm53ReceiptStatusPosted'
                        : 'm53ReceiptStatusCancelled',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: busy ? null : () => open(EntityId(row['id'] as String)),
              ),
            Wrap(
              spacing: 12,
              children: [
                TextButton(
                  onPressed: busy ? null : () => load(),
                  child: Text(tr(context, 'm5Refresh')),
                ),
                if (next != null)
                  TextButton(
                    onPressed: busy ? null : () => load(after: next),
                    child: Text(tr(context, 'loadMore')),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class ReceiptDraftScreen extends StatefulWidget {
  const ReceiptDraftScreen({super.key, required this.id});
  final EntityId id;
  @override
  State<ReceiptDraftScreen> createState() => _ReceiptDraftScreenState();
}

class _ReceiptDraftScreenState extends State<ReceiptDraftScreen>
    with WidgetsBindingObserver {
  Future<void> _scanTail = Future.value();
  int pendingScans = 0;
  bool get working => busy || pendingScans > 0;
  final inputScope = RouteInputScope();
  final code = TextEditingController(), reason = TextEditingController();
  late final inputs = Listenable.merge([code, reason]);
  final reverseKey = const IdGenerator().next().value;
  ReceiptDraft? doc;
  String? error;
  bool busy = false, started = false;
  bool billingCosts = false;
  bool allowsSupplierFinance = false;
  late final fundingChoices = receiptFundingOptions(
    context.read<AppServices>(),
  );
  int generation = 0;
  MasterRecord? get supplier => doc?.supplierId == null
      ? null
      : MasterRecord(
          id: doc!.supplierId!,
          name:
              doc!.row['supplier_name'] as String? ??
              tr(context, 'supplierOptional'),
        );
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSupplierFinance();
  }

  Future<void> _loadSupplierFinance() async {
    try {
      final value = await context.read<AppServices>().settings.profileAllows(
        StoreProfileFeature.supplierFinance,
      );
      if (mounted) setState(() => allowsSupplierFinance = value);
    } on Object {
      // Receiving without a new supplier invoice remains available.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    inputScope.attach(
      context.read<RouteObserver<ModalRoute<dynamic>>?>(),
      ModalRoute.of(context),
    );
    if (!started) {
      started = true;
      generation = context.read<AppServices>().database.generation;
      load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !working) load();
  }

  Future<void> run(Future<ReceiptDraft> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final value = await work();
      if (!mounted) return;
      if (context.read<AppServices>().database.generation != generation) {
        throw const AppError('m3DraftChanged');
      }
      setState(() => doc = value);
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> load() =>
      run(() => context.read<AppServices>().inventory.receiptDraft(widget.id));
  Future<bool> ask(
    String title,
    String message, {
    Widget? fields,
    String? destructiveAction,
  }) async =>
      await showManagedDialog<bool>(
        context: context,
        builder: (_) => ProtectedDialog(
          capability: ManagementCapability.inventory,
          child: AlertDialog(
            scrollable: true,
            title: Text(tr(context, title)),
            content: fields == null
                ? Text(tr(context, message))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [Text(tr(context, message)), fields],
                  ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                style: destructiveAction == null
                    ? null
                    : destructiveButtonStyle(context),
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, destructiveAction ?? 'm5Confirm')),
              ),
            ],
          ),
        ),
      ) ??
      false;
  Future<bool> register(String text) async =>
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              ProductForm(initialBarcode: text, forReceiptDraft: true),
        ),
      ) ??
      false;

  Future<void> addRegistered(String text) async {
    if (!mounted || !inputScope.canReceive) return;
    final guard = inputScope.capture();
    try {
      final product = await context.read<AppServices>().inventory.lookupCode(
        text,
      );
      guard();
      if (product == null) throw const AppError('productNotFound');
      setState(() => error = null);
      await chooseProduct(product);
    } catch (e) {
      if (mounted && (e is! AppError || e.message != 'm54ScanRouteChanged')) {
        setState(() => error = safeError(e));
      }
    }
  }

  Future<void> chooseProduct([InventoryProduct? product]) async {
    if (!inputScope.canReceive || doc?.status != 'draft') return;
    final selection = await Navigator.of(context).push<ReceiptProductSelection>(
      MaterialPageRoute(builder: (_) => ReceiptProductPicker(product: product)),
    );
    if (!mounted || selection == null || !inputScope.canReceive) return;
    final guard = inputScope.capture();
    await run(
      () => context.read<AppServices>().inventory.addReceiptDraftProduct(
        doc!.id,
        doc!.revision,
        selection.product,
        quantity: selection.quantity,
        requireIntent: guard,
      ),
    );
  }

  /// Capture each literal and route token at ingress. The next accepted input
  /// uses the updated draft revision only after the previous write completes.
  void queueScan(String text) {
    if (text.trim().isEmpty ||
        text != code.text ||
        doc?.status != 'draft' ||
        !inputScope.canReceive ||
        (busy && pendingScans == 0)) {
      return;
    }
    if (pendingScans >= 100) {
      setState(() => error = 'm54ReceiptScanQueueFull');
      return;
    }
    final guard = inputScope.capture();
    code.clear();
    setState(() => pendingScans++);
    _scanTail = _scanTail.then((_) async {
      if (!mounted) return;
      try {
        guard();
        await scan(text, requireIntent: guard);
      } catch (e) {
        if (mounted && (e is! AppError || e.message != 'm54ScanRouteChanged')) {
          setState(() => error = safeError(e));
        }
      } finally {
        if (mounted) setState(() => pendingScans--);
      }
    });
  }

  Future<bool> scan(
    String text, {
    required void Function() requireIntent,
    bool allowDialogs = true,
  }) async {
    if (busy || doc?.status != 'draft') return false;
    final guard = requireIntent;
    try {
      guard();
    } on AppError {
      return false;
    }
    final app = context.read<AppServices>();
    await run(
      () => app.inventory.scanReceiptDraft(
        doc!.id,
        doc!.revision,
        text,
        requireIntent: guard,
      ),
    );
    if (!mounted) return false;
    try {
      guard();
    } on AppError {
      return false;
    }
    if (!allowDialogs) return error == null;
    if (error == 'productNotFound') {
      if (await ask('productNotFound', 'm53ReceiptRegisterUnknown') &&
          mounted &&
          inputScope.canReceive) {
        if (await register(text)) await addRegistered(text);
      }
    } else if (error == 'm53ReceiptChooseLine') {
      final product = await app.inventory.lookupCode(text);
      try {
        guard();
      } on AppError {
        return false;
      }
      if (product != null &&
          mounted &&
          await ask('m53ReceiptChooseLine', 'm53ReceiptSeparateLine') &&
          mounted &&
          inputScope.canReceive) {
        final nextIntent = inputScope.capture();
        await run(
          () => app.inventory.scanReceiptDraft(
            doc!.id,
            doc!.revision,
            text,
            separateLine: true,
            requireIntent: nextIntent,
          ),
        );
      }
    }
    return error == null;
  }

  Future<void> camera() async {
    final registeredCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (scannerContext) => BarcodeScannerScreen(
          inventory: true,
          lookup: (text, requireIntent) async {
            final app = context.read<AppServices>();
            final product = await app.inventory.lookupCode(text);
            if (product == null) {
              return const BarcodeFeedback('productNotFound', unknown: true);
            }
            requireIntent();
            final added = await scan(
              text,
              requireIntent: requireIntent,
              allowDialogs: false,
            );
            requireIntent();
            return BarcodeFeedback(
              added
                  ? 'm53ReceiptDraftScanAdded'
                  : (error ?? 'm53ReceiptDraftChanged'),
              success: added,
            );
          },
          registerUnknown: (text) async {
            if (await register(text) && scannerContext.mounted) {
              Navigator.pop(scannerContext, text);
            }
          },
        ),
      ),
    );
    if (registeredCode != null) await addRegistered(registeredCode);
  }

  Future<void> edit(ReceiptDraftLine line) async {
    if (busy || doc == null) return;
    final app = context.read<AppServices>(), revision = doc!.revision;
    try {
      final product = await app.inventory.detail(line.productId);
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ReceiptLineEditor(
            product: product,
            initialLine: line,
            draftSupplier: supplier,
            supplierLocked: true,
            forceCost: billingCosts,
            onSave: (value) async {
              await app.inventory.updateReceiptDraftLine(
                widget.id,
                revision,
                line.id,
                input: value.stock,
                cost: value.cost,
                confirmedFree: value.confirmedFree,
                expiry: value.expiry,
              );
            },
          ),
        ),
      );
      if (mounted) await load();
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  Future<void> decrease(ReceiptDraftLine line) async {
    if (working || !inputScope.canReceive || doc?.status != 'draft') return;
    final service = context.read<AppServices>().inventory;
    final revision = doc!.revision;
    final guard = inputScope.capture();
    await run(
      () => service.adjustReceiptDraftLineQuantity(
        widget.id,
        revision,
        line.id,
        undoDecrease: false,
        requireIntent: guard,
      ),
    );
    if (!mounted || error != null || !inputScope.canReceive) return;
    final correctedRevision = revision + 1;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr(context, 'm54ReceiptQuantityChanged')),
        action: SnackBarAction(
          label: tr(context, 'undo'),
          onPressed: () {
            if (!mounted || working || !inputScope.canReceive) return;
            final undoGuard = inputScope.capture();
            run(
              () => service.adjustReceiptDraftLineQuantity(
                widget.id,
                correctedRevision,
                line.id,
                undoDecrease: true,
                requireIntent: undoGuard,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> confirm() async {
    if (busy || doc == null) return;
    final snapshot = doc!, app = context.read<AppServices>();
    final fields = ReceiptFundingFieldsController();
    try {
      final choices = snapshot.totalMicros == null
          ? null
          : await receiptFundingOptions(app);
      if (!mounted ||
          !await ask(
            'm53ReceiptDraftConfirm',
            'm53ReceiptDraftConfirmHelp',
            fields: choices == null
                ? null
                : ReceiptFundingFields(
                    app: app,
                    options: choices,
                    controller: fields,
                    enabled: true,
                    allowsMultiple: true,
                  ),
          ) ||
          !mounted) {
        return;
      }
      final funding = fields.readPlan();
      if (funding.isNotEmpty &&
          (!await freshAuthentication(
                context,
                financePurpose,
                waitForExit: true,
              ) ||
              !mounted)) {
        return;
      }
      await run(() async {
        await app.inventory.confirmReceiptDraft(
          widget.id,
          snapshot.revision,
          funding: funding,
          fundingProof: funding.isEmpty
              ? null
              : app.management.claimFresh(financePurpose),
        );
        return app.inventory.receiptDraft(widget.id);
      });
      if (mounted && doc?.status == 'posted') code.clear();
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      fields.dispose();
    }
  }

  Future<void> confirmWithInvoice() async {
    if (busy || doc?.status != 'draft') return;
    setState(() => billingCosts = true);
    if (doc!.supplierId == null || doc!.totalMicros == null) {
      setState(
        () => error = doc!.supplierId == null
            ? 'm53SupplierInvoiceNeedsSupplier'
            : 'm53SupplierInvoiceCostUnknown',
      );
      return;
    }
    await Navigator.of(context).push<EntityId>(
      MaterialPageRoute(builder: (_) => SupplierBillingScreen(draft: doc)),
    );
    if (mounted) await load();
    if (mounted && doc?.status == 'posted') code.clear();
  }

  Future<void> photos() async {
    if (working || doc == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ReceiptPhotoScreen(id: widget.id, posted: doc!.status == 'posted'),
      ),
    );
    if (mounted) await load();
  }

  Future<void> reverse() async {
    if (busy || doc == null || doc!.reversed) return;
    if (reason.text.trim().isEmpty) {
      setState(() => error = 'correctionReasonIsRequired');
      return;
    }
    if (!await ask(
          'm53ReceiptDraftReverse',
          'm53ReceiptDraftReverseHelp',
          destructiveAction: 'm53ReceiptDraftReverse',
        ) ||
        !mounted) {
      return;
    }
    final app = context.read<AppServices>(),
        note = reason.text.trim(),
        receipt = doc!.receiptId!;
    await run(() async {
      await app.inventory.reverseReceipt(
        receipt,
        operationKey: reverseKey,
        reason: note,
        entireDocument: true,
      );
      return app.inventory.receiptDraft(widget.id);
    });
    if (doc?.reversed == true) reason.clear();
  }

  Future<void> openInvoice() async {
    if (busy || doc?.receiptId == null) return;
    final app = context.read<AppServices>(), receipt = doc!.receiptId!;
    await run(() async {
      final invoice = await app.suppliers.invoiceForReceipt(receipt);
      if (mounted) {
        if (invoice == null) {
          await Navigator.of(context).push<EntityId>(
            MaterialPageRoute(
              builder: (_) => SupplierBillingScreen(receipt: receipt),
            ),
          );
        } else {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => SupplierInvoiceScreen(id: invoice.id),
            ),
          );
        }
      }
      return app.inventory.receiptDraft(widget.id);
    });
  }

  @override
  void dispose() {
    inputScope.dispose();
    WidgetsBinding.instance.removeObserver(this);
    code.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: ListenableBuilder(
      listenable: inputs,
      builder: (context, _) => FormExitGuard(
        dirty: code.text.isNotEmpty || reason.text.isNotEmpty,
        dirtyCheck: () => code.text.isNotEmpty || reason.text.isNotEmpty,
        busy: working,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'm53ReceiptDraft')),
            actions: const [LanguageButton()],
          ),
          body: SafeArea(
            child: ListView(
              key: ValueKey('receipt-document-${doc?.status ?? 'loading'}'),
              padding: const EdgeInsets.all(16),
              children: [
                DelayedOperationStatus(
                  active: working,
                  label: tr(context, 'operationWorkingOnReceipt'),
                ),
                Text(
                  tr(
                    context,
                    doc?.status == 'cancelled'
                        ? 'm53ReceiptDraftCancelled'
                        : doc?.reversed == true
                        ? 'm53ReceiptDraftReversed'
                        : doc?.status == 'posted'
                        ? 'm53ReceiptDraftPosted'
                        : 'm53ReceiptDraftSaved',
                  ),
                ),
                if (doc?.status == 'draft')
                  ExpansionTile(
                    title: Text(tr(context, 'm53ReceiptDraftHelp')),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(tr(context, 'm53ReceiptDraftNoStockYet')),
                      ),
                    ],
                  ),
                if (doc?.status == 'cancelled')
                  Text(tr(context, 'm53ReceiptDraftCancelled')),
                if (error != null) Text(tr(context, error!)),
                if (context.read<AppServices>().database.schemaVersion >= 49 &&
                    (doc?.status == 'draft' ||
                        doc?.status == 'posted' &&
                            context
                                    .watch<ManagementSessionProvider>()
                                    .service
                                    .role ==
                                ManagementRole.owner))
                  OutlinedButton.icon(
                    key: const ValueKey('receipt-document-photos'),
                    onPressed: working ? null : photos,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(tr(context, 'm54ReceiptPhotos')),
                  ),
                if (doc?.status == 'draft') ...[
                  if (billingCosts)
                    Text(tr(context, 'm53SupplierBillingCostsHelp')),
                  if (doc!.supplierLocked)
                    InputDecorator(
                      key: const ValueKey('receipt-draft-locked-supplier'),
                      decoration: InputDecoration(
                        labelText: tr(context, 'suppliers'),
                        border: const OutlineInputBorder(),
                        suffixIcon: Tooltip(
                          message: tr(context, 'm56ReceiptSupplierLocked'),
                          child: const Icon(Icons.lock_outline),
                        ),
                      ),
                      child: Text(supplier!.name),
                    )
                  else
                    RelationField(
                      key: ValueKey(doc!.supplierId),
                      kind: MasterKind.supplier,
                      value: supplier,
                      enabled: !working,
                      onChanged: (s) => run(
                        () => context
                            .read<AppServices>()
                            .inventory
                            .setReceiptDraftSupplier(
                              widget.id,
                              doc!.revision,
                              s?.id,
                            ),
                      ),
                    ),
                  ManagedTextField(
                    key: const ValueKey('receipt-draft-code'),
                    controller: code,
                    enabled: !busy || pendingScans > 0,
                    retainFocusOnSubmit: true,
                    onSubmitted: queueScan,
                    decoration: InputDecoration(
                      labelText: tr(context, 'm53ReceiptDraftCode'),
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    children: [
                      FilledButton(
                        onPressed: working ? null : () => queueScan(code.text),
                        child: Text(tr(context, 'm53ReceiptDraftAddCode')),
                      ),
                      OutlinedButton(
                        key: const ValueKey('receipt-draft-search'),
                        onPressed: working ? null : chooseProduct,
                        child: Text(tr(context, 'searchProducts')),
                      ),
                      IconButton(
                        onPressed: working ? null : camera,
                        tooltip: tr(context, 'm53CameraScan'),
                        icon: const Icon(Icons.qr_code_scanner),
                      ),
                    ],
                  ),
                ],
                if (doc?.status == 'posted' && doc?.reversed != true) ...[
                  if (doc?.receiptId case final receipt?)
                    FutureBuilder(
                      future: fundingChoices,
                      builder: (context, result) {
                        if (result.data == null) return const SizedBox.shrink();
                        return TextButton(
                          onPressed: working
                              ? null
                              : () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => ReceiptFundingHistoryScreen(
                                      receipt: receipt,
                                    ),
                                  ),
                                ),
                          child: Text(
                            AppLocalizations.of(context)!.receiptFundingTitle,
                          ),
                        );
                      },
                    ),
                  TextButton(
                    onPressed: working ? null : openInvoice,
                    child: Text(tr(context, 'm53SupplierInvoices')),
                  ),
                  ManagedTextField(
                    controller: reason,
                    enabled: !working,
                    decoration: InputDecoration(
                      labelText: tr(context, 'correctionReason'),
                    ),
                  ),
                  TextButton(
                    onPressed: working ? null : reverse,
                    child: Text(tr(context, 'm53ReceiptDraftReverse')),
                  ),
                ],
                for (final line in doc?.lines ?? <ReceiptDraftLine>[])
                  Card(
                    child: ListTile(
                      leading: doc?.status != 'draft'
                          ? null
                          : IconButton(
                              key: ValueKey(
                                'receipt-decrease-${line.id.value}',
                              ),
                              tooltip: tr(context, 'm54ReceiptDecrease'),
                              icon: const Icon(Icons.remove),
                              onPressed: working || line.input.count <= 1
                                  ? null
                                  : () => decrease(line),
                            ),
                      title: Text(line.name),
                      subtitle: Text(
                        '${line.input.count} ${line.input.unit.name == "base" ? tr(context, "m31BaseUnit") : tr(context, "m31PackUnit")} → ${line.input.quantityBase}\n'
                        '${line.totalMicros == null ? tr(context, "m53CostIncomplete") : operationalMoneyCostLabel(context, line.totalMicros, currency: doc!.currency)}${line.expiry == null ? '' : ' · ${line.expiry!.iso}'}',
                      ),
                      onTap: working || doc?.status != 'draft'
                          ? null
                          : () => edit(line),
                      trailing: doc?.status != 'draft'
                          ? null
                          : IconButton(
                              tooltip: tr(context, 'delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: working
                                  ? null
                                  : () => run(
                                      () => context
                                          .read<AppServices>()
                                          .inventory
                                          .removeReceiptDraftLine(
                                            widget.id,
                                            doc!.revision,
                                            line.id,
                                          ),
                                    ),
                            ),
                    ),
                  ),
                if (doc != null)
                  Text(
                    '${tr(context, "total")}: ${doc!.totalMicros == null ? tr(context, "m53CostIncomplete") : moneyCodec(context, currency: doc!.currency).formatSignedCost(doc!.totalMicros!, operational: true)}',
                  ),
                if (doc?.status == 'draft') ...[
                  if (allowsSupplierFinance)
                    OutlinedButton(
                      key: const ValueKey('receipt-draft-confirm-invoice'),
                      onPressed: working || doc!.lines.isEmpty
                          ? null
                          : confirmWithInvoice,
                      child: Text(tr(context, 'm53SupplierReceiveInvoice')),
                    ),
                  FilledButton(
                    key: const ValueKey('receipt-draft-confirm'),
                    onPressed: working || doc!.lines.isEmpty ? null : confirm,
                    child: Text(tr(context, 'm53ReceiptDraftConfirm')),
                  ),
                  TextButton(
                    onPressed: working
                        ? null
                        : () async {
                            if (await ask(
                                  'm52Review',
                                  'm53ReceiptDraftReviewHelp',
                                ) &&
                                mounted) {
                              await run(
                                () => context
                                    .read<AppServices>()
                                    .inventory
                                    .reviewReceiptDraft(
                                      widget.id,
                                      doc!.revision,
                                    ),
                              );
                            }
                          },
                    child: Text(tr(context, 'm53ReceiptDraftReview')),
                  ),
                  TextButton(
                    onPressed: working
                        ? null
                        : () async {
                            final service = context
                                .read<AppServices>()
                                .inventory;
                            if (await ask(
                                  'cancel',
                                  'm53ReceiptDraftCancelHelp',
                                ) &&
                                mounted) {
                              await run(() async {
                                await service.cancelReceiptDraft(
                                  widget.id,
                                  doc!.revision,
                                );
                                return service.receiptDraft(widget.id);
                              });
                            }
                          },
                    child: Text(tr(context, 'm53ReceiptDraftCancel')),
                  ),
                ],
                TextButton(
                  onPressed: working ? null : load,
                  child: Text(tr(context, 'm5Refresh')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
