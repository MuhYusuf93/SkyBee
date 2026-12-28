import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/employee_schema.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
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
  AppServices open(String path) => AppServices(
    DatabaseCoordinator(
      factory: factory,
      databasePath: path,
      schemaVersion: employeeManagementVersion,
    ),
    clock: StoreClock(now: () => DateTime.utc(2026, 12, 28, 10)),
  );
  final app = open(WorkspaceBackup.activeDatabase(scope));
  final donor = open('m517-browser-donor.db');
  var stage = 'read restored profile';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      await app.management.unlock('0001');
      final rows = (await app.employees.list()).rows;
      if (rows.length != 1) throw StateError('Expected one restored employee');
      final row = rows.single;
      final saved = await app.employees.history(row.id);
      final corrected = await app.employees.effectiveAt(
        row.id,
        CalendarDate('2026-11-26'),
      );
      if (saved.rows.length != 3 ||
          row.name != 'M517 Browser Synthetic' ||
          !row.ownerLinked ||
          corrected?.eligible != true ||
          saved.rows.last.snapshot.startsOn != '2026-12-01' ||
          await app.database.read((sql) => sql.getVersion()) != 85) {
        throw StateError('Browser history did not survive restore');
      }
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
          'revisions': 3,
          'correctedLookup': true,
        }),
      );
      return;
    }
    stage = 'provision donor';
    final setup = await donor.onboarding.load();
    const draft = OnboardingDraft(
      name: 'M517 web fixture',
      profileTemplate: StoreProfileTemplate.custom,
    );
    final identity = await donor.onboarding.save(
      draft,
      step: 2,
      revision: setup.revision,
    );
    final pins = await donor.management.prepareOnboardingPins(
      revision: identity.revision,
      ownerPin: '0001',
      confirmation: '0001',
    );
    await donor.management.acknowledgeOnboardingRecovery(pins.proof);
    final confirmed = await donor.onboarding.load();
    final ready = await donor.onboarding.save(
      draft,
      step: 7,
      revision: confirmed.revision,
    );
    await donor.onboarding.finish(ready.revision);
    await donor.management.unlock('0001');
    stage = 'record employee history';
    final employee = await donor.employees.create(
      const IdGenerator().next(),
      const EmployeeInput(
        name: 'M517 Browser Synthetic',
        startsOn: '2026-12-01',
      ),
    );
    final linked = await donor.employees.setOwnerLink(
      employee.id,
      employee.revision,
      linked: true,
      reason: 'Synthetic link',
    );
    await donor.employees.edit(
      employee.id,
      linked.revision,
      EmployeeInput(
        name: employee.name,
        code: employee.code,
        startsOn: '2026-11-25',
        reason: 'Synthetic browser date correction',
      ),
    );
    stage = 'create archive';
    final backup = WorkspaceBackup(
      factory,
      donor.management,
      selectionKey: scope,
    );
    final archive = await backup.create(phrase);
    stage = 'restore archive';
    await app.management.configure('M517 web recipient', '0001', '0001');
    await app.management.unlock('0001');
    await app.management.reauthenticate('0001', 'restore');
    await WorkspaceBackup(
      factory,
      app.management,
      selectionKey: scope,
    ).restore(archive.bytes, phrase, confirm: (_) async => true);
  } catch (error) {
    _result({'pass': false, 'stage': stage, 'error': error.toString()});
  } finally {
    await donor.database.close();
    await app.database.close();
  }
}

void _result(Map<String, Object> result) => web.document.documentElement!
    .setAttribute('data-m517-result', jsonEncode(result));
