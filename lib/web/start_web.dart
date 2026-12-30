import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../app/app_services.dart';
import '../app/kasir_app.dart';
import '../app/appearance_scope.dart';
import '../core/platform/browser_tools.dart';
import '../data/database/database_coordinator.dart';
import '../data/database/database_validation.dart';
import '../l10n/localization.dart';
import 'github_demo_fixture.dart';
import 'workspace_backup.dart';
import 'workspace_lock.dart';

void start() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppearanceScope(child: _WebWorkspace()));
}

class _WebWorkspace extends StatefulWidget {
  const _WebWorkspace();

  @override
  State<_WebWorkspace> createState() => _WebWorkspaceState();
}

class _WebWorkspaceState extends State<_WebWorkspace> {
  final _githubDemo = Uri.base.queryParameters['demo'] == 'github';
  late Future<(AppServices, WorkspaceBackup)> _workspace = _load();

  String get _namespace =>
      _githubDemo ? 'skybee-kasir-m56-github-demo' : 'skybee-kasir-m56-web';
  String get _selectionKey => _githubDemo
      ? 'github-demo-active-database'
      : WorkspaceBackup.defaultSelectionKey;

  // A suspended or unavailable storage worker may never respond. A full
  // reload discards that document and lease before retrying initialization.
  Future<(AppServices, WorkspaceBackup)> _load({bool loadDemo = false}) =>
      _open(loadDemo: loadDemo).timeout(const Duration(seconds: 45));

  Future<(AppServices, WorkspaceBackup)> _open({required bool loadDemo}) async {
    final lease = await WorkspaceLock.acquire(_namespace);
    DatabaseCoordinator? database;
    Future<void> Function()? discardDemo;
    try {
      final firstDemo =
          _githubDemo && !WorkspaceBackup.hasSelection(_selectionKey);
      if (firstDemo && !loadDemo) throw const DemoNotLoaded();
      final factory = createDatabaseFactoryFfiWeb(
        options: SqfliteFfiWebOptions(indexedDbName: _namespace),
      );
      await WorkspaceBackup.clearRestorePreview(factory, _selectionKey);
      final databasePath = WorkspaceBackup.activeDatabase(_selectionKey);
      if (firstDemo) {
        final bytes = await githubDemoFixture();
        discardDemo = () => factory.deleteDatabase(databasePath);
        await factory.writeDatabaseBytes(databasePath, bytes);
        if (!listEquals(await factory.readDatabaseBytes(databasePath), bytes)) {
          throw StateError('githubDemoStorage');
        }
      }
      database = DatabaseCoordinator(
        factory: factory,
        databasePath: databasePath,
        singleInstance: true,
      );
      await database.openWithPreflight(
        beforeOpen: () =>
            WorkspaceBackup.verifyActiveDatabase(factory, _selectionKey),
        afterOpen: (sql) => sql.rawQuery('PRAGMA user_version'),
      );
      final services = AppServices(database);
      if (firstDemo) {
        await database.read(DatabaseValidation.integrity);
        // The hosted fixture has no credentials. Create an independent demo
        // verifier in this profile after verifying and opening the snapshot.
        await services.management.configure(
          'SkyBee Demo GitHub',
          githubDemoPin,
          githubDemoPin,
        );
      }
      WorkspaceBackup.markOpened(_selectionKey, databasePath);
      discardDemo = null;
      // Keep the lease for the entire document lifetime, including when the
      // browser adapter falls back to one worker per tab.
      return (
        services,
        WorkspaceBackup(
          factory,
          services.management,
          selectionKey: _selectionKey,
        ),
      );
    } on Object {
      try {
        await database?.close();
        await discardDemo?.call();
      } finally {
        lease.release();
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _workspace,
    builder: (context, snapshot) {
      if (snapshot.data case (final services, final backup)) {
        return Provider.value(
          value: backup,
          child: KasirApp(services: services),
        );
      }
      return MaterialApp(
        title: 'SkyBee Kasir Web',
        theme: appearanceTheme(context, Brightness.light),
        darkTheme: appearanceTheme(context, Brightness.dark),
        themeMode: appearanceMode(context),
        themeAnimationDuration: Duration.zero,
        builder: appearanceBuilder,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: snapshot.hasError
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr(context, 'm56WebWorkspace'),
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              tr(context, switch (snapshot.error) {
                                DemoNotLoaded() => 'm56GithubDemoHelp',
                                DemoDownloadFailed() => 'm56GithubDemoFailed',
                                WorkspaceBusy() => 'm56WebBusy',
                                WorkspaceUnsupported() => 'm56WebUnsupported',
                                _ => 'm56WebStorageFailure',
                              }),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: switch (snapshot.error) {
                                DemoNotLoaded() ||
                                DemoDownloadFailed() => () => setState(
                                  () => _workspace = _load(loadDemo: true),
                                ),
                                WorkspaceBusy() => () => setState(
                                  () => _workspace = _load(),
                                ),
                                _ => reloadBrowserWorkspace,
                              },
                              child: Text(
                                tr(
                                  context,
                                  snapshot.error is DemoNotLoaded
                                      ? 'm56GithubDemoLoad'
                                      : 'tryAgain',
                                ),
                              ),
                            ),
                          ],
                        )
                      : CircularProgressIndicator(
                          semanticsLabel: tr(context, 'loading'),
                        ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
