import '../../finance/presentation/finance_screen.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import '../../../app/app_services.dart';
import 'operating_model_tour.dart';
import 'setup_checklist_card.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import '../../backup/presentation/automatic_backup_status.dart';
import 'package:provider/provider.dart';
import '../../inventory/presentation/inventory_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../sale_history/presentation/sale_history_screen.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../members/presentation/members_screen.dart';
import 'management_gate.dart';
import 'management_session_provider.dart';
import '../domain/management_role.dart';
import '../../cash_drawer/presentation/cash_drawer_history_screen.dart';
import '../../employees/presentation/employee_directory_screen.dart';

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key});
  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  bool _checking = false;
  bool? _tour;
  bool _employeesVisible = false;
  int? _employeeGrant;

  Future<void> _checkEmployees({bool refresh = false}) async {
    final app = context.read<AppServices>();
    if (!app.management.isUnlocked ||
        app.management.role != ManagementRole.owner) {
      return;
    }
    final grant = app.management.generation;
    final workspace = app.database.generation;
    if (!refresh && grant == _employeeGrant) return;
    _employeeGrant = grant;
    try {
      final enabled = await app.employees.enabled();
      if (mounted &&
          grant == app.management.generation &&
          workspace == app.database.generation) {
        setState(() => _employeesVisible = enabled);
      }
    } catch (error) {
      if (mounted && grant == app.management.generation) {
        setState(() => _employeesVisible = false);
      }
    }
  }

  Future<void> _checkTour() async {
    if (!mounted || _checking || _tour != null) return;
    final app = context.read<AppServices>();
    if (app.management.role != ManagementRole.owner) return;
    final grant = app.management.generation;
    _checking = true;
    try {
      final seen = await app.settings.operatingModelTourSeen();
      if (mounted && app.management.generation == grant) {
        setState(() => _tour = !seen);
      }
    } on MissingPluginException {
      if (mounted) setState(() => _tour = false);
    } on Object {
      // Keep the owner route usable if the preference is temporarily unavailable.
    } finally {
      _checking = false;
    }
  }

  Future<bool> _completeTour() async {
    final app = context.read<AppServices>();
    try {
      if (!await app.settings.operatingModelTourSeen(complete: true)) {
        return false;
      }
      if (mounted) setState(() => _tour = false);
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _openSettings({required bool tour}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          completeOperatingModelTour: tour ? _completeTour : null,
        ),
      ),
    );
    if (mounted) await _checkEmployees(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ManagementSessionProvider>();
    final owner =
        session.unlocked && session.service.role == ManagementRole.owner;
    if (owner && _tour == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_checkTour()),
      );
    }
    if (owner && _employeeGrant != session.service.generation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_checkEmployees());
      });
    }
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) context.read<ManagementSessionProvider>().lock();
      },
      child: ManagementGate(
        capability: ManagementCapability.inventory,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'management')),
            actions: [
              const LanguageButton(),
              IconButton(
                tooltip: tr(context, 'lock'),
                onPressed: () =>
                    context.read<ManagementSessionProvider>().lock(),
                icon: const Icon(Icons.lock),
              ),
            ],
          ),
          body: SafeArea(
            child: AutomaticBackupPrompt(
              available:
                  owner &&
                  !session.busy &&
                  !session.obscured &&
                  !session.service.hasSystemInteraction,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (owner && _tour == true)
                    OperatingModelCoachMark(
                      heading: 'storeSettings',
                      body: 'm57TourManagement',
                      onDismiss: _completeTour,
                      onNext: () => _openSettings(tour: true),
                    ),
                  if (owner) const SetupChecklistCard(),
                  Text(
                    tr(context, 'm56Operations'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  ListTile(
                    title: Text(
                      tr(context, 'inventory'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(tr(context, 'm56ManageWarehouseHelp')),
                    leading: const Icon(Icons.inventory_2_outlined),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const InventoryScreen(),
                      ),
                    ),
                  ),
                  if (owner) ...[
                    if (_employeesVisible &&
                        _employeeGrant == session.service.generation)
                      ListTile(
                        title: Text(tr(context, 'employeeManagement')),
                        leading: const Icon(Icons.badge_outlined),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const EmployeeDirectoryScreen(),
                          ),
                        ),
                      ),
                    ListTile(
                      title: Text(
                        tr(context, 'm53Members'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(tr(context, 'm56ManageMembersHelp')),
                      leading: const Icon(Icons.people_outline),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const MembersScreen(),
                        ),
                      ),
                    ),
                    const Divider(),
                    Text(
                      tr(context, 'm56Owner'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final entry
                        in [
                          (
                            'financeMenu',
                            Icons.account_balance_wallet_outlined,
                            const FinanceScreen(),
                            'financeTitle',
                          ),
                          (
                            'm4Reports',
                            Icons.bar_chart,
                            const ReportsScreen(),
                            'm56ManageReportsHelp',
                          ),
                          (
                            'm3SaleHistory',
                            Icons.receipt_long_outlined,
                            const SaleHistoryScreen(),
                            'm56ManageSalesHelp',
                          ),
                          (
                            'm53CashHistory',
                            Icons.point_of_sale,
                            const CashDrawerHistoryScreen(owner: true),
                            'm56ManageSessionsHelp',
                          ),
                        ].where(
                          (entry) =>
                              entry.$1 != 'financeMenu' ||
                              context
                                      .read<AppServices>()
                                      .database
                                      .schemaVersion >=
                                  73,
                        ))
                      ListTile(
                        title: Text(
                          tr(context, entry.$1),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(tr(context, entry.$4)),
                        leading: Icon(entry.$2),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => entry.$3),
                        ),
                      ),
                    ListTile(
                      selected: _tour == true,
                      title: Text(
                        tr(context, 'storeSettings'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(tr(context, 'm56ManageSettingsHelp')),
                      leading: const Icon(Icons.settings_outlined),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openSettings(tour: _tour == true),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
