import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m572_receipt_content_facts.dart';

/// Stages synthetic V63 and V64 stores inside the fixture sandbox only.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated receipt content fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.7.2-D.1 fixture'))));
  await WidgetsBinding.instance.endOfFrame;
  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-d1-$nonce');
  final status = File('${databases.parent.path}/cache/m572-d1-$nonce.json');
  final namespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: namespace);
  final opened = <DatabaseCoordinator>[];
  final checks = <String>[];
  final code = 'ab' * 32;
  var stage = 'initialize';
  Map<String, Object?> result;

  AppServices workspace(String name, int version) {
    final folder = Directory('${root.path}/$name')..createSync(recursive: true);
    final path = '${folder.path}/workspace.db';
    final db = DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      schemaVersion: version,
      encryption: EncryptedDatabase(path, keyName: name, platform: platform),
    );
    opened.add(db);
    return AppServices(db, backupPlatform: platform);
  }

  Future<void> close(AppServices app) async {
    await app.database.close();
    opened.remove(app.database);
  }

  Future<AppServices> restore(String name, File archive) async {
    final app = workspace(name, Schema.version);
    await app.onboarding.load(forWizard: true);
    final preview = await app.backups.inspectBeforeSetup(archive, code);
    try {
      await app.backups.restoreBeforeSetup(preview, confirmed: true);
    } finally {
      await preview.dispose();
    }
    await app.management.unlock('0001');
    await app.database.read((db) async {
      await EncryptedDatabase.requireCipher(db);
      await DatabaseValidation.integrity(db);
      _require(await db.getVersion() == 64);
    });
    return app;
  }

  try {
    stage = 'populated-v63-to-v64';
    var app = workspace('store', 63);
    await configureReceiptFixture(app);
    final original = await sellReceiptFixture(app, 'Original fixture product');
    final originalJson = await receiptFixtureSnapshot(app, original);
    final v63 = await app.backups.create(code: code);
    _require(v63.manifest.schema == 63);
    final baseline = await app.database.read(SkybeeUpgradeAudit.capture);
    await close(app);
    app = workspace('store', Schema.version);
    final audit = await app.database.read((db) async {
      await EncryptedDatabase.requireCipher(db);
      await DatabaseValidation.integrity(db);
      return SkybeeUpgradeAudit.verify(db, baseline);
    });
    _require(
      audit['allExistingFactsMatch'] == true &&
          audit['fromVersion'] == 63 &&
          audit['toVersion'] == 64,
    );
    await app.management.unlock('0001');
    final config = await app.receiptContent.load();
    _require(
      config.preferences.mask == 15 &&
          await receiptFixtureSnapshot(app, original) == originalJson,
    );
    checks.add(stage);

    stage = 'shared-preview-and-immutable-print-snapshot';
    const draft = ReceiptContentPreferences(1);
    final sample = config.preview(
      draft,
      language: 'id',
      exampleNumber: 'CONTOH',
      exampleItem: 'Barang contoh',
    );
    _require((await app.database.read((db) => db.query('print_jobs'))).isEmpty);
    _require(
      (await app.database.read((db) => db.query('sale_transactions'))).length ==
          1,
    );
    await app.receiptContent.save(
      draft,
      expectedMask: config.preferences.mask,
      expectedGeneration: config.generation,
    );
    final sale = await sellReceiptFixture(app, 'New fixture product');
    final shortAddress = receiptFixtureAddress
        .copyWith(postalCode: '')
        .formatted;
    final currentJson = await receiptFixtureSnapshot(app, sale);
    final current = jsonDecode(currentJson) as Map<String, dynamic>;
    _require(
      current['address'] == shortAddress &&
          current['contact'] == null &&
          current['footer'] == null,
    );
    final receipt = (await app.printing.preview(sale)).layout;
    final rendered = receipt.lines.singleWhere(
      (line) => line.text == shortAddress,
    );
    _require(
      rendered.align ==
          sample.lines.singleWhere((line) => line.text == shortAddress).align,
    );
    final narrow = receipt.painter(rendered);
    _require(
      narrow.computeLineMetrics().length > 1 && !narrow.didExceedMaxLines,
    );
    narrow.dispose();
    final job = await app.printing.prepare(
      original,
      copy: true,
      management: true,
    );
    final copy =
        jsonDecode((await app.printing.job(job))['snapshot_json'] as String)
            as Map;
    _require(
      copy['address'] == receiptFixtureAddress.formatted &&
          copy['contact'] == receiptFixtureContact &&
          copy['footer'] == receiptFixtureFooter,
    );
    _require(await receiptFixtureSnapshot(app, original) == originalJson);
    checks.add(stage);

    stage = 'v63-and-v64-archive-restore';
    final v64 = await app.backups.create(code: code);
    _require(v64.manifest.schema == 64);
    final predecessor = await restore('restore-old', v63.file);
    _require(
      (await predecessor.receiptContent.load()).preferences.mask == 15 &&
          await receiptFixtureSnapshot(predecessor, original) == originalJson,
    );
    var restored = await restore('restore-new', v64.file);
    await close(restored);
    restored = workspace('restore-new', Schema.version);
    await restored.management.unlock('0001');
    _require(
      (await restored.receiptContent.load()).preferences.mask == draft.mask &&
          await receiptFixtureSnapshot(restored, original) == originalJson &&
          await receiptFixtureSnapshot(restored, sale) == currentJson,
    );
    final identity = await restored.settings.load();
    _require(
      identity['address'] == receiptFixtureAddress.formatted &&
          identity[StoreAddress.column] ==
              receiptFixtureAddress.persistedJson(),
    );
    checks.add(stage);
    result = {
      'result': 'PASS',
      'checks': checks,
      'schema': Schema.version,
      'oldTablesUnchanged': (audit['tables'] as Map).length,
    };
  } on Object catch (failure) {
    result = {
      'result': 'FAIL',
      'stage': stage,
      'kind': failure.runtimeType.toString(),
      if (failure is AppError) 'error': failure.message,
    };
  }
  try {
    for (final db in opened) {
      await db.close();
    }
    final keys = Directory('${databases.parent.path}/no_backup');
    if (await keys.exists()) {
      await for (final entity in keys.list(followLinks: false)) {
        final filename = entity.uri.pathSegments.last;
        if (entity is File && filename.startsWith('secret-$namespace-')) {
          await const KasirPlatform().removeSecret(filename.substring(7));
        }
      }
    }
    if (await root.exists()) await root.delete(recursive: true);
  } on Object catch (failure) {
    result = {
      'result': 'FAIL',
      'stage': 'cleanup',
      'kind': failure.runtimeType.toString(),
    };
  }
  await status.writeAsString(jsonEncode(result), flush: true);
}

void _require(bool condition) {
  if (!condition) throw StateError('receipt_fixture_assertion');
}
