import '../../finance/application/finance_service.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../tax/presentation/tax_summary_view.dart';
import 'cashier_member_picker.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../management/application/management_service.dart'
    show LocalOwnerAccess;
import '../../management/presentation/management_session_provider.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../lan/presentation/lan_warehouse_screen.dart';
import '../../cashier_lock/presentation/cashier_lock_button.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';
import '../../cash_drawer/presentation/cash_drawer_screen.dart';
import '../../printer/presentation/cashier_printer_button.dart';
import '../../management/presentation/managed_text_field.dart';
import 'package:flutter/material.dart';
import '../../inventory/presentation/product_attributes_view.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart' show EntityId;
import '../../../core/presentation/route_input_scope.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../../l10n/localized_notice.dart';
import '../../management/presentation/pin_screen.dart';
import '../../management/presentation/management_screen.dart';
import '../../management/presentation/management_role_picker.dart';
import '../../receivables/presentation/receivables_screen.dart';
import '../../settings/presentation/language_button.dart';
import '../../settings/domain/store_ui_preferences.dart';
import '../../settings/application/operational_feedback.dart';
import '../../settings/presentation/appearance_screen.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/presentation/setup_hint.dart';
import '../../inventory/presentation/product_form.dart';
import '../domain/cashier_models.dart';
import '../domain/product_search_page.dart';
import '../../catalog/presentation/live_product_overlay.dart';
import 'cart_provider.dart';
import 'cashier_unit_picker.dart';
import 'cashier_availability_label.dart';
import 'cashier_favorites_sheet.dart';
import 'product_search_provider.dart';
import 'checkout_screen.dart';
import 'receipt_view.dart';
import 'sale_returns_screen.dart';
import '../../catalog/presentation/product_selection_dialog.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/domain/deep_search.dart';
import 'deep_cashier_search_screen.dart';
import '../../backup/presentation/automatic_backup_status.dart';

/// Cashier flow owns Cart and Search for its lifetime. Payment/history/debts
/// create their own scoped state; public cashier never displays purchase cost.
class CashierScreen extends StatelessWidget {
  const CashierScreen({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) {
          final app = context.read<AppServices>();
          unawaited(app.feedback.load());
          return CartProvider(app.cart, feedback: app.feedback)..open();
        },
      ),
      ChangeNotifierProvider(
        create: (_) => ProductSearchProvider(
          context.read<AppServices>().search,
          order: ProductSearchOrder.adaptive,
        )..setQuickSearchFocus(false),
      ),
    ],
    child: Builder(
      builder: (context) {
        final cart = context.watch<CartProvider>();
        return AutomaticBackupPrompt(
          available:
              cart.snapshot != null &&
              cart.snapshot!.completedId == null &&
              !cart.busy &&
              !context.read<AppServices>().cashierLock.locked,
          child: const _CashierBody(),
        );
      },
    ),
  );
}

class _CashierBody extends StatefulWidget {
  const _CashierBody();
  @override
  State<_CashierBody> createState() => _CashierBodyState();
}

class _CashierBodyState extends State<_CashierBody>
    with WidgetsBindingObserver {
  String? name;
  bool _firstProduct = false;
  StoreUiPreferences _ui = const StoreUiPreferences();

  String zone = 'Asia/Jakarta';
  SaleReceipt? receipt;
  bool receiptWasRecovered = false;
  String? receiptError;
  bool recovering = false;
  bool _initialFocusScheduled = false;
  final searchFocus = FocusNode();
  bool _favoritesExpanded = false;

  void _toggleFavorites() =>
      setState(() => _favoritesExpanded = !_favoritesExpanded);

  void _focusSearch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          (ModalRoute.of(context)?.isCurrent ?? false) &&
          receipt == null) {
        final focused = FocusManager.instance.primaryFocus;
        if (focused == null ||
            focused is FocusScopeNode ||
            identical(focused, searchFocus)) {
          searchFocus.requestFocus();
        }
      }
    });
  }

  Timer? _priceRefresh;

  @override
  void dispose() {
    _priceRefresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    searchFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _priceRefresh = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshPricing(),
    );
    unawaited(_preferences());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ProductSearchProvider>().refresh();
      _refreshPricing();
    }
  }

  void _refreshPricing() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final cart = context.read<CartProvider>();
    if (!cart.busy &&
        cart.snapshot?.adaptive == true &&
        cart.snapshot?.completedId == null) {
      unawaited(cart.refresh());
    }
  }

  @override
  void didHaveMemoryPressure() {
    if (mounted) {
      context.read<ProductSearchProvider>().schedule.performance.pressure();
    }
  }

  Future<void> _preferences() async {
    try {
      final service = context.read<AppServices>().settings;
      final settings = await service.cashierInfo();
      var ui = _ui;
      var firstProduct = _firstProduct;
      try {
        ui = await service.storeUiPreferences();
        firstProduct = await service.firstProductNeeded();
      } on Object {
        // Keep the shop title usable if the display preference is unavailable.
      }
      if (mounted) {
        setState(() {
          _ui = ui;
          _firstProduct = firstProduct;
          name = settings['name'] as String?;
          zone = settings['time_zone'] as String;
        });
      }
    } on Object {
      /* Cart has a separate visible storage error/retry. */
    }
  }

  Future<void> _manage({bool firstProduct = false}) async {
    final services = context.read<AppServices>();
    bool? unlocked;
    if (await services.management.localOwnerMode) {
      if (!mounted) return;
      unlocked = await context
          .read<ManagementSessionProvider>()
          .enterLocalOwner();
    } else {
      final configured = await services.management.isConfigured;
      if (!mounted) return;
      final role = await chooseManagementRole(context);
      if (!mounted || role == null) return;
      unlocked = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PinScreen(configure: !configured, role: role),
        ),
      );
    }
    if (unlocked == true && mounted) {
      if (firstProduct) {
        final sessions = context.read<ManagementSessionProvider>();
        try {
          await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const ProductForm()),
          );
        } finally {
          sessions.lock();
        }
      } else {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => const ManagementScreen()),
        );
      }
    }
    if (mounted) {
      await _preferences();
      if (mounted) await context.read<CartProvider>().refresh();
      _focusSearch();
    }
  }

  Future<void> _recover(CartSnapshot cart) async {
    if (recovering || receipt != null) return;
    recovering = true;
    try {
      final saved = await context.read<AppServices>().checkout.receipt(
        cart.completedId!,
      );
      if (mounted) {
        setState(() {
          receipt = saved;
          receiptWasRecovered = true;
        });
      }
    } on Object {
      if (mounted) setState(() => receiptError = 'm3OperationFailed');
    } finally {
      recovering = false;
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _returns() async {
    await _open(const SaleReturnsScreen());
    if (mounted) await context.read<CartProvider>().refresh();
  }

  Future<void> _more() async {
    final app = context.read<AppServices>();
    final cashShortcut = app.settings.cashRecordingShortcutVisible();
    final manualFlags = app.database.schemaVersion >= manualFinanceVersion
        ? app.finance.cashierManualFlags()
        : Future.value(0);
    final selection = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(tr(sheet, 'm56More')),
                trailing: IconButton(
                  key: const ValueKey('cashier-more-close'),
                  tooltip: tr(sheet, 'close'),
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close),
                ),
              ),
              // These entries stay available with any primary shortcut choice.
              ListTile(
                key: const ValueKey('cashier-menu-receivables'),
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(tr(sheet, 'debts')),
                onTap: () => Navigator.pop(sheet, 'debts'),
              ),
              if (app.database.schemaVersion >= 42)
                ListTile(
                  key: const ValueKey('cashier-menu-sale-returns'),
                  leading: const Icon(Icons.assignment_return_outlined),
                  title: Text(tr(sheet, 'm54SaleReturnStock')),
                  onTap: () => Navigator.pop(sheet, 'returns'),
                ),
              FutureBuilder<bool>(
                future: cashShortcut,
                builder: (context, state) =>
                    state.data == true || state.hasError
                    ? ListTile(
                        key: const ValueKey('cashier-drawer'),
                        leading: const Icon(Icons.point_of_sale),
                        title: Text(tr(sheet, 'm53CashDrawer')),
                        onTap: () => Navigator.pop(sheet, 'drawer'),
                      )
                    : const SizedBox.shrink(),
              ),
              FutureBuilder<int>(
                future: manualFlags,
                builder: (context, snapshot) => Column(
                  children: [
                    for (final kind in [
                      ManualFinanceKind.income,
                      ManualFinanceKind.expense,
                    ])
                      if ((snapshot.data ?? 0) & kind.flag != 0)
                        ListTile(
                          leading: Icon(
                            kind.direction > 0
                                ? Icons.south_west
                                : Icons.north_east,
                          ),
                          title: Text(tr(sheet, 'financeName_${kind.name}')),
                          onTap: () => Navigator.pop(sheet, kind.name),
                        ),
                  ],
                ),
              ),
              if (!kIsWeb &&
                  app.database.schemaVersion >= 55 &&
                  app.lanHost.endpoint == null)
                ListTile(
                  leading: const Icon(Icons.lan_outlined),
                  title: Text(tr(sheet, 'm56Lan')),
                  onTap: () => Navigator.pop(sheet, 'warehouse'),
                ),
              ListTile(
                leading: const Icon(Icons.contrast),
                title: Text(tr(sheet, 'appearanceTitle')),
                onTap: () => Navigator.pop(sheet, 'appearance'),
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(tr(sheet, 'language')),
                trailing: const LanguageButton(includeAppearance: false),
              ),
              const CashierLockButton(),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (selection) {
      case 'debts':
        await _open(const ReceivablesScreen());
      case 'returns':
        await _returns();
      case 'drawer':
        await _open(const CashDrawerScreen());
      case 'warehouse':
        if (app.lanHost.endpoint == null) {
          await _open(const LanWarehouseScreen());
        }
      case 'income':
      case 'expense':
        final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ManualFinanceScreen(
              ManualFinanceKind.values.byName(selection!),
              cashier: true,
            ),
          ),
        );
        if (saved == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr(context, 'financeManualSaved'))),
          );
        }
      case 'appearance':
        await _open(const AppearanceScreen());
    }
  }

  PreferredSizeWidget header() => AppBar(
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: name ?? tr(context, 'myStore'),
          child: Text(
            name ?? tr(context, 'myStore'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        Text(
          tr(context, 'm56CashierHeading'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
    toolbarHeight: MediaQuery.textScalerOf(context).scale(34) + 32,
    actionsPadding: const EdgeInsetsDirectional.only(end: 12),
    actions: [
      CashierPrinterButton(
        key: const ValueKey('cashier-printer'),
        style: _cashierControl(context),
      ),
      const SizedBox(width: 4),
      IconButton.outlined(
        style: _cashierControl(context),
        tooltip: tr(context, 'manage'),
        onPressed: _manage,
        icon: const Icon(Icons.settings_outlined),
      ),
      const SizedBox(width: 4),
      IconButton.outlined(
        key: const ValueKey('cashier-more'),
        style: _cashierControl(context),
        tooltip: tr(context, 'm56More'),
        onPressed: _more,
        icon: const Icon(Icons.menu),
      ),
    ],
  );

  Widget _addFirstProduct() => OutlinedButton.icon(
    onPressed: () => _manage(firstProduct: true),
    icon: const Icon(Icons.add),
    label: Text(tr(context, 'storeProfileFirstProduct')),
  );

  Widget _shortcuts() => Wrap(
    spacing: 8,
    children: [
      if (_ui.debts)
        TextButton(
          key: const ValueKey('cashier-receivables'),
          onPressed: () => _open(const ReceivablesScreen()),
          child: Text(tr(context, 'debts')),
        ),
      if (_ui.returns &&
          context.read<AppServices>().database.schemaVersion >= 42)
        TextButton(
          key: const ValueKey('cashier-sale-returns'),
          onPressed: _returns,
          child: Text(tr(context, 'm54SaleReturnStock')),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final snapshot = cart.snapshot;
    if (snapshot?.completedId != null &&
        receipt == null &&
        receiptError == null &&
        !recovering &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _recover(snapshot!);
      });
    }
    if (snapshot?.completedId != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(name ?? tr(context, 'myStore')),
          actions: const [CashierLockButton(), LanguageButton()],
        ),
        body: SafeArea(
          child: receipt == null
              ? Center(
                  child: receiptError == null
                      ? const CircularProgressIndicator()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tr(context, receiptError!)),
                            FilledButton(
                              onPressed: () {
                                setState(() => receiptError = null);
                                _recover(snapshot!);
                              },
                              child: Text(tr(context, 'tryAgain')),
                            ),
                          ],
                        ),
                )
              : ReceiptView(
                  digitalOutput: true,
                  operationalCurrency: true,
                  receipt: receipt!,
                  nextError: cart.error,
                  guidance: SetupHintCard(
                    hint: SetupHint.receipt,
                    message: kIsWeb
                        ? 'storeProfileWebBackupTip'
                        : 'storeProfileFirstReceiptTip',
                  ),
                  recovered: receiptWasRecovered,
                  time: context
                      .read<AppServices>()
                      .management
                      .clock
                      .displayTime(receipt!.createdAt, zone),
                ),
        ),
        bottomNavigationBar: receipt == null
            ? null
            : BottomActionBar(
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: cart.busy
                        ? null
                        : () async {
                            if (await cart.next() && mounted) {
                              setState(() => receipt = null);
                            }
                          },
                    child: Text(tr(context, 'm3NextSale')),
                  ),
                ),
              ),
      );
    }
    if (snapshot != null && !_initialFocusScheduled) {
      _initialFocusScheduled = true;
      _focusSearch();
    }
    return Scaffold(
      appBar: header(),
      body: SafeArea(
        child: snapshot == null
            ? Center(
                child: cart.error == null
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tr(context, cart.error!)),
                          FilledButton(
                            onPressed: cart.open,
                            child: Text(tr(context, 'tryAgain')),
                          ),
                        ],
                      ),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final split = constraints.maxWidth >= 840;
                  // Keep the search sliver in one place as the basket moves.
                  // This keeps its text client and pending pointer events live.
                  return Padding(
                    padding: split ? const EdgeInsets.all(16) : EdgeInsets.zero,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ListView(
                            key: const ValueKey('cashier-products-viewport'),
                            padding: split
                                ? EdgeInsets.zero
                                : const EdgeInsets.all(16),
                            children: [
                              _SearchPane(
                                focusNode: searchFocus,
                                showFavorites: _ui.favorites,
                                favoritesExpanded: _favoritesExpanded,
                                toggleFavorites: _toggleFavorites,
                              ),
                              if (_firstProduct) _addFirstProduct(),
                              _shortcuts(),
                              if (!split) ...[
                                const SizedBox(height: 16),
                                _Basket(snapshot),
                              ],
                            ],
                          ),
                        ),
                        if (split) ...[
                          const SizedBox(width: 24),
                          Expanded(
                            child: SingleChildScrollView(
                              child: _Basket(snapshot),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
      ),
      bottomNavigationBar: snapshot == null
          ? null
          : BottomActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cart.error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        tr(context, cart.error!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final widgets = <Widget>[
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (snapshot.taxIssue case final issue?)
                              Text(
                                '${issue.label} · ${tr(context, issue.message)}',
                              )
                            else if (snapshot.taxBlocked)
                              Text(tr(context, 'taxReviewRequired')),
                            if (snapshot.tax case final tax?)
                              TaxSummaryView(tax),
                            if (snapshot.adminCharge case final charge?)
                              Text(
                                '${charge.rule.label}  ${operationalMoneyLabel(context, charge.amount)}',
                              ),
                            Text(tr(context, 'total')),
                            // Keep the chosen text scale and exact digits. Very
                            // long amounts can scroll horizontally, not shrink.
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Text(
                                operationalMoneyLabel(
                                  context,
                                  snapshot.total.amountMinor,
                                ),
                                softWrap: false,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                          ],
                        ),
                        FilledButton(
                          onPressed:
                              cart.busy ||
                                  snapshot.lines.isEmpty ||
                                  snapshot.unavailable ||
                                  snapshot.taxBlocked
                              ? null
                              : () async {
                                  await cart.refresh();
                                  if (!context.mounted) return;
                                  if (cart.snapshot!.taxBlocked) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr(context, 'taxReviewRequired'),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (cart.snapshot!.hasArchivedProducts) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr(
                                            context,
                                            'productIsArchivedRestoreItFirst',
                                          ),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (cart.snapshot!.missingWholesale) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          tr(
                                            context,
                                            'm31WholesaleUnavailable',
                                          ),
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  if (cart.snapshot!.priceChanged) {
                                    final accept = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: Text(
                                          tr(context, 'm3PricesChanged'),
                                        ),
                                        content: Text(
                                          tr(
                                            context,
                                            'm3AcceptPricesExplanation',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: Text(tr(context, 'cancel')),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: Text(
                                              tr(context, 'm3AcceptPrices'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (accept != true ||
                                        !await cart.acceptPrices() ||
                                        !context.mounted) {
                                      return;
                                    }
                                  }
                                  if (cart.snapshot!.unavailable ||
                                      !context.mounted) {
                                    return;
                                  }
                                  final result =
                                      await Navigator.push<SaleReceipt>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              CheckoutScreen(cart: cart),
                                        ),
                                      );
                                  if (result != null && mounted) {
                                    setState(() {
                                      receipt = result;
                                      receiptWasRecovered = false;
                                    });
                                  }
                                },
                          child: Text(
                            tr(context, cart.busy ? 'loading' : 'pay'),
                          ),
                        ),
                      ];
                      return constraints.maxWidth >= 275 &&
                              MediaQuery.textScalerOf(context).scale(16) <= 28
                          ? Row(
                              children: [
                                Expanded(child: widgets.first),
                                const SizedBox(width: 16),
                                widgets.last,
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: widgets,
                            );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class _SearchPane extends StatefulWidget {
  const _SearchPane({
    required this.focusNode,
    required this.showFavorites,
    required this.favoritesExpanded,
    required this.toggleFavorites,
  });
  final FocusNode focusNode;
  final bool showFavorites;
  final bool favoritesExpanded;
  final VoidCallback toggleFavorites;
  @override
  State<_SearchPane> createState() => _SearchPaneState();
}

class _SearchPaneState extends State<_SearchPane> {
  final inputScope = RouteInputScope();
  final _textClient = GlobalKey();
  late final TextEditingController input;
  late final ProductSearchProvider _search;
  int _inputRevision = 0;
  int? _submittedRevision;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    inputScope.attach(
      context.read<RouteObserver<ModalRoute<dynamic>>?>(),
      ModalRoute.of(context),
    );
  }

  bool _current(void Function() guard) {
    try {
      guard();
      return true;
    } on AppError {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _search = context.read<ProductSearchProvider>();
    input = TextEditingController(text: _search.query);
    focus.addListener(_syncSearchFocus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncSearchFocus();
    });
  }

  void _syncSearchFocus() {
    _search.setQuickSearchFocus(focus.hasFocus);
  }

  FocusNode get focus => widget.focusNode;
  String? addError;
  String? addedProduct;
  Timer? addedNotice;
  Object _searchInteraction = Object();
  bool _startedTyping = false;
  bool _selectingSuggestion = false;

  Future<void> _chooseSuggestion(CashierProduct product) async {
    if (_selectingSuggestion) return;
    _selectingSuggestion = true;
    try {
      await add(product, suggestion: true);
    } finally {
      _selectingSuggestion = false;
    }
  }

  Future<void> submit(String value) async {
    if (value.trim().isEmpty ||
        value != input.text ||
        _submittedRevision == _inputRevision ||
        !inputScope.canReceive) {
      return;
    }
    final guard = inputScope.capture();
    final search = context.read<ProductSearchProvider>();
    final revision = ++_inputRevision;
    _submittedRevision = revision;
    final codeLike = RegExp(
      r'^(?=.*[0-9])[A-Za-z0-9._/-]+$',
    ).hasMatch(value.trim());
    // Consume the text before lookup, so a second suffix cannot resubmit it.
    // A fresh barcode can still arrive while the first lookup is running.
    input.clear();
    final request = search.scan(value, suggestIfNotFound: true);
    final version = search.inputVersion;
    final product = await request;
    if (!mounted || !_current(guard)) return;
    if (product != null) {
      await add(product, version: version, requireIntent: guard);
    } else if (_inputRevision == revision &&
        (search.error != null || codeLike)) {
      cartRejection(search.error ?? 'productNotFound');
    }
    // Keep name searches and failed attempts editable if no newer text arrived.
    if (mounted &&
        _current(guard) &&
        _inputRevision == revision &&
        input.text.isEmpty &&
        (product == null || addError != null)) {
      input.value = TextEditingValue(
        text: value,
        // A new scan replaces a rejected code. Free-text queries stay editable
        // at the end as before.
        selection: codeLike
            ? TextSelection(baseOffset: 0, extentOffset: value.length)
            : TextSelection.collapsed(offset: value.length),
      );
    }
  }

  void cartRejection(String reason) {
    context.read<AppServices>().feedback.emit(OperationFeedback.rejected);
    setState(() {
      addedProduct = null;
      addError = reason;
    });
  }

  Future<void> camera() async {
    if (!inputScope.canReceive) return;
    focus.unfocus();
    final search = context.read<ProductSearchProvider>(),
        cart = context.read<CartProvider>(),
        feedback = context.read<AppServices>().feedback;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          playDefaultSound: false,
          lookup: (code, requireIntent) async {
            if (!mounted) return const BarcodeFeedback('m3OperationFailed');
            final product = await search.scan(code);
            requireIntent();
            if (product == null) {
              feedback.emit(OperationFeedback.rejected);
              return BarcodeFeedback(
                search.error ?? 'productNotFound',
                unknown: search.error == 'productNotFound',
              );
            }
            final version = search.inputVersion;
            final changed = await cart.add(
              product.id,
              requireIntent: requireIntent,
              unit: product.scannedUnit,
            );
            if (changed &&
                mounted &&
                _current(requireIntent) &&
                search.clearAfter(version)) {
              input.clear();
              setState(() => addError = null);
            }
            return BarcodeFeedback(
              changed ? 'm53CameraAdded' : cart.error ?? 'm3OperationFailed',
              success: changed,
              detail: changed
                  ? '${product.displayName} ×1 ${product.scannedUnit?.label ?? ''}'
                        .trimRight()
                  : null,
            );
          },
        ),
      ),
    );
  }

  Future<void> add(
    CashierProduct product, {
    int? version,
    void Function()? requireIntent,
    bool keepSearch = false,
    bool suggestion = false,
  }) async {
    if (requireIntent == null && !inputScope.canReceive) return;
    final guard = requireIntent ?? inputScope.capture();
    if (!_current(guard)) return;
    final cart = context.read<CartProvider>();
    final search = context.read<ProductSearchProvider>();
    final acceptedVersion = version ?? search.inputVersion;
    final app = context.read<AppServices>();
    final query = search.query;
    final databaseGeneration = app.database.generation;
    final interaction = _searchInteraction;
    final learn = suggestion && search.similarIds.contains(product.id);
    final acceptsAlias =
        learn && app.search.aliasLearning.suggested(query, product);
    if (await cart.add(
      product.id,
      requireIntent: guard,
      unit: product.scannedUnit,
    )) {
      if (learn) {
        unawaited(
          app.search.aliasLearning
              .afterAdd(
                query,
                product,
                generation: databaseGeneration,
                interaction: interaction,
                acceptedSuggestion: acceptsAlias,
              )
              .catchError((Object _) {}),
        );
      }
      if (!mounted || !_current(guard)) return;
      addedNotice?.cancel();
      setState(() => addedProduct = product.displayName);
      addedNotice = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => addedProduct = null);
      });
      if (keepSearch) {
        setState(() => addError = null);
        return;
      }
      if (!search.clearAfter(acceptedVersion)) return;
      input.clear();
      setState(() => addError = null);
      focus.requestFocus();
    } else if (mounted &&
        _current(guard) &&
        search.inputVersion == acceptedVersion) {
      setState(() {
        addedProduct = null;
        addError = cart.error;
      });
    }
  }

  @override
  void dispose() {
    addedNotice?.cancel();
    focus.removeListener(_syncSearchFocus);
    _search.setQuickSearchFocus(false);
    inputScope.dispose();
    input.dispose();
    super.dispose();
  }

  Future<void> _deep({EntityId? group}) async {
    final app = context.read<AppServices>();
    if (!inputScope.canReceive || app.database.schemaVersion < 58) return;
    final search = context.read<ProductSearchProvider>();
    final cart = context.read<CartProvider>();
    final query = search.query.trim();
    if (cart.snapshot == null || (query.isEmpty && group == null)) return;
    // The route builder may run later. Capture the immutable entry request
    // before the cashier loses focus and retains its own query and filters.
    final initial = DeepSearchRequest(
      query: query,
      selection: search.filter,
      typoBudget: search.schedule.performance.typoLimit,
    );
    focus.unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ScaffoldMessenger(
          child: DeepCashierSearchScreen(
            global: initial,
            cart: cart,
            group: group,
          ),
        ),
      ),
    );
    if (mounted && inputScope.canReceive) {
      focus.requestFocus();
    }
  }

  Widget _resultPanel(
    BuildContext context,
    ProductSearchProvider search,
    CartProvider cart,
  ) {
    final showDeep =
        search.query.trim().isNotEmpty &&
        context.read<AppServices>().database.schemaVersion >= 58;
    final seeAll = TextButton(
      key: const ValueKey('cashier-deep-search'),
      onPressed: () => _deep(),
      child: Text(tr(context, 'deepSeeAll')),
    );
    if (search.results.isEmpty || search.error != null) {
      return SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                context,
                search.error ??
                    (search.filter.active
                        ? 'selectionNoResults'
                        : 'productNotFound'),
              ),
            ),
            if (showDeep) seeAll,
          ],
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 240),
      child: ListView.builder(
        primary: false,
        shrinkWrap: true,
        itemCount:
            search.results.length +
            (search.hasMore ? 1 : 0) +
            (showDeep ? 1 : 0),
        itemBuilder: (context, position) {
          if (showDeep && position == 0) return seeAll;
          final index = position - (showDeep ? 1 : 0);
          if (index == search.results.length) {
            return TextButton(
              key: const ValueKey('product-search-more'),
              onPressed: search.loadingMore ? null : search.more,
              child: search.loadingMore
                  ? const Center(child: CircularProgressIndicator())
                  : Text(tr(context, 'm53SearchMore')),
            );
          }
          final product = search.results[index];
          final unitMatches = searchedUnits(
            product,
            search.query,
            search.filter,
          );
          final unit = unitMatches.singleOrNull;
          final wanted = unit?.factor ?? 1;
          final inCart =
              cart.snapshot?.lines
                  .where((line) => line.product.id == product.id)
                  .firstOrNull
                  ?.quantity ??
              0;
          final learned =
              search.similarIds.contains(product.id) &&
              context.read<AppServices>().search.aliasLearning.suggested(
                search.query,
                product,
              );
          return ListTile(
            key: ValueKey(product.id),
            title: learned
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '${tr(context, 'm58DidYouMean')} '),
                        TextSpan(
                          text: product.displayName,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                : highlightedProductName(
                    context,
                    product.displayName,
                    search.query,
                  ),
            subtitle: Text(
              ''
              '${search.similarIds.contains(product.id) && !learned ? '${tr(context, 'm58SimilarWords')} · ' : ''}'
              '${unit == null ? operationalMoneyLabel(context, product.price.amountMinor) : '${unit.label} × ${unit.factor} · ${normalCashierUnitPrice(context, product, unit)}'} · ${cashierAvailabilityLabel(context, product, requested: inCart + wanted)}',
            ),
            enabled:
                product.canSell(1) || product.groupWithAlternatives != null,
            onTap: product.canSell(wanted) && !cart.busy
                ? () async {
                    final picked = unitMatches.length > 1
                        ? await chooseCashierUnit(
                            context,
                            product,
                            inCart,
                            options: unitMatches,
                          )
                        : unit;
                    if (!mounted ||
                        (unitMatches.length > 1 && picked == null)) {
                      return;
                    }
                    await _chooseSuggestion(
                      picked == null
                          ? product
                          : product.withSelectedUnit(picked),
                    );
                  }
                : null,
            trailing: Wrap(
              children: [
                _RackInfo(product),
                if (product.saleUnits.isNotEmpty)
                  IconButton(
                    tooltip: tr(context, 'm511SaleUnit'),
                    icon: const Icon(Icons.expand_more),
                    onPressed: cart.busy
                        ? null
                        : () async {
                            final unit = await chooseCashierUnit(
                              context,
                              product,
                              inCart,
                            );
                            if (unit != null && mounted) {
                              await _chooseSuggestion(
                                product.withSelectedUnit(unit),
                              );
                            }
                          },
                  ),
                if (product.groupWithAlternatives case final group?)
                  IconButton(
                    tooltip: tr(context, 'deepLayers'),
                    onPressed: () => _deep(group: group),
                    icon: const Icon(Icons.layers_outlined),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<ProductSearchProvider>();
    final cart = context.watch<CartProvider>();
    final draft = cart.snapshot;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_startedTyping && search.query.trim().isEmpty)
          const SetupHintCard(
            hint: SetupHint.search,
            message: 'storeProfileSearchTip',
          ),
        ListenableBuilder(
          listenable: focus,
          builder: (context, searchField) => Row(
            key: const ValueKey('cashier-search-row'),
            children: [
              if (!focus.hasFocus) ...[
                IconButton.outlined(
                  key: const ValueKey('cashier-camera'),
                  style: _cashierControl(context),
                  tooltip: tr(context, 'm53CameraScan'),
                  onPressed: cart.busy ? null : camera,
                  icon: const Icon(Icons.qr_code_scanner),
                ),
                const SizedBox(width: 4),
              ],
              searchField!,
              if (!focus.hasFocus &&
                  context.read<AppServices>().database.schemaVersion >= 56) ...[
                const SizedBox(width: 4),
                IconButton.outlined(
                  key: const ValueKey('cashier-filter'),
                  style: _cashierControl(
                    context,
                    selected: search.filter.active,
                  ),
                  isSelected: search.filter.active,
                  icon: const Icon(Icons.filter_alt_outlined),
                  selectedIcon: const Badge(
                    child: Icon(Icons.filter_alt_outlined),
                  ),
                  tooltip: tr(
                    context,
                    search.filter.active ? 'selectionActive' : 'selectionTitle',
                  ),
                  onPressed: cart.snapshot == null
                      ? null
                      : () async {
                          FocusScope.of(context).unfocus();
                          final app = context.read<AppServices>();
                          final selected = await showProductSelectionDialog(
                            context,
                            unitUse:
                                context
                                        .read<AppServices>()
                                        .database
                                        .schemaVersion >=
                                    68
                                ? UnitSelectionUse.sale
                                : null,
                            current: search.filter,
                            currency: cart.snapshot!.currency,
                            loadMasters: app.search.filterMasters,
                          );
                          if (mounted && selected != null) {
                            search.setFilter(selected);
                          }
                        },
                ),
              ],
            ],
          ),
          child: Expanded(
            key: const ValueKey('cashier-search-anchor'),
            child: LiveProductOverlay(
              focus: focus,
              restoreOnFocus: true,
              active: !search.scanning && search.query.trim().isNotEmpty,
              loading: search.loading,
              session: _searchInteraction,
              panel: _resultPanel(context, search, cart),
              // Keep the native editable client when the overlay moves its
              // child. Web keeps its browser-managed input lifecycle.
              anchor: KeyedSubtree(
                key: kIsWeb ? null : _textClient,
                child: ManagedTextField(
                  key: const ValueKey('cashier-product-search'),
                  controller: input,
                  focusNode: focus,
                  onTapOutside: (_) => focus.unfocus(),
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  retainFocusOnSubmit: true,
                  onChanged: (value) {
                    _inputRevision++;
                    _searchInteraction = Object();
                    addError = null;
                    if (!_startedTyping && value.trim().isNotEmpty) {
                      setState(() => _startedTyping = true);
                    }
                    search.change(value);
                  },
                  onSubmitted: submit,
                  decoration: InputDecoration(
                    labelText: tr(context, 'nameCodeOrBarcode'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    suffixIcon: search.query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr(context, 'm3ClearSearch'),
                            onPressed: () {
                              _inputRevision++;
                              input.clear();
                              search.change('');
                              setState(() => addError = null);
                              focus.requestFocus();
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (search.filter.active) ...[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InputChip(
              label: Text(tr(context, 'selectionActive')),
              onDeleted: () => search.setFilter(ProductSelectionFilter.none),
              deleteButtonTooltipMessage: tr(context, 'selectionClear'),
            ),
          ),
          Text(tr(context, 'selectionScanHelp')),
        ],
        if (addError != null)
          Text(tr(context, addError!))
        else if (addedProduct case final item?)
          Semantics(
            liveRegion: true,
            child: Text('${tr(context, 'm53CameraAdded')} · $item ×1'),
          ),
        if (search.error case final message?)
          ListenableBuilder(
            listenable: focus,
            builder: (context, _) => focus.hasFocus
                ? const SizedBox.shrink()
                : Text(tr(context, message)),
          ),
        if (search.query.trim().isEmpty && search.filter.active)
          if (search.loading)
            const ProductSearchSkeleton()
          else
            _resultPanel(context, search, cart),
        if (widget.showFavorites &&
            draft != null &&
            context.read<AppServices>().database.schemaVersion >= 51)
          CashierFavoritesBar(
            draft: draft,
            expanded: widget.favoritesExpanded,
            onToggle: widget.toggleFavorites,
            load: context.read<AppServices>().search.favoriteSelection,
            changes: context.read<AppServices>().search.invalidations,
            onAdd: cart.busy
                ? null
                : (product) {
                    focus.unfocus();
                    add(product, keepSearch: true);
                  },
          ),
      ],
    );
  }
}

ButtonStyle _cashierControl(BuildContext context, {bool selected = false}) {
  final colors = Theme.of(context).colorScheme;
  return IconButton.styleFrom(
    minimumSize: const Size.square(48),
    backgroundColor: selected ? colors.secondaryContainer : colors.surface,
    side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    ),
  );
}

class _CartPriceLabel extends StatelessWidget {
  const _CartPriceLabel({
    required this.line,
    required this.cart,
    required this.provider,
    this.style,
  });
  final CartLine line;
  final CartSnapshot cart;
  final CartProvider provider;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final wholesale =
        cart.legacyWholesale && line.product.wholesalePrice != null;
    final priced = cart.adaptiveQuote?.lines[line.product.id.value];
    final hasMenu =
        cart.supportsPriceChoice &&
        (wholesale ||
            cart.adaptiveQuote?.category != null ||
            line.priceChoice != CartPriceChoice.automatic ||
            (priced?.discount ?? 0) > 0 ||
            (priced?.item.tiers.isNotEmpty ?? false) ||
            line.unitSelections.any((part) => part.unit.priceMinor != null) ||
            line.product.promotion != null ||
            cart.giftSuggestions.any(
              (gift) => gift.sku == line.product.id.value,
            ));
    final active = switch (line.priceChoice) {
      CartPriceChoice.general => tr(context, 'm512General'),
      CartPriceChoice.retail => tr(context, 'm512Retail'),
      CartPriceChoice.automatic
          when line.pricingMode == PricingMode.wholesale =>
        tr(context, 'm31Wholesale'),
      CartPriceChoice.automatic
          when line.adaptiveSources.contains(AdaptivePriceSource.category) =>
        cart.adaptiveQuote?.category?.name ?? tr(context, 'm512Automatic'),
      CartPriceChoice.automatic
          when line.adaptiveSources.contains(AdaptivePriceSource.wholesale) =>
        tr(context, 'm510TieredWholesale'),
      CartPriceChoice.automatic => tr(context, 'm512Automatic'),
    };
    final label = line.unitSelections.isNotEmpty
        ? line.unitSummary
        : '${line.quantity} × ${operationalMoneyLabel(context, line.adaptive ? line.product.price.amountMinor : line.acceptedPrice.amountMinor, currency: cart.currency)}';
    if (!hasMenu) return Text(label, style: style);
    return PopupMenuButton<({CartPriceChoice choice, bool wholesale})>(
      key: ValueKey('cart-price-choice-${line.product.id.value}'),
      enabled: !provider.busy,
      tooltip: tr(context, 'm512PriceChoice'),
      onSelected: (option) => provider.priceChoice(
        line.product.id,
        option.choice,
        wholesale: option.wholesale,
      ),
      itemBuilder: (context) => [
        for (final (choice, key) in [
          (CartPriceChoice.automatic, 'm512Automatic'),
          (CartPriceChoice.general, 'm512General'),
          (CartPriceChoice.retail, 'm512Retail'),
        ])
          PopupMenuItem(
            value: (choice: choice, wholesale: false),
            child: Text(tr(context, key)),
          ),
        if (wholesale)
          PopupMenuItem(
            value: (choice: CartPriceChoice.automatic, wholesale: true),
            child: Text(tr(context, 'm31Wholesale')),
          ),
        if (cart.loyalty?.program.points.enabled == true)
          PopupMenuItem(
            enabled: false,
            child: Text(tr(context, 'm512RetailHelp')),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text('$label · $active', style: style)),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }
}

class _RackInfo extends StatelessWidget {
  const _RackInfo(this.product);
  final CashierProduct product;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr(context, 'm56RackInfo'),
    icon: const Icon(Icons.info_outline),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(product.displayName),
        content: Text(
          product.attributes.shelf ?? tr(context, 'm56RackUnavailable'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'close')),
          ),
        ],
      ),
    ),
  );
}

class _Basket extends StatelessWidget {
  const _Basket(this.cart);
  final CartSnapshot cart;
  @override
  Widget build(BuildContext context) {
    final provider = context.read<CartProvider>();
    Future<void> remove({CartLine? line}) async {
      if (line == null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr(context, 'm3ClearCart')),
            content: Text(tr(context, 'm3ClearCartExplanation')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'm3ClearCart')),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
      if (await provider.remove(productId: line?.product.id) &&
          context.mounted) {
        final removedToken = provider.undoToken;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            content: LocalizedNotice(
              messageKey: 'm3CartRemoved',
              onUndo: removedToken == null
                  ? null
                  : () => provider.undo(token: removedToken),
              undoChanges: provider,
              canUndo: removedToken == null
                  ? null
                  : () => provider.canUndo(removedToken),
              expiresIn: removedToken == null
                  ? null
                  : provider.undoRemaining(removedToken),
            ),
          ),
        );
      }
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detailStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                tr(context, 'shoppingList'),
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (cart.lines.isNotEmpty)
              TextButton(
                onPressed: provider.busy ? null : () => remove(),
                child: Text(tr(context, 'm3ClearCart')),
              ),
          ],
        ),
        if (cart.showMemberPicker || !cart.supportsPriceChoice && cart.adaptive)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.person_outline),
              label: Text(
                [
                  cart.input.customer.id == null && !cart.input.memberPrepared
                      ? tr(context, 'm510MemberChoose')
                      : cart.input.customer.name,
                  ?cart.adaptiveQuote?.category?.name,
                  ?cart.loyalty?.member?.tier?.tier?.name,
                  if (cart.loyalty?.program.points.enabled == true &&
                      cart.loyalty?.member != null)
                    '${tr(context, 'm512Available')} ${cart.loyalty!.member!.balance.clamp(0, 9007199254740991)}',
                ].join(' · '),
              ),
              onPressed: provider.busy
                  ? null
                  : () async {
                      final choice = await pickCashierMember(context, cart);
                      if (choice != null && context.mounted) {
                        await provider.selectMember(choice);
                      }
                    },
            ),
          ),
        if (cart.adaptive) ...[
          if (cart.adaptiveQuote case final quote? when cart.priceChanged)
            Text(
              '${tr(context, 'm510UpdatePrice')} · ${operationalMoneyLabel(context, quote.net, currency: cart.currency)}',
            ),
          for (final suggestion in cart.giftSuggestions)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.card_giftcard),
                label: Text(
                  '${tr(context, 'm510AddGift')} · ${suggestion.units} × ${suggestion.product} · ${suggestion.label}',
                ),
                onPressed: provider.busy
                    ? null
                    : () => provider.gift(
                        EntityId(suggestion.sku),
                        suggestion.units,
                      ),
              ),
            ),
        ],
        if (cart.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr(context, 'm56EmptyBasket'), style: detailStyle),
          ),
        for (final line in cart.lines)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: InkWell(
              key: ValueKey('cart-row-${line.product.id.value}'),
              borderRadius: BorderRadius.circular(15),
              onTap: provider.busy ? null : () => provider.add(line.product.id),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          line.product.displayName,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          operationalMoneyLabel(
                            context,
                            line.total.amountMinor,
                            currency: cart.currency,
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    ProductAttributesView(
                      currency: cart.currency,
                      attributes: line.product.attributes,
                      showShelf: false,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _CartPriceLabel(
                            line: line,
                            cart: cart,
                            provider: provider,
                            style: detailStyle,
                          ),
                        ),
                        _RackInfo(line.product),
                      ],
                    ),
                    if (line.adaptive && line.discountMinor > 0)
                      Text(
                        [
                          ...line.adaptiveLabels,
                          if (line.adaptiveSources.contains(
                            AdaptivePriceSource.wholesale,
                          ))
                            tr(context, 'm510TieredWholesale'),
                          '${tr(context, 'm510Savings')} ${operationalMoneyLabel(context, line.discountMinor, currency: cart.currency)}',
                        ].join(' · '),
                        style: detailStyle?.copyWith(color: colors.primary),
                      ),
                    if (line.acceptedPromotion case final promotion?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${promotion.name} · ${tr(context, 'm52Gross')} ${operationalMoneyLabel(context, line.gross.amountMinor, currency: cart.currency)} · ${tr(context, 'm52Discount')} ${operationalMoneyLabel(context, line.discountMinor, currency: cart.currency)}',
                          style: detailStyle?.copyWith(color: colors.primary),
                        ),
                      ),
                    if (line.missingWholesale) ...[
                      Text(tr(context, 'm31WholesaleUnavailable')),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: provider.busy
                              ? null
                              : () => cart.supportsPriceChoice
                                    ? provider.priceChoice(
                                        line.product.id,
                                        CartPriceChoice.retail,
                                      )
                                    : provider.pricing(
                                        line.product.id,
                                        PricingMode.retail,
                                      ),
                          child: Text(tr(context, 'm31UseRetail')),
                        ),
                      ),
                    ] else if (line.priceChanged)
                      Text(
                        '${tr(context, 'm3PricesChanged')}: ${operationalMoneyLabel(context, line.currentPrice!.amountMinor, currency: cart.currency)}',
                      ),
                    if (line.product.archived)
                      Text(tr(context, 'productIsArchivedRestoreItFirst'))
                    else if (line.unitsChanged)
                      Text(tr(context, 'm511UnitChanged'))
                    else if (line.unavailable)
                      Text(tr(context, 'insufficientSaleableStock')),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (!cart.supportsPriceChoice &&
                            !line.adaptive &&
                            line.product.wholesalePrice != null)
                          Tooltip(
                            message: tr(context, 'm31WholesalePerBase'),
                            child: FilterChip(
                              label: Text(tr(context, 'm31Wholesale')),
                              selected:
                                  line.pricingMode == PricingMode.wholesale,
                              onSelected: provider.busy
                                  ? null
                                  : (selected) => provider.pricing(
                                      line.product.id,
                                      selected
                                          ? PricingMode.wholesale
                                          : PricingMode.retail,
                                    ),
                            ),
                          ),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (line.unitSelections.isEmpty)
                              IconButton(
                                tooltip: tr(context, 'm3Decrease'),
                                onPressed: provider.busy
                                    ? null
                                    : () {
                                        if (line.quantity == 1) {
                                          remove(line: line);
                                        } else {
                                          provider.quantity(
                                            line.product.id,
                                            line.quantity - 1,
                                          );
                                        }
                                      },
                                icon: const Icon(Icons.remove),
                              ),
                            TextButton(
                              onPressed: provider.busy
                                  ? null
                                  : () async {
                                      final units = line.product.saleUnits;
                                      if (units.isNotEmpty ||
                                          line.unitSelections.isNotEmpty) {
                                        final mix =
                                            await showDialog<CashierUnitMix>(
                                              context: context,
                                              builder: (_) =>
                                                  CashierUnitMixEditor(
                                                    line: line,
                                                    units: units,
                                                  ),
                                            );
                                        if (mix != null) {
                                          await provider.setComposition(
                                            line.product.id,
                                            cart.revision,
                                            mix.base,
                                            mix.selections,
                                          );
                                        }
                                        return;
                                      }
                                      final value = await showDialog<int>(
                                        context: context,
                                        builder: (_) =>
                                            _QuantityDialog(line.quantity),
                                      );
                                      if (value != null) {
                                        await provider.quantity(
                                          line.product.id,
                                          value,
                                        );
                                      }
                                    },
                              child: Text(
                                line.product.saleUnits.isNotEmpty ||
                                        line.unitSelections.isNotEmpty
                                    ? tr(context, 'm511EditUnit')
                                    : line.quantity.toString(),
                              ),
                            ),
                            if (line.unitSelections.isEmpty)
                              IconButton(
                                tooltip: tr(context, 'm3Increase'),
                                onPressed: provider.busy
                                    ? null
                                    : () => provider.quantity(
                                        line.product.id,
                                        line.quantity + 1,
                                      ),
                                icon: const Icon(Icons.add),
                              ),
                            TextButton(
                              onPressed: provider.busy
                                  ? null
                                  : () => remove(line: line),
                              child: Text(tr(context, 'delete')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog(this.quantity);
  final int quantity;
  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final controller = TextEditingController(
    text: widget.quantity.toString(),
  );
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm3Quantity')),
    content: ManagedTextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: tr(context, 'm3Quantity'),
        errorText: error == null ? null : tr(context, error!),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: () {
          final quantity = int.tryParse(controller.text);
          if (quantity != null && quantity > 0) {
            Navigator.pop(context, quantity);
          } else {
            setState(() => error = 'checkQuantityAmountAndDateUseWhole');
          }
        },
        child: Text(tr(context, 'save')),
      ),
    ],
  );
}
