import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m572_receipt_content_facts.dart';

/// Physical acceptance launches the actual app in independent SQLCipher
/// workspaces. Only synthetic fixtures and aggregate evidence leave the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('E.2 requires a named integration fixture');
  }
  final databases = Directory(await getDatabasesPath());
  final cache = '${databases.parent.path}/cache/m572-e2-$nonce';
  final status = File('$cache.json');
  final role = (await File('$cache-role').readAsString()).trim();
  const roles = [
    'source',
    'demo',
    'portable',
    'safe',
    'drive',
    'replacement',
    'demo-retry',
    'scoped',
  ];
  if (!roles.contains(role)) throw StateError('Unknown E.2 workspace');
  final stage = Directory('${databases.path}/m572-e2-$nonce/$role')
    ..createSync(recursive: true);
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
  final selectedKeys = KasirPlatform(
    fixtureNamespace: 'test-m51-${int.parse(nonce) + roles.indexOf(role)}',
  );
  final path = '${stage.path}/workspace.db';
  final encrypted = EncryptedDatabase(
    path,
    keyName: role,
    platform: selectedKeys,
  );
  final app = AppServices(
    DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      encryption: encrypted,
    ),
    backupPlatform: selectedKeys,
  );
  if (role == 'source' && await app.onboarding.needed) {
    await app.management.configure('Toko Sintetis E2', '0001', '0001');
    await app.management.unlock('0001');
    await app.settings.save(
      name: 'Toko Sintetis E2',
      zone: 'Asia/Jakarta',
      addressParts: receiptFixtureAddress,
      contact: receiptFixtureContact,
      footer: receiptFixtureFooter,
    );
    final profile = await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.custom,
    );
    await app.settings.applyStoreProfile(profile);
    for (final (name, barcode) in [
      ('Teh Uji E2', '8991002100001'),
      ('Teh Uji E2 Mirip', '8991002100002'),
    ]) {
      await app.inventory.create(
        ProductInput(
          name: name,
          barcode: barcode,
          sellingPrice: Money(12000, 'IDR', 0),
        ),
        initialQuantity: 8,
        unitCost: CostAmount.fromMoney(Money(5000, 'IDR', 0)),
      );
    }
    await sellReceiptFixture(app, 'Contoh struk awal E2');
    final config = await app.receiptContent.load();
    await app.receiptContent.save(
      const ReceiptContentPreferences(1),
      expectedMask: config.preferences.mask,
      expectedGeneration: config.generation,
    );
    await sellReceiptFixture(app, 'Contoh struk baru E2');
    final completed = await app.cart.open();
    if (completed.completedId != null) await app.cart.next(completed.id);
    const syntheticCode = 'ac';
    await selectedKeys.saveSecret(BackupMode.safe.keyName, syntheticCode * 32);
    final a2 = await app.backups.create();
    await app.backups.selectMode(BackupMode.simple, acknowledged: true);
    final b2 = await app.backups.create();
    await a2.file.copy('$cache-a2');
    await b2.file.copy('$cache-b2');
    await app.backups.selectMode(BackupMode.safe);
    app.management.lock();
  }
  if (role == 'replacement' && await app.onboarding.needed) {
    await app.management.configure('Toko tujuan sintetis E2', '8391', '8391');
  }
  if (role == 'scoped' && await app.onboarding.needed) {
    // Keep group metadata and test scans separate from the restore fixture.
    await app.management.configure('Toko Kelompok Sintetis E2', '0001', '0001');
    await app.management.unlock('0001');
    final profile = await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.custom,
    );
    await app.settings.applyStoreProfile(profile);
    await app.inventory.createProductGroup(
      draftId: const IdGenerator().next(),
      name: 'Teh Kelompok E2',
      products: [
        for (final (name, variant, barcode) in [
          ('Teh Uji E2', 'Asli', '8991002100001'),
          ('Teh Uji E2 Mirip', 'Mirip', '8991002100002'),
        ])
          GroupedProductInput(
            ProductInput(
              name: name,
              barcode: barcode,
              sellingPrice: Money(12000, 'IDR', 0),
            ),
            choice: ProductGroupChoice(variant: variant),
            initialQuantity: 8,
            unitCost: CostAmount.fromMoney(Money(5000, 'IDR', 0)),
          ),
      ],
    );
    app.management.lock();
  }
  final keyboard = <String, int>{};
  // Record counts only. Individual characters and credentials never leave RAM.
  HardwareKeyboard.instance.addHandler((event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      final key = event.logicalKey;
      final category = switch (key) {
        LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter => 'enter',
        LogicalKeyboardKey.tab => 'tab',
        LogicalKeyboardKey.escape => 'escape',
        _ => (event.character?.isNotEmpty ?? false) ? 'text' : 'other',
      };
      keyboard.update(category, (count) => count + 1, ifAbsent: () => 1);
    }
    return false;
  });
  runApp(KasirApp(services: app));
  await WidgetsBinding.instance.endOfFrame;

  Future<void> observe({required bool integrity}) async {
    final state = await app.database.read((db) async {
      await EncryptedDatabase.requireCipher(db);
      if (integrity) {
        await EncryptedDatabase.envelopeIntegrity(db);
        await DatabaseValidation.integrity(db);
      }
      Future<int> count(String table) async =>
          (await db.rawQuery('SELECT COUNT(*) FROM $table')).single.values.first
              as int;
      final cart = await db.rawQuery('''
        SELECT SUM(i.quantity) AS units FROM cart_draft_items i
        JOIN cart_drafts d ON d.id=i.draft_id WHERE d.state='active'
      ''');
      return {
        'schema': await db.getVersion(),
        'products': await count('products'),
        'sales': await count('sale_transactions'),
        'receipts': await count('print_receipts'),
        'cartUnits': cart.single['units'] ?? 0,
        'integrityChecked': integrity,
        if (integrity)
          'reconciled': (await SqliteReportsRepository.reconcileDatabase(
            db,
          )).consistent,
      };
    });
    final hasLocalSource = await File(
      '${stage.parent.path}/source/workspace.db',
    ).exists();
    final sourceKey = role != 'source' && hasLocalSource
        ? await platform.key('source', allowCreate: false)
        : null;
    await status.writeAsString(
      jsonEncode({
        'role': role,
        ...state,
        'setupNeeded': await app.onboarding.needed,
        'mode': (await app.backups.selectedMode()).marker,
        'unlocked': app.management.isUnlocked,
        'keyEvents': keyboard,
        if (sourceKey != null) 'independentKey': encrypted.key != sourceKey,
      }),
      flush: true,
    );
  }

  await observe(integrity: true);
  final request = File('$cache-observe');
  var checking = false;
  Timer.periodic(const Duration(milliseconds: 350), (_) async {
    if (checking) return;
    checking = true;
    try {
      if (await request.exists()) {
        final command = await request.readAsString();
        await request.delete();
        await observe(integrity: command.trim() == 'integrity');
      }
    } on Object {
      await status.writeAsString('{"role":"$role","observation":"failed"}');
    } finally {
      checking = false;
    }
  });
}
