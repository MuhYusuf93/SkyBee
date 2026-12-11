import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_export_name.dart';
import 'package:kasir_app/demo/skybee_additive_upgrade.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/receivables/application/receivables_service.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Runs only under the retained integration APK in a new, named SQLCipher DB.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Named M5.7.1 fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(home: Scaffold(body: Text('M5.7.1 checkout fixture'))),
  );
  await WidgetsBinding.instance.endOfFrame;
  final directory = Directory(await getDatabasesPath());
  final output = File('${directory.parent.path}/cache/m571-native-$nonce.json');
  final path = '${directory.path}/${DatabaseCoordinator.androidDatabaseName}';
  final db = await DatabaseCoordinator.android();
  final app = AppServices(db);
  var stage = 'onboarding';
  Map<String, Object> result;
  try {
    final progress = await app.onboarding.load(forWizard: true);
    final draft = await app.onboarding.save(
      progress.draft.copyWith(
        name: 'Synthetic checkout fixture',
        profileTemplate: StoreProfileTemplate.simple,
      ),
      step: 2,
      revision: progress.revision,
    );
    await app.onboarding.finishWithoutPin(draft.revision);
    await app.management.enterLocalOwner();
    final profile = await app.settings.storeProfile();
    _require(profile.values.ui.checkoutFlags == 15);
    stage = 'policy';
    await app.settings.saveStoreUiPreferences(
      profile.values.ui.copyWith(
        qris: false,
        credit: false,
        mandatoryMember: true,
      ),
      expectedRevision: profile.revision,
      checkoutOnly: true,
    );
    final product = await app.inventory.create(
      ProductInput(name: 'Synthetic item', sellingPrice: Rupiah(8500)),
      stockTracking: false,
    );
    var cart = await app.cart.open();
    cart = await app.cart.add(cart.id, product);
    stage = 'mandatory checkout';
    try {
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      throw StateError('Guest checkout unexpectedly committed');
    } on AppError catch (error) {
      _require(error.message == 'm571SelectMember');
    }
    final draftMember = await app.checkout.prepareMember(
      cart.id,
      const MemberInput(name: 'Synthetic member', phone: ''),
    );
    _require(
      await db.read((sql) async => (await sql.query('customers')).isEmpty),
    );
    final paid = CheckoutInput(
      mode: PaymentMode.partial,
      paid: Rupiah(2500),
      memberPrepared: true,
      customer: CustomerChoice(name: draftMember.name),
    );
    final sale = await app.checkout.submit(cart.id, cart.revision, paid);
    final retry = await app.checkout.submit(cart.id, cart.revision, paid);
    _require(retry.id == sale.id && sale.outstanding == 6000);
    final id = await db.read((sql) async {
      _require((await sql.rawQuery('PRAGMA cipher_version')).isNotEmpty);
      _require(await sql.getVersion() == 62);
      _require((await sql.rawQuery('PRAGMA foreign_key_check')).isEmpty);
      return EntityId((await sql.query('customers')).single['id'] as String);
    });
    stage = 'receivables';
    await app.receivables.record(
      await app.receivables.preview(id, Rupiah(1000)),
    );
    final history = await app.receivables.history(id, pageSize: 1);
    _require(history.outstanding.amountMinor == 5000);
    _require(history.credit == 6000 && history.repayments == 1000);
    _require(history.events.items.single.balance == 5000);
    final first = await app.receivables.history(
      id,
      after: history.events.nextCursor!,
      pageSize: 1,
    );
    _require(first.events.items.single.balance == 6000);
    stage = 'cash shortcut compatibility';
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
      ),
    );
    final pin = await app.management.prepareLocalOwnerPin('0001', '0001');
    await app.management.finishLocalOwnerPin(pin.proof);
    await app.management.unlock('0001');
    final unlocked = await app.settings.storeProfile();
    await app.settings.saveStoreUiPreferences(
      unlocked.values.ui.copyWith(cashRecording: false),
      expectedRevision: unlocked.revision,
      checkoutOnly: true,
    );
    final initial = await app.cashDrawer.context();
    final empty = CashPieces(initial.currency, const {});
    final notes = await app.cashDrawer.open(
      operationKey: 'm571-fixture-notes',
      expected: initial,
      opening: empty,
      reason: '',
    );
    final current = await app.cashDrawer.context();
    await app.management.reauthenticate('0001', 'security');
    await app.cashDrawer.configure(
      CashDrawerMode.audit,
      current.storePolicy.revision,
      applyFromNextSession: true,
    );
    final scheduled = await app.cashDrawer.context();
    _require(
      scheduled.policy.mode == CashDrawerMode.notes &&
          scheduled.storePolicy.mode == CashDrawerMode.audit &&
          scheduled.cashRecordingShortcutRequired &&
          await app.settings.cashRecordingShortcutRequired(),
    );
    await app.cashDrawer.close(
      session: notes,
      revision: scheduled.session!.balance.revision,
      operationKey: 'm571-fixture-notes-close',
      observed: empty,
      reason: '',
    );
    final audit = await app.cashDrawer.open(
      operationKey: 'm571-fixture-audit',
      expected: await app.cashDrawer.context(),
      opening: empty,
      reason: 'Synthetic audit after notes',
    );
    final active = await app.cashDrawer.context();
    await app.management.reauthenticate('0001', 'security');
    await app.cashDrawer.configure(
      CashDrawerMode.notes,
      active.storePolicy.revision,
      applyFromNextSession: true,
    );
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.simple,
      ),
    );
    final downgraded = await app.settings.storeProfile();
    await app.settings.saveStoreUiPreferences(
      downgraded.values.ui.copyWith(cashRecording: false),
      expectedRevision: downgraded.revision,
      checkoutOnly: true,
    );
    _require(
      await app.settings.cashRecordingShortcutRequired() &&
          (await app.settings.storeProfile()).values.ui.cashRecording &&
          (await app.cashDrawer.context()).session?.id == audit,
    );
    await app.cashDrawer.close(
      session: audit,
      revision: active.session!.balance.revision,
      operationKey: 'm571-fixture-audit-close',
      observed: empty,
      reason: '',
    );
    _require(
      !await app.settings.cashRecordingShortcutRequired() &&
          (await app.settings.storeProfile()).values.ui.cashRecording,
    );
    stage = 'encrypted cross-version restore';
    final archives = await _portableArchives(
      directory,
      nonce,
      (next) => stage = next,
    );
    result = {
      'result': 'PASS',
      'schema': 62,
      'assertedBalance': 5000,
      'cashShortcutTransitions': true,
      'portableArchiveSchemas': archives,
    };
  } catch (error) {
    result = {
      'result': 'FAIL',
      'stage': stage,
      'error': error is AppError ? error.message : error.runtimeType.toString(),
    };
  } finally {
    await db.close();
  }
  await deleteDatabase(path);
  await const KasirPlatform().removeSecret(
    'fixture-${DatabaseCoordinator.androidDatabaseName.replaceAll('.', '-')}',
  );
  await output.writeAsString(jsonEncode(result), flush: true);
}

void _require(bool matched) {
  if (!matched) throw StateError('Unexpected checkout fixture fact');
}

/// Each archive is created by the portable exporter on its original schema.
Future<List<int>> _portableArchives(
  Directory databases,
  String nonce,
  void Function(String) stage,
) async {
  final root = Directory('${databases.path}/m571-archives-$nonce');
  await root.create();
  final passed = <int>[];
  try {
    for (final version in [57, 61, 62]) {
      stage('prepare V$version archive');
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-$nonce$version',
      );
      Future<DatabaseCoordinator> open(String label, int schema) async {
        final local = await Directory('${root.path}/$version-$label').create();
        final path = '${local.path}/fixture.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: label,
            platform: platform,
          ),
        );
      }

      final source = await open('source', version);
      final target = await open('target', 62);
      BackupInspection? inspection;
      File? exported;
      try {
        final from = AppServices(source, backupPlatform: platform);
        await from.management.configure('Synthetic archive', '0001', '0001');
        await from.management.unlock('0001');
        if (version >= 61) {
          await from.settings.applyStoreProfile(
            await from.settings.previewStoreProfile(
              template: StoreProfileTemplate.growing,
            ),
          );
          if (version == 62) {
            final profile = await from.settings.storeProfile();
            await from.settings.saveStoreUiPreferences(
              profile.values.ui.copyWith(
                qris: false,
                cashRecording: false,
                mandatoryMember: true,
              ),
              expectedRevision: profile.revision,
              checkoutOnly: true,
            );
          }
        }
        final product = await from.inventory.create(
          ProductInput(
            name: 'Synthetic archive product',
            sellingPrice: Rupiah(2000),
          ),
          initialQuantity: 3,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        final member = await from.members.create(
          const MemberInput(
            name: 'Synthetic archive member',
            phone: '081230000005',
          ),
        );
        final cart = await from.cart.open();
        final basket = await from.cart.add(cart.id, product);
        final sale = await from.checkout.submit(
          basket.id,
          basket.revision,
          CheckoutInput(
            mode: PaymentMode.debt,
            customer: CustomerChoice(id: member.id),
          ),
        );
        final code = BackupService.newRecoveryCode();
        stage('export V$version archive');
        final archive = await from.backups.create(code: code);
        exported = archive.file;
        _require(archive.manifest.schema == version);
        final into = AppServices(target, backupPlatform: platform);
        stage('restore V$version archive');
        final exportDirectory = await Directory(
          '${root.path}/export-$version',
        ).create();
        final restoredFilename = version == 62
            ? BackupExportName.defaultName(
                createdAt: archive.manifest.values['createdAt'] as int,
                timeZone: archive.manifest.values['timeZone'] as String?,
              )
            : 'kasir-backup-${archive.manifest.id}.kasirbackup';
        final exportCopy = await archive.file.copy(
          '${exportDirectory.path}/$restoredFilename',
        );
        if (version == 62) {
          try {
            await into.backups.inspectBeforeSetup(exportCopy, '00' * 32);
            throw StateError('Unexpected acceptance of incorrect backup code');
          } on PlatformException catch (error) {
            // Incorrect code is rejected before the active store is replaced.
            _require(error.code == 'platform_io_failed');
          }
        }
        inspection = await into.backups.inspectBeforeSetup(exportCopy, code);
        await into.backups.restoreBeforeSetup(inspection, confirmed: true);
        await target.read(DatabaseValidation.integrity);
        _require(await target.read((sql) => sql.getVersion()) == 62);
        _require(target.encryption!.key != source.encryption!.key);
        stage('verify V$version archive');
        final restored = AppServices(target, backupPlatform: platform);
        await restored.management.unlock('0001');
        final profile = await restored.settings.storeProfile();
        _require(
          profile.origin ==
              (version >= 61 ? StoreProfileTemplate.growing : null),
        );
        _require(profile.values.ui.checkoutFlags == (version == 62 ? 22 : 15));
        final stock = await restored.inventory.detail(product);
        _require(
          stock.quantity == 2 &&
              stock.valueMicros == CostAmount.fromRupiah(Rupiah(2000)).micros,
        );
        _require(
          (await restored.checkout.receipt(sale.id)).outstanding == 2000,
        );
        _require(
          (await restored.receivables.balance(member.id)).amountMinor == 2000,
        );
        if (version == 61) {
          stage('direct V61 migration');
          await source.close();
          final migrated = DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: source.databasePath,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              source.databasePath,
              keyName: 'source',
              platform: platform,
            ),
          );
          try {
            final report = File('${root.path}/v61-migration.json');
            await SkybeeAdditiveUpgrade.run(migrated, report);
            final proof = jsonDecode(await report.readAsString()) as Map;
            _require(proof['fromVersion'] == 61 && proof['toVersion'] == 62);
            _require(
              proof['allExistingFactsMatch'] == true &&
                  proof['foreignKeysValid'] == true &&
                  proof['quickCheck'] == 'ok',
            );
          } finally {
            await migrated.close();
          }
        }
        passed.add(version);
      } finally {
        await inspection?.dispose();
        if (exported != null && await exported.exists()) {
          await exported.delete();
        }
        await target.close();
        await source.close();
        for (final key in [
          'source',
          'target',
          'backup-origin-v1',
          'backup-master-v1',
        ]) {
          await platform.removeSecret(key);
        }
      }
    }
  } finally {
    final secrets = Directory('${databases.parent.path}/no_backup');
    final alias = RegExp('^secret-(test-m51-$nonce(?:57|61|62)-[a-z0-9-]+)\$');
    if (await secrets.exists()) {
      await for (final entity in secrets.list(followLinks: false)) {
        final name = alias.firstMatch(entity.uri.pathSegments.last)?.group(1);
        if (name != null && entity is File) {
          await const KasirPlatform().removeSecret(name);
        }
      }
    }
    await root.delete(recursive: true);
  }
  return passed;
}
