import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../../../web/workspace_backup_screen.dart';
import '../../backup/presentation/backup_settings_screen.dart';
import '../../inventory/presentation/product_form.dart';
import '../../inventory/presentation/product_groups_screen.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../settings/application/settings_service.dart';
import 'security_settings_screen.dart';
import 'task_pattern_screen.dart';

/// A route-scoped checklist with completion based on saved setup and business
/// facts. The collapsed entry remains available after dismissal.
class SetupChecklistCard extends StatefulWidget {
  const SetupChecklistCard({super.key});

  @override
  State<SetupChecklistCard> createState() => _SetupChecklistCardState();
}

class _SetupChecklistCardState extends State<SetupChecklistCard> {
  SetupChecklist? checklist;
  bool expanded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final settings = context.read<AppServices>().settings;
      final snapshot = await settings.setupChecklist();
      if (!mounted || snapshot == null) return;
      final visible = await settings.setupHintVisible(SetupHint.checklist);
      if (mounted) {
        setState(() {
          checklist = snapshot;
          expanded = visible;
        });
      }
    } on Object {
      // Owner navigation remains usable when the optional guide is unavailable.
    }
  }

  Future<void> _setExpanded(bool visible) async {
    final settings = context.read<AppServices>().settings;
    setState(() => expanded = visible);
    try {
      await settings.setupHintVisible(SetupHint.checklist, dismiss: !visible);
    } on Object {
      // A route-local dismissal still takes effect for this visit.
    }
  }

  Future<void> _open(Widget target) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => target),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = checklist;
    if (data == null) return const SizedBox.shrink();
    final entries = <(String, bool, Widget?)>[
      ('storeProfileFirstProduct', data.hasProducts, const ProductForm()),
      ('storeProfileFirstSale', data.hasSales, null),
      if (data.hasSales && !kIsWeb)
        ('m5Printer', data.hasPrinter, const PrinterSettingsScreen()),
      if (data.hasProducts || data.hasSales)
        (
          kIsWeb ? 'm56WebBackupTitle' : 'm5Backup',
          data.hasLocalBackup,
          kIsWeb ? const WorkspaceBackupScreen() : const BackupSettingsScreen(),
        ),
      if (data.groupsEnabled && data.hasProducts)
        ('m581Groups', data.hasGroups, const ProductGroupsScreen()),
      if (!data.usesPin && (data.hasSales || data.taskPattern != 1))
        ('m51Security', false, const SecuritySettingsScreen()),
      if (data.taskPattern == 3)
        ('m53TaskPattern', true, const TaskPatternScreen()),
    ];
    if (!expanded) {
      return TextButton(
        onPressed: () => _setExpanded(true),
        child: Text(tr(context, 'storeProfileChecklist')),
      );
    }
    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(tr(context, 'storeProfileChecklist')),
            trailing: IconButton(
              tooltip: tr(context, 'storeProfileDismissGuide'),
              onPressed: () => _setExpanded(false),
              icon: const Icon(Icons.close),
            ),
          ),
          for (final (key, complete, target) in entries)
            ListTile(
              title: Text(tr(context, key)),
              leading: Icon(
                complete ? Icons.check_circle_outline : Icons.circle_outlined,
                semanticLabel: tr(
                  context,
                  complete
                      ? 'storeProfileGuideDone'
                      : 'storeProfileGuidePending',
                ),
              ),
              onTap: target == null ? null : () => _open(target),
              trailing: target == null ? null : const Icon(Icons.chevron_right),
            ),
        ],
      ),
    );
  }
}
