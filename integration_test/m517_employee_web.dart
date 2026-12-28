import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M517_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  const scope = 'm517-fixture-workspace';
  const phrase = 'Synthetic M517 Browser Backup';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: scope),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: WorkspaceBackup.activeDatabase(scope),
  );
  final app = AppServices(db);
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      await app.management.unlock('0001');
      final row = (await app.employees.list()).rows.single;
      final saved = await app.employees.history(row.id);
      if (saved.rows.length != 2 ||
          row.name != 'M517 Browser Synthetic' ||
          !row.ownerLinked ||
          await db.read((sql) => sql.getVersion()) != 85) {
        throw StateError('Browser history did not survive restore');
      }
      await db.close();
      runApp(
        const MaterialApp(
          locale: Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: Center(child: StoreModeComparisonButton())),
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _result({
          'pass': true,
          'schema': 85,
          'restored': true,
          'revisions': 2,
        }),
      );
      return;
    }
    await app.management.configure('M517 web fixture', '0001', '0001');
    await app.management.unlock('0001');
    final profile = await app.settings.storeProfile();
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        changes: profile.values.copyWith(employees: true),
      ),
    );
    final employee = await app.employees.create(
      const IdGenerator().next(),
      const EmployeeInput(name: 'M517 Browser Synthetic'),
    );
    await app.employees.setOwnerLink(
      employee.id,
      employee.revision,
      linked: true,
      reason: 'Synthetic link',
    );
    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: scope,
    );
    final archive = await backup.create(phrase);
    await app.management.reauthenticate('0001', 'restore');
    await backup.restore(archive.bytes, phrase, confirm: (_) async => true);
  } catch (error) {
    _result({'pass': false, 'error': error.toString()});
  }
}

void _result(Map<String, Object> result) => web.document.documentElement!
    .setAttribute('data-m517-result', jsonEncode(result));
