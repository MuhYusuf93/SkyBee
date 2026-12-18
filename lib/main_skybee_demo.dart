import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'app/kasir_app.dart';
import 'data/database/database_coordinator.dart';
import 'data/database/schema.dart';
import 'demo/skybee_demo_seed.dart';
import 'demo/skybee_upgrade_audit.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'app/app_services.dart';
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
    runApp(const KasirApp());
    return;
  }
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('Menyiapkan skybee kasir…'))),
    ),
  );
  var database = await DatabaseCoordinator.android();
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
        runApp(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: Text(
                  'Cadangan sudah siap. Menunggu verifikasi salinan pemulihan.',
                ),
              ),
            ),
          ),
        );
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
      runApp(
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
    runApp(const KasirApp());
  } catch (_) {
    await database.close();
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Persiapan data demo belum selesai. Data yang sudah ada tetap disimpan.',
            ),
          ),
        ),
      ),
    );
  }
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
