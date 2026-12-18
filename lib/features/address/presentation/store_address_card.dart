import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import '../data/address_lookup.dart';
import '../data/address_reference.dart';
import '../domain/store_address.dart';
import 'address_editor.dart';

/// Shared optional card for both identity forms. It owns the transient picker
/// state and emits only the address actually being edited.
class StoreAddressCard extends StatefulWidget {
  const StoreAddressCard({
    super.key,
    required this.initialValue,
    required this.onChanged,
    this.onLookupBusy,
    this.enabled = true,
    this.lookup,
    this.postalAnchor,
  });

  final StoreAddress initialValue;
  final ValueChanged<StoreAddress> onChanged;
  final ValueChanged<bool>? onLookupBusy;
  final bool enabled;
  final AddressLookup? lookup;
  final Key? postalAnchor;

  @override
  State<StoreAddressCard> createState() => _StoreAddressCardState();
}

class _StoreAddressCardState extends State<StoreAddressCard> {
  static const _labels = [
    'm572Province',
    'm572Regency',
    'm572District',
    'm572Village',
  ];
  static const _parentHints = [
    '',
    'm572SelectProvinceFirst',
    'm572SelectRegencyFirst',
    'm572SelectDistrictFirst',
  ];
  late final AddressEditor _editor;
  late final TextEditingController _postal, _detail;
  bool _reportedBusy = false;

  @override
  void initState() {
    super.initState();
    _postal = TextEditingController(text: widget.initialValue.postalCode);
    _detail = TextEditingController(text: widget.initialValue.detail);
    _editor = AddressEditor(
      widget.lookup ?? indonesiaAddressLookup,
      widget.initialValue,
      (value) {
        if (_postal.text != value.postalCode) {
          _postal.value = TextEditingValue(
            text: value.postalCode,
            selection: TextSelection.collapsed(offset: value.postalCode.length),
          );
        }
        widget.onChanged(value);
      },
    );
    _editor.addListener(_reportBusy);
  }

  void _reportBusy() {
    if (_reportedBusy != _editor.busy) {
      _reportedBusy = _editor.busy;
      widget.onLookupBusy?.call(_reportedBusy);
    }
  }

  @override
  void dispose() {
    _editor.dispose();
    _postal.dispose();
    _detail.dispose();
    super.dispose();
  }

  Future<void> _pickRegion(int level) async {
    final before = _editor.value.regions;
    final parent = level == 0 ? null : before[level - 1].id;
    final code = _editor.value.postalCode;
    final choice = await showDialog<AddressRegion>(
      context: context,
      builder: (_) => _RegionDialog(
        title: tr(context, _labels[level]),
        load: (query) => _editor.lookup.regions(
          parent: parent,
          query: query,
          postalCode: code,
        ),
      ),
    );
    if (choice == null || !mounted || !widget.enabled) return;
    final current = _editor.value.regions;
    if (level > 0 &&
        (current.length < level || current[level - 1].id != parent)) {
      return;
    }
    await _editor.selectRegion(level, choice);
  }

  Future<T?> _choose<T>(
    String title,
    List<T> values,
    String Function(T) label,
  ) => showDialog<T>(
    context: context,
    builder: (dialog) => _AddressDialog(
      title: tr(dialog, title),
      child: ListView.builder(
        itemCount: values.length,
        itemBuilder: (context, index) => ListTile(
          title: Text(label(values[index])),
          onTap: () => Navigator.pop(dialog, values[index]),
        ),
      ),
    ),
  );

  Widget _region(int level) {
    final regions = _editor.value.regions;
    final value = level < regions.length ? regions[level] : null;
    final allowed = widget.enabled && level <= regions.length;
    final label = tr(context, _labels[level]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              enabled: allowed,
              child: InkWell(
                key: ValueKey('store-address-region-$level'),
                onTap: allowed ? () => _pickRegion(level) : null,
                child: InputDecorator(
                  isEmpty: value == null,
                  decoration: InputDecoration(
                    labelText: label,
                    enabled: allowed,
                    helperText: level > regions.length
                        ? tr(context, _parentHints[level])
                        : null,
                    helperMaxLines: 2,
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: value == null
                      ? const SizedBox(height: 19)
                      : Text(value.name),
                ),
              ),
            ),
          ),
          if (value != null)
            IconButton(
              key: ValueKey('store-address-clear-$level'),
              tooltip: tr(context, 'm572ClearRegion'),
              onPressed: allowed
                  ? () => _editor.selectRegion(level, null)
                  : null,
              icon: const Icon(Icons.clear),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _editor,
    builder: (context, _) => Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'addressOptional'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            KeyedSubtree(
              key: widget.postalAnchor,
              child: ManagedTextField(
                key: const ValueKey('store-address-postal'),
                controller: _postal,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(
                    5,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: tr(context, 'm572PostalCode'),
                  suffixIcon:
                      _editor.value.postalCode.isEmpty || !widget.enabled
                      ? null
                      : IconButton(
                          tooltip: tr(context, 'clear'),
                          onPressed: () => _editor.postalChanged(''),
                          icon: const Icon(Icons.clear),
                        ),
                ),
                onChanged: _editor.postalChanged,
              ),
            ),
            if (_editor.busy) const LinearProgressIndicator(),
            if (_editor.issue case final issue?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    tr(context, switch (issue) {
                      AddressLookupIssue.postalMissing => 'm572PostalMissing',
                      AddressLookupIssue.villageMissing =>
                        'm572VillagePostalMissing',
                      AddressLookupIssue.conflict => 'm572PostalConflict',
                      AddressLookupIssue.postalChanged => 'm572PostalChanged',
                      AddressLookupIssue.unavailable =>
                        'm572AddressUnavailable',
                    }),
                  ),
                ),
              ),
            if (_editor.districtChoices.isNotEmpty)
              TextButton(
                onPressed: !widget.enabled
                    ? null
                    : () async {
                        final choice = await _choose(
                          'm572ChoosePostalDistrict',
                          _editor.districtChoices,
                          (path) => path.reversed
                              .map((region) => region.name)
                              .join(', '),
                        );
                        if (mounted && widget.enabled && choice != null) {
                          _editor.chooseDistrict(choice);
                        }
                      },
                child: Text(tr(context, 'm572ChoosePostalDistrict')),
              ),
            if (_editor.postalChoices.isNotEmpty)
              TextButton(
                onPressed: !widget.enabled
                    ? null
                    : () async {
                        final choice = await _choose(
                          'm572ChoosePostalCode',
                          _editor.postalChoices,
                          (code) => code,
                        );
                        if (mounted && widget.enabled && choice != null) {
                          _editor.choosePostal(choice);
                        }
                      },
                child: Text(tr(context, 'm572ChoosePostalCode')),
              ),
            const SizedBox(height: 8),
            for (var level = 0; level < 4; level++) _region(level),
            ManagedTextField(
              key: const ValueKey('store-address-detail'),
              controller: _detail,
              enabled: widget.enabled,
              maxLength: StoreAddress.detailLimit,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: tr(context, 'm572AddressDetail'),
                helperText: tr(context, 'm572AddressManualHelp'),
                helperMaxLines: 3,
              ),
              onChanged: _editor.detailChanged,
            ),
          ],
        ),
      ),
    ),
  );
}

class _AddressDialog extends StatelessWidget {
  const _AddressDialog({required this.title, required this.child, this.search});

  final String title;
  final Widget child;
  final Widget? search;

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480, maxHeight: 500),
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: tr(context, 'close'),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              ?search,
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

class _RegionDialog extends StatefulWidget {
  const _RegionDialog({required this.title, required this.load});
  final String title;
  final Future<List<AddressRegion>> Function(String) load;

  @override
  State<_RegionDialog> createState() => _RegionDialogState();
}

class _RegionDialogState extends State<_RegionDialog> {
  late Future<List<AddressRegion>> _rows = widget.load('');

  @override
  Widget build(BuildContext context) => _AddressDialog(
    title: widget.title,
    search: TextField(
      key: const ValueKey('store-address-region-search'),
      decoration: InputDecoration(
        labelText: tr(context, 'm572SearchRegion'),
        prefixIcon: const Icon(Icons.search),
      ),
      onChanged: (value) {
        final rows = widget.load(value);
        setState(() {
          _rows = rows;
        });
      },
    ),
    child: FutureBuilder<List<AddressRegion>>(
      future: _rows,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!result.hasData || result.data!.isEmpty) {
          return Center(
            child: Text(
              tr(
                context,
                result.hasError
                    ? 'm572AddressUnavailable'
                    : 'm572NoRegionResults',
              ),
            ),
          );
        }
        final rows = result.data!;
        return ListView.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final region = rows[index];
            return ListTile(
              title: Text(region.name),
              onTap: () => Navigator.pop(context, region),
            );
          },
        );
      },
    ),
  );
}
