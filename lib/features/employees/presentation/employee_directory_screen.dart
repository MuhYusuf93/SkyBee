import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../payroll/application/payroll_service.dart';
import '../../payroll/presentation/payroll_screen.dart';
import '../../attendance/presentation/attendance_management_screen.dart';
import '../domain/employee.dart';
import 'employee_detail_screen.dart';
import 'employee_form_screen.dart';

String employeeStatusLabel(EmploymentStatus status) => switch (status) {
  EmploymentStatus.active => 'employeeActive',
  EmploymentStatus.inactive => 'employeeInactive',
  EmploymentStatus.ended => 'employeeEnded',
};

String employeeTypeLabel(EmploymentType type) => switch (type) {
  EmploymentType.permanent => 'employeePermanent',
  EmploymentType.contract => 'employeeContract',
  EmploymentType.daily => 'employeeDaily',
  EmploymentType.partTime => 'employeePartTime',
};

class EmployeeDirectoryScreen extends StatelessWidget {
  const EmployeeDirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _Directory());
}

class _Directory extends StatefulWidget {
  const _Directory();

  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  final _search = TextEditingController();
  final _job = TextEditingController();
  EmployeeFilter _filter = EmployeeFilter.active;
  EmploymentType? _type;
  List<EmployeeListRow> _rows = [];
  EmployeeCursor? _next;
  Timer? _debounce;
  late final StreamSubscription<int> _sessions;
  late final StreamSubscription<Object> _replacements;
  int _request = 0;
  bool _busy = true, _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final services = context.read<AppServices>();
    _sessions = services.management.sessionChanges.listen(
      (_) => _refreshAccess(),
    );
    _replacements = services.database.replacements.listen(
      (_) => _refreshAccess(),
    );
    unawaited(_load());
  }

  void _refreshAccess() {
    _request++;
    setState(() {
      _ready = false;
      _rows = [];
      _next = null;
      _error = null;
    });
    if (context.read<AppServices>().management.isUnlocked) unawaited(_load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    unawaited(_sessions.cancel());
    unawaited(_replacements.cancel());
    _search.dispose();
    _job.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    _debounce?.cancel();
    final request = ++_request;
    setState(() {
      _busy = true;
      _error = null;
      if (!more) {
        _next = null;
        _rows = [];
      }
    });
    try {
      final result = await context.read<AppServices>().employees.list(
        filter: _filter,
        search: _search.text,
        job: _job.text.trim().isEmpty ? null : _job.text,
        type: _type,
        after: more ? _next : null,
      );
      if (mounted && request == _request) {
        setState(() {
          _rows = [..._rows, ...result.rows];
          _next = result.next;
          _ready = true;
        });
      }
    } catch (error) {
      if (mounted && request == _request) {
        setState(() {
          _error = safeError(error);
          if (_error == 'employeeDisabled') _ready = false;
        });
      }
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  void _searchLater(String _) {
    _request++;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _load);
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) await _load();
  }

  String _filterLabel(EmployeeFilter value) => switch (value) {
    EmployeeFilter.active => 'employeeActive',
    EmployeeFilter.inactive => 'employeeInactive',
    EmployeeFilter.ended => 'employeeEnded',
    EmployeeFilter.archived => 'employeeArchived',
    EmployeeFilter.all => 'employeeAll',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'employeeManagement')),
      actions: [
        FutureBuilder<bool>(
          future: context
              .read<AppServices>()
              .payroll
              .employeeAnalyticsEnabled(),
          builder: (context, state) => state.data != true
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: tr(context, 'employeeAnalyticsTitle'),
                  icon: const Icon(Icons.analytics_outlined),
                  onPressed: () => _open(const EmployeeAnalyticsScreen()),
                ),
        ),
        FutureBuilder<bool>(
          future: context.read<AppServices>().payroll.enabled(),
          builder: (context, snapshot) {
            if (snapshot.data != true) return const SizedBox.shrink();
            return PopupMenuButton<bool>(
              tooltip: tr(context, 'payrollTitle'),
              icon: const Icon(Icons.payments_outlined),
              onSelected: (advances) =>
                  _open(PayrollScreen(advances: advances)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: false,
                  child: Text(tr(context, 'payrollTitle')),
                ),
                PopupMenuItem(
                  value: true,
                  child: Text(tr(context, 'payrollAdvance')),
                ),
              ],
            );
          },
        ),
        if (context.read<AppServices>().attendance.supported)
          FutureBuilder(
            future: context.read<AppServices>().attendance.configuration(),
            builder: (context, snapshot) {
              if ((snapshot.data?.flags ?? 0) == 0) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: tr(context, 'attendanceToday'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const AttendanceManagementScreen(),
                  ),
                ),
                icon: const Icon(Icons.calendar_month_outlined),
              );
            },
          ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              if (_ready)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Column(
                      children: [
                        TextField(
                          controller: _search,
                          maxLength: 120,
                          decoration: InputDecoration(
                            counterText: '',
                            labelText: tr(context, 'employeeSearch'),
                            prefixIcon: const Icon(Icons.search),
                          ),
                          onChanged: _searchLater,
                          onSubmitted: (_) => _load(),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 240,
                              child: DropdownButton<EmployeeFilter>(
                                isExpanded: true,
                                value: _filter,
                                items: [
                                  for (final choice in EmployeeFilter.values)
                                    DropdownMenuItem(
                                      value: choice,
                                      child: Text(
                                        tr(context, _filterLabel(choice)),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() => _filter = value);
                                  unawaited(_load());
                                },
                              ),
                            ),
                            SizedBox(
                              width: 240,
                              child: DropdownButton<EmploymentType?>(
                                isExpanded: true,
                                value: _type,
                                items: [
                                  DropdownMenuItem(
                                    value: null,
                                    child: Text(
                                      tr(context, 'employeeAllTypes'),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  for (final type in EmploymentType.values)
                                    DropdownMenuItem(
                                      value: type,
                                      child: Text(
                                        tr(context, employeeTypeLabel(type)),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) {
                                  setState(() => _type = value);
                                  unawaited(_load());
                                },
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: () =>
                                  _open(const EmployeeFormScreen()),
                              icon: const Icon(Icons.person_add_alt_1),
                              label: Text(tr(context, 'employeeAdd')),
                            ),
                          ],
                        ),
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(tr(context, 'employeeJobFilter')),
                          children: [
                            TextField(
                              controller: _job,
                              maxLength: 80,
                              decoration: InputDecoration(
                                counterText: '',
                                labelText: tr(context, 'employeeJob'),
                              ),
                              onChanged: _searchLater,
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (_busy)
                const SliverToBoxAdapter(child: LinearProgressIndicator()),
              if (_error case final error?)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListTile(
                      title: Text(tr(context, error)),
                      trailing: IconButton(
                        tooltip: tr(context, 'employeeRefresh'),
                        icon: const Icon(Icons.refresh),
                        onPressed: _load,
                      ),
                    ),
                  ),
                ),
              if (!_busy && _ready && _rows.isEmpty && _error == null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text(tr(context, 'employeeEmpty'))),
                )
              else
                SliverList.builder(
                  itemCount: _rows.length + (_next == null ? 0 : 1),
                  itemBuilder: (context, index) {
                    if (index == _rows.length) {
                      return Center(
                        child: TextButton(
                          onPressed: _busy ? null : () => _load(more: true),
                          child: Text(tr(context, 'employeeMore')),
                        ),
                      );
                    }
                    final row = _rows[index];
                    return ListTile(
                      key: ValueKey(row.id),
                      leading: const Icon(Icons.badge_outlined),
                      title: Text(row.name),
                      subtitle: Text(
                        [
                          row.code,
                          if (row.job != null) row.job!,
                          tr(context, employeeStatusLabel(row.status)),
                          if (row.archived) tr(context, 'employeeArchived'),
                        ].join(' · '),
                      ),
                      trailing: Icon(
                        row.ownerLinked ? Icons.link : Icons.chevron_right,
                        semanticLabel: row.ownerLinked
                            ? tr(context, 'employeeOwnerLinked')
                            : null,
                      ),
                      onTap: () =>
                          _open(EmployeeDetailScreen(employeeId: row.id)),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
