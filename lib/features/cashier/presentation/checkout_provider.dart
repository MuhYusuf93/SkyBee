import '../../payments/domain/payment_rules.dart';
import 'dart:async';
import '../../../data/database/database_gate.dart';
import '../../settings/domain/store_ui_preferences.dart';
import '../domain/tender_draft.dart';
import '../../cash_drawer/application/cash_drawer_service.dart';
import '../../cash_drawer/domain/cash_drawer_models.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import 'dart:convert';
import '../../members/domain/member_models.dart';
import '../../settings/domain/store_profile.dart';
import 'package:flutter/material.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/contact_validation.dart';
import '../../../core/domain/value_types.dart';
import '../domain/cash_tender.dart';
import '../domain/checkout_settlement.dart';
import '../application/cash_rounding_service.dart';
import '../application/quick_cash_service.dart';
import '../application/cart_service.dart';
import '../application/checkout_service.dart';
import '../domain/cashier_models.dart';
import 'cart_provider.dart';

/// Owns payment form only. Basket stays in CartProvider; SQL/math stays service.
final class CheckoutProvider extends ChangeNotifier {
  CheckoutProvider(
    this.cart,
    this.drafts,
    this.service, {
    this.quickCash,
    this.phoneRegion,
    this.drawer,
    this.roundingService,
    this.paymentActivity,
  }) {
    if (service.database.schemaVersion < 70) {
      methods = const [PaymentInstrument.qris, PaymentInstrument.transfer];
      methodsReady = true;
    }
    _basket = cart.snapshot!;
    _draftId = _basket.id;
    _workspaceGeneration = service.database.generation;
    final input = _basket.input;
    digits = input.tenderDetails == null
        ? TenderDraft(
            cart.snapshot!.currency,
            input.cash ? input.tenderRaw : '',
          )
        : TenderDraft.restore(cart.snapshot!.currency, input.tenderDetails!);
    if (!input.cash && input.paid != null) digits.amount(input.paid!);
    quickMode = input.quickMode;
    mode = input.cash ? input.mode : PaymentMode.paid;
    selected = input.customer.id;
    memberPrepared = input.memberPrepared;
    name.text = input.customer.name;
    phone.text = input.customer.phone;
    address.text = input.customer.address;
    useMember = input.memberOptIn ?? input.memberIntent;
    drawerSessionId = input.drawerSessionId;
    changePieces = input.changePieces;
    nonCash = input.nonCash;
    nonCashMethod = nonCash?.method;
    methodId = nonCash?.id;
    additionalPayments = input.additionalPayments;
    if (input.taxReview != _basket.tax?.review) {
      changePieces = null;
      nonCash = nonCash?.unconfirmed;
      additionalPayments = additionalPayments
          .map((p) => p.unconfirmed)
          .toList();
    }
    drawerReady = drawer == null || service.database.schemaVersion < 24;
    _updateMode();
    _savedInputKey = _inputKey(this.input);
    name.addListener(_customerEdited);
    phone.addListener(_customerEdited);
    address.addListener(_customerEdited);
    cart.addListener(_basketChanged);
  }
  late CartSnapshot _basket;
  late final EntityId _draftId;
  late final int _workspaceGeneration;
  bool get sameDraft =>
      _workspaceGeneration == service.database.generation &&
      cart.snapshot?.id == _draftId;
  int cashEditGeneration = 0;
  bool _reviewingPrices = false;
  bool paymentContextChanged = false;

  Future<void> reviewPrices(Future<void> Function() review) async {
    if (_reviewingPrices || submitting || outcomeUncertain) return;
    _reviewingPrices = true;
    try {
      await review();
    } finally {
      _reviewingPrices = false;
    }
  }

  void _basketChanged() {
    final next = cart.snapshot!;
    if (!sameDraft || next.completedId != null) {
      cashEditGeneration++;
      return;
    }
    final previous = _basket;
    final changed =
        previous.revision != next.revision || !previous.hasSameBasket(next);
    _basket = next;
    if (!changed) return;
    final merchandiseEdited =
        previous.revision != next.revision &&
        (previous.lines.length != next.lines.length ||
            previous.lines.indexed.any((entry) {
              final (index, line) = entry;
              final updated = next.lines[index];
              return line.product.id != updated.product.id ||
                  !line.hasSameComposition(updated);
            }));
    if (merchandiseEdited) digits.clear();
    if (next.lines.isEmpty) {
      nonCash = null;
      nonCashMethod = null;
      methodId = null;
      additionalPayments = const [];
    }
    paymentContextChanged = (tender?.amountMinor ?? 0) > 0 || externalMinor > 0;
    pricingWarning = null;
    changePieces = null;
    nonCash = nonCash?.unconfirmed;
    additionalPayments = additionalPayments
        .map((part) => part.unconfirmed)
        .toList(growable: false);
    allowExternalDebt = false;
    cashEditGeneration++;
    _updateMode();
    // Carry the current member and payment context forward if an older
    // autosave was queued against the previous basket revision.
    error = null;
    if (!linkingMember) unawaited(persist());
  }

  final CartProvider cart;
  final CartService drafts;
  final CheckoutService service;
  final QuickCashService? quickCash;
  final Future<String> Function()? phoneRegion;
  final CashDrawerService? drawer;
  final CashRoundingService? roundingService;
  final DatabaseGate? paymentActivity;
  CashRoundingPolicy? rounding;
  NonCashTender? nonCash;
  NonCashMethod? nonCashMethod;
  String? methodId;
  List<PaymentInstrument> methods = const [];
  bool methodsReady = false;
  List<NonCashTender> additionalPayments = const [];
  List<NonCashTender> get externalPayments => [?nonCash, ...additionalPayments];
  int get externalMinor =>
      externalPayments.fold(0, (sum, part) => sum + part.amount.amountMinor);
  int get externalExcessMinor =>
      (externalMinor - _basket.total.amountMinor).clamp(0, externalMinor);
  Money? get externalAmount {
    final first = nonCash;
    if (first == null) return null;
    if (externalMinor > cart.snapshot!.total.amountMinor) {
      throw const AppError('m54NonCashTooLarge');
    }
    return Money(externalMinor, first.amount.currencyCode, first.amount.scale);
  }

  void replaceAdditional(List<NonCashTender> parts) {
    if (submitting || lockedQris) return;
    additionalPayments = List.unmodifiable(
      parts.map((part) => part.unconfirmed),
    );
    nonCash = nonCash?.unconfirmed;
    allowExternalDebt = false;
    _updateMode();
    persist();
  }

  Future<void> loadPaymentMethods() async {
    final result = await service.paymentMethods();
    if (_disposed) return;
    methods = result;
    methodsReady = true;
    notifyListeners();
  }

  bool get roundingReady => roundingService == null || rounding != null;
  bool get externalOnly => nonCash != null && tender?.amountMinor == 0;
  bool get retainedQris => methodId == 'qris' && !shortcuts.qris;
  bool get lockedQris => retainedQris && nonCash?.reviewed != null;
  bool allowExternalDebt = false;
  bool get externalShortfall =>
      nonCash != null && (calculation?.debt.amountMinor ?? 0) > 0;
  bool get canRecordExternalDebt => service.database.schemaVersion >= 22;

  // This is an explicit review of the displayed shortfall, never inferred from
  // the presence of a member or from a draft reopened after leaving checkout.
  void setAllowExternalDebt(bool value) {
    if (submitting || !canRecordExternalDebt || !externalShortfall) return;
    allowExternalDebt = value;
    notifyListeners();
  }

  String? get paymentBlocker {
    if (!sameDraft) return 'm3DraftUnavailable';
    if (_basket.taxBlocked ||
        ((_basket.tax?.cashDiscountCapacity ?? 0) <
                (calculation?.rounding.amountMinor ?? 0) &&
            _basket.tax != null)) {
      return 'taxReviewRequired';
    }
    if (!drawerReady) return 'm3OperationFailed';
    if (!roundingReady) return 'm54RoundingChanged';
    if (tender == null) return 'm56SaveNeedsAmount';
    if (externalExcessMinor > 0) return 'checkoutExternalDiscrepancy';
    if (!nonCashReady) return 'm54NonCashUnconfirmed';
    if (_basket.loyalty?.blocked == true) return 'm512RedemptionUnavailable';
    if (externalShortfall) {
      if (!allowExternalDebt) return 'm56SaveShortfall';
      if (!hasMemberChoice || selectedNeedsReview) return 'm56ChooseDebtMember';
    }
    final cashReceived = (tender?.amountMinor ?? 0) > 0;
    if (cashReceived && needsSessionReview) return 'm53CashSessionRequired';
    if (cashRecordingActive && cashReceived && !completeReceivedPieces) {
      return 'm53CashCompositionRequired';
    }
    if (cashRecordingActive &&
        (settlement?.change.amountMinor ?? 0) > 0 &&
        changePieces?.total.amountMinor != settlement?.change.amountMinor) {
      return 'm53CashChangeCounts';
    }
    return memberError ?? phoneError ?? nameError;
  }

  bool get nonCashReady =>
      nonCashMethod == null ||
      (nonCash != null &&
              externalPayments.every(
                (part) => part.matches(
                  cart.snapshot!.id,
                  cart.snapshot!.revision,
                  cart.snapshot!.total.amountMinor,
                  calculation?.total.amountMinor ?? -1,
                  rounding?.revision ?? 0,
                ),
              )) &&
          calculation != null;
  CashDrawerContext? drawerContext;
  bool drawerReady = true;
  EntityId? drawerSessionId;
  CashPieces? changePieces;
  int _drawerGeneration = 0;
  bool get cashRecordingActive =>
      drawerReady && drawerContext?.policy.active == true;
  List<int> get cashAmounts => cashRecordingActive
      ? CashDenominations.forCurrency(cart.snapshot!.currency).reversed.toList()
      : amounts;
  bool get completeReceivedPieces {
    try {
      CashPieces.fromTender(
        cart.snapshot!.currency,
        digits.snapshot,
        tender?.amountMinor ?? 0,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  CashPieces? get supportedReceivedPieces {
    try {
      return CashPieces.fromTender(
        cart.snapshot!.currency,
        digits.snapshot,
        tender?.amountMinor ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  bool get needsSessionReview =>
      cashRecordingActive &&
      !externalOnly &&
      (drawerContext?.session == null ||
          drawerContext!.session!.closed ||
          drawerSessionId != drawerContext!.session!.id ||
          drawerContext!.session!.timeZone != drawerContext!.timeZone);
  String region = 'ID';
  MemberIdentityMode memberIdentityMode = MemberIdentityMode.legacyPhone;
  bool get memberPhoneOptional =>
      memberIdentityMode == MemberIdentityMode.uniqueName;
  String? get phoneError {
    if (!needsMember || (explicitMemberFlow && !hasMemberChoice)) return null;
    if (selected != null) {
      return needsCustomer && selectedNeedsReview
          ? 'm53MemberRepairRequired'
          : null;
    }
    if (phone.text.trim().isEmpty) {
      return memberPhoneOptional ? null : 'm53MemberPhoneRequired';
    }
    try {
      ContactValidation.phone(phone.text, region: region);
      return null;
    } catch (e) {
      return safeError(e);
    }
  }

  late final TenderDraft digits;
  bool quickMode = false;
  List<int> amounts = [];
  Future<void> _saveTail = Future.value();
  Money? get tender => digits.money;
  CheckoutSettlement? get calculation {
    final received = tender;
    if (received == null) return null;
    try {
      return CheckoutSettlement.calculate(
        cart.snapshot!.total,
        received,
        nonCash: externalAmount,
        step: rounding?.step ?? 0,
      );
    } on AppError {
      return null;
    }
  }

  CashTender? get settlement => calculation?.cash;
  bool get needsCustomer =>
      settlement != null && settlement!.debt.amountMinor > 0;
  StoreUiPreferences shortcuts = const StoreUiPreferences();
  String? pricingWarning;
  bool linkingMember = false;
  bool useMember = false, selectedNeedsReview = false, memberPrepared = false;
  bool get explicitMemberFlow => service.database.schemaVersion >= 62;
  bool get memberRequired => needsCustomer || shortcuts.mandatoryMember;
  bool get hasMemberChoice => selected != null || memberPrepared;
  bool get needsMember =>
      memberRequired ||
      (useMember &&
          (shortcuts.member || _basket.showMemberPicker || hasMemberChoice));
  String? get memberError =>
      explicitMemberFlow && needsMember && !hasMemberChoice
      ? 'm571SelectMember'
      : null;
  String? get nameError =>
      needsMember &&
          (!explicitMemberFlow || hasMemberChoice) &&
          selected == null &&
          name.text.trim().isEmpty
      ? 'm53MemberNameRequired'
      : null;
  late String _savedInputKey;
  static String _inputKey(CheckoutInput value) => jsonEncode([
    value.mode.name,
    value.tender?.amountMinor,
    value.tenderRaw,
    value.tenderDetails?.encode(),
    value.quickMode,
    value.memberIntent,
    value.memberOptIn,
    value.memberPrepared,
    value.drawerSessionId?.value,
    value.changePieces?.encode(),
    value.nonCash?.method.name,
    value.nonCash?.amount.amountMinor,
    NonCashTender.encode(value.externalPayments),
    value.taxReview,
    value.adminReview,
    value.customer.id?.value,
    value.customer.name.trim(),
    value.customer.phone.trim(),
    value.customer.address.trim(),
  ]);
  bool get hasUnsavedInput =>
      sameDraft &&
      !outcomeUncertain &&
      cart.snapshot?.completedId == null &&
      _inputKey(input) != _savedInputKey;
  CheckoutInput get input => CheckoutInput(
    cash: true,
    mode: mode,
    tender: tender,
    tenderRaw: digits.raw,
    tenderDetails: service.database.schemaVersion >= 21
        ? digits.snapshot
        : null,
    quickMode: quickMode,
    memberIntent: service.database.schemaVersion >= 22 && needsMember,
    memberOptIn: useMember,
    memberPrepared: memberPrepared,
    drawerSessionId: externalOnly ? null : drawerSessionId,
    changePieces: externalOnly ? null : changePieces,
    nonCash: nonCash,
    additionalPayments: additionalPayments,
    adminReview: _basket.adminCharge?.review,
    taxReview: _basket.tax?.review,
    roundingRevision: (rounding?.step ?? 0) > 0 ? rounding!.revision : null,
    roundingMinor: (rounding?.step ?? 0) > 0
        ? calculation?.rounding.amountMinor
        : null,
    adaptiveWarning: pricingWarning,
    customer: CustomerChoice(
      id: selected,
      name: name.text,
      phone: phone.text,
      address: address.text,
    ),
  );
  Future<void> loadAmounts() async {
    final code = cart.snapshot!.currency.code;
    List<int> next;
    try {
      region = await phoneRegion?.call() ?? 'ID';
      await _loadMemberOptions();
      await loadPaymentMethods();
      next = await quickCash?.read(code) ?? QuickCashService.defaults(code);
    } on Object {
      next = QuickCashService.defaults(code);
      error = 'm3OperationFailed';
    }
    await loadDrawerContext();
    await loadRounding();
    amounts = next;
    if (!_disposed) notifyListeners();
  }

  Future<void> _loadMemberOptions() async {
    if (explicitMemberFlow) {
      final (identity, preferences) = await service.memberOptions();
      memberIdentityMode = identity;
      shortcuts = preferences;
    } else if (service.database.schemaVersion >= 59) {
      memberIdentityMode = await service.memberIdentityMode();
    }
  }

  Future<void> loadRounding() async {
    if (roundingService == null || _disposed) return;
    try {
      final next = await roundingService!.forCashier();
      if (_disposed) return;
      rounding = next;
      if (error == 'm54RoundingChanged') error = null;
      final previousChange = changePieces;
      _updateMode();
      if (previousChange != changePieces) await persist();
    } catch (e) {
      if (_disposed) return;
      rounding = null;
      error = safeError(e);
    }
    if (!_disposed) notifyListeners();
  }

  /// Returning to cash clears the zero used for a no-cash payment. A positive
  /// amount already entered for split payment stays available for review.
  void selectCash() {
    if (submitting || lockedQris) return;
    if (tender?.amountMinor == 0) digits.clear();
    additionalPayments = const [];
    editNonCash(null, null);
  }

  void editNonCash(
    NonCashMethod? method,
    Money? amount, {
    String? id,
    bool switchMethod = false,
  }) {
    final nextId = method == null
        ? null
        : id ?? (method == nonCashMethod ? methodId : null) ?? method.name;
    final instrument = methods.where((entry) => entry.id == nextId).firstOrNull;
    if (submitting ||
        lockedQris ||
        (method == NonCashMethod.qris && !shortcuts.qris && !retainedQris)) {
      return;
    }
    nonCashMethod = method;
    methodId = nextId;
    final previous = nonCash;
    additionalPayments = additionalPayments
        .map((part) => part.unconfirmed)
        .toList(growable: false);
    nonCash = method == null || amount == null || amount.amountMinor == 0
        ? null
        : NonCashTender(
            method,
            amount,
            instrumentId: service.database.schemaVersion >= 70 ? nextId : null,
            instrumentRevision: switchMethod || previous?.id != nextId
                ? instrument?.revision
                : previous?.instrumentRevision ?? instrument?.revision,
          );
    if (nonCash != null && tender == null) {
      final currency = cart.snapshot!.currency;
      digits.amount(Money(0, currency.code, currency.scale));
    }
    _updateMode();
    error = null;
    persist();
  }

  /// Direct entry shares the same editor and review invalidation as the keypad.
  Future<void> editCash(Money? value) async {
    if (submitting || cashRecordingActive) return;
    if (value == null) {
      await key('clear');
      return;
    }
    digits.manualAmount(value);
    _updateMode();
    error = null;
    await persist();
  }

  void confirmNonCash(bool confirmed) {
    final value = nonCash;
    if (submitting || value == null || calculation == null || !roundingReady) {
      return;
    }
    final snapshot = cart.snapshot!;
    nonCash = confirmed
        ? value.confirm(
            snapshot.id,
            snapshot.revision,
            snapshot.total.amountMinor,
            calculation!.total.amountMinor,
            rounding?.revision ?? 0,
          )
        : value.unconfirmed;
    additionalPayments = [
      for (final part in additionalPayments)
        if (confirmed)
          part.confirm(
            snapshot.id,
            snapshot.revision,
            snapshot.total.amountMinor,
            calculation!.total.amountMinor,
            rounding?.revision ?? 0,
          )
        else
          part.unconfirmed,
    ];
    notifyListeners();
  }

  Future<void> loadDrawerContext() async {
    if (_disposed || drawer == null || service.database.schemaVersion < 24) {
      return;
    }
    final generation = ++_drawerGeneration;
    drawerReady = false;
    notifyListeners();
    try {
      final value = await drawer!.context();
      if (_disposed || generation != _drawerGeneration) return;
      drawerContext = value;
      drawerReady = true;
      if (error == 'm53CashSessionChanged' ||
          error == 'm53CashSessionRequired') {
        error = null;
      }
      // Voluntary recording ends at the day boundary or explicit closure.
      // A resumed draft can retain that old target. Unbind it while retaining
      // the tender and any explicit pieces as optional payment details.
      if (!value.policy.active && drawerSessionId != null) {
        drawerSessionId = null;
        await persist();
      } else if (drawerSessionId == null &&
          value.policy.active &&
          value.session != null &&
          !value.session!.closed &&
          value.session!.timeZone == value.timeZone &&
          value.currency.code == cart.snapshot!.currency.code) {
        drawerSessionId = value.session!.id;
        await persist();
      }
    } catch (e) {
      if (!_disposed && generation == _drawerGeneration) error = safeError(e);
    }
    if (!_disposed && generation == _drawerGeneration) notifyListeners();
  }

  Future<void> reviewSession() async {
    await loadDrawerContext();
    final value = drawerContext;
    if (!drawerReady ||
        value == null ||
        !value.policy.active ||
        value.session == null ||
        value.session!.closed ||
        value.session!.timeZone != value.timeZone) {
      return;
    }
    if (value.currency.code != cart.snapshot!.currency.code ||
        value.currency.scale != cart.snapshot!.currency.scale) {
      error = 'currencyMismatch';
      notifyListeners();
      return;
    }
    drawerSessionId = value.session!.id;
    await persist();
  }

  Future<void> setReceivedPieces(CashPieces value) async {
    if (submitting) return;
    cart.snapshot!.total.compatible(value.total);
    digits.replaceCounts(value.counts);
    _updateMode();
    error = null;
    await persist();
  }

  Future<void> setChangePieces(CashPieces value) async {
    if (submitting) return;
    cart.snapshot!.total.compatible(value.total);
    if (settlement == null ||
        value.total.amountMinor != settlement!.change.amountMinor) {
      error = 'm53CashCompositionMismatch';
      notifyListeners();
      return;
    }
    changePieces = value;
    error = null;
    await persist();
  }

  void _customerEdited() {
    if (!submitting && !_disposed && !_settingCustomer) persist();
  }

  Future<void> persist() {
    if (_disposed ||
        outcomeUncertain ||
        !sameDraft ||
        cart.snapshot?.completedId != null ||
        _basket.lines.isEmpty) {
      return _saveTail;
    }
    final snapshot = cart.snapshot!;
    final saved = input;
    final edit = cashEditGeneration;
    final key = _inputKey(saved);
    if (!_disposed) notifyListeners();
    return _saveTail = _saveTail
        .then((_) async {
          if (_disposed ||
              !sameDraft ||
              edit != cashEditGeneration ||
              linkingMember ||
              snapshot.revision != cart.snapshot?.revision ||
              cart.snapshot?.completedId != null ||
              outcomeUncertain) {
            return;
          }
          await drafts.saveInput(snapshot.id, snapshot.revision, saved);
          _savedInputKey = key;
          if (!_disposed) notifyListeners();
        })
        .catchError((Object e) {
          if (edit != cashEditGeneration) return;
          error = e is AppError ? e.message : 'm3OperationFailed';
          if (!_disposed) notifyListeners();
        });
  }

  Future<void> key(String value) async {
    if (submitting) return;
    if (cashRecordingActive && value != 'clear') {
      error = 'm53CashCompositionRequired';
      notifyListeners();
      return;
    }
    try {
      digits.key(value);
      if (value == 'clear' && nonCash != null) {
        final currency = cart.snapshot!.currency;
        digits.amount(Money(0, currency.code, currency.scale));
      }
      error = null;
      _updateMode();
      await persist();
    } on Object {
      error = 'm3InvalidPayment';
    }
    if (!_disposed) notifyListeners();
  }

  void _updateMode() {
    // Counted change belongs to the amount shown when it was declared. A
    // different settlement needs a fresh count only when it owes change.
    if (roundingReady &&
        changePieces != null &&
        changePieces!.total.amountMinor != settlement?.change.amountMinor) {
      changePieces = null;
    }
    final external = nonCash;
    final review = (
      tender?.amountMinor,
      externalMinor,
      calculation?.debt.amountMinor,
      external?.method,
    );
    if (review != _debtReview) {
      allowExternalDebt = false;
      if (external?.reviewed != null && _debtReview?.$1 != review.$1) {
        nonCash = external!.unconfirmed;
      }
    }
    _debtReview = review;
    if (roundingReady && external?.reviewed != null && !nonCashReady) {
      nonCash = external!.unconfirmed;
    }
    mode = tender == null || !needsCustomer
        ? PaymentMode.paid
        : calculation!.paid.amountMinor == 0
        ? PaymentMode.debt
        : PaymentMode.partial;
  }

  (int?, int?, int?, NonCashMethod?)? _debtReview;

  Future<void> receive(Money amount) async {
    if (submitting) return;
    if (cashRecordingActive && amount.amountMinor > 0) {
      error = 'm53CashCompositionRequired';
      notifyListeners();
      return;
    }
    digits.amount(amount);
    _updateMode();
    error = null;
    await persist();
    if (!_disposed) notifyListeners();
  }

  Future<void> exact() async {
    if (submitting) return;
    if (cashRecordingActive) {
      error = 'm53CashCompositionRequired';
      notifyListeners();
      return;
    }
    if (externalMinor > cart.snapshot!.total.amountMinor) {
      error = 'm54NonCashTooLarge';
      notifyListeners();
      return;
    }
    final subtotal = cart.snapshot!.total;
    final target = CheckoutSettlement.calculate(
      subtotal,
      subtotal,
      nonCash: externalAmount,
      step: rounding?.step ?? 0,
    ).cash.applied;
    digits.exact(target);
    _updateMode();
    error = null;
    await persist();
    if (!_disposed) notifyListeners();
  }

  Future<void> addDenomination(Money amount) async {
    if (submitting) return;
    if (cashRecordingActive &&
        !CashDenominations.forCurrency(
          cart.snapshot!.currency,
        ).contains(amount.amountMinor)) {
      error = 'm53CashCompositionRequired';
      notifyListeners();
      return;
    }
    try {
      digits.receive(amount);
      _updateMode();
      error = null;
      await persist();
    } catch (_) {
      error = 'm3InvalidPayment';
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> removeDenomination(int amount) async {
    if (submitting) return;
    if (digits.remove(amount)) {
      _updateMode();
      error = null;
      await persist();
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> useQuick(bool value) async {
    if (cashRecordingActive && !value) return;
    quickMode = value;
    await persist();
    if (!_disposed) notifyListeners();
  }

  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  late PaymentMode mode;
  EntityId? selected;
  bool submitting = false;
  Timer? _submitDelay;
  bool _showSubmitStage = false;
  String? _submitStage;
  String? get submitStatus => _showSubmitStage ? _submitStage : null;
  bool get outcomeUncertain => cart.checkoutAttempt != null;

  void _setSubmitStage(String stage) {
    if (_submitStage == stage || _disposed) return;
    _submitStage = stage;
    if (_showSubmitStage) notifyListeners();
  }

  Future<SaleReceipt?> _checkOriginalResult({Object? submitError}) async {
    final attempt =
        cart.checkoutAttempt ??
        (draft: _draftId, generation: _workspaceGeneration);
    _setSubmitStage('checkoutCheckingResult');
    final SaleReceipt? result;
    try {
      result = await service.checkoutResult(attempt.draft, attempt.generation);
    } on Object {
      error = 'checkoutResultUnknown';
      return null;
    }
    if (result != null) return _showCommitted(result);
    cart.checkoutAttempt = null;
    // A typed failure is actionable once a protected read proves rollback.
    if (submitError is AppError || submitError is FormatException) {
      throw submitError!;
    }
    error = 'checkoutNotRecorded';
    await cart.refresh();
    return null;
  }

  Future<SaleReceipt?> _showCommitted(SaleReceipt receipt) async {
    if (!sameDraft) return null;
    cart.feedback?.checkout(receipt.id.value);
    await cart.refresh();
    // Refresh is for the cart projection. The receipt already proves commit.
    return sameDraft ? receipt : null;
  }

  bool _disposed = false;
  bool _settingCustomer = false;
  String? error;
  void selectMode(PaymentMode value) {
    if (submitting) return;
    mode = value;
    if (value == PaymentMode.debt) {
      nonCashMethod = null;
      methodId = null;
      additionalPayments = const [];
      nonCash = null;
      receive(
        Money(0, cart.snapshot!.currency.code, cart.snapshot!.currency.scale),
      );
    }
    error = null;
    notifyListeners();
  }

  Future<void> customer(MemberProfile value) async {
    if (cart.snapshot!.adaptive) {
      await _link(CustomerChoice(id: value.id));
      if (cart.snapshot!.input.customer.id != value.id || _disposed) return;
    }
    _settingCustomer = true;
    memberPrepared = false;
    selected = value.id;
    selectedNeedsReview = value.restrictedCredit || value.archived;
    useMember = true;
    name.text = value.name;
    phone.text = value.phone ?? '';
    address.text = value.address;
    _settingCustomer = false;
    persist();
    notifyListeners();
  }

  void setUseMember(bool value) {
    if (submitting || (!value && memberRequired)) return;
    if (!value &&
        (cart.snapshot!.adaptive || cart.snapshot!.showMemberPicker) &&
        selected != null) {
      unawaited(newCustomer(clearFields: true));
    }
    useMember = value;
    persist();
  }

  Future<void> newCustomer({bool clearFields = false}) async {
    if (selected == null && !clearFields) return;
    if (selected != null &&
        (cart.snapshot!.adaptive || cart.snapshot!.showMemberPicker)) {
      await _link(const CustomerChoice());
      if (cart.snapshot!.input.customer.id != null || _disposed) return;
    }
    selected = null;
    memberPrepared = false;
    selectedNeedsReview = false;
    if (clearFields) {
      _settingCustomer = true;
      name.clear();
      phone.clear();
      address.clear();
      _settingCustomer = false;
    }
    persist();
    notifyListeners();
  }

  Future<void> linkChoice(CustomerChoice choice) async {
    await _link(choice);
    if (_disposed ||
        cart.snapshot!.input.customer.id != choice.id ||
        cart.snapshot!.input.memberPrepared != choice.prepared) {
      return;
    }
    final linked = cart.snapshot!.input.customer;
    _settingCustomer = true;
    selected = linked.id;
    selectedNeedsReview = false;
    memberPrepared = cart.snapshot!.input.memberPrepared;
    useMember = linked.id != null || memberPrepared;
    name.text = linked.name;
    phone.text = linked.phone;
    address.text = linked.address;
    _settingCustomer = false;
    await persist();
  }

  Future<void> _link(CustomerChoice choice) async {
    if (linkingMember || submitting || _disposed) return;
    linkingMember = true;
    pricingWarning = null;
    notifyListeners();
    await _saveTail;
    if (!await cart.selectMember(choice)) error = cart.error;
    linkingMember = false;
    if (!_disposed) notifyListeners();
  }

  void preparedMember(MemberInput value) {
    if (submitting || _disposed) return;
    _settingCustomer = true;
    selected = null;
    selectedNeedsReview = false;
    memberPrepared = true;
    useMember = true;
    name.text = value.name;
    phone.text = value.phone;
    address.text = value.address;
    _settingCustomer = false;
    unawaited(persist());
  }

  Future<SaleReceipt?> submit({bool acknowledgePricingWarning = false}) async {
    if (submitting || linkingMember || _disposed || !sameDraft) return null;
    if (!acknowledgePricingWarning) pricingWarning = null;
    submitting = true;
    final generation = service.database.generation;
    error = null;
    _setSubmitStage('checkoutPreparingBasket');
    _submitDelay = Timer(const Duration(milliseconds: 400), () {
      _showSubmitStage = true;
      if (!_disposed) notifyListeners();
    });
    notifyListeners();
    Future<SaleReceipt?> commit() async {
      if (!drawerReady) throw const AppError('m3OperationFailed');
      if (!roundingReady) throw const AppError('m54RoundingChanged');
      if (externalExcessMinor > 0) {
        throw const AppError('checkoutExternalDiscrepancy');
      }
      if (!nonCashReady) throw const AppError('m54NonCashUnconfirmed');
      if (externalShortfall &&
          (!allowExternalDebt || !hasMemberChoice || selectedNeedsReview)) {
        throw AppError(
          allowExternalDebt ? 'm56ChooseDebtMember' : 'm56SaveShortfall',
        );
      }
      final reviewed = _basket;
      await cart.beginCheckout();
      if (generation != service.database.generation) {
        throw const AppError('m3OperationFailed');
      }
      final snapshot = cart.snapshot!;
      if (reviewed.revision != snapshot.revision ||
          !reviewed.hasSameBasket(snapshot)) {
        throw paymentChanged;
      }
      await _saveTail;
      if (tender == null) throw const AppError('m51TenderRequired');
      if (memberError case final message?) throw AppError(message);
      if (phoneError != null) throw AppError(phoneError!);
      if (nameError != null) throw AppError(nameError!);
      final savedInput = input;
      _setSubmitStage('checkoutWaitingDatabase');
      await drafts.saveInput(
        snapshot.id,
        snapshot.revision,
        savedInput,
        onLeaseAcquired: () => _setSubmitStage('checkoutSavingTender'),
      );
      _savedInputKey = _inputKey(savedInput);
      if (generation != service.database.generation) {
        throw const AppError('m3OperationFailed');
      }
      cart.checkoutAttempt = (draft: snapshot.id, generation: generation);
      final SaleReceipt result;
      try {
        _setSubmitStage('checkoutValidating');
        result = await service.submit(
          snapshot.id,
          snapshot.revision,
          savedInput,
          onWaitingForDatabase: () =>
              _setSubmitStage('checkoutWaitingDatabase'),
          onLeaseAcquired: () => _setSubmitStage('checkoutValidating'),
          onSaving: () => _setSubmitStage('checkoutSaving'),
        );
      } on Object catch (failure) {
        return _checkOriginalResult(submitError: failure);
      }
      return _showCommitted(result);
    }

    try {
      if (outcomeUncertain || cart.snapshot?.completedId != null) {
        return await _checkOriginalResult();
      }
      final activity = paymentActivity;
      if (activity == null) return await commit();
      SaleReceipt? committed;
      try {
        _setSubmitStage('checkoutWaitingDatabase');
        await activity.run(() async {
          _setSubmitStage('checkoutPreparingBasket');
          return committed = await commit();
        });
      } on Object {
        // Releasing the payment activity can fail after a proven commit.
        // Report its receipt while the same workspace is still current.
        if (committed == null || !sameDraft) rethrow;
      }
      return sameDraft ? committed : null;
    } on AppError catch (e) {
      error = e.message;
      pricingWarning = e.arguments['challenge'] as String?;
      if (e.message == 'm513Changed') {
        nonCash = nonCash?.unconfirmed;
        additionalPayments = additionalPayments
            .map((part) => part.unconfirmed)
            .toList(growable: false);
        try {
          await loadPaymentMethods();
        } on Object {
          // Keep the authoritative rejection visible.
        }
      }
      if (e.message == 'm571SelectMember') {
        try {
          await _loadMemberOptions();
        } on Object {
          // The original authoritative rejection remains actionable.
        }
      }
      await cart.refresh();
      if (cart.snapshot?.completedId != null) {
        return await _checkOriginalResult();
      }
      return null;
    } on FormatException {
      error = 'm3InvalidPayment';
      return null;
    } on Object {
      if (outcomeUncertain) return await _checkOriginalResult();
      error = 'm3OperationFailed';
      return null;
    } finally {
      cart.endCheckout();
      _submitDelay?.cancel();
      _showSubmitStage = false;
      submitting = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _submitDelay?.cancel();
    _drawerGeneration++;
    cart.removeListener(_basketChanged);
    name.removeListener(_customerEdited);
    phone.removeListener(_customerEdited);
    address.removeListener(_customerEdited);
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }
}
