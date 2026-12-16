import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../core/pagination/paged_controller.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../domain/grouped_profit.dart';
import '../domain/report_models.dart';
import 'financial_filters.dart';
import 'report_export_screen.dart';
import 'report_profit_value.dart';

class GroupedProfitScreen extends StatefulWidget {
  const GroupedProfitScreen({
    super.key,
    required this.filter,
    required this.zone,
  });

  final ReportFilter filter;
  final String zone;

  @override
  State<GroupedProfitScreen> createState() => _GroupedProfitScreenState();
}

class _GroupedProfitScreenState extends State<GroupedProfitScreen> {
  late final PagedController<
    (GroupProfitRow, CurrencyPolicy),
    GroupProfitCursor,
    GroupProfitScope
  >
  _pager;
  Timer? _debounce;
  String _search = '';

  @override
  void initState() {
    super.initState();
    final service = context.read<AppServices>().reports;
    _pager = PagedController(
      filter: (
        filter: widget.filter,
        grouping: ProfitGrouping.product,
        search: '',
      ),
      load: (scope, after) async {
        final data = await service.groupedProfit(scope, after: after);
        return Page(
          items: [for (final row in data.items) (row, data.currency)],
          nextCursor: data.next,
        );
      },
    );
    unawaited(_pager.loadMore());
  }

  void _change({ReportFilter? filter, ProfitGrouping? group}) {
    _debounce?.cancel();
    final current = _pager.filter;
    unawaited(
      _pager.reset((
        filter: filter ?? current.filter,
        grouping: group ?? current.grouping,
        search: normalizeName(_search),
      )),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm56ProfitCapital'))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _pager,
          builder: (context, _) {
            final scope = _pager.filter;
            final service = context.read<AppServices>().reports;
            final clock = service.access.clock;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in [
                      (ProfitGrouping.product, 'm56ReportProducts'),
                      (ProfitGrouping.category, 'categories'),
                      (ProfitGrouping.supplier, 'suppliers'),
                    ])
                      ChoiceChip(
                        label: Text(tr(context, entry.$2)),
                        selected: scope.grouping == entry.$1,
                        onSelected: (_) => _change(group: entry.$1),
                      ),
                  ],
                ),
                if (scope.grouping == ProfitGrouping.category)
                  Text(tr(context, 'm56CurrentCategory')),
                if (scope.grouping == ProfitGrouping.supplier)
                  Text(tr(context, 'm56ReceiptSupplier')),
                const SizedBox(height: 8),
                ManagedTextField(
                  key: const ValueKey('grouped-profit-search'),
                  decoration: InputDecoration(
                    labelText: tr(context, switch (scope.grouping) {
                      ProfitGrouping.product => 'searchProducts',
                      ProfitGrouping.category => 'm56SearchCategory',
                      ProfitGrouping.supplier => 'm56SearchSupplier',
                    }),
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    _search = value;
                    _debounce?.cancel();
                    _debounce = Timer(
                      const Duration(milliseconds: 250),
                      _change,
                    );
                  },
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final dates = await chooseFinancialDates(
                      context,
                      zone: widget.zone,
                      start: scope.filter.start,
                      end: scope.filter.end,
                    );
                    if (dates == null || !mounted) return;
                    final filter = await service.period(
                      dates.$1,
                      dates.$2,
                      customerId: scope.filter.customerId,
                    );
                    if (mounted) _change(filter: filter);
                  },
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    '${clock.dateAt(scope.filter.start.milliseconds, widget.zone).iso} – '
                    '${clock.dateAt(scope.filter.end.milliseconds - 1, widget.zone).iso}',
                  ),
                ),
                Text(tr(context, 'm56OpeningCapitalUnavailable')),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportExportScreen(
                        filter: scope.filter,
                        grouped: (
                          filter: scope.filter,
                          grouping: scope.grouping,
                          search: normalizeName(_search),
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined),
                  label: Text(tr(context, 'm51Export')),
                ),
                if (_pager.isLoading) const LinearProgressIndicator(),
                if (_pager.error != null)
                  TextButton(
                    onPressed: _change,
                    child: Text(tr(context, 'tryAgain')),
                  )
                else if (!_pager.isLoading && _pager.items.isEmpty)
                  Text(
                    tr(
                      context,
                      scope.search.isEmpty ? 'm573NoActivity' : 'noHistoryYet',
                    ),
                  ),
                for (final (row, currency) in _pager.items)
                  Card(
                    key: ValueKey((scope.grouping, row.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.name ??
                                tr(
                                  context,
                                  scope.grouping == ProfitGrouping.supplier
                                      ? 'm56UnattributedSupplier'
                                      : 'm56NoCategory',
                                ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          ReportProfitValue(
                            coverage: row.coverage,
                            totalProfitMicros: row.grossProfitMicros,
                            currency: currency,
                          ),
                          Text('${tr(context, 'm56OpeningCapital')} · —'),
                        ],
                      ),
                    ),
                  ),
                if (_pager.hasMore && _pager.error == null)
                  TextButton(
                    onPressed: _pager.isLoading ? null : _pager.loadMore,
                    child: Text(tr(context, 'loadMore')),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
