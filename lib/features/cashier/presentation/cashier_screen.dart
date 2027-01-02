import '../../product_photos/presentation/product_photo_view.dart';
import '../../finance/application/finance_service.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../tax/presentation/tax_summary_view.dart';
import 'cashier_member_picker.dart';
import '../../pricing/domain/pricing_models.dart';
import '../../management/application/management_service.dart'
    show PinFreeRoleAccess;
import '../../management/presentation/management_session_provider.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../lan/presentation/lan_warehouse_screen.dart';
import '../../attendance/presentation/attendance_quick_screen.dart';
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
import '../../../app/skybee_colors.dart';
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

part 'cashier_basket.dart';
part 'cashier_payment_actions.dart';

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
        final ready = context.select<CartProvider, bool>(
          (cart) =>
              cart.snapshot != null &&
              cart.snapshot!.completedId == null &&
              !cart.busy,
        );
        return AutomaticBackupPrompt(
          available: ready && !context.read<AppServices>().cashierLock.locked,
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
  bool _showExpiry = false;
  late final StreamSubscription<Object?> _expiryRestore;
  StoreUiPreferences _ui = const StoreUiPreferences();

  String zone = 'Asia/Jakarta';
  SaleReceipt? receipt;
  bool receiptWasRecovered = false;
  String? receiptError;
  bool recovering = false;
  bool _initialFocusScheduled = false;
  bool _openingPayment = false;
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
    _expiryRestore.cancel();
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
      (_) => unawaited(_refreshPricing(warmSearch: true)),
    );
    _expiryRestore = context.read<AppServices>().database.replacements.listen((
      _,
    ) {
      unawaited(_preferences());
    });
    unawaited(_preferences());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ProductSearchProvider>().refresh();
      unawaited(_refreshPricing());
    }
  }

  Future<void> _refreshPricing({bool warmSearch = false}) async {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final cart = context.read<CartProvider>();
    if (!cart.busy &&
        cart.snapshot?.adaptive == true &&
        cart.snapshot?.completedId == null) {
      await cart.refresh();
    }
    if (warmSearch &&
        mounted &&
        (ModalRoute.of(context)?.isCurrent ?? false) &&
        !cart.busy &&
        !context.read<ProductSearchProvider>().schedule.busy) {
      await context.read<AppServices>().search.refreshPopularityWhenIdle();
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
      var showExpiry = _showExpiry;
      try {
        ui = await service.storeUiPreferences();
        showExpiry = (await service.featurePolicy()).expiry;
        firstProduct = await service.firstProductNeeded();
      } on Object {
        // Keep the shop title usable if the display preference is unavailable.
      }
      if (mounted) {
        setState(() {
          _ui = ui;
          _firstProduct = firstProduct;
          _showExpiry = showExpiry;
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
    final role = await chooseManagementRole(context);
    if (!mounted || role == null) return;
    if (await services.management.allowsPinFreeRoleEntry(role)) {
      if (!mounted) return;
      unlocked = await context
          .read<ManagementSessionProvider>()
          .enterPinFreeRole(role);
    } else {
      final configured = await services.management.isConfigured;
      if (!mounted) return;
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
              const AttendanceShortcut(),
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

  PreferredSizeWidget header({bool primary = true}) => AppBar(
    key: const ValueKey('cashier-main-header'),
    primary: primary,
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

  Future<void> _openPayment(CartProvider cart) async {
    if (_openingPayment || cart.busy) return;
    _openingPayment = true;
    final route = ModalRoute.of(context);
    try {
      final refreshed = await cart.refresh();
      if ((!refreshed && cart.checkoutAttempt == null) ||
          !mounted ||
          route?.isCurrent == false) {
        return;
      }
      final draft = cart.snapshot!;
      final checking = cart.checkoutAttempt != null;
      if (draft.completedId != null) return;
      final error = draft.taxBlocked
          ? 'taxReviewRequired'
          : draft.hasArchivedProducts
          ? 'productIsArchivedRestoreItFirst'
          : draft.missingWholesale
          ? 'm31WholesaleUnavailable'
          : null;
      if (error != null && !checking) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, error))));
        return;
      }
      if (!checking &&
          draft.priceChanged &&
          !await reviewCheckoutPrices(context, cart)) {
        return;
      }
      if (!mounted ||
          route?.isCurrent == false ||
          (!checking && cart.snapshot!.unavailable)) {
        return;
      }
      final result = await Navigator.push<SaleReceipt>(
        context,
        MaterialPageRoute(builder: (_) => CheckoutScreen(cart: cart)),
      );
      if (result != null && mounted) {
        setState(() {
          receipt = result;
          receiptWasRecovered = false;
        });
      }
    } finally {
      _openingPayment = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartProvider>();
    // Search layout and focus follow the route stage. Cart contents and
    // mutation status belong to the basket and payment controls below.
    final showingReceipt = receipt != null;
    final stage = context.select((CartProvider cart) {
      final draft = cart.snapshot;
      final completed = draft?.completedId;
      return (
        ready: draft != null,
        completed: completed,
        error: draft == null || completed != null || showingReceipt
            ? cart.error
            : null,
        busy: (completed != null || showingReceipt) && cart.busy,
      );
    });
    final snapshot = cart.snapshot;
    if (stage.completed != null &&
        receipt == null &&
        receiptError == null &&
        !recovering &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _recover(snapshot!);
      });
    }
    if (stage.completed != null || receipt != null) {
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
                  nextError: stage.error,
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
                    onPressed: stage.busy
                        ? null
                        : () async {
                            if (cart.snapshot?.completedId != receipt?.id &&
                                !await cart.refresh()) {
                              return;
                            }
                            if (cart.snapshot?.completedId == receipt?.id &&
                                await cart.next() &&
                                mounted) {
                              setState(() => receipt = null);
                            }
                          },
                    child: Text(tr(context, 'm3NextSale')),
                  ),
                ),
              ),
      );
    }
    if (stage.ready && !_initialFocusScheduled) {
      _initialFocusScheduled = true;
      _focusSearch();
    }
    return Scaffold(
      appBar: stage.ready ? null : header(),
      body: SafeArea(
        child: !stage.ready
            ? Center(
                child: stage.error == null
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tr(context, stage.error!)),
                          FilledButton(
                            onPressed: cart.open,
                            child: Text(tr(context, 'tryAgain')),
                          ),
                        ],
                      ),
              )
            : NestedScrollView(
                key: const ValueKey('cashier-header-viewport'),
                // The outer header has no floating extent. Reverse movement
                // exhausts the basket before revealing the toolbar.
                headerSliverBuilder: (_, _) => [
                  SliverToBoxAdapter(child: header(primary: false)),
                ],
                body: _SearchPane(
                  focusNode: searchFocus,
                  showFavorites: _ui.favorites,
                  showExpiry: _showExpiry,
                  favoritesExpanded: _favoritesExpanded,
                  toggleFavorites: _toggleFavorites,
                  shortcuts: [
                    if (_firstProduct) _addFirstProduct(),
                    _shortcuts(),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: stage.ready
          ? _CashierPaymentActions(onPay: () => _openPayment(cart))
          : null,
    );
  }
}

class _SearchPane extends StatefulWidget {
  const _SearchPane({
    required this.focusNode,
    required this.showFavorites,
    required this.showExpiry,
    required this.favoritesExpanded,
    required this.toggleFavorites,
    required this.shortcuts,
  });
  final FocusNode focusNode;
  final bool showFavorites, showExpiry;
  final bool favoritesExpanded;
  final VoidCallback toggleFavorites;
  final List<Widget> shortcuts;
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
            showExpiry: widget.showExpiry,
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
            title: ProductPhotoTitle(
              product.id.value,
              size: 38,
              searchResult: true,
              child: learned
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
            ),
            subtitle: Text(
              ''
              '${search.similarIds.contains(product.id) && !learned ? '${tr(context, 'm58SimilarWords')} · ' : ''}'
              '${unit == null ? operationalMoneyLabel(context, product.price.amountMinor) : '${unit.label} × ${unit.factor} · ${normalCashierUnitPrice(context, product, unit)}'} · ${cashierAvailabilityLabel(context, product, requested: inCart + wanted, showExpiry: widget.showExpiry)}',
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
    final cart = context.read<CartProvider>();
    final (draft, busy) = context.select(
      (CartProvider cart) => (cart.snapshot, cart.busy),
    );
    // Search stays mounted above the inner viewport, with one input client
    // for typing, overlay results and repeated hardware scans.
    final controls = ListenableBuilder(
      listenable: focus,
      builder: (context, searchField) => Row(
        key: const ValueKey('cashier-search-row'),
        children: [
          if (!focus.hasFocus) ...[
            IconButton.outlined(
              key: const ValueKey('cashier-camera'),
              style: _cashierControl(context),
              tooltip: tr(context, 'm53CameraScan'),
              onPressed: busy ? null : camera,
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
              style: _cashierControl(context, selected: search.filter.active),
              isSelected: search.filter.active,
              icon: const Icon(Icons.filter_alt_outlined),
              selectedIcon: const Badge(child: Icon(Icons.filter_alt_outlined)),
              tooltip: tr(
                context,
                search.filter.active ? 'selectionActive' : 'selectionTitle',
              ),
              onPressed: draft == null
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
                        currency: draft.currency,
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
    );
    final supplemental = <Widget>[
      if (_startedTyping && search.query.trim().isEmpty)
        const SetupHintCard(
          hint: SetupHint.search,
          message: 'storeProfileSearchTip',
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
        Semantics(
          liveRegion: true,
          child: Text(
            tr(context, addError!),
            style: TextStyle(color: SkyBeeColors.of(context).danger.ink),
          ),
        )
      else if (addedProduct case final item?)
        Semantics(
          liveRegion: true,
          child: Text(
            '${tr(context, 'm53CameraAdded')} · $item ×1',
            style: TextStyle(color: SkyBeeColors.of(context).success.ink),
          ),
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
          onAdd: busy
              ? null
              : (product) {
                  focus.unfocus();
                  add(product, keepSearch: true);
                },
        ),
      ...widget.shortcuts,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= 840;
        final padding = EdgeInsets.fromLTRB(16, 12, 16, split ? 16 : 0);
        return Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // At large text sizes the keyboard can leave less space
                    // than the preferred row height. Give the field the same
                    // height bound as the viewport so it can lay out within it.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.deflate(padding).maxHeight,
                      ),
                      child: controls,
                    ),
                    Expanded(
                      child: ListView(
                        key: const ValueKey('cashier-products-viewport'),
                        primary: !split,
                        padding: const EdgeInsets.only(top: 8, bottom: 16),
                        children: [
                          ...supplemental,
                          if (!split) ...[
                            const SizedBox(height: 8),
                            const _Basket(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (split) ...[
                const SizedBox(width: 24),
                const Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey('cashier-basket-viewport'),
                    primary: true,
                    padding: EdgeInsets.only(bottom: 16),
                    child: _Basket(),
                  ),
                ),
              ],
            ],
          ),
        );
      },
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
