import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'app/kasir_app.dart';
import 'data/database/database_coordinator.dart';
import 'data/database/database_security_error.dart';
import 'data/database/schema.dart';
import 'demo/skybee_demo_seed.dart';
import 'demo/skybee_upgrade_audit.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'app/app_services.dart';
import 'app/appearance_scope.dart';
import 'l10n/localization.dart';
import 'demo/skybee_handoff_admin.dart';
import 'demo/skybee_exploration_activation.dart';
import 'demo/skybee_additive_upgrade.dart';
import 'demo/skybee_background_guard.dart';

/// Dedicated opt-in debug launcher; ordinary main.dart cannot seed a store.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      !const bool.fromEnvironment('KASIR_SKYBEE_DEMO') ||
      const bool.fromEnvironment('KASIR_INTEGRATION_TEST')) {
    throw StateError('skybeeDemoDebugPackageRequired');
  }
  final identity = await const MethodChannel(
    'kasir_app/skybee_demo',
  ).invokeMapMethod<String, Object?>('identity');
  if (identity?['package'] != 'com.example.kasir_app.skybee' ||
      identity?['debuggable'] != true) {
    throw StateError('skybeeDemoWrongPackage');
  }
  if (const bool.fromEnvironment('KASIR_SKYBEE_TRANSFER')) {
    // Start through normal onboarding. Only the owner can use the packaged
    // archive, and only after entering its recovery code and confirming restore.
    _show(const KasirApp());
    return;
  }
  _show(const _StandaloneStartup('loading', loading: true));
  DatabaseCoordinator database;
  try {
    database = await DatabaseCoordinator.android();
  } catch (_) {
    _show(const _StandaloneStartup('cannotOpenStorage', retry: main));
    return;
  }
  final marker = File(
    p.join(p.dirname(database.databasePath), 'skybee-demo-seed-v1.json'),
  );
  final upgradeReport = File(
    p.join(
      marker.parent.path,
      'skybee-filter-display-upgrade-v${Schema.version}.json',
    ),
  );
  try {
    await marker.parent.create(recursive: true);
    final fresh = File(p.join(marker.parent.path, 'skybee-m53-handoff.json'));
    final existing = await File(database.databasePath).exists();
    if (!existing && (await marker.exists() || await fresh.exists())) {
      throw StateError('skybeeExistingDatabaseMissing');
    }
    var additiveVerified = false;
    if (existing) {
      await SkybeeAdditiveUpgrade.run(
        database,
        upgradeReport,
        previousReport: File(
          p.join(
            marker.parent.path,
            'skybee-filter-display-upgrade-v${Schema.version - 1}.json',
          ),
        ),
      );
      await database.close();
      database = await DatabaseCoordinator.android();
      if (SkybeeBackgroundGuard.auditCurrentBuild) {
        await _auditCurrentBuild(database, marker.parent);
        database = await DatabaseCoordinator.android();
      }
      additiveVerified = true;
    }
    if (await fresh.exists()) {
      final admin = SkybeeHandoffAdmin(
        database,
        const KasirPlatform(),
        verifyIdentity: _requireSkybeeIdentity,
      );
      var state = await admin.run();
      if (state['phase'] == 'awaiting_external_proof') {
        await database.close();
        _show(const _StandaloneStartup('standaloneRecoveryVerification'));
        return;
      }
      state = await admin.reconcileActivation();
      final prepared = state['prepared'] as Map;
      final activation = SkybeeExplorationActivation(
        const KasirPlatform(),
        prepared['newStore'] as String,
        state['nonce'] as String,
      );
      await database.close();
      _show(
        KasirApp(
          servicesFactory: (db) => AppServices(
            db,
            onboardingCompletion: (app, revision) async {
              final done = await activation.finish(app, revision);
              if (done) {
                await SkybeeHandoffAdmin(
                  db,
                  const KasirPlatform(),
                  verifyIdentity: _requireSkybeeIdentity,
                ).activated();
              }
              return done;
            },
          ),
        ),
      );
      return;
    }
    if (await marker.exists()) {
      final saved = jsonDecode(await marker.readAsString()) as Map;
      if (saved['status'] != 'complete') {
        throw StateError('skybeeDemoSeedInterrupted');
      }
      if (!additiveVerified) {
        await SkybeeUpgradeAudit.upgradeExisting(
          database,
          File(p.join(marker.parent.path, 'skybee-m52-upgrade-audit.json')),
          originalSnapshot: File(
            p.join(
              marker.parent.parent.path,
              'cache',
              'skybee-m52-original-v13.db',
            ),
          ),
        );
      }
    } else {
      // A started marker prevents a crash or partial setup from being silently
      // retried over existing data. Never reseed after the user starts testing.
      await marker.writeAsString(
        jsonEncode({'status': 'started'}),
        flush: true,
      );
      final summary = await SkybeeDemoSeed.populate(database);
      await marker.writeAsString(jsonEncode(summary), flush: true);
    }
    await database.close();
    if (!additiveVerified) {
      // A genuinely fresh seed also publishes its foreground proof before
      // background scheduling is allowed. Existing shops are never reseeded.
      database = await DatabaseCoordinator.android();
      await SkybeeAdditiveUpgrade.run(database, upgradeReport);
      await database.close();
      if (SkybeeBackgroundGuard.auditCurrentBuild) {
        await _auditCurrentBuild(
          await DatabaseCoordinator.android(),
          marker.parent,
        );
      }
    }
    _show(const KasirApp());
  } catch (error) {
    await database.close();
    _show(
      _StandaloneStartup(
        error is DatabaseSecurityError ? error.code : 'cannotOpenStorage',
        retry: main,
      ),
    );
  }
}

// Retain device appearance across the standalone bootstrap and normal routes.
void _show(Widget child) => runApp(AppearanceScope(child: child));

class _StandaloneStartup extends StatelessWidget {
  const _StandaloneStartup(this.message, {this.loading = false, this.retry});

  final String message;
  final bool loading;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: appearanceTheme(context, Brightness.light),
    darkTheme: appearanceTheme(context, Brightness.dark),
    themeMode: appearanceMode(context),
    themeAnimationDuration: Duration.zero,
    builder: appearanceBuilder,
    home: Builder(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 16,
                children: [
                  if (loading) const CircularProgressIndicator(),
                  Text(tr(context, message), textAlign: TextAlign.center),
                  if (retry != null)
                    FilledButton(
                      onPressed: retry,
                      child: Text(tr(context, 'tryAgain')),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A same-schema self-test update can publish a fresh startup proof for
/// its build while retaining the prior schema migration evidence.
Future<void> _auditCurrentBuild(
  DatabaseCoordinator db,
  Directory folder,
) async {
  try {
    await SkybeeAdditiveUpgrade.run(
      db,
      File(p.join(folder.path, SkybeeBackgroundGuard.currentBuildProof)),
    );
  } finally {
    await db.close();
  }
}

Future<void> _requireSkybeeIdentity() async {
  if (!kDebugMode ||
      !const bool.fromEnvironment('KASIR_SKYBEE_DEMO') ||
      const bool.fromEnvironment('KASIR_INTEGRATION_TEST')) {
    throw StateError('skybeeDemoDebugPackageRequired');
  }
  final identity = await const MethodChannel(
    'kasir_app/skybee_demo',
  ).invokeMapMethod<String, Object?>('identity');
  if (identity?['package'] != 'com.example.kasir_app.skybee' ||
      identity?['debuggable'] != true) {
    throw StateError('skybeeDemoWrongPackage');
  }
}
