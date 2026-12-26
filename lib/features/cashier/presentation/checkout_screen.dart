import '../../tax/presentation/tax_summary_view.dart';
import '../../payments/domain/payment_rules.dart';
import 'cashier_member_picker.dart';
import '../../loyalty/presentation/cashier_redemption.dart';
import '../../../core/domain/value_types.dart' show CurrencyPolicy, Money;
import '../../cashier_lock/presentation/cashier_lock_button.dart';
import '../../members/domain/member_models.dart';
import '../../../core/presentation/form_exit_guard.dart';
import 'dart:async';
import 'dart:typed_data';
import 'cash_pad.dart';
import '../../management/presentation/managed_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/contact_output_link.dart';
import '../../../l10n/localization.dart';
import '../../settings/presentation/language_button.dart';
import 'cart_provider.dart';
import 'checkout_provider.dart';
import 'checkout_member_form.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/presentation/setup_hint.dart';
import '../domain/checkout_settlement.dart';
import '../domain/cashier_models.dart';
import '../domain/tender_draft.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../backup/presentation/automatic_backup_status.dart';
import '../../../core/domain/app_error.dart';

/// The same review is used from the basket and a stale payment form.
Future<bool> reviewCheckoutPrices(
  BuildContext context,
  CartProvider cart,
) async {
  final previous = cart.snapshot!;
  final CartSnapshot proposed;
  try {
    proposed = await cart.service.previewPrices(previous.id, previous.revision);
  } on Object catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, safeError(error)))));
    }
    return false;
  }
  if (!context.mounted) return false;
  final oldRules = previous.lines.expand((line) => line.adaptiveLabels).toSet();
  final newRules = proposed.lines.expand((line) => line.adaptiveLabels).toSet();
  final changedRules = {
    ...oldRules.difference(newRules),
    ...newRules.difference(oldRules),
  };
  String money(int minor) =>
      operationalMoneyLabel(context, minor, currency: previous.currency);
  final delta = proposed.total.amountMinor - previous.total.amountMinor;
  final accept = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(tr(dialog, 'm3PricesChanged')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(dialog, 'checkoutBeforeCashRounding')),
            Text(
              '${tr(dialog, 'checkoutPreviousTotal')} ${money(previous.total.amountMinor)}',
            ),
            Text(
              '${tr(dialog, 'checkoutUpdatedTotal')} ${money(proposed.total.amountMinor)}',
            ),
            Text(
              '${tr(dialog, 'checkoutPriceDifference')} ${delta < 0
                  ? '−'
                  : delta > 0
                  ? '+'
                  : ''}${money(delta.abs())}',
            ),
            if (changedRules.isNotEmpty) Text(changedRules.join(' · ')),
            if (proposed.taxIssue case final issue?)
              Text('${issue.label} · ${tr(dialog, issue.message)}')
            else if (proposed.taxBlocked)
              Text(tr(dialog, 'taxReviewRequired')),
            Text(tr(dialog, 'm3AcceptPricesExplanation')),
            if (previous.input.externalPayments.isNotEmpty ||
                (previous.input.tender?.amountMinor ?? 0) > 0)
              Text(tr(dialog, 'checkoutReviewReceivedPayment')),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(tr(dialog, 'cancel')),
        ),
        FilledButton(
          onPressed: proposed.taxBlocked
              ? null
              : () => Navigator.pop(dialog, true),
          child: Text(tr(dialog, 'm3AcceptPrices')),
        ),
      ],
    ),
  );
  if (accept != true || !context.mounted) return false;
  final accepted = await cart.acceptPrices(reviewed: proposed);
  if (cart.error case final message? when !accepted && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr(context, message))));
  }
  return accepted;
}

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key, required this.cart});
  final CartProvider cart;
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider<CartProvider>.value(value: cart),
      ChangeNotifierProvider(
        create: (_) => CheckoutProvider(
          cart,
          context.read<AppServices>().cart,
          context.read<AppServices>().checkout,
          quickCash: context.read<AppServices>().quickCash,
          phoneRegion: context.read<AppServices>().settings.phoneRegion,
          drawer: context.read<AppServices>().cashDrawer,
          roundingService: context.read<AppServices>().cashRounding,
          paymentActivity: context
              .read<AutomaticBackupStatus?>()
              ?.scheduler
              .signals
              .payment,
        )..loadAmounts(),
      ),
    ],
    child: const _CheckoutForm(),
  );
}

class _CheckoutForm extends StatefulWidget {
  const _CheckoutForm();
  @override
  State<_CheckoutForm> createState() => _CheckoutFormState();
}

class _CheckoutFormState extends State<_CheckoutForm>
    with WidgetsBindingObserver {
  Timer? timer;
  int generation = 0;
  List<MemberProfile> suggestions = const [];
  final externalAmount = MoneyEditingController();
  final cashAmount = MoneyEditingController();
  int _cashEditGeneration = 0;
  final cashEditorFocus = FocusNode();
  late final TenderDraft _externalDigits;
  bool _split = false, _externalTarget = false, _allDebt = false;
  ({int? minor, String locale})? _cashDisplay;
  bool _initialized = false;
  String? _automaticReceiptCheck;
  Future<Uint8List?>? qrImage;
  bool amountLoaded = false;
  final memberQuery = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cashEditorFocus.addListener(() {
      if (mounted && !cashEditorFocus.hasFocus) {
        setState(() => _cashDisplay = null);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final form = context.read<CheckoutProvider>();
      if (!form.submitting) unawaited(form.cart.refresh());
      form.loadDrawerContext();
      form.loadRounding();
    }
  }

  void clearMemberSuggestions() {
    timer?.cancel();
    generation++;
    setState(() => suggestions = const []);
  }

  void search(String query) {
    final form = context.read<CheckoutProvider>();
    clearMemberSuggestions();
    final version = generation;
    if (query.trim().isEmpty) return;
    timer = Timer(const Duration(milliseconds: 275), () async {
      try {
        final records = await context.read<AppServices>().members.forCheckout(
          form.cart.snapshot!.id,
          query: query,
          pageSize: 10,
        );
        if (mounted &&
            version == generation &&
            form.needsMember &&
            (ModalRoute.of(context)?.isCurrent ?? false)) {
          setState(() => suggestions = records.items);
        }
      } on Object {
        /* Optional suggestion failure never merges a customer. */
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    generation++;
    externalAmount.dispose();
    cashAmount.dispose();
    cashEditorFocus.dispose();
    memberQuery.dispose();
    super.dispose();
  }

  Future<void> _createMember(CheckoutProvider form) async {
    clearMemberSuggestions();
    final draftId = form.cart.snapshot!.id;
    final value = await Navigator.of(context).push<MemberInput>(
      MaterialPageRoute(
        builder: (_) => CheckoutMemberForm(
          validate: (input) => form.service.prepareMember(draftId, input),
          phoneOptional: form.memberPhoneOptional,
        ),
      ),
    );
    if (!mounted || value == null || form.cart.snapshot?.id != draftId) return;
    memberQuery.clear();
    if (form.cart.snapshot!.supportsPriceChoice) {
      await form.linkChoice(
        CustomerChoice(
          name: value.name,
          phone: value.phone,
          address: value.address,
          prepared: true,
        ),
      );
    } else {
      form.preparedMember(value);
    }
  }

  void _initialize(CheckoutProvider form) {
    if (_initialized) return;
    _initialized = true;
    final currency = form.cart.snapshot!.currency;
    _externalDigits = TenderDraft(currency);
    final existing = form.nonCash?.amount;
    if (existing != null) {
      _externalDigits.manualAmount(existing);
      _split =
          (form.tender?.amountMinor ?? 0) > 0 ||
          form.externalShortfall ||
          form.additionalPayments.isNotEmpty;
    }
    _allDebt = form.mode == PaymentMode.debt;
  }

  void _externalKey(CheckoutProvider form, String key) {
    final method = form.nonCashMethod;
    if (method == null || form.lockedQris) return;
    try {
      _externalDigits.key(key);
      final amount = _externalDigits.money;
      final codec = moneyCodec(context, currency: form.cart.snapshot!.currency);
      externalAmount.codec = codec;
      externalAmount.text = amount == null
          ? ''
          : codec.format(amount, label: false);
      form.editNonCash(method, amount);
    } on Object {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'm3InvalidPayment'))));
    }
  }

  Widget _target({
    required Key key,
    required String label,
    required String amount,
    required bool selected,
    required VoidCallback? onPressed,
  }) => Semantics(
    selected: selected,
    child: OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        alignment: AlignmentDirectional.centerStart,
        side: selected
            ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            Text(amount, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    ),
  );

  Widget _cashField(CheckoutProvider form) {
    final currency = form.cart.snapshot!.currency;
    final codec = moneyCodec(context, currency: currency);
    final display = form.digits.display(codec.locale, operational: true);
    if (!form.quickMode) {
      return _target(
        key: const ValueKey('cash-tender'),
        label: tr(context, 'm51Tender'),
        amount: display,
        selected: !_externalTarget,
        onPressed: form.submitting
            ? null
            : () => setState(() => _externalTarget = false),
      );
    }
    final reset = _cashEditGeneration != form.cashEditGeneration;
    _cashEditGeneration = form.cashEditGeneration;
    final proof = (minor: form.tender?.amountMinor, locale: codec.locale);
    if (reset || proof != _cashDisplay) {
      _cashDisplay = proof;
      if (reset || !cashEditorFocus.hasFocus) {
        cashAmount.codec = codec;
        cashAmount.text = form.tender == null
            ? ''
            : codec.format(form.tender!, label: false);
      }
    }
    return MoneyField(
      key: const ValueKey('cash-tender'),
      controller: cashAmount,
      focusNode: cashEditorFocus,
      label: tr(context, 'm51Tender'),
      currency: currency,
      enabled: !form.submitting,
      onChanged: (_) => form.editCash(cashAmount.canonicalMoney),
    );
  }

  Widget externalPayment(CheckoutProvider form) {
    final cart = form.cart.snapshot!;
    final method = form.nonCashMethod;
    final selected = form.nonCash;
    if (!amountLoaded) {
      amountLoaded = true;
      final codec = moneyCodec(context, currency: cart.currency);
      externalAmount.codec = codec;
      if (selected != null) {
        externalAmount.text = codec.format(selected.amount, label: false);
      }
    }
    final over = form.externalMinor > cart.total.amountMinor;
    final choices = <PaymentInstrument>[
      for (final choice in form.methods)
        if (choice.kind != PaymentKind.qris ||
            form.shortcuts.qris ||
            form.retainedQris && choice.id == 'qris')
          choice,
      if (form.methodId case final id?
          when !form.methods.any((m) => m.id == id))
        id == 'qris'
            ? PaymentInstrument.qris
            : PaymentInstrument(
                id: id,
                name: tr(context, 'm513UnavailableMethod'),
                kind: PaymentKind.values.byName(method!.name),
                active: false,
              ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey(
            _split
                ? 'checkout-method-split'
                : _allDebt
                ? 'checkout-method-debt'
                : 'checkout-method-${form.methodId}',
          ),
          initialValue: _allDebt
              ? 'debt'
              : _split
              ? 'split'
              : form.methodId ?? 'cash',
          isExpanded: true,
          itemHeight: null,
          decoration: InputDecoration(
            labelText: tr(context, 'm54CheckoutMethod'),
          ),
          items: [
            DropdownMenuItem(
              value: 'cash',
              child: Text(tr(context, 'm56CashOnly')),
            ),
            for (final choice in choices)
              DropdownMenuItem(
                value: choice.id,
                enabled: choice.active,
                child: Text(
                  _methodName(context, choice),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            DropdownMenuItem(
              value: 'split',
              child: Text(tr(context, 'm56Split')),
            ),
            if (form.shortcuts.credit || _allDebt)
              DropdownMenuItem(
                value: 'debt',
                child: Text(tr(context, 'm571CreditOption')),
              ),
          ],
          onChanged: form.submitting || form.lockedQris || !form.methodsReady
              ? null
              : (value) {
                  setState(() {
                    _split = value == 'split';
                    _allDebt = value == 'debt';
                    _externalTarget = false;
                    qrImage = null;
                  });
                  if (_allDebt) {
                    form.selectMode(PaymentMode.debt);
                    return;
                  }
                  if (value == 'cash') {
                    externalAmount.clear();
                    _externalDigits.clear();
                    form.selectCash();
                    return;
                  }
                  final chosen = _split
                      ? choices
                                .where(
                                  (item) =>
                                      item.id == form.methodId && item.active,
                                )
                                .firstOrNull ??
                            PaymentInstrument.transfer
                      : choices.singleWhere((item) => item.id == value);
                  if (!_split) {
                    form.replaceAdditional(const []);
                    final currency = cart.currency;
                    form.receive(Money(0, currency.code, currency.scale));
                  }
                  form.editNonCash(
                    NonCashMethod.forKind(chosen.kind),
                    externalAmount.canonicalMoney,
                    id: chosen.id,
                    switchMethod: true,
                  );
                },
        ),
        if (method != null) ...[
          if (_split)
            DropdownButtonFormField<String>(
              key: ValueKey('checkout-split-${form.methodId}'),
              initialValue: form.methodId,
              decoration: InputDecoration(
                labelText: tr(context, 'm56ExternalMethod'),
              ),
              isExpanded: true,
              items: [
                for (final choice in choices)
                  DropdownMenuItem(
                    value: choice.id,
                    enabled: choice.active,
                    child: Text(
                      _methodName(context, choice),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged:
                  form.submitting || form.lockedQris || !form.methodsReady
                  ? null
                  : (id) {
                      final chosen = choices.singleWhere(
                        (item) => item.id == id,
                      );
                      qrImage = null;
                      form.editNonCash(
                        NonCashMethod.forKind(chosen.kind),
                        externalAmount.canonicalMoney,
                        id: chosen.id,
                        switchMethod: true,
                      );
                    },
            ),
          Text(
            tr(
              context,
              form.lockedQris ? 'm571RetainedQris' : 'm54ManualPaymentNotice',
            ),
          ),
          if (!form.quickMode && !form.cashRecordingActive)
            _target(
              key: const ValueKey('checkout-external-target'),
              label: tr(context, 'm54NonCashAmount'),
              amount: _externalDigits.display(
                moneyCodec(context).locale,
                operational: true,
              ),
              selected: !_split || _externalTarget,
              onPressed: form.submitting
                  ? null
                  : () => setState(() => _externalTarget = true),
            )
          else
            MoneyField(
              key: const ValueKey('checkout-manual-amount'),
              controller: externalAmount,
              label: tr(context, 'm54NonCashAmount'),
              currency: cart.currency,
              enabled: !form.submitting && !form.lockedQris,
              errorText: over ? tr(context, 'm54NonCashTooLarge') : null,
              onChanged: (_) {
                final amount = externalAmount.canonicalMoney;
                if (amount == null) {
                  _externalDigits.clear();
                } else {
                  _externalDigits.manualAmount(amount);
                }
                form.editNonCash(method, amount);
              },
            ),
          if (over) ...[
            Text(
              '${tr(context, 'checkoutExternalEntered')} '
              '${operationalMoneyLabel(context, form.externalMinor)}',
            ),
            Text(
              '${tr(context, 'checkoutExternalExcess')} '
              '${operationalMoneyLabel(context, form.externalExcessMinor)}',
            ),
          ],
          if (method == NonCashMethod.qris)
            FutureBuilder<Uint8List?>(
              future: qrImage ??= context
                  .read<AppServices>()
                  .qrisAssets
                  .checkoutImage(methodId: form.methodId ?? 'qris'),
              builder: (context, image) =>
                  image.connectionState != ConnectionState.done
                  ? const LinearProgressIndicator()
                  : image.data == null
                  ? Text(tr(context, 'm54QrisImageMissing'))
                  : SizedBox(
                      height: 210,
                      child: Image.memory(
                        image.data!,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                      ),
                    ),
            ),
          if (_split && form.service.database.schemaVersion >= 70) ...[
            for (final (index, part) in form.additionalPayments.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  choices
                          .where((method) => method.id == part.id)
                          .map((method) => _methodName(context, method))
                          .firstOrNull ??
                      tr(context, 'm513UnavailableMethod'),
                ),
                subtitle: Text(
                  moneyCodec(
                    context,
                    currency: cart.currency,
                  ).format(part.amount),
                ),
                trailing: IconButton(
                  tooltip: tr(context, 'm513RemovePayment'),
                  onPressed: form.submitting
                      ? null
                      : () => form.replaceAdditional([
                          ...form.additionalPayments.take(index),
                          ...form.additionalPayments.skip(index + 1),
                        ]),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ),
            if (form.additionalPayments.length < 7)
              OutlinedButton(
                onPressed:
                    form.submitting || selected == null || form.lockedQris
                    ? null
                    : () async {
                        final extra = await showDialog<NonCashTender>(
                          context: context,
                          builder: (_) => _AdditionalPaymentDialog(
                            cart.currency,
                            choices.where((method) => method.active).toList(),
                          ),
                        );
                        if (mounted && extra != null) {
                          form.replaceAdditional([
                            ...form.additionalPayments,
                            extra,
                          ]);
                        }
                      },
                child: Text(tr(context, 'm513AddPayment')),
              ),
          ],
          CheckboxListTile(
            key: const ValueKey('checkout-manual-confirmation'),
            value: form.nonCashReady,
            onChanged:
                form.submitting ||
                    selected == null ||
                    over ||
                    !form.roundingReady
                ? null
                : (value) => form.confirmNonCash(value == true),
            title: Text(
              tr(
                context,
                form.additionalPayments.isEmpty
                    ? 'm54ManualPaymentConfirm'
                    : 'm513ConfirmEach',
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<CheckoutProvider>();
    final cart = context.watch<CartProvider>().snapshot!;
    final total = cart.total;
    _initialize(form);
    final completed = cart.completedId?.value;
    final route = ModalRoute.of(context);
    if (completed != null &&
        _automaticReceiptCheck != completed &&
        !form.submitting &&
        route?.isCurrent == true) {
      _automaticReceiptCheck = completed;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || route?.isCurrent != true) return;
        final result = await form.submit();
        if (result != null && mounted && route!.isActive) {
          Navigator.of(this.context).removeRoute(route, result);
        }
      });
    }
    final recovering = form.outcomeUncertain || completed != null;
    final showCashEntry = !_allDebt && (_split || form.nonCashMethod == null);
    final blocker = form.paymentBlocker;
    final waitingForSnapshot =
        context.watch<AutomaticBackupStatus?>()?.snapshot == true;
    final submitStatus =
        form.submitStatus == 'checkoutWaitingDatabase' && waitingForSnapshot
        ? 'scheduledBackupCheckoutWaiting'
        : form.submitStatus;
    final saleError = recovering
        ? 'checkoutResultUnknown'
        : cart.hasArchivedProducts
        ? 'productIsArchivedRestoreItFirst'
        : cart.lines.any((line) => line.unitsChanged)
        ? 'm511UnitChanged'
        : cart.unavailable
        ? 'insufficientSaleableStock'
        : cart.priceChanged
        ? 'm3PricesChanged'
        : form.error ?? blocker;
    return FormExitGuard(
      managementProtected: false,
      busy: form.submitting,
      dirty: form.hasUnsavedInput,
      dirtyCheck: () => form.hasUnsavedInput,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'pay')),
          actions: const [CashierLockButton(), LanguageButton()],
        ),
        body: SafeArea(
          child: ExcludeFocus(
            excluding: recovering,
            child: IgnorePointer(
              ignoring: recovering,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (form.paymentContextChanged && !recovering)
                      Text(tr(context, 'checkoutReviewReceivedPayment')),
                    if (form.calculation case final calculation?
                        when calculation.rounding.amountMinor > 0) ...[
                      Text(
                        '${tr(context, 'm54BeforeRounding')} ${operationalMoneyLabel(context, total.amountMinor)}',
                      ),
                      Text(
                        '${tr(context, 'm54CashRounding')} ${operationalMoneyLabel(context, calculation.rounding.amountMinor)}',
                      ),
                    ],
                    if (cart.tax case final tax?) TaxSummaryView(tax),
                    if (cart.adminCharge case final charge?)
                      Text(
                        '${charge.rule.label}  ${operationalMoneyLabel(context, charge.amount)}',
                      ),
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '${tr(context, 'total')}: ${operationalMoneyLabel(context, form.calculation?.total.amountMinor ?? total.amountMinor)}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                              ),
                        ),
                      ),
                    ),
                    if (context.read<AppServices>().database.schemaVersion >=
                        44)
                      externalPayment(form),
                    if (!form.roundingReady ||
                        form.error == 'm54RoundingChanged')
                      TextButton(
                        onPressed: form.loadRounding,
                        child: Text(tr(context, 'tryAgain')),
                      ),
                    if (_split && !form.quickMode && !form.cashRecordingActive)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          tr(
                            context,
                            _externalTarget
                                ? 'm56ExternalTarget'
                                : 'm56CashTarget',
                          ),
                        ),
                      ),
                    CashPad(
                      form: form,
                      showCashEntry: showCashEntry,
                      amountField: showCashEntry && !form.cashRecordingActive
                          ? _cashField(form)
                          : null,
                      externalTarget:
                          form.nonCashMethod != null &&
                          (!_split || _externalTarget),
                      showExternalKeys:
                          form.nonCashMethod != null &&
                          !_split &&
                          !form.cashRecordingActive,
                      onExternalKey: (key) => _externalKey(form, key),
                    ),
                    if (form.externalShortfall && form.canRecordExternalDebt)
                      CheckboxListTile(
                        key: const ValueKey('checkout-record-shortfall'),
                        value: form.allowExternalDebt,
                        onChanged: form.submitting
                            ? null
                            : (value) => form.setAllowExternalDebt(value!),
                        title: Text(tr(context, 'm56AllowDebt')),
                        subtitle: Text(
                          operationalMoneyLabel(
                            context,
                            form.calculation!.debt.amountMinor,
                          ),
                        ),
                      ),
                    if (cart.showMemberPicker ||
                        form.shortcuts.member ||
                        form.needsMember)
                      CheckboxListTile(
                        key: const ValueKey('checkout-use-member'),
                        value: form.needsMember,
                        onChanged: form.submitting || form.memberRequired
                            ? null
                            : (value) {
                                memberQuery.clear();
                                clearMemberSuggestions();
                                form.setUseMember(value!);
                              },
                        title: Text(tr(context, 'm53UseMember')),
                        subtitle: Text(
                          tr(
                            context,
                            form.shortcuts.mandatoryMember
                                ? 'm571MemberLocked'
                                : 'm53GuestHelp',
                          ),
                        ),
                      ),
                    if (form.needsCustomer)
                      const SetupHintCard(
                        hint: SetupHint.debt,
                        message: 'storeProfileDebtTip',
                      ),
                    if (form.needsMember) ...[
                      if ((cart.showMemberPicker || cart.adaptive) &&
                          !form.hasMemberChoice)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.person_search),
                          label: Text(tr(context, 'm510MemberChoose')),
                          onPressed: form.submitting || form.linkingMember
                              ? null
                              : () async {
                                  final choice = await pickCashierMember(
                                    context,
                                    cart,
                                  );
                                  if (choice != null && context.mounted) {
                                    await form.linkChoice(choice);
                                  }
                                },
                        ),
                      if (!cart.showMemberPicker &&
                          !cart.adaptive &&
                          !form.hasMemberChoice)
                        ManagedTextField(
                          key: const ValueKey('checkout-member-search'),
                          controller: memberQuery,
                          enabled: !form.submitting,
                          onChanged: search,
                          decoration: InputDecoration(
                            labelText: tr(context, 'm53MemberSearch'),
                          ),
                        )
                      else ...[
                        ListTile(
                          title: Text(form.name.text),
                          subtitle: Text(
                            tr(
                              context,
                              form.memberPrepared
                                  ? 'm571MemberPrepared'
                                  : 'm53MemberSelected',
                            ),
                          ),
                        ),
                        if (form.phoneError case final error?)
                          Text(tr(context, error)),
                      ],
                      if (suggestions.isNotEmpty && !form.hasMemberChoice) ...[
                        Text(tr(context, 'm3ChooseCustomer')),
                        for (final person in suggestions)
                          ListTile(
                            title: Text(person.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (person.phone == null)
                                  Text(tr(context, 'm3NoPhone'))
                                else
                                  ContactOutputLink.phone(person.phone!),
                                Text(
                                  '${tr(context, 'm53MemberVisits')}: ${person.visits}',
                                ),
                                if (person.needsReview)
                                  Text(
                                    tr(
                                      context,
                                      person.restrictedCredit
                                          ? 'm53MemberRepairRequired'
                                          : 'storeProfileLegacyMember',
                                    ),
                                  ),
                              ],
                            ),
                            onTap: form.submitting
                                ? null
                                : () {
                                    form.customer(person);
                                    clearMemberSuggestions();
                                  },
                          ),
                      ],
                      if (form.hasMemberChoice)
                        TextButton(
                          onPressed: form.submitting
                              ? null
                              : () {
                                  memberQuery.clear();
                                  clearMemberSuggestions();
                                  form.newCustomer(clearFields: true);
                                },
                          child: Text(tr(context, 'm571ChangeMember')),
                        ),
                      OutlinedButton(
                        key: const ValueKey('checkout-create-member'),
                        onPressed: form.submitting
                            ? null
                            : () => _createMember(form),
                        child: Text(tr(context, 'm571CreateMember')),
                      ),
                    ],
                    CashierRedemption(
                      disabled: form.submitting || form.linkingMember,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (submitStatus != null)
                CheckoutPendingStatus(tr(context, submitStatus)),
              if (saleError != null && !form.submitting)
                BottomActionMessage(tr(context, saleError)),
              if (cart.priceChanged && !recovering)
                OutlinedButton(
                  onPressed: form.submitting
                      ? null
                      : () => form.reviewPrices(() async {
                          await reviewCheckoutPrices(context, form.cart);
                        }),
                  child: Text(tr(context, 'm510UpdatePrice')),
                ),
              FilledButton(
                key: const ValueKey('checkout-confirm'),
                onPressed:
                    form.submitting ||
                        form.linkingMember ||
                        !form.sameDraft ||
                        !recovering &&
                            (cart.priceChanged ||
                                cart.unavailable ||
                                blocker != null)
                    ? null
                    : () async {
                        FocusScope.of(context).unfocus();
                        final route = ModalRoute.of(context);
                        var result = await form.submit();
                        if (form.pricingWarning != null && context.mounted) {
                          final approved = await showDialog<bool>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              content: Text(tr(dialog, 'm510BelowCost')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog, false),
                                  child: Text(tr(dialog, 'cancel')),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(dialog, true),
                                  child: Text(tr(dialog, 'continueAction')),
                                ),
                              ],
                            ),
                          );
                          if (approved == true && context.mounted) {
                            result = await form.submit(
                              acknowledgePricingWarning: true,
                            );
                          }
                        }
                        if (result != null &&
                            context.mounted &&
                            route != null &&
                            route.isActive) {
                          Navigator.of(context).removeRoute(route, result);
                        }
                      },
                child: Text(
                  tr(
                    context,
                    form.submitting
                        ? 'loading'
                        : recovering
                        ? 'checkoutCheckResult'
                        : 'm3ConfirmSale',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A single live announcement with an indeterminate indicator. The checkout
/// form mounts it only after the current operation crosses its delay.
class CheckoutPendingStatus extends StatelessWidget {
  const CheckoutPendingStatus(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        const ExcludeSemantics(
          child: SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(status)),
      ],
    ),
  );
}

String _methodName(BuildContext context, PaymentInstrument method) =>
    method.labelKey == null ? method.name : tr(context, method.labelKey!);

class _AdditionalPaymentDialog extends StatefulWidget {
  const _AdditionalPaymentDialog(this.currency, this.methods);
  final CurrencyPolicy currency;
  final List<PaymentInstrument> methods;

  @override
  State<_AdditionalPaymentDialog> createState() =>
      _AdditionalPaymentDialogState();
}

class _AdditionalPaymentDialogState extends State<_AdditionalPaymentDialog> {
  final amount = MoneyEditingController();
  PaymentInstrument? method;
  Future<Uint8List?>? qrImage;

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm513AddPayment')),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<PaymentInstrument>(
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'm56ExternalMethod'),
          ),
          items: [
            for (final choice in widget.methods)
              DropdownMenuItem(
                value: choice,
                child: Text(
                  _methodName(context, choice),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (choice) => setState(() {
            method = choice;
            qrImage = choice?.kind == PaymentKind.qris
                ? context.read<AppServices>().qrisAssets.checkoutImage(
                    methodId: choice!.id,
                  )
                : null;
          }),
        ),
        MoneyField(
          controller: amount,
          currency: widget.currency,
          label: tr(context, 'm54NonCashAmount'),
          onChanged: (_) => setState(() {}),
        ),
        if (qrImage != null)
          FutureBuilder(
            future: qrImage,
            builder: (context, result) => result.data == null
                ? Text(tr(context, 'm54QrisImageMissing'))
                : SizedBox(
                    height: 160,
                    child: Image.memory(result.data!, fit: BoxFit.contain),
                  ),
          ),
        Text(tr(context, 'm54ManualPaymentNotice')),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed:
            method == null || (amount.canonicalMoney?.amountMinor ?? 0) <= 0
            ? null
            : () {
                final selected = method!;
                Navigator.pop(
                  context,
                  NonCashTender(
                    NonCashMethod.forKind(selected.kind),
                    amount.canonicalMoney!,
                    instrumentId: selected.id,
                    instrumentRevision: selected.revision,
                  ),
                );
              },
        child: Text(tr(context, 'm513AddPayment')),
      ),
    ],
  );
}
