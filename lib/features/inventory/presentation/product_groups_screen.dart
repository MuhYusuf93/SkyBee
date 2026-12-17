import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/pagination/paged_controller.dart';
import '../../../l10n/localization.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/inventory_service.dart';
import '../domain/inventory_models.dart';
import '../domain/product_group.dart';
import '../domain/warehouse_filter.dart';
import 'product_detail_screen.dart';
import 'product_form.dart';
import 'product_unit_editor.dart';
import 'relation_field.dart';

class ProductGroupsScreen extends StatelessWidget {
  const ProductGroupsScreen({
    super.key,
    this.group,
    this.selectGroup = false,
    this.filter,
  });

  final ProductGroup? group;
  final bool selectGroup;
  final WarehouseFilter? filter;

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(title: Text(group?.name ?? tr(context, 'm581ByGroup'))),
      body: SafeArea(
        child: ProductGroupList(
          group: group,
          selectGroup: selectGroup,
          filter: filter,
        ),
      ),
    ),
  );
}

class ProductGroupList extends StatefulWidget {
  const ProductGroupList({
    super.key,
    this.group,
    this.selectGroup = false,
    this.filter,
    this.header,
  });

  final ProductGroup? group;
  final bool selectGroup;
  final WarehouseFilter? filter;
  final Widget? header;

  @override
  State<ProductGroupList> createState() => _ProductGroupListState();
}

class _ProductGroupListState extends State<ProductGroupList> {
  late final service = context.read<AppServices>().inventory;
  late final settings = context.read<AppServices>().settings;
  late ProductGroup? group = widget.group;
  bool archivedOnly = false;
  (EntityId?, bool, WarehouseFilter?) get scope =>
      (group?.id, archivedOnly, widget.filter);
  late final paging =
      PagedController<
        GroupBrowseEntry,
        GroupBrowseCursor,
        (EntityId?, bool, WarehouseFilter?)
      >(
        filter: scope,
        load: (filter, after) => service.browseProductGroups(
          groupId: filter.$1,
          after: after,
          groupsOnly: widget.selectGroup,
          archivedOnly: filter.$2,
          filter: filter.$3,
        ),
      );
  late final StreamSubscription<int> subscription;
  bool busy = false;
  bool canCreate = false;

  @override
  void initState() {
    super.initState();
    subscription = service.database.inventoryChanges.listen((_) {
      if (mounted) {
        unawaited(paging.reset(scope));
        unawaited(loadPolicy());
      }
    });
    unawaited(paging.loadMore());
    unawaited(loadPolicy());
  }

  @override
  void didUpdateWidget(covariant ProductGroupList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter != oldWidget.filter) unawaited(paging.reset(scope));
  }

  Future<void> loadPolicy() async {
    try {
      final policy = await settings.featurePolicy();
      if (mounted) setState(() => canCreate = policy.productGroups);
    } catch (_) {
      if (mounted) setState(() => canCreate = false);
    }
  }

  @override
  void dispose() {
    unawaited(subscription.cancel());
    paging.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, safeError(error)))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(GroupBrowseEntry row) => run(() async {
    if (row.skuCount == null) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailScreen(id: row.id)),
      );
      return;
    }
    final selected = await service.productGroup(row.id);
    if (!mounted) return;
    if (widget.selectGroup) {
      Navigator.pop(context, selected);
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductGroupsScreen(
          group: selected,
          filter: archivedOnly ? null : widget.filter,
        ),
      ),
    );
  });

  Future<void> showEditor() => run(() async {
    final existing = group;
    final saved = await showManagedDialog<ProductGroup>(
      context: context,
      builder: (_) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: _GroupEditor(service: service, existing: existing),
      ),
    );
    if (mounted && saved != null && existing != null) {
      setState(() => group = saved);
    }
  });

  Future<void> assign(GroupBrowseEntry row) => run(() async {
    final product = await service.detail(row.id);
    if (!mounted) return;
    final selected = await Navigator.push<ProductGroup>(
      context,
      MaterialPageRoute(
        builder: (_) => const ProductGroupsScreen(selectGroup: true),
      ),
    );
    if (!mounted || selected == null) return;
    await approveAssignment(
      product,
      selected,
      initial: ProductGroupChoice(
        variant: row.variant,
        distinction: row.distinction,
      ),
    );
  });

  Future<void> suggestions(ProductGroup selected) => run(() async {
    final candidates = await service.suggestGroupMembers(selected.id);
    if (!mounted) return;
    final product = await showManagedDialog<InventoryProduct>(
      context: context,
      builder: (context) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: SimpleDialog(
          title: Text(tr(context, 'm581GroupSuggestions')),
          children: [
            if (candidates.isEmpty)
              ListTile(title: Text(tr(context, 'productNotFound'))),
            for (final candidate in candidates)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, candidate),
                child: Text('${candidate.name} · ${candidate.sku}'),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context),
              child: Text(tr(context, 'cancel')),
            ),
          ],
        ),
      ),
    );
    if (mounted && product != null) await approveAssignment(product, selected);
  });

  Future<void> approveAssignment(
    InventoryProduct product,
    ProductGroup selected, {
    ProductGroupChoice initial = const ProductGroupChoice(),
  }) async {
    final choice = await showManagedDialog<ProductGroupChoice>(
      context: context,
      builder: (_) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: _GroupChoiceDialog(
          productName: product.name,
          groupName: selected.name,
          attributeLabel: selected.attributeLabel,
          initial: initial,
        ),
      ),
    );
    if (choice == null) return;
    await service.assignProductGroup(
      product.id,
      expectedProductRevision: product.revision,
      groupId: selected.id,
      expectedGroupRevision: selected.revision,
      choice: choice,
    );
  }

  Future<void> detach(GroupBrowseEntry row) => run(() async {
    final product = await service.detail(row.id);
    if (!mounted) return;
    final confirmed = await showManagedDialog<bool>(
      context: context,
      builder: (context) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: AlertDialog(
          title: Text(tr(context, 'm581Detach')),
          content: Text(row.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'm581Detach')),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await service.assignProductGroup(
      product.id,
      expectedProductRevision: product.revision,
    );
  });

  Future<void> groupPricing(ProductGroup selected, {bool attributes = false}) =>
      run(() async {
        final entries = paging.items;
        final preview = await showManagedDialog<GroupPricePreview>(
          context: context,
          builder: (_) => ProtectedDialog(
            capability: ManagementCapability.inventory,
            child: _GroupPriceEditor(
              group: selected,
              candidates: entries,
              service: service,
              attributes: attributes,
            ),
          ),
        );
        if (preview != null) await service.applyGroupPrices(preview);
      });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: paging,
    builder: (context, _) {
      final items = paging.items;
      final rows = [
        ?widget.header,
        if (!widget.selectGroup &&
            !archivedOnly &&
            (canCreate || group != null))
          ListTile(
            leading: Icon(group == null ? Icons.add : Icons.edit_outlined),
            title: Text(
              tr(context, group == null ? 'm581AddGroup' : 'm581EditGroup'),
            ),
            onTap: busy ? null : showEditor,
          ),
        if (group case final selected?) ...[
          ListTile(title: Text(selected.name)),
          if (!selected.archived &&
              widget.filter?.isDeleted != true &&
              items.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.price_change_outlined),
              title: Text(tr(context, 'm581BulkPrice')),
              onTap: busy ? null : () => groupPricing(selected),
            ),
          if (!selected.archived &&
              widget.filter?.isDeleted != true &&
              items.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(tr(context, 'm581BulkAttributes')),
              onTap: busy
                  ? null
                  : () => groupPricing(selected, attributes: true),
            ),
          if (canCreate && !selected.archived)
            ListTile(
              leading: const Icon(Icons.search),
              title: Text(tr(context, 'm581GroupSuggestions')),
              onTap: busy ? null : () => suggestions(selected),
            ),
        ],
        if (group == null && !widget.selectGroup)
          CheckboxListTile(
            value: archivedOnly,
            title: Text(tr(context, 'm581ArchivedGroups')),
            onChanged: busy
                ? null
                : (value) {
                    setState(() => archivedOnly = value == true);
                    unawaited(paging.reset(scope));
                  },
          ),
        for (final row in items)
          ListTile(
            leading: Icon(
              row.skuCount == null
                  ? Icons.inventory_2_outlined
                  : Icons.layers_outlined,
            ),
            title: Text(row.name),
            subtitle: subtitle(context, row),
            onTap: busy ? null : () => open(row),
            trailing:
                row.skuCount != null ||
                    widget.selectGroup ||
                    widget.filter?.isDeleted == true ||
                    (!canCreate && group == null)
                ? null
                : PopupMenuButton<bool>(
                    enabled: !busy,
                    onSelected: (attach) => attach ? assign(row) : detach(row),
                    itemBuilder: (context) => [
                      if (canCreate)
                        PopupMenuItem(
                          value: true,
                          child: Text(tr(context, 'm581Assign')),
                        ),
                      if (group != null)
                        PopupMenuItem(
                          value: false,
                          child: Text(tr(context, 'm581Detach')),
                        ),
                    ],
                  ),
          ),
        if (paging.isLoading) const LinearProgressIndicator(),
        if (paging.error case final error?)
          ListTile(title: Text(tr(context, error))),
        if (paging.hasMore && !paging.isLoading && paging.error == null)
          TextButton(
            onPressed: paging.loadMore,
            child: Text(tr(context, 'loadMore')),
          ),
        if (paging.error != null)
          TextButton(
            onPressed: () => paging.reset(scope),
            child: Text(tr(context, 'tryAgain')),
          ),
      ];
      return ListView(padding: const EdgeInsets.all(12), children: rows);
    },
  );

  Widget? subtitle(BuildContext context, GroupBrowseEntry row) {
    if (row.skuCount case final count?) return Text('$count SKU');
    final description = [
      ?row.variant,
      if (row.attributes.unit case final unit?)
        '${row.attributes.sizeText(Localizations.localeOf(context).languageCode)} $unit',
      ?row.distinction,
    ].join(' · ');
    return description.isEmpty ? null : Text(description);
  }
}

class _GroupPriceEditor extends StatefulWidget {
  const _GroupPriceEditor({
    required this.group,
    required this.candidates,
    required this.service,
    this.attributes = false,
  });

  final ProductGroup group;
  final List<GroupBrowseEntry> candidates;
  final bool attributes;
  final InventoryService service;

  @override
  State<_GroupPriceEditor> createState() => _GroupPriceEditorState();
}

class _GroupPriceEditorState extends State<_GroupPriceEditor> {
  final retail = MoneyEditingController();
  final wholesale = MoneyEditingController();
  final selected = <EntityId>{};
  final packageLabel = TextEditingController();
  final attributeNumber = TextEditingController();
  final units = <ProductUnitInput>[];
  GroupSkuField? field;
  MasterRecord? master;
  bool clearAttribute = false, clearWholesale = false;

  String _fieldLabel(GroupSkuField value) => switch (value) {
    GroupSkuField.category => 'selectionCategory',
    GroupSkuField.supplier => 'selectionSupplier',
    GroupSkuField.shelf => 'm52Shelf',
    GroupSkuField.packaging => 'm31PackLabel',
    GroupSkuField.warranty => 'm54WarrantyMonths',
    GroupSkuField.units => 'm511Units',
  };

  MasterKind? get _masterKind => switch (field) {
    GroupSkuField.category => MasterKind.category,
    GroupSkuField.supplier => MasterKind.supplier,
    GroupSkuField.shelf => MasterKind.shelf,
    _ => null,
  };

  GroupSkuEdit? _attribute() {
    final chosen = field;
    if (chosen == null) return null;
    if (chosen == GroupSkuField.units) return GroupSkuEdit.units(units);
    if (_masterKind != null) {
      if (master == null && !clearAttribute) {
        throw const AppError('selectionInvalid');
      }
      return GroupSkuEdit.master(chosen, clearAttribute ? null : master!.id);
    }
    final number = clearAttribute
        ? null
        : int.tryParse(attributeNumber.text.trim());
    if (!clearAttribute && number == null) {
      throw const AppError('selectionInvalid');
    }
    return chosen == GroupSkuField.packaging
        ? GroupSkuEdit.packaging(
            clearAttribute ? null : packageLabel.text,
            number,
          )
        : GroupSkuEdit.warranty(number);
  }

  GroupPricePreview? preview;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    retail.dispose();
    wholesale.dispose();
    packageLabel.dispose();
    attributeNumber.dispose();
    super.dispose();
  }

  Future<void> prepare() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.service.previewGroupPrices(
        widget.group.id,
        selected,
        retail: retail.text.trim().isEmpty
            ? null
            : retail.parseMoney(finish: true),
        attribute: _attribute(),
        clearWholesale: clearWholesale,
        wholesale: clearWholesale || wholesale.text.trim().isEmpty
            ? null
            : wholesale.parseMoney(finish: true),
      );
      if (mounted) setState(() => preview = result);
    } catch (exception) {
      if (mounted) setState(() => error = safeError(exception));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = preview;
    String amount(Money? value) =>
        value == null ? '—' : moneyCodec(context).format(value);
    return AlertDialog(
      title: Text(
        tr(context, widget.attributes ? 'm581BulkAttributes' : 'm581BulkPrice'),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (current == null) ...[
                MoneyField(
                  controller: retail,
                  label: tr(context, 'sellingPrice'),
                  enabled: !busy,
                ),
                MoneyField(
                  controller: wholesale,
                  label: tr(context, 'm31WholesalePrice'),
                  enabled: !busy && !clearWholesale,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, 'm581ClearWholesale')),
                  value: clearWholesale,
                  onChanged: busy
                      ? null
                      : (value) =>
                            setState(() => clearWholesale = value ?? false),
                ),
                if (widget.attributes) ...[
                  DropdownButtonFormField<GroupSkuField>(
                    isExpanded: true,
                    initialValue: field,
                    decoration: InputDecoration(
                      labelText: tr(context, 'm581BulkAttributes'),
                    ),
                    hint: Text(
                      tr(context, 'm581KeepAttributes'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    items: [
                      DropdownMenuItem<GroupSkuField>(
                        child: Text(tr(context, 'm581KeepAttributes')),
                      ),
                      for (final option in GroupSkuField.values)
                        if (option != GroupSkuField.units ||
                            widget.service.database.schemaVersion >= 68)
                          DropdownMenuItem(
                            value: option,
                            child: Text(tr(context, _fieldLabel(option))),
                          ),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            field = value;
                            master = null;
                            clearAttribute = false;
                            packageLabel.clear();
                            attributeNumber.clear();
                          }),
                  ),
                  if (field != null && field != GroupSkuField.units)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr(context, 'm581ClearAttribute')),
                      value: clearAttribute,
                      onChanged: busy
                          ? null
                          : (value) =>
                                setState(() => clearAttribute = value ?? false),
                    ),
                  if (_masterKind case final kind? when !clearAttribute)
                    RelationField(
                      key: ValueKey(kind),
                      kind: kind,
                      value: master,
                      enabled: !busy,
                      onChanged: (value) => setState(() => master = value),
                    ),
                  if (field == GroupSkuField.units) ...[
                    for (final (index, unit) in units.indexed)
                      ListTile(
                        title: Text('${unit.label} × ${unit.factor}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: tr(context, 'delete'),
                          onPressed: busy
                              ? null
                              : () => setState(() => units.removeAt(index)),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: busy
                          ? null
                          : () async {
                              final result = await showDialog<ProductUnitInput>(
                                context: context,
                                builder: (_) => ProductUnitEditor(
                                  baseLabel: tr(context, 'm511BaseUnit'),
                                  allowBarcode: false,
                                ),
                              );
                              if (mounted && result != null) {
                                setState(() => units.add(result));
                              }
                            },
                      icon: const Icon(Icons.add),
                      label: Text(tr(context, 'm511AddUnit')),
                    ),
                  ],
                  if (!clearAttribute && field == GroupSkuField.packaging)
                    ManagedTextField(
                      controller: packageLabel,
                      enabled: !busy,
                      decoration: InputDecoration(
                        labelText: tr(context, 'm31PackLabel'),
                      ),
                    ),
                  if (!clearAttribute &&
                      (field == GroupSkuField.packaging ||
                          field == GroupSkuField.warranty))
                    ManagedTextField(
                      controller: attributeNumber,
                      enabled: !busy,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr(
                          context,
                          field == GroupSkuField.packaging
                              ? 'm31PackSize'
                              : 'm54WarrantyMonths',
                        ),
                      ),
                    ),
                ],
                for (final row in widget.candidates)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(row.name),
                    subtitle: row.variant == null ? null : Text(row.variant!),
                    value: selected.contains(row.id),
                    onChanged:
                        busy ||
                            (!selected.contains(row.id) &&
                                selected.length >= 50)
                        ? null
                        : (value) => setState(() {
                            if (value == true) {
                              selected.add(row.id);
                            } else {
                              selected.remove(row.id);
                            }
                          }),
                  ),
              ] else
                for (final line in current.lines)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(line.name),
                    subtitle: Text(
                      [
                        '${tr(context, 'sellingPrice')}  ${amount(line.oldRetail)} → ${amount(line.retail)}',
                        if (line.wholesale?.amountMinor !=
                            line.oldWholesale?.amountMinor)
                          '${tr(context, 'm31WholesalePrice')}  ${amount(line.oldWholesale)} → ${amount(line.wholesale)}',
                        if (line.attribute case final impact?
                            when field != null)
                          '${tr(context, _fieldLabel(field!))}  ${impact.oldValue ?? '—'} → ${impact.newValue ?? '—'}',
                        ...line.warnings.map((key) => tr(context, key)),
                      ].join('\n'),
                    ),
                  ),
              if (error case final key?) Text(tr(context, key)),
              if (busy) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        if (current != null)
          TextButton(
            onPressed: () => setState(() => preview = null),
            child: Text(tr(context, 'm52Review')),
          ),
        FilledButton(
          onPressed: busy || selected.isEmpty
              ? null
              : current == null
              ? prepare
              : () => Navigator.pop(context, current),
          child: Text(
            tr(context, current == null ? 'm53PolicyPreview' : 'save'),
          ),
        ),
      ],
    );
  }
}

class _GroupEditor extends StatefulWidget {
  const _GroupEditor({required this.service, this.existing});

  final InventoryService service;
  final ProductGroup? existing;

  @override
  State<_GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends State<_GroupEditor> {
  late final name = TextEditingController(text: widget.existing?.name);
  late final attribute = TextEditingController(
    text: widget.existing?.attributeLabel,
  );
  late final searchAliases = TextEditingController(
    text: widget.existing?.searchAliases.join('\n'),
  );
  late bool showAttribute = widget.existing?.attributeLabel != null;
  late bool archived = widget.existing?.archived ?? false;
  final draftId = const IdGenerator().next();
  bool busy = false;
  String? error;
  final candidates = <GroupedProductInput>[];
  final selected = <GroupedProductInput>{};
  final generated = <GroupedProductInput>{};
  GroupedProductInput? sharedDefaults;

  @override
  void dispose() {
    name.dispose();
    searchAliases.dispose();
    attribute.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    final existing = widget.existing;
    final label = showAttribute ? attribute.text : null;
    final aliases = widget.service.database.schemaVersion >= 60
        ? searchAliases.text.split(RegExp(r'[,\n]')).toList()
        : null;
    try {
      if (existing == null) {
        if (selected.any(generated.contains)) {
          throw const AppError('m581ReviewGenerated');
        }
        await widget.service.createProductGroup(
          draftId: draftId,
          name: name.text,
          attributeLabel: label,
          searchAliases: aliases ?? const [],
          products: candidates.where(selected.contains).toList(),
        );
      } else {
        await widget.service.editProductGroup(
          existing.id,
          expectedRevision: existing.revision,
          name: name.text,
          attributeLabel: label,
          searchAliases: aliases,
          archived: archived,
        );
      }
      final result = await widget.service.productGroup(existing?.id ?? draftId);
      if (mounted) Navigator.pop(context, result);
    } catch (exception) {
      if (mounted) {
        setState(() {
          busy = false;
          error = safeError(exception);
        });
      }
    }
  }

  Future<GroupedProductInput?> editDraft([GroupedProductInput? candidate]) =>
      Navigator.push<GroupedProductInput>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ProductForm(stageForGroup: true, groupCandidate: candidate),
        ),
      );

  Future<void> editDefaults() async {
    final defaults = await editDraft(sharedDefaults);
    if (mounted && defaults != null) setState(() => sharedDefaults = defaults);
  }

  void applySelectedUnits() {
    final defaults = sharedDefaults!.product;
    setState(() {
      for (var i = 0; i < candidates.length; i++) {
        final previous = candidates[i];
        if (!selected.remove(previous)) continue;
        final replacement = previous.withUnitDefaults(defaults);
        candidates[i] = replacement;
        selected.add(replacement);
        generated.remove(previous);
        generated.add(replacement);
      }
    });
  }

  Future<void> generate() async {
    final policy = await context.read<AppServices>().settings.featurePolicy();
    if (!mounted) return;
    final axes =
        await showManagedDialog<
          ({List<String> variants, List<ProductAttributes> sizes})
        >(
          context: context,
          builder: (_) => ProtectedDialog(
            capability: ManagementCapability.inventory,
            child: _CandidateAxes(
              allowVariants: policy.productVariants,
              allowSizes: policy.productMultiSize,
            ),
          ),
        );
    if (!mounted || axes == null) return;
    final defaults = sharedDefaults ?? await editDraft();
    if (!mounted || defaults == null) return;
    try {
      final newRows = groupCandidateMatrix(
        defaults: defaults,
        variants: axes.variants,
        sizes: axes.sizes,
        capacity: 50 - candidates.length,
      );
      setState(() {
        error = null;
        sharedDefaults = defaults;
        candidates.addAll(newRows);
        generated.addAll(newRows);
      });
    } catch (exception) {
      setState(() => error = safeError(exception));
    }
  }

  Future<void> review(GroupedProductInput candidate) async {
    final draft = await editDraft(candidate);
    if (!mounted || draft == null) return;
    final updated = draft.withChoice(candidate.choice);
    setState(() {
      candidates[candidates.indexOf(candidate)] = updated;
      generated.remove(candidate);
      if (selected.remove(candidate)) selected.add(updated);
    });
  }

  Future<void> addCandidate() async {
    final input = await editDraft();
    if (!mounted || input == null) return;
    final choice = await showManagedDialog<ProductGroupChoice>(
      context: context,
      builder: (_) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: _GroupChoiceDialog(
          productName: input.product.name,
          groupName: name.text,
          attributeLabel: showAttribute ? attribute.text : null,
        ),
      ),
    );
    if (mounted && choice != null) {
      setState(() => candidates.add(input.withChoice(choice)));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      tr(context, widget.existing == null ? 'm581AddGroup' : 'm581EditGroup'),
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ManagedTextField(
            controller: name,
            enabled: !busy,
            maxLength: 200,
            decoration: InputDecoration(
              labelText: tr(context, 'm581GroupName'),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'm581Variant')),
            trailing: IconButton(
              tooltip: tr(
                context,
                showAttribute ? 'm581RemoveAttribute' : 'm581AddAttribute',
              ),
              icon: Icon(showAttribute ? Icons.remove : Icons.add),
              onPressed: busy
                  ? null
                  : () => setState(() {
                      showAttribute = !showAttribute;
                      if (!showAttribute) attribute.clear();
                    }),
            ),
          ),
          if (showAttribute)
            ManagedTextField(
              controller: attribute,
              enabled: !busy,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: tr(context, 'm581AttributeName'),
              ),
            ),
          if (widget.service.database.schemaVersion >= 60)
            ManagedTextField(
              controller: searchAliases,
              enabled: !busy,
              maxLines: 3,
              maxLength: 1800,
              decoration: InputDecoration(
                labelText: tr(context, 'deepGroupAliases'),
              ),
            ),
          if (widget.existing != null)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: archived,
              title: Text(tr(context, 'm581ArchiveGroup')),
              subtitle: Text(tr(context, 'm581ArchiveGroupHelp')),
              onChanged: busy
                  ? null
                  : (value) => setState(() => archived = value == true),
            ),
          if (widget.existing == null) ...[
            TextButton(
              onPressed: busy ? null : editDefaults,
              child: Text(tr(context, 'm581SharedDefaults')),
            ),
            if (sharedDefaults?.product.units.isNotEmpty == true &&
                selected.isNotEmpty)
              TextButton(
                onPressed: busy ? null : applySelectedUnits,
                child: Text(tr(context, 'm511ApplyUnits')),
              ),
            TextButton(
              onPressed: busy || candidates.length >= 50 ? null : generate,
              child: Text(tr(context, 'm581GenerateCandidates')),
            ),
            TextButton.icon(
              onPressed: busy || candidates.length >= 50 ? null : addCandidate,
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'm581AddCandidate')),
            ),
            if (candidates.isNotEmpty)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() => selected.addAll(candidates)),
                child: Text(tr(context, 'm581SelectAll')),
              ),
            for (final candidate in candidates) candidateTile(candidate),
          ],
          if (error case final key?) Text(tr(context, key)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: busy ? null : save,
        child: Text(tr(context, 'save')),
      ),
    ],
  );

  Widget candidateTile(GroupedProductInput candidate) {
    final attributes = candidate.product.attributes;
    final description = [
      ?candidate.choice.variant,
      if (attributes?.unit case final unit?)
        '${attributes!.sizeText(Localizations.localeOf(context).languageCode)} $unit',
      if (generated.contains(candidate))
        tr(context, 'm581CandidateNeedsReview'),
    ].join(' · ');
    return Row(
      children: [
        Expanded(
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(candidate.product.name),
            subtitle: description.isEmpty ? null : Text(description),
            value: selected.contains(candidate),
            onChanged: busy
                ? null
                : (checked) => setState(() {
                    if (checked == true) {
                      selected.add(candidate);
                    } else {
                      selected.remove(candidate);
                    }
                  }),
          ),
        ),
        IconButton(
          onPressed: busy ? null : () => review(candidate),
          tooltip: tr(context, 'm581ReviewCandidate'),
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    );
  }
}

class _CandidateAxes extends StatefulWidget {
  const _CandidateAxes({required this.allowVariants, required this.allowSizes});

  final bool allowVariants, allowSizes;

  @override
  State<_CandidateAxes> createState() => _CandidateAxesState();
}

class _CandidateAxesState extends State<_CandidateAxes> {
  final variants = TextEditingController();
  final sizes = TextEditingController();
  String? error;

  @override
  void dispose() {
    variants.dispose();
    sizes.dispose();
    super.dispose();
  }

  void apply() {
    try {
      final language = Localizations.localeOf(context).languageCode;
      final typedSizes = <ProductAttributes>[];
      for (final line in sizes.text.split('\n')) {
        final text = line.trim().toLowerCase();
        if (text.isEmpty) continue;
        final parts = RegExp(r'^(.+?)\s+(g|kg|ons|ml|l)$').firstMatch(text);
        if (parts == null) throw const AppError('m51AttributesInvalid');
        typedSizes.add(
          ProductAttributes(
            sizeMilli: ProductAttributes.parseSize(
              parts[1]!,
              language: language,
            ),
            unit: parts[2]!,
          ),
        );
      }
      Navigator.pop(context, (
        variants: variants.text.split('\n'),
        sizes: typedSizes,
      ));
    } catch (exception) {
      setState(() => error = safeError(exception));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm581GenerateCandidates')),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.allowVariants)
            ManagedTextField(
              controller: variants,
              maxLines: 4,
              maxLength: 4000,
              decoration: InputDecoration(
                labelText: tr(context, 'm581VariantLines'),
              ),
            ),
          if (widget.allowSizes)
            ManagedTextField(
              controller: sizes,
              maxLines: 4,
              maxLength: 4000,
              decoration: InputDecoration(
                labelText: tr(context, 'm581SizeLines'),
              ),
            ),
          if (error case final key?) Text(tr(context, key)),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: apply,
        child: Text(tr(context, 'm581GenerateCandidates')),
      ),
    ],
  );
}

class _GroupChoiceDialog extends StatefulWidget {
  const _GroupChoiceDialog({
    required this.productName,
    required this.groupName,
    this.attributeLabel,
    this.initial = const ProductGroupChoice(),
  });

  final String productName, groupName;
  final String? attributeLabel;
  final ProductGroupChoice initial;

  @override
  State<_GroupChoiceDialog> createState() => _GroupChoiceDialogState();
}

class _GroupChoiceDialogState extends State<_GroupChoiceDialog> {
  late final variant = TextEditingController(text: widget.initial.variant);
  late final distinction = TextEditingController(
    text: widget.initial.distinction,
  );

  @override
  void dispose() {
    variant.dispose();
    distinction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.groupName.isEmpty ? tr(context, 'm581Groups') : widget.groupName,
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.productName),
          ManagedTextField(
            controller: variant,
            maxLength: 80,
            decoration: InputDecoration(
              labelText:
                  widget.attributeLabel == null ||
                      widget.attributeLabel!.trim().isEmpty
                  ? tr(context, 'm581Variant')
                  : widget.attributeLabel,
            ),
          ),
          ManagedTextField(
            controller: distinction,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: tr(context, 'm581Distinction'),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          ProductGroupChoice(
            variant: variant.text,
            distinction: distinction.text,
          ),
        ),
        child: Text(tr(context, 'save')),
      ),
    ],
  );
}
