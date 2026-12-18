import 'receipt_photo_screen.dart';
import 'dart:io';
import '../../../experiment/product_photo_slot.dart';
import '../../../experiment/product_photos.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as photo_path;
import 'package:uuid/uuid.dart';
import '../domain/stock_rules.dart' show averageCost, wholesaleWarnings;
import '../../../core/presentation/bottom_action_bar.dart';
import '../../management/domain/management_role.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';
import 'whole_quantity_formatter.dart';
import 'dart:convert';
import 'package:kasir_app/l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../domain/inventory_models.dart';
import '../application/inventory_service.dart';
import '../domain/product_group.dart';
import '../domain/product_entry_rules.dart';
import '../../../core/domain/warranty_term.dart';
import '../domain/stock_input.dart';
import 'stock_input_fields.dart';
import 'product_unit_editor.dart';
import 'stock_acquisition_editor.dart';
import 'confirm_free_cost.dart';
import 'relation_field.dart';
import 'size_input_formatter.dart';
import 'expiry_date_field.dart';
import '../../settings/domain/store_ui_preferences.dart';
import '../../settings/domain/store_profile.dart';
import '../../settings/application/settings_service.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../core/money/money_field.dart';
import '../../settings/presentation/language_button.dart';
import '../../settings/domain/store_feature_policy.dart';

enum ProductFormAction { receive }

/// Form expanded only as needed. Stock/value cannot be edited in master fields.
class ProductForm extends StatefulWidget {
  const ProductForm({
    super.key,
    this.product,
    this.initialBarcode,
    this.forReceiptDraft = false,
    this.canOpenReceiving = false,
    this.stageForGroup = false,
    this.groupCandidate,
  });
  final InventoryProduct? product;
  final GroupedProductInput? groupCandidate;
  final String? initialBarcode;
  final bool forReceiptDraft, canOpenReceiving, stageForGroup;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final name = TextEditingController(),
      price = MoneyEditingController(),
      sku = TextEditingController(),
      barcode = TextEditingController(),
      aliases = TextEditingController(),
      minimum = TextEditingController(text: '5'),
      wholesale = MoneyEditingController(),
      packLabel = TextEditingController(),
      packSize = TextEditingController(),
      baseUnit = TextEditingController(text: 'pcs'),
      size = TextEditingController(),
      shelf = TextEditingController(),
      note = TextEditingController(),
      warranty = TextEditingController(),
      cost = MoneyEditingController(),
      expiry = TextEditingController();
  final stockInput = StockInputController(count: '');
  final units = <ProductUnitInput>[];
  final openingParts = <StockAcquisitionPart>[];
  bool _baseUnitEdited = false;
  bool get _showUnits =>
      _policy.packaging &&
      context.read<AppServices>().database.schemaVersion >= 68;
  final costFocus = FocusNode(),
      wholesaleFocus = FocusNode(),
      retailFocus = FocusNode();
  MasterRecord? category, selectedShelf, masterSupplier;
  final supplierLinks = <MasterRecord>[];
  int supplierPickerRevision = 0;
  bool get supportsSupplierLinks =>
      context.read<AppServices>().database.schemaVersion >= 46;
  String? _baseline, _originalReferenceText;
  String? sizeUnit;
  bool tracking = false, low = true, busy = false;
  bool _wholesaleExpanded = false;
  String? error;
  TextEditingController? _invalidField;
  final _scroll = ScrollController();
  final _anchors = <TextEditingController, GlobalKey>{};
  final _focusNodes = <TextEditingController, FocusNode>{};
  final _attributesTile = ExpansibleController(),
      _wholesaleTile = ExpansibleController(),
      _placementTile = ExpansibleController(),
      _notesTile = ExpansibleController(),
      _warningsTile = ExpansibleController();
  bool _attributesExpanded = false,
      _placementExpanded = false,
      _notesExpanded = false,
      _warningsExpanded = false;
  GlobalKey _anchor(TextEditingController controller) =>
      _anchors.putIfAbsent(controller, GlobalKey.new);
  FocusNode _focus(TextEditingController controller) =>
      identical(controller, price)
      ? retailFocus
      : identical(controller, cost)
      ? costFocus
      : identical(controller, wholesale)
      ? wholesaleFocus
      : _focusNodes.putIfAbsent(controller, FocusNode.new);
  String? _fieldError(TextEditingController controller) =>
      _invalidField == controller && error != null ? tr(context, error!) : null;
  Widget _tracked(TextEditingController controller, Widget child) =>
      KeyedSubtree(key: _anchor(controller), child: child);

  /// Validate in visible field order. Optional hidden features never demand
  /// invented cost/quantity/date values; persisted relations require real IDs.
  ({TextEditingController field, String key})? _firstInvalid() {
    ({TextEditingController field, String key}) fail(
      TextEditingController c,
      String key,
    ) => (field: c, key: key);
    if (name.text.trim().isEmpty) return fail(name, 'productNameIsRequired');
    try {
      final amount = ProductAttributes.parseSize(
        size.text,
        language: _sizeLanguage!,
      );
      if ((amount == null) != (sizeUnit == null)) {
        return fail(size, 'm51AttributesInvalid');
      }
    } catch (_) {
      return fail(size, 'm51AttributesInvalid');
    }
    if (shelf.text.trim().isNotEmpty && selectedShelf == null) {
      return fail(shelf, 'm54ShelfNotRegistered');
    }
    try {
      ProductAttributes(sizeMilli: null, unit: null, note: note.text);
    } catch (_) {
      return fail(note, 'm51AttributesInvalid');
    }
    if (_policy.warranty) {
      try {
        WarrantyTerm.parseOptional(warranty.text);
      } on AppError catch (e) {
        return fail(warranty, e.message);
      }
    }
    try {
      price.parseMoney(finish: true);
    } catch (_) {
      return fail(price, 'm54FieldInvalid');
    }
    if (wholesale.text.isNotEmpty) {
      try {
        if (wholesale.parseMoney(finish: true).amountMinor <= 0) {
          return fail(wholesale, 'm31WholesalePositive');
        }
      } catch (_) {
        return fail(wholesale, 'm54FieldInvalid');
      }
    }
    final prices = priceErrors;
    if (prices.contains('m52PurchaseAboveRetail') &&
        widget.product?.stockTracked == true) {
      return fail(price, 'm52PurchaseAboveRetail');
    }
    if (prices.contains('m52WholesaleAboveRetail')) {
      return fail(wholesale, 'm52WholesaleAboveRetail');
    }
    if (_policy.packaging &&
        (packLabel.text.isNotEmpty || packSize.text.isNotEmpty)) {
      if (packLabel.text.trim().isEmpty) {
        return fail(packLabel, 'm31PackRequired');
      }
      try {
        parseWholeQuantity(packSize.text, positive: true);
      } catch (_) {
        return fail(packSize, 'm31PackRequired');
      }
    }
    if (widget.product == null &&
        !untracked &&
        ((openingParts.isEmpty && _form.requireInitialStock) ||
            stockInput.quantity.text.isNotEmpty)) {
      if (stockInput.quantity.text.isEmpty) {
        return fail(stockInput.quantity, 'm53InitialQuantityRequired');
      }
      try {
        stockInput.parse();
      } catch (_) {
        return fail(stockInput.quantity, 'm54FieldInvalid');
      }
      if (initialError != null) return fail(stockInput.quantity, initialError!);
    }
    if (_showCost && (widget.product == null || untracked)) {
      final required =
          (widget.product == null &&
              openingParts.isEmpty &&
              _form.requirePurchaseCost) ||
          (_policy.cost &&
              (untracked || (int.tryParse(stockInput.quantity.text) ?? 0) > 0));
      if (required &&
          cost.text.isEmpty &&
          widget.product?.referenceCostMicros == null) {
        return fail(
          cost,
          untracked
              ? 'm52ReferenceCostRequired'
              : 'purchasePriceIsRequiredForInitialStock',
        );
      }
      if (cost.text.isNotEmpty) {
        try {
          cost.parseMoney(finish: true);
        } catch (_) {
          return fail(cost, 'm54FieldInvalid');
        }
      }
      if (prices.contains('m52PurchaseAboveRetail')) {
        return fail(cost, 'm52PurchaseAboveRetail');
      }
    }
    if (_policy.expiry &&
        (widget.product == null || untracked) &&
        expiry.text.isNotEmpty) {
      try {
        final date = CalendarDate(expiry.text);
        if (widget.product == null) {
          validateNewExpiry(
            date,
            context.read<AppServices>().management.clock.now,
          );
        }
      } catch (e) {
        return fail(expiry, e is AppError ? e.message : 'm54FieldInvalid');
      }
    }
    try {
      parseWholeQuantity(minimum.text);
    } catch (_) {
      return fail(minimum, 'm54FieldInvalid');
    }
    return null;
  }

  Future<void> _showInvalid(
    TextEditingController controller,
    String key,
  ) async {
    setState(() {
      busy = false;
      error = key;
      _invalidField = controller;
      if ([size, packLabel, packSize].contains(controller)) {
        _attributesExpanded = true;
      }
      if (controller == shelf) _placementExpanded = true;
      if (controller == note) _notesExpanded = true;
      if (controller == wholesale) _wholesaleExpanded = true;
      if (controller == minimum || controller == expiry) {
        _warningsExpanded = true;
      }
    });
    if ([size, packLabel, packSize].contains(controller)) {
      _attributesTile.expand();
    }
    if (controller == shelf) _placementTile.expand();
    if (controller == note) _notesTile.expand();
    if (controller == wholesale) _wholesaleTile.expand();
    if (controller == minimum || controller == expiry) _warningsTile.expand();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    // Lazy children may not exist until their panel enters the viewport. Reveal
    // boundedly, then focus only after the enabled error field has been built.
    if (_anchor(controller).currentContext == null && _scroll.hasClients) {
      _scroll.jumpTo(0);
      await WidgetsBinding.instance.endOfFrame;
    }
    for (var step = 0; mounted && step < 64; step++) {
      final target = _anchor(controller).currentContext;
      if (target != null) {
        if (!target.mounted) return;
        await Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: const Duration(milliseconds: 150),
        );
        if (mounted) _focus(controller).requestFocus();
        return;
      }
      if (!_scroll.hasClients ||
          _scroll.offset >= _scroll.position.maxScrollExtent) {
        return;
      }
      _scroll.jumpTo(
        (_scroll.offset + 220).clamp(0, _scroll.position.maxScrollExtent),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  StoreUiPreferences _form = const StoreUiPreferences();
  StoreFeaturePolicy _policy = const StoreFeaturePolicy();
  StoreProfile? _profile;
  bool get _usesPreset => (_profile?.templateVersion ?? 0) > 0;

  bool _allows(StoreProfileFeature feature) =>
      !_usesPreset || (_profile?.values.allows(feature) ?? true);
  bool get _showCost =>
      _usesPreset ? _allows(StoreProfileFeature.purchaseCost) : _policy.cost;
  bool get _compactNew =>
      widget.product == null &&
      _profile?.origin == StoreProfileTemplate.simple &&
      !_form.detailedProductForm;
  bool get _showPlacement =>
      !_compactNew ||
      _policy.barcode ||
      _allows(StoreProfileFeature.categories) ||
      _allows(StoreProfileFeature.suppliers) ||
      _allows(StoreProfileFeature.shelves) ||
      widget.initialBarcode != null;
  bool get _showStockPanel =>
      !_compactNew ||
      _showCost ||
      !untracked ||
      _policy.stockMode != StockMode.off;
  bool get _showInitialStock =>
      _allows(StoreProfileFeature.initialStock) || !untracked;
  bool _policyRequested = false, _policyLoading = true, _trackStock = true;
  Future<void> _loadPolicy() async {
    try {
      final services = context.read<AppServices>();
      final settings = services.settings;
      final policy = await settings.featurePolicy();
      final initial = widget.groupCandidate;
      final masters = initial == null
          ? null
          : await services.inventory.groupDraftMasters(initial.product);
      var preferences = const StoreUiPreferences();
      StoreProfile? profile;
      try {
        if (services.database.schemaVersion >= 59) {
          profile = await settings.storeProfile();
          preferences = profile.values.ui;
        } else {
          preferences = await settings.storeUiPreferences();
        }
      } on Object {
        // A missing display preference does not prevent adding stock.
      }
      if (!mounted) return;
      final unchanged = _baseline == snapshot();
      final detailed = preferences.detailedProductForm;
      setState(() {
        _policy = policy;
        _profile = profile;
        _form = preferences;
        if (masters != null) {
          category = masters.category;
          selectedShelf = masters.shelf;
          masterSupplier = masters.suppliers.firstOrNull;
          supplierLinks.addAll(masters.suppliers);
        }
        if (detailed) {
          _attributesExpanded = true;
          _placementExpanded = true;
          _notesExpanded = true;
          _warningsExpanded = true;
          _wholesaleExpanded = true;
        }
        _policyLoading = false;
        if (unchanged) _baseline = snapshot();
      });
      if (detailed) {
        // The lazy form may have built a collapsed panel while policy loaded.
        // Keep the same controllers and open panels that are already mounted.
        _attributesTile.expand();
        _placementTile.expand();
        _notesTile.expand();
        _warningsTile.expand();
        _wholesaleTile.expand();
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.product == null) barcode.text = widget.initialBarcode ?? '';
    if (widget.product == null && widget.forReceiptDraft) {
      stockInput.quantity.text = '0';
    }
    final product = widget.product;
    if (widget.groupCandidate case final candidate?) {
      final defaults = candidate.product;
      name.text = defaults.name;
      sku.text = defaults.sku ?? '';
      barcode.text = defaults.barcode ?? '';
      aliases.text = defaults.aliases.join(', ');
      packLabel.text = defaults.packLabel ?? '';
      packSize.text = defaults.packSize?.toString() ?? '';
      baseUnit.text = defaults.baseUnit ?? 'pcs';
      _baseUnitEdited = defaults.baseUnit != null;
      units.addAll(defaults.units);
      openingParts.addAll(candidate.initialParts);
      sizeUnit = defaults.attributes?.unit;
      shelf.text = defaults.attributes?.shelf ?? '';
      note.text = defaults.attributes?.note ?? '';
      warranty.text = defaults.warrantyMonths?.toString() ?? '';
      minimum.text = defaults.minStock.toString();
      tracking = defaults.expiryEnabled;
      low = defaults.lowStockEnabled;
      _trackStock = candidate.stockTracking;
      expiry.text = candidate.expiry?.iso ?? '';
      final entered =
          candidate.initialPurchase?.input ?? candidate.initialInput;
      stockInput.quantity.text =
          (entered?.count ?? candidate.initialQuantity)?.toString() ?? '';
      if (entered != null) {
        stockInput.unit = entered.unit;
        stockInput.size.text = entered.packSize?.toString() ?? '';
        if (entered.packLabel case final label?) stockInput.packLabel = label;
      }
    }
    if (product != null) {
      name.text = product.name;
      packLabel.text = product.packLabel ?? '';
      packSize.text = product.packSize?.toString() ?? '';
      baseUnit.text = product.baseUnit;
      units.addAll(
        product.units.where((unit) => !unit.legacy).map((unit) {
          final minor = unit.priceMinor;
          return ProductUnitInput(
            id: unit.id,
            label: unit.label,
            alias: unit.alias,
            factor: unit.factor,
            barcode: unit.barcode,
            price: minor == null
                ? null
                : Money.fromStoredMinor(
                    minor,
                    product.row['currency_code'] as String,
                    product.row['currency_scale'] as int,
                  ),
            active: unit.active,
            purchase: unit.purchase,
            sale: unit.sale,
          );
        }),
      );
      sizeUnit = product.attributes.unit;
      shelf.text = product.attributes.shelf ?? '';
      if (!product.stockTracked) {
        expiry.text = product.row['reference_expiry_date'] as String? ?? '';
      }
      if (product.row['shelf_id'] != null) {
        selectedShelf = MasterRecord(
          id: EntityId(product.row['shelf_id'] as String),
          name: shelf.text,
        );
      }
      note.text = product.attributes.note ?? '';
      warranty.text = product.warrantyMonths?.toString() ?? '';
      price.text = product.priceMinor.toString();
      sku.text = product.sku;
      barcode.text = product.barcode ?? '';
      aliases.text = product.row['aliases'] as String? ?? '';
      if (product.row['master_supplier_id'] != null) {
        masterSupplier = MasterRecord(
          id: EntityId(product.row['master_supplier_id'] as String),
          name: product.row['master_supplier_name'] as String? ?? '',
        );
      }
      supplierLinks.addAll(product.supplierLinks);
      if (supplierLinks.isEmpty && masterSupplier != null) {
        supplierLinks.add(masterSupplier!);
      }
      minimum.text = product.row['min_stock'].toString();
      tracking = product.expiryEnabled;
      low = product.row['low_stock_enabled'] == 1;
      if (product.row['category_id'] != null) {
        category = MasterRecord(
          id: EntityId(product.row['category_id'] as String),
          name: product.row['category_name'] as String? ?? '',
        );
      }
    }
  }

  bool _moneyLoaded = false;
  String? _sizeLanguage;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_policyRequested) {
      _policyRequested = true;
      _loadPolicy();
    }
    final language = Localizations.localeOf(context).languageCode;
    if (_sizeLanguage != null &&
        _sizeLanguage != language &&
        size.text.trim().isNotEmpty) {
      try {
        size.text = ProductAttributes(
          sizeMilli: ProductAttributes.parseSize(
            size.text,
            language: _sizeLanguage!,
          ),
          unit: sizeUnit ?? 'g',
        ).sizeText(language);
      } on AppError {
        // Preserve incomplete input rather than guessing its decimal convention.
        error = 'm51AttributesInvalid';
      }
    }
    _sizeLanguage = language;
    if (!_moneyLoaded && widget.product != null) {
      size.text = widget.product!.attributes.sizeText(language);
      final codec = moneyCodec(context);
      price.text = codec.format(
        Money.fromStoredMinor(
          widget.product!.priceMinor,
          codec.policy.code,
          codec.policy.scale,
        ),
        label: false,
      );
    }
    if (!_moneyLoaded && widget.product?.wholesaleMinor != null) {
      final codec = moneyCodec(context);
      wholesale.text = codec.format(
        Money.fromStoredMinor(
          widget.product!.wholesaleMinor!,
          codec.policy.code,
          codec.policy.scale,
        ),
        label: false,
      );
    }
    if (!_moneyLoaded) {
      final codec = moneyCodec(context);
      for (final controller in [price, wholesale, cost]) {
        controller.codec = codec;
      }
      if (widget.groupCandidate case final candidate?) {
        final defaults = candidate.product;
        price.text = codec.format(defaults.sellingPrice, label: false);
        final wholesalePrice = defaults.wholesalePrice;
        if (wholesalePrice != null) {
          wholesale.text = codec.format(wholesalePrice, label: false);
        }
        size.text = defaults.attributes?.sizeText(language) ?? '';
        final initialCost =
            candidate.initialPurchase?.costPerInput ??
            candidate.unitCost ??
            candidate.referenceCost;
        if (initialCost != null) {
          cost.text = codec.format(
            initialCost.roundToMoney(codec.policy),
            label: false,
          );
        }
      }
      if (widget.product?.stockTracked == false &&
          widget.product!.referenceCostMicros != null) {
        final original = CostAmount(
          widget.product!.referenceCostMicros!,
          currencyCode: codec.policy.code,
          currencyScale: codec.policy.scale,
        );
        cost.text = codec.format(
          original.roundToMoney(codec.policy),
          label: false,
        );
        _originalReferenceText = cost.text;
      }
    }
    _moneyLoaded = true;
    _baseline ??= snapshot();
  }

  bool get untracked {
    if (widget.product != null) return !widget.product!.stockTracked;
    if (!_policy.enforced) return !_trackStock;
    return switch (_policy.stockMode) {
      StockMode.off => true,
      StockMode.all => false,
      StockMode.partial => !_trackStock,
    };
  }

  String snapshot() {
    Object money(MoneyEditingController c) =>
        c.text.isEmpty ? '' : c.canonicalMoney?.amountMinor ?? c.text;
    Object physicalSize() {
      try {
        return ProductAttributes.parseSize(
              size.text,
              language: _sizeLanguage ?? 'id',
            ) ??
            '';
      } catch (_) {
        return size.text;
      }
    }

    return jsonEncode([
      name.text,
      money(price),
      sku.text,
      barcode.text,
      aliases.text,
      minimum.text,
      money(wholesale),
      packLabel.text,
      packSize.text,
      baseUnit.text,
      for (final unit in units)
        [
          unit.id?.value,
          unit.label,
          unit.alias,
          unit.factor,
          unit.barcode,
          unit.price?.amountMinor,
          unit.active,
          unit.purchase,
          unit.sale,
        ],
      for (final part in openingParts)
        [
          StockInput.encodeComponents([part.input]),
          part.cost?.micros,
          part.confirmedFree,
        ],
      physicalSize(),
      sizeUnit,
      selectedShelf?.id.value,
      shelf.text,
      note.text,
      warranty.text,
      money(cost),
      expiry.text,
      if (widget.product == null && !untracked) ...[
        stockInput.quantity.text,
        if (stockInput.unit == StockInputUnit.pack) ...[
          stockInput.size.text,
          stockInput.packLabel,
        ],
        stockInput.unitKey,
      ],
      category?.id.value,
      masterSupplier?.id.value,
      supplierLinks.map((supplier) => supplier.id.value).toList(),
      tracking,
      low,
      untracked,
    ]);
  }

  String? get initialError {
    if (widget.product != null || stockInput.quantity.text.isEmpty) return null;
    try {
      if (stockInput.quantity.text.length > 6 ||
          stockInput.parse().quantityBase > 999999) {
        return 'm52InitialQuantityLimit';
      }
    } catch (e) {
      return safeError(e);
    }
    return null;
  }

  List<ProductUnitInput> get _openingUnits => _showUnits
      ? units.where((unit) => unit.active && unit.purchase).toList()
      : const [];

  int? get _mixedOpeningQuantity {
    if (openingParts.isEmpty) return null;
    try {
      return StockInput.totalBase([
        stockInput.parse(allowBlank: true),
        for (final part in openingParts) part.input,
      ]);
    } on AppError {
      return null;
    }
  }

  List<String> get priceErrors {
    final retail = price.canonicalMoney;
    if (retail == null) return [];
    int? micros;
    var units = 1;
    if (widget.product?.stockTracked == true) {
      micros = widget.product!.valueMicros;
      units = widget.product!.quantity;
    } else if (cost.canonicalMoney != null) {
      micros = CostAmount.fromMoney(cost.canonicalMoney!).micros;
      if (!untracked && stockInput.unit == StockInputUnit.pack) {
        try {
          units = parseWholeQuantity(stockInput.size.text, positive: true);
        } catch (_) {
          return [];
        }
      }
    }
    return masterPriceErrors(
      retail: retail,
      wholesale: wholesale.canonicalMoney,
      costMicros: micros,
      costQuantity: units,
    );
  }

  @override
  void dispose() {
    for (final tile in [
      _attributesTile,
      _wholesaleTile,
      _placementTile,
      _notesTile,
      _warningsTile,
    ]) {
      tile.dispose();
    }
    _scroll.dispose();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    for (final c in [
      name,
      price,
      sku,
      barcode,
      aliases,
      minimum,
      wholesale,
      packLabel,
      packSize,
      baseUnit,
      size,
      shelf,
      note,
      warranty,
      cost,
      expiry,
    ]) {
      c.dispose();
    }
    stockInput.dispose();
    costFocus.dispose();
    wholesaleFocus.dispose();
    retailFocus.dispose();
    super.dispose();
  }

  Widget field(
    TextEditingController c,
    String label, {
    bool number = false,
  }) => Padding(
    key: _anchor(c),
    padding: const EdgeInsets.only(bottom: 16),
    child: ManagedTextField(
      key: identical(c, barcode)
          ? const ValueKey('product-barcode-input')
          : null,
      controller: c,
      focusNode: _focus(c),
      enabled: !busy,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      inputFormatters: number ? const [WholeQuantityFormatter()] : null,
      decoration: InputDecoration(
        labelText:
            identical(c, sku) || identical(c, note) || identical(c, minimum)
            ? null
            : label,
        label: identical(c, sku) || identical(c, note) || identical(c, minimum)
            ? Text(label, maxLines: 2)
            : null,
        errorText: _fieldError(c),
        helperText: identical(c, name) ? tr(context, 'm56RequiredField') : null,
        suffixIcon: identical(c, barcode)
            ? IconButton(
                key: const ValueKey('product-barcode-camera'),
                tooltip: tr(context, 'm53CameraScan'),
                onPressed: busy
                    ? null
                    : () async {
                        FocusManager.instance.primaryFocus?.unfocus();
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => BarcodeScannerScreen(
                              inventory: true,
                              lookup: (code, requireIntent) async {
                                if (!mounted) {
                                  return const BarcodeFeedback(
                                    'm3OperationFailed',
                                  );
                                }
                                requireIntent();
                                setState(() => barcode.text = code);
                                return const BarcodeFeedback(
                                  'm53CameraCodeCopied',
                                  success: true,
                                );
                              },
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.qr_code_scanner),
              )
            : null,
      ),
    ),
  );
  PhotoPair? _photoDraft;
  bool _removePhoto = false;
  bool _photoBusy = false;
  String? _photoError;

  bool get _photoDirty => _photoDraft != null || _removePhoto;

  Future<void> _pickPhoto(ProductPhotos photos) async {
    final app = context.read<AppServices>();
    final access = app.management;
    final grant = access.generation, generation = app.database.generation;
    final staged = File(
      photo_path.join(photos.root.path, '${const Uuid().v4()}.input'),
    );
    bool current() =>
        mounted &&
        access.generation == grant &&
        app.database.generation == generation &&
        access.isUnlocked &&
        photos.enabled;
    setState(() {
      _photoBusy = true;
      _photoError = null;
    });
    try {
      await access.authorizeCurrent(capability: ManagementCapability.inventory);
      await staged.parent.create(recursive: true);
      final selected = await access.systemInteraction(
        () => const KasirPlatform().callNullable<String>('pickImport', {
          'path': staged.path,
          'mime': 'image/*',
          'maxBytes': maxPhotoInputBytes,
        }),
        discard: (_) async {
          if (await staged.exists()) await staged.delete();
        },
      );
      if (selected != staged.path || !current()) return;
      if (await staged.length() > maxPhotoInputBytes) {
        throw const FormatException();
      }
      final pair = await photos.process(await staged.readAsBytes());
      if (current()) {
        setState(() {
          _photoDraft = pair;
          _removePhoto = false;
        });
      }
    } on Exception {
      if (current()) setState(() => _photoError = 'm5132PhotoError');
    } finally {
      if (await staged.exists()) await staged.delete();
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _takeProductPhoto(ProductPhotos photos) async {
    final app = context.read<AppServices>();
    final grant = app.management.generation;
    final generation = app.database.generation;
    setState(() => _photoBusy = true);
    try {
      final bytes = await captureExperimentalProductPhoto(context);
      if (bytes == null || !mounted) return;
      final pair = await photos.process(bytes);
      if (mounted &&
          generation == app.database.generation &&
          grant == app.management.generation &&
          app.management.isUnlocked) {
        setState(() {
          _photoDraft = pair;
          _removePhoto = false;
          _photoError = null;
        });
      }
    } on Exception {
      if (mounted) setState(() => _photoError = 'm5132PhotoError');
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _savePhoto(EntityId product, ProductPhotos photos) async {
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    final grant = app.management.generation;
    await app.management.authorizeCurrent(
      capability: ManagementCapability.inventory,
    );
    bool current() =>
        mounted &&
        photos.enabled &&
        app.management.isUnlocked &&
        app.management.generation == grant &&
        app.database.generation == generation;
    if (!current()) throw StateError('photoSessionChanged');
    if (_removePhoto) {
      await photos.remove(product.value, authorized: current);
    } else if (_photoDraft case final pair?) {
      await photos.replace(product.value, pair, authorized: current);
    }
  }

  Future<void> _finishPhoto(EntityId product, ProductPhotos photos) async {
    try {
      await _savePhoto(product, photos);
    } on Object {
      // A photo failure cannot roll back or duplicate a committed product.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'm5132PhotoSaveFailed'))),
        );
      }
    }
  }

  Widget _photoForm(ProductPhotos photos) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_photoDraft case final pair?)
        Image.memory(pair.master, width: 160, height: 160, fit: BoxFit.contain)
      else if (widget.product case final product? when !_removePhoto)
        ?productPhoto(context, product.id.value, size: 160, master: true),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: busy || _photoBusy ? null : () => _pickPhoto(photos),
            child: Text(tr(context, 'm5132PhotoChoose')),
          ),
          OutlinedButton(
            onPressed: busy || _photoBusy
                ? null
                : () => _takeProductPhoto(photos),
            child: Text(tr(context, 'm5132PhotoTake')),
          ),
          if (_photoDraft != null || (widget.product != null && !_removePhoto))
            TextButton(
              onPressed: busy || _photoBusy
                  ? null
                  : () {
                      setState(() {
                        _photoDraft = null;
                        _removePhoto = widget.product != null;
                      });
                    },
              child: Text(tr(context, 'm5132PhotoRemove')),
            ),
        ],
      ),
      if (_photoError case final error?) Text(tr(context, error)),
    ],
  );

  Future<void> save() async {
    if (_photoBusy) return;
    if (busy) return;
    if (_policyLoading) return;
    final invalid = _firstInvalid();
    if (invalid != null) {
      await _showInvalid(invalid.field, invalid.key);
      return;
    }
    setState(() {
      busy = true;
      error = null;
      _invalidField = null;
    });
    try {
      final service = context.read<AppServices>().inventory;
      final hardErrors = priceErrors;
      if (hardErrors.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(tr(dialog, 'm52Review')),
            content: Text(hardErrors.map((key) => tr(dialog, key)).join('\n')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(tr(dialog, 'm52Review')),
              ),
            ],
          ),
        );
        if (mounted) {
          setState(() {
            error = hardErrors.first;
            busy = false;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              (hardErrors.first == 'm52WholesaleAboveRetail'
                      ? wholesaleFocus
                      : widget.product?.stockTracked == true
                      ? retailFocus
                      : costFocus)
                  .requestFocus();
            }
          });
        }
        return;
      }
      if (initialError != null) throw AppError(initialError!);
      final term = _policy.warranty
          ? WarrantyTerm.parseOptional(warranty.text)
          : null;
      final warrantyChanged =
          _policy.warranty && term != widget.product?.warrantyMonths;
      final input = ProductInput(
        name: name.text,
        sellingPrice: price.parseMoney(finish: true),
        wholesalePrice: wholesale.text.isEmpty
            ? null
            : wholesale.parseMoney(finish: true),
        packLabel: packLabel.text.trim().isEmpty ? null : packLabel.text.trim(),
        packSize: packSize.text.isEmpty
            ? null
            : parseWholeQuantity(packSize.text, positive: true),
        baseUnit: _showUnits && _baseUnitEdited ? baseUnit.text : null,
        units: _showUnits ? List.unmodifiable(units) : const [],
        sku: sku.text,
        barcode: barcode.text,
        categoryId: category?.id,
        masterSupplierId: masterSupplier?.id,
        supplierIds: supportsSupplierLinks
            ? supplierLinks.map((supplier) => supplier.id).toList()
            : null,
        aliases: aliases.text.split(','),
        minStock: parseWholeQuantity(minimum.text),
        lowStockEnabled: low,
        expiryEnabled: tracking,
        warrantyMonths: warrantyChanged ? term : null,
        attributes: ProductAttributes(
          sizeMilli: ProductAttributes.parseSize(
            size.text,
            language: _sizeLanguage!,
          ),
          unit: sizeUnit,
          shelf: selectedShelf?.name ?? shelf.text,
          note: note.text,
        ),
        shelfId: selectedShelf?.id,
      );
      final product = widget.product;
      if (_policyLoading) return;
      final entered = product == null && !untracked
          ? stockInput.quantity.text.isEmpty &&
                    (!_showCost || cost.text.isEmpty)
                ? StockInput(0)
                : stockInput.parse(allowBlank: true)
          : null;
      if (widget.forReceiptDraft && (entered?.quantityBase ?? 0) != 0) {
        throw const AppError('m53ReceiptNewProductZero');
      }
      final purchase = entered != null && _showCost && cost.text.isNotEmpty
          ? StockPurchase(
              entered,
              CostAmount.fromMoney(cost.parseMoney(finish: true)),
            )
          : null;
      if (_policy.cost &&
          entered != null &&
          entered.quantityBase > 0 &&
          purchase == null) {
        throw const AppError('purchasePriceIsRequiredForInitialStock');
      }
      CostAmount? reference;
      if (untracked) {
        if (_policy.cost &&
            cost.text.isEmpty &&
            product?.referenceCostMicros == null) {
          throw const AppError('m52ReferenceCostRequired');
        }
        reference = cost.text.isEmpty
            ? null
            : product != null &&
                  cost.text == _originalReferenceText &&
                  product.referenceCostMicros != null
            ? CostAmount(
                product.referenceCostMicros!,
                currencyCode: input.sellingPrice.currencyCode,
                currencyScale: input.sellingPrice.scale,
              )
            : CostAmount.fromMoney(cost.parseMoney(finish: true));
      }
      final newCost = purchase?.costPerInput ?? reference;
      final warnings = wholesaleWarnings(
        input.sellingPrice,
        input.wholesalePrice,
        product?.stockTracked == true
            ? product!.quantity
            : purchase?.input.quantityBase ?? 1,
        product?.stockTracked == true
            ? product!.valueMicros
            : purchase?.totalMicros ?? reference?.micros,
      );
      if (warnings.isNotEmpty) {
        final confirmed = await showManagedDialog<bool>(
          context: context,
          builder: (context) => ProtectedDialog(
            capability: ManagementCapability.inventory,
            child: AlertDialog(
              title: Text(tr(context, 'm31PriceWarning')),
              content: Text(warnings.map((key) => tr(context, key)).join('\n')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr(context, 'cancel')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(tr(context, 'continueAction')),
                ),
              ],
            ),
          ),
        );
        if (!mounted || confirmed != true) return;
      }
      var confirmedFree = false;
      if (newCost?.micros == 0 &&
          (product == null || newCost!.micros != product.referenceCostMicros)) {
        confirmedFree = await confirmFreeCost(context, 0);
        if (!confirmedFree || !mounted) return;
      }
      final configuredOpening = stockInput.pendingUnit && entered != null;
      if (configuredOpening &&
          !_openingUnits.any(
            (unit) =>
                unit.label == stockInput.packLabel &&
                unit.factor.toString() == stockInput.size.text,
          )) {
        throw const AppError('m511UnitChanged');
      }
      final mixed =
          !untracked &&
          (openingParts.isNotEmpty ||
              (configuredOpening && entered.quantityBase > 0));
      if (mixed && entered?.quantityBase == 0 && purchase != null) {
        throw const AppError('m31ConflictingInput');
      }
      final combined = mixed
          ? <StockAcquisitionPart>[
              if (entered != null && entered.quantityBase > 0)
                StockAcquisitionPart(
                  entered,
                  purchase?.costPerInput,
                  confirmedFree: confirmedFree,
                  requireConfigured: configuredOpening,
                ),
              ...openingParts,
            ]
          : const <StockAcquisitionPart>[];
      final date = expiry.text.isEmpty ? null : CalendarDate(expiry.text);
      if (product == null) {
        validateNewExpiry(
          date,
          context.read<AppServices>().management.clock.now,
        );
      }
      final preference = await context
          .read<AppServices>()
          .settings
          .lowPricePreference(input.sellingPrice.currencyCode);
      if (!mounted) return;
      var suppress = false;
      if (!preference.suppressed &&
          (input.sellingPrice.amountMinor < preference.threshold ||
              (input.wholesalePrice != null &&
                  input.wholesalePrice!.amountMinor < preference.threshold))) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
              scrollable: true,
              title: Text(tr(context, 'm52LowPriceTitle')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(tr(context, 'm52LowPriceBody')),
                  if (input.sellingPrice.amountMinor < preference.threshold)
                    Text(
                      '${tr(context, 'sellingPrice')}: ${operationalMoneyLabel(context, input.sellingPrice.amountMinor)}',
                    ),
                  if (input.wholesalePrice != null &&
                      input.wholesalePrice!.amountMinor < preference.threshold)
                    Text(
                      '${tr(context, 'm31WholesalePrice')}: ${operationalMoneyLabel(context, input.wholesalePrice!.amountMinor)}',
                    ),
                  if (!widget.stageForGroup)
                    CheckboxListTile(
                      value: suppress,
                      onChanged:
                          context.read<AppServices>().management.role ==
                              ManagementRole.owner
                          ? (value) => update(() => suppress = value!)
                          : null,
                      title: Text(
                        '${tr(context, 'm52SuppressLowPrice')} (${input.sellingPrice.currencyCode})',
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(tr(context, 'm52Review')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(tr(context, 'm52SaveAnyway')),
                ),
              ],
            ),
          ),
        );
        if (confirmed != true || !mounted) return;
      }
      if (product == null && widget.stageForGroup) {
        _baseline = snapshot();
        Navigator.pop(
          context,
          GroupedProductInput(
            input,
            initialParts: combined,
            initialQuantity:
                !mixed && purchase == null && entered?.quantityBase == 0
                ? 0
                : null,
            initialPurchase: mixed ? null : purchase,
            initialInput:
                !mixed && purchase == null && (entered?.quantityBase ?? 0) > 0
                ? entered
                : null,
            confirmedFree: confirmedFree,
            expiry: date,
            stockTracking: !untracked,
            referenceCost: reference,
          ),
        );
        return;
      }
      final photos = photoExperiment ? context.read<ProductPhotos?>() : null;
      if (product == null) {
        final created = await service.create(
          input,
          initialParts: combined,
          initialQuantity:
              !mixed && purchase == null && entered?.quantityBase == 0
              ? 0
              : null,
          initialPurchase: mixed ? null : purchase,
          initialInput:
              !mixed && purchase == null && (entered?.quantityBase ?? 0) > 0
              ? entered
              : null,
          confirmedFree: confirmedFree,
          expiry: date,
          stockTracking: !untracked,
          referenceCost: reference,
          suppressLowPriceWarning: suppress,
        );
        if (mounted && photos?.enabled == true && _photoDirty) {
          await _finishPhoto(created, photos!);
        }
      } else {
        final token = await service.edit(
          product.id,
          input,
          product.revision,
          confirmedFree: confirmedFree,
          referenceCost: reference,
          suppressLowPriceWarning: suppress,
          referenceExpiry: date,
          updateReferenceExpiry: untracked,
          clearWarranty: warrantyChanged && term == null,
        );
        if (mounted && photos?.enabled == true && _photoDirty) {
          await _finishPhoto(product.id, photos!);
        }
        _baseline = snapshot();
        if (mounted) Navigator.pop(context, token ?? true);
        return;
      }
      _baseline = snapshot();
      if (mounted) Navigator.pop(context, true);
    } on FormatException {
      if (mounted) {
        setState(() => error = 'm54FieldInvalid');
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
    child: ListenableBuilder(
      listenable: Listenable.merge([
        name,
        price,
        sku,
        barcode,
        aliases,
        minimum,
        wholesale,
        packLabel,
        packSize,
        size,
        shelf,
        note,
        warranty,
        cost,
        expiry,
        stockInput.quantity,
        stockInput.size,
      ]),
      builder: (context, _) => FormExitGuard(
        capability: ManagementCapability.inventory,
        busy: busy || _photoBusy,
        dirty: _photoDirty || (_baseline != null && snapshot() != _baseline),
        dirtyCheck: () =>
            _photoDirty || (_baseline != null && snapshot() != _baseline),
        child: Scaffold(
          appBar: AppBar(
            actions: const [LanguageButton()],
            toolbarHeight: MediaQuery.textScalerOf(context).scale(34) + 32,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr(context, 'm56LocalWarehouse'),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  tr(
                    context,
                    widget.product == null ? 'addProduct' : 'editProduct',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          body: SafeArea(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                if (_policyLoading)
                  Text(
                    tr(context, 'loading'),
                    key: const ValueKey('product-policy-loading'),
                  ),
                field(name, tr(context, 'productName')),
                if (activeProductPhotos(context) case final photos?
                    when !widget.stageForGroup)
                  _photoForm(photos),
                Padding(
                  key: _anchor(price),
                  padding: const EdgeInsets.only(bottom: 16),
                  child: MoneyField(
                    controller: price,
                    focusNode: retailFocus,
                    label: tr(context, 'sellingPrice'),
                    helperText: tr(context, 'm56RequiredField'),
                    enabled: !busy,
                    errorText:
                        _fieldError(price) ??
                        (priceErrors.contains('m52PurchaseAboveRetail') &&
                                widget.product?.stockTracked == true
                            ? tr(context, 'm52PurchaseAboveRetail')
                            : null),
                  ),
                ),
                if (_showStockPanel)
                  Material(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: const BorderRadius.all(Radius.circular(15)),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        key: const ValueKey('product-initial-stock'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              tr(context, 'm56StockAndCost'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (_showCost &&
                              (widget.product == null || untracked))
                            Padding(
                              key: _anchor(cost),
                              padding: const EdgeInsets.only(
                                top: 10,
                                bottom: 6,
                              ),
                              child: MoneyField(
                                controller: cost,
                                label: stockInput.pendingUnit && !untracked
                                    ? '${tr(context, 'purchasePricePerUnit')} (${stockInput.packLabel})'
                                    : tr(
                                        context,
                                        untracked
                                            ? 'm52ReferenceCost'
                                            : stockInput.unit ==
                                                  StockInputUnit.pack
                                            ? 'm31PurchasePerPack'
                                            : 'purchasePricePerUnit',
                                      ),
                                enabled: !busy,
                                focusNode: costFocus,
                                helperText: tr(
                                  context,
                                  (widget.product == null &&
                                              _form.requirePurchaseCost) ||
                                          (_policy.cost &&
                                              (untracked ||
                                                  (int.tryParse(
                                                            stockInput
                                                                .quantity
                                                                .text,
                                                          ) ??
                                                          0) >
                                                      0))
                                      ? 'm56RequiredField'
                                      : 'm56Optional',
                                ),
                                errorText:
                                    _fieldError(cost) ??
                                    (priceErrors.contains(
                                          'm52PurchaseAboveRetail',
                                        )
                                        ? tr(context, 'm52PurchaseAboveRetail')
                                        : null),
                              ),
                            ),
                          if (widget.product == null)
                            CheckboxListTile(
                              title: Text(tr(context, 'm53TrackThisProduct')),
                              contentPadding: EdgeInsets.zero,
                              subtitle: Text(tr(context, 'm53StockHelp')),
                              value: !untracked,
                              onChanged:
                                  busy ||
                                      _policyLoading ||
                                      (_policy.enforced &&
                                          _policy.stockMode !=
                                              StockMode.partial)
                                  ? null
                                  : (value) => setState(
                                      () => _trackStock = value ?? !untracked,
                                    ),
                            ),
                          if (widget.product == null && untracked)
                            Text(tr(context, 'm52UntrackedNote')),
                          if (widget.product case final current?) ...[
                            if (current.stockTracked) ...[
                              ListTile(
                                title: Text(tr(context, 'm56Physical')),
                                subtitle: Text(
                                  '${current.quantity} ${current.baseUnit}',
                                ),
                              ),
                              ListTile(
                                title: Text(
                                  AppLocalizations.of(
                                    context,
                                  )!.averageCostAmount(
                                    operationalMoneyCostLabel(
                                      context,
                                      current.quantity == 0 ||
                                              current.valueMicros == null
                                          ? null
                                          : averageCost(
                                              current.quantity,
                                              current.valueMicros!,
                                            ),
                                      currency: CurrencyPolicy.forCode(
                                        current.row['currency_code'] as String,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (widget.canOpenReceiving && !current.isDeleted)
                                OutlinedButton(
                                  onPressed: busy
                                      ? null
                                      : () => Navigator.maybePop(
                                          context,
                                          ProductFormAction.receive,
                                        ),
                                  child: Text(tr(context, 'receiveStock')),
                                ),
                            ] else
                              ListTile(
                                title: Text(tr(context, 'm52Untracked')),
                              ),
                          ],
                          if (widget.product == null &&
                              !untracked &&
                              _showInitialStock)
                            Builder(
                              builder: (context) {
                                final wasPending = stockInput.pendingUnit;
                                final oldKey = stockInput.unitKey;
                                final available = _openingUnits;
                                return StockInputFields(
                                  key: _anchor(stockInput.quantity),
                                  quantityFocus: _focus(stockInput.quantity),
                                  quantityFirst: true,
                                  showQuantityHelp: false,
                                  quantityHelper: tr(
                                    context,
                                    _form.requireInitialStock
                                        ? 'm56RequiredField'
                                        : 'm56Optional',
                                  ),
                                  controller: stockInput,
                                  enabled: !busy && !widget.forReceiptDraft,
                                  quantityLabel: tr(context, 'initialQuantity'),
                                  pendingUnits: available,
                                  baseLabel: available.isEmpty
                                      ? null
                                      : baseUnit.text,
                                  manualPackLabel: packLabel.text.trim().isEmpty
                                      ? null
                                      : packLabel.text.trim(),
                                  manualPackSize: int.tryParse(packSize.text),
                                  errorText:
                                      _fieldError(stockInput.quantity) ??
                                      (initialError == null
                                          ? null
                                          : message(context, initialError!)),
                                  onUnitChanged: () => setState(() {
                                    if ((wasPending ||
                                            stockInput.pendingUnit) &&
                                        oldKey != stockInput.unitKey) {
                                      cost.clear();
                                    }
                                    if (stockInput.unit ==
                                            StockInputUnit.pack &&
                                        !stockInput.pendingUnit) {
                                      if (stockInput.size.text.isEmpty) {
                                        stockInput.size.text = packSize.text;
                                      }
                                      stockInput.packLabel =
                                          packLabel.text.trim().isEmpty
                                          ? 'box'
                                          : packLabel.text.trim();
                                    }
                                  }),
                                );
                              },
                            ),
                          if (widget.forReceiptDraft)
                            Text(tr(context, 'm53ReceiptNewProductZero')),
                          if (widget.product == null &&
                              !untracked &&
                              !widget.forReceiptDraft) ...[
                            for (final (index, part) in openingParts.indexed)
                              ListTile(
                                title: Text(
                                  '${part.input.count} ${part.input.packLabel ?? baseUnit.text}',
                                ),
                                subtitle: Text(
                                  '${part.input.quantityBase} ${baseUnit.text}',
                                ),
                                trailing: IconButton(
                                  tooltip: tr(context, 'delete'),
                                  icon: const Icon(Icons.close),
                                  onPressed: busy
                                      ? null
                                      : () => setState(
                                          () => openingParts.removeAt(index),
                                        ),
                                ),
                              ),
                            if (_mixedOpeningQuantity case final total?)
                              Text(
                                '${tr(context, 'total')} · $total ${baseUnit.text}',
                              ),
                            if (openingParts.length < 31 &&
                                _openingUnits.isNotEmpty)
                              TextButton.icon(
                                icon: const Icon(Icons.add),
                                label: Text(tr(context, 'm511AddCount')),
                                onPressed: busy ? null : _addOpeningPart,
                              ),
                          ],
                          if (widget.product == null && untracked)
                            InputDecorator(
                              decoration: InputDecoration(
                                labelText: tr(context, 'initialQuantity'),
                                enabled: false,
                              ),
                              child: const Text('—'),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                if (!_compactNew)
                  Semantics(
                    header: true,
                    child: Text(
                      tr(context, 'm56AdditionalDetails'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                if (_showPlacement)
                  ExpansionTile(
                    key: const ValueKey('product-placement'),
                    controller: _placementTile,
                    initiallyExpanded: _placementExpanded,
                    onExpansionChanged: (value) => _placementExpanded = value,
                    tilePadding: EdgeInsets.zero,
                    title: Text(tr(context, 'm56Placement')),
                    children: [
                      field(sku, tr(context, 'storeCodeAutomaticIfEmpty')),
                      if (_policy.barcode || widget.initialBarcode != null)
                        field(barcode, tr(context, 'barcodeOptional')),
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => setState(
                                () => sku.text =
                                    'BRG-${const IdGenerator().next().value.toUpperCase()}',
                              ),
                        child: Text(tr(context, 'generateCode')),
                      ),
                      if (_allows(StoreProfileFeature.categories) ||
                          category != null)
                        RelationField(
                          kind: MasterKind.category,
                          value: category,
                          enabled: !busy,
                          onChanged: (value) =>
                              setState(() => category = value),
                        ),
                      field(
                        aliases,
                        tr(context, 'searchAliasesSeparatedByCommas'),
                      ),
                      if (_allows(StoreProfileFeature.shelves) ||
                          selectedShelf != null)
                        _tracked(
                          shelf,
                          RelationField(
                            kind: MasterKind.shelf,
                            queryController: shelf,
                            value: selectedShelf,
                            enabled: !busy,
                            focusNode: _focus(shelf),
                            errorText: _fieldError(shelf),
                            onQueryChanged: (text) => shelf.text = text,
                            onChanged: (value) => setState(() {
                              selectedShelf = value;
                              shelf.text = value?.name ?? shelf.text;
                            }),
                          ),
                        ),
                      if ((_allows(StoreProfileFeature.suppliers) ||
                              supplierLinks.isNotEmpty) &&
                          supportsSupplierLinks) ...[
                        Text(tr(context, 'm54SupplierLinksHelp')),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final supplier in supplierLinks)
                              InputChip(
                                key: ValueKey(
                                  'product-supplier-${supplier.id.value}',
                                ),
                                label: Text(
                                  supplier.isDeleted
                                      ? '${supplier.name} · ${tr(context, 'm54SupplierLinkArchived')}'
                                      : supplier.name,
                                ),
                                selected: masterSupplier?.id == supplier.id,
                                onSelected: busy || supplier.isDeleted
                                    ? null
                                    : (selected) => setState(() {
                                        masterSupplier = selected
                                            ? supplier
                                            : null;
                                      }),
                                onDeleted: busy
                                    ? null
                                    : () => setState(() {
                                        supplierLinks.remove(supplier);
                                        if (masterSupplier?.id == supplier.id) {
                                          masterSupplier = null;
                                        }
                                      }),
                              ),
                          ],
                        ),
                        RelationField(
                          key: ValueKey(
                            'product-supplier-add-$supplierPickerRevision',
                          ),
                          kind: MasterKind.supplier,
                          labelKey: 'addSupplier',
                          value: null,
                          enabled: !busy,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              if (!supplierLinks.any(
                                (supplier) => supplier.id == value.id,
                              )) {
                                supplierLinks.add(value);
                              }
                              supplierPickerRevision++;
                            });
                          },
                        ),
                      ] else if (_allows(StoreProfileFeature.suppliers) ||
                          masterSupplier != null) ...[
                        RelationField(
                          kind: MasterKind.supplier,
                          value: masterSupplier,
                          enabled: !busy,
                          onChanged: (value) =>
                              setState(() => masterSupplier = value),
                        ),
                        Text(tr(context, 'm53MasterSupplierHelp')),
                      ],
                    ],
                  ),
                if (_allows(StoreProfileFeature.singleSize) ||
                    size.text.isNotEmpty ||
                    _policy.packaging)
                  ExpansionTile(
                    key: const ValueKey('product-attributes'),
                    controller: _attributesTile,
                    initiallyExpanded: _attributesExpanded || _compactNew,
                    onExpansionChanged: (v) => _attributesExpanded = v,
                    title: Text(tr(context, 'm56SizePackaging')),
                    tilePadding: EdgeInsets.zero,
                    children: [
                      if (_allows(StoreProfileFeature.singleSize) ||
                          size.text.isNotEmpty) ...[
                        _tracked(
                          size,
                          ManagedTextField(
                            controller: size,
                            key: const ValueKey('product-size-input'),
                            inputFormatters: [
                              SizeInputFormatter(_sizeLanguage!),
                            ],
                            enabled: !busy,
                            focusNode: _focus(size),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              label: Text(tr(context, 'm51Size'), maxLines: 2),
                              helperText: tr(context, 'm51SizeHelp'),
                              errorText: _fieldError(size),
                            ),
                          ),
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: sizeUnit,
                          isExpanded: true,
                          itemHeight: null,
                          key: const ValueKey('product-size-unit'),
                          decoration: InputDecoration(
                            labelText: tr(context, 'm51Unit'),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: null,
                              child: Text(
                                tr(context, 'm51NoUnit'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            for (final unit in ProductAttributes.units)
                              DropdownMenuItem(
                                value: unit,
                                child: Text(
                                  unit == 'l'
                                      ? tr(context, 'm51Liter')
                                      : unit == 'ons'
                                      ? tr(context, 'm53Ons')
                                      : unit,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (value) => setState(() => sizeUnit = value),
                        ),
                      ],
                      if (_showUnits) ...[
                        const SizedBox(height: 16),
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(tr(context, 'm511Units')),
                          children: [
                            ManagedTextField(
                              controller: baseUnit,
                              enabled: !busy,
                              maxLength: 80,
                              decoration: InputDecoration(
                                labelText: tr(context, 'm511BaseUnit'),
                              ),
                              onChanged: (_) => _baseUnitEdited = true,
                            ),
                            for (var i = 0; i < units.length; i++)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(units[i].label),
                                subtitle: Text(
                                  '1 ${units[i].label} = ${units[i].factor} ${baseUnit.text}',
                                ),
                                trailing: units[i].active
                                    ? const Icon(Icons.edit_outlined)
                                    : Text(tr(context, 'm511InactiveUnit')),
                                onTap: busy ? null : () => _editUnit(i),
                              ),
                            TextButton.icon(
                              onPressed: busy ? null : () => _editUnit(null),
                              icon: const Icon(Icons.add),
                              label: Text(tr(context, 'm511AddUnit')),
                            ),
                          ],
                        ),
                      ],
                      if (_policy.packaging) ...[
                        const SizedBox(height: 16),
                        field(packLabel, tr(context, 'm31PackLabel')),
                        field(
                          packSize,
                          tr(context, 'm31PackSize'),
                          number: true,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(tr(context, 'm31PackConfigHelp')),
                        ),
                      ],
                      Text(tr(context, 'm51AttributesHelp')),
                    ],
                  ),
                if (!_compactNew)
                  ExpansionTile(
                    key: const ValueKey('product-notes'),
                    controller: _notesTile,
                    initiallyExpanded: _notesExpanded,
                    onExpansionChanged: (value) => _notesExpanded = value,
                    tilePadding: EdgeInsets.zero,
                    title: Text(tr(context, 'm51Note')),
                    children: [
                      _tracked(
                        note,
                        ManagedTextField(
                          controller: note,
                          focusNode: _focus(note),
                          enabled: !busy,
                          maxLength: 1000,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: tr(context, 'm51Note'),
                            errorText: _fieldError(note),
                          ),
                        ),
                      ),
                    ],
                  ),
                if (_policy.warranty)
                  field(
                    warranty,
                    tr(context, 'm54WarrantyMonths'),
                    number: true,
                  ),
                if (_policy.wholesale || wholesale.text.isNotEmpty)
                  ExpansionTile(
                    controller: _wholesaleTile,
                    tilePadding: EdgeInsets.zero,
                    key: ValueKey(
                      'wholesale-${error == 'm52WholesaleAboveRetail'}',
                    ),
                    // Keep disclosure with the form when a lazy row is evicted.
                    // A shared PageStorage entry also reaches text scrollables.
                    initiallyExpanded:
                        error == 'm52WholesaleAboveRetail' ||
                        _wholesaleExpanded,
                    onExpansionChanged: (value) => _wholesaleExpanded = value,
                    title: Text(tr(context, 'm31WholesaleOptional')),
                    children: [
                      _tracked(
                        wholesale,
                        MoneyField(
                          controller: wholesale,
                          wrapLabel: true,
                          label: tr(context, 'm31WholesalePrice'),
                          enabled: !busy,
                          focusNode: wholesaleFocus,
                          errorText:
                              _fieldError(wholesale) ??
                              (priceErrors.contains('m52WholesaleAboveRetail')
                                  ? tr(context, 'm52WholesaleAboveRetail')
                                  : null),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(tr(context, 'm31WholesaleHelp')),
                      ),
                    ],
                  ),
                if (!_compactNew || _policy.expiry || !untracked)
                  ExpansionTile(
                    controller: _warningsTile,
                    tilePadding: EdgeInsets.zero,
                    key: const ValueKey('product-warnings'),
                    initiallyExpanded: _warningsExpanded,
                    onExpansionChanged: (v) => _warningsExpanded = v,
                    title: Text(tr(context, 'stockAndExpiryWarnings')),
                    children: [
                      if (_policy.expiry &&
                          (widget.product == null || untracked))
                        _tracked(
                          expiry,
                          Focus(
                            focusNode: _focus(expiry),
                            child: ExpiryDateField(
                              controller: expiry,
                              enabled: !busy,
                              errorText: _fieldError(expiry),
                            ),
                          ),
                        ),
                      field(minimum, tr(context, 'minimumStock'), number: true),
                      SwitchListTile(
                        title: Text(tr(context, 'lowStockWarning')),
                        value: low,
                        onChanged: busy ? null : (v) => setState(() => low = v),
                      ),
                      if (_policy.expiry)
                        SwitchListTile(
                          title: Text(tr(context, 'trackExpiry')),
                          value: tracking,
                          onChanged: busy
                              ? null
                              : (v) => setState(() => tracking = v),
                        ),
                      Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          tr(context, 'stockCannotBeSoldFromItsExpiry'),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          bottomNavigationBar: BottomActionBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null)
                  BottomActionMessage(message(context, error!)),
                FilledButton(
                  onPressed: busy || _policyLoading ? null : save,
                  child: Text(tr(context, busy ? 'saving' : 'saveProduct')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _editUnit(int? index) async {
    final result = await showDialog<ProductUnitInput>(
      context: context,
      builder: (_) => ProductUnitEditor(
        unit: index == null ? null : units[index],
        baseLabel: baseUnit.text,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (index == null) {
        units.add(result);
      } else {
        units[index] = result;
      }
    });
  }

  Future<void> _addOpeningPart() async {
    final result = await showManagedDialog<StockAcquisitionPart>(
      context: context,
      builder: (_) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: StockAcquisitionEditor(
          options: [
            for (final unit in _openingUnits)
              (label: unit.label, factor: unit.factor, configured: null),
          ],
          baseLabel: baseUnit.text,
          showCost: _showCost,
          requireCost: _policy.cost || _form.requirePurchaseCost,
        ),
      ),
    );
    if (mounted && result != null) setState(() => openingParts.add(result));
  }
}
