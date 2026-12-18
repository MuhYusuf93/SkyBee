import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/presentation/settings_focus.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const _selection = 'm5131-settings-workspace-fixture';
const _phrase = 'synthetic settings workspace phrase';
const _store = 'SYNTHETIC WEB SETTINGS';

void _check(bool condition, String reason) {
  if (!condition) throw StateError(reason);
}

Element? _find(Element? root, bool Function(Widget) matches) {
  if (root == null) return null;
  if (matches(root.widget)) return root;
  Element? found;
  root.visitChildElements((child) {
    found ??= _find(child, matches);
  });
  return found;
}

Future<Element> _element(
  bool Function(Widget) matches,
  String description,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    if (_find(WidgetsBinding.instance.rootElement, matches)
        case final element?) {
      return element;
    }
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }
  throw StateError(description);
}

/// Isolated Web workspace round-trip followed by a genuine Settings route.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5131_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  final database = DatabaseCoordinator(
    factory: factory,
    databasePath: WorkspaceBackup.activeDatabase(_selection),
  );
  final app = AppServices(database);
  try {
    if (WorkspaceBackup.hasSelection(_selection)) {
      await WorkspaceBackup.verifyActiveDatabase(factory, _selection);
      await app.management.unlock('0001');
      await database.read(DatabaseValidation.integrity);
      _check(database.schemaVersion == 71, 'Schema 71');
      _check(
        await app.settings.storeName() == _store,
        'Workspace identity retained',
      );
      _check(
        (await app.receiptContent.load()).footer == 'Synthetic web greeting',
        'Footer retained',
      );
      final scope = await app.settings.settingsSearchScope();
      _check(
        (await SettingsSearchHistory(scope).read()).isEmpty,
        'Archive excludes history',
      );
      final results = SettingsSearchIndex().search(
        'rest',
        (entry) => entry.available((schema: 71, web: true)),
      );
      _check(results.first.id == 'backup.web.restore', 'Web restore target');
      runApp(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(app.management),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      final search = await _element(
        (widget) => widget is TextField && widget.enabled == true,
        'Enabled search after restore',
      );
      final input = search.widget as TextField;
      input.controller!.text = 'scheduled backup';
      input.onChanged!('scheduled backup');
      await _element(
        (widget) =>
            widget is Text && widget.data == tr(search, 'settingsNoMatches'),
        'Drive schedule is excluded on Web',
      );
      input.controller!.text = 'rest';
      input.onChanged!('rest');
      final result = await _element(
        (widget) =>
            widget is ListTile &&
            widget.key == const ValueKey('settings-result-backup.web.restore'),
        'Web restore search result',
      );
      (result.widget as ListTile).onTap!();
      final restore = await _element(
        (widget) =>
            widget is OutlinedButton &&
            widget.child is SettingsAnchor &&
            (widget.child as SettingsAnchor).id == 'backup.web.restore',
        'Workspace file chooser after search',
      );
      final chooser = restore.widget as OutlinedButton;
      _check(chooser.onPressed != null, 'Restore chooser is available');
      web.document.documentElement?.setAttribute(
        'data-m513-result',
        jsonEncode({
          'restored': true,
          'schema': database.schemaVersion,
          'restoreTarget': results.first.id,
          'historyLocal': true,
          'settingsOpened': true,
          'driveScheduleExcluded': true,
          'workspaceChooserReached': true,
        }),
      );
      return;
    }
    runApp(
      const MaterialApp(
        home: Scaffold(body: Text('Settings workspace fixture')),
      ),
    );
    try {
      await app.management.configure(_store, '0001', '0001');
      await app.management.unlock('0001');
      await app.alerts.configure(enabled: false, days: 5);
      final content = await app.receiptContent.load();
      await app.receiptContent.save(
        content.preferences,
        expectedMask: content.preferences.mask,
        expectedGeneration: content.generation,
        footerChange: (
          expected: content.footer,
          value: 'Synthetic web greeting',
        ),
      );
      await SettingsSearchHistory(
        await app.settings.settingsSearchScope(),
      ).write(['restore']);
      final backup = WorkspaceBackup(
        factory,
        app.management,
        selectionKey: _selection,
      );
      final archive = await backup.create(_phrase);
      await app.management.reauthenticate('0001', 'restore');
      await backup.restore(
        archive.bytes,
        _phrase,
        confirm: (store) async => store == _store,
      );
    } finally {
      await database.close();
    }
  } catch (failure) {
    web.document.documentElement?.setAttribute(
      'data-m513-result',
      jsonEncode({'restored': false, 'failure': failure.toString()}),
    );
    rethrow;
  }
}
