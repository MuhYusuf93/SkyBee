import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/paged_controller.dart';
import '../../../l10n/localization.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/inventory_service.dart';
import '../domain/product_group.dart';
import 'product_detail_screen.dart';
import 'product_form.dart';

class ProductGroupsScreen extends StatelessWidget {
  const ProductGroupsScreen({super.key, this.group, this.selectGroup = false});

  final ProductGroup? group;
  final bool selectGroup;

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(title: Text(group?.name ?? tr(context, 'm581ByGroup'))),
      body: SafeArea(
        child: ProductGroupList(group: group, selectGroup: selectGroup),
      ),
    ),
  );
}

class ProductGroupList extends StatefulWidget {
  const ProductGroupList({super.key, this.group, this.selectGroup = false});

  final ProductGroup? group;
  final bool selectGroup;

  @override
  State<ProductGroupList> createState() => _ProductGroupListState();
}

class _ProductGroupListState extends State<ProductGroupList> {
  late final service = context.read<AppServices>().inventory;
  late final settings = context.read<AppServices>().settings;
  late ProductGroup? group = widget.group;
  late final paging =
      PagedController<GroupBrowseEntry, GroupBrowseCursor, EntityId?>(
        filter: group?.id,
        load: (id, after) => service.browseProductGroups(
          groupId: id,
          after: after,
          groupsOnly: widget.selectGroup,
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
        unawaited(paging.reset(group?.id));
        unawaited(loadPolicy());
      }
    });
    unawaited(paging.loadMore());
    unawaited(loadPolicy());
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
      MaterialPageRoute(builder: (_) => ProductGroupsScreen(group: selected)),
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
    final choice = await showManagedDialog<ProductGroupChoice>(
      context: context,
      builder: (_) => ProtectedDialog(
        capability: ManagementCapability.inventory,
        child: _GroupChoiceDialog(
          productName: row.name,
          groupName: selected.name,
          attributeLabel: selected.attributeLabel,
          initial: ProductGroupChoice(
            variant: row.variant,
            distinction: row.distinction,
          ),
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
  });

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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: paging,
    builder: (context, _) {
      final items = paging.items;
      final rows = [
        if (!widget.selectGroup && (canCreate || group != null))
          ListTile(
            leading: Icon(group == null ? Icons.add : Icons.edit_outlined),
            title: Text(
              tr(context, group == null ? 'm581AddGroup' : 'm581EditGroup'),
            ),
            onTap: busy ? null : showEditor,
          ),
        if (group case final selected?) ListTile(title: Text(selected.name)),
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
            onPressed: () => paging.reset(group?.id),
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
  late bool showAttribute = widget.existing?.attributeLabel != null;
  final draftId = const IdGenerator().next();
  bool busy = false;
  String? error;
  final candidates = <GroupedProductInput>[];
  final selected = <GroupedProductInput>{};

  @override
  void dispose() {
    name.dispose();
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
    try {
      if (existing == null) {
        await widget.service.createProductGroup(
          draftId: draftId,
          name: name.text,
          attributeLabel: label,
          products: candidates.where(selected.contains).toList(),
        );
      } else {
        await widget.service.editProductGroup(
          existing.id,
          expectedRevision: existing.revision,
          name: name.text,
          attributeLabel: label,
          archived: existing.archived,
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

  Future<void> addCandidate() async {
    final input = await Navigator.push<GroupedProductInput>(
      context,
      MaterialPageRoute(builder: (_) => const ProductForm(stageForGroup: true)),
    );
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
          if (widget.existing == null) ...[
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
            for (final candidate in candidates)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(candidate.product.name),
                subtitle: candidate.choice.variant == null
                    ? null
                    : Text(candidate.choice.variant!),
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
