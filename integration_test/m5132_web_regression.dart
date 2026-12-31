import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M5132_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  const scope = 'm5132-browser-fixture';
  const phrase = 'Synthetic fixture recovery phrase product photos';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: scope),
  );
  AppServices open(String filename, {int version = Schema.version}) =>
      AppServices(
        DatabaseCoordinator(
          factory: factory,
          databasePath: filename,
          schemaVersion: version,
        ),
      );
  var outcome = <String, Object?>{'pass': false};
  var stage = 'migration';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      stage = 'reopen';
      final restored = open(WorkspaceBackup.activeDatabase(scope));
      final state =
          jsonDecode(web.window.sessionStorage.getItem('m5132-expected')!)
              as List;
      final id = EntityId(state[0] as String);
      await restored.management.unlock('7346');
      await restored.database.read((db) async {
        await DatabaseValidation.integrity(db);
        final version = (await db.rawQuery(
          'PRAGMA user_version',
        )).single.values.single;
        if (version != Schema.version) {
          throw StateError('Expected current schema');
        }
        if ((await db.query('management_pin_free_entry')).isNotEmpty ||
            (await db.query('product_photos')).isNotEmpty ||
            (await db.query(
                  'store_settings',
                )).single['product_photos_enabled'] !=
                0) {
          throw StateError(
            'Restored Web workspace carried local access or photo state',
          );
        }
      });
      final item = await restored.inventory.detail(id);
      if (item.displayName != state[1] ||
          item.quantity != state[2] ||
          item.priceMinor != state[3]) {
        throw StateError('Restored business facts changed');
      }
      stage = 'adaptiveSearch';
      const query = 'orange tea';
      const order = ProductSearchOrder.adaptive;
      final ranked = await restored.search.page(
        query,
        order: order,
        includeTypos: false,
      );
      final first = await restored.search.page(
        query,
        order: order,
        includeTypos: false,
        indexedFirst: true,
        continueOnIndexMiss: true,
      );
      if (first.isIndexedPreview ||
          first.items.single.id != id ||
          ranked.items.single.id != id) {
        throw StateError('Partial search changed after Web restore');
      }
      outcome = {
        'pass': true,
        'adaptivePartialSearchPreserved': true,
        'schema': Schema.version,
        'sourceArchiveSchema': Schema.pinFreeManagementVersion,
        'pinFreePolicyCleared': true,
        'legacyMigration': true,
        'legacyAndRestoredFactsMatch': true,
        'workspaceExportAndRestore': true,
        'webPhotoSurfaceAbsent': true,
        'archiveBytes': state[4],
      };
      return;
    }

    final legacy = open('source.db', version: 92);
    const draft = OnboardingDraft(
      name: 'Synthetic web store',
      profileTemplate: StoreProfileTemplate.custom,
    );
    final setup = await legacy.onboarding.load();
    final identity = await legacy.onboarding.save(
      draft,
      step: 2,
      revision: setup.revision,
    );
    final pins = await legacy.management.prepareOnboardingPins(
      revision: identity.revision,
      ownerPin: '7346',
      confirmation: '7346',
    );
    await legacy.management.acknowledgeOnboardingRecovery(pins.proof);
    final acknowledged = await legacy.onboarding.load();
    final confirmed = await legacy.onboarding.save(
      draft,
      step: 7,
      revision: acknowledged.revision,
    );
    await legacy.onboarding.finish(confirmed.revision);
    await legacy.management.unlock('7346');
    final id = await legacy.inventory.create(
      ProductInput(name: 'Synthetic orange tea', sellingPrice: Rupiah(4500)),
      initialQuantity: 6,
      unitCost: CostAmount.fromRupiah(Rupiah(1000)),
    );
    await legacy.database.close();
    final official = open(
      'source.db',
      version: Schema.pinFreeManagementVersion,
    );
    await official.management.reauthenticate(
      '7346',
      PinFreeRoleAccess.freshPurpose,
    );
    await official.management.setPinFreeRoleEntry(ManagementRole.owner, true);
    final archive = await WorkspaceBackup(
      factory,
      official.management,
      selectionKey: scope,
    ).create(phrase);
    await official.database.close();
    final migrated = open('source.db');
    await migrated.management.enterPinFreeRole(ManagementRole.owner);
    final item = await migrated.inventory.detail(id);
    if (item.displayName != 'Synthetic orange tea' || item.quantity != 6) {
      throw StateError('Legacy facts changed');
    }
    if (migrated.productPhotos != null ||
        settingsById['catalog.productPhotos']!.available((
          schema: Schema.version,
          web: true,
        ))) {
      throw StateError('Photo surface appeared on Web');
    }
    web.window.sessionStorage.setItem(
      'm5132-expected',
      jsonEncode([
        id.value,
        item.displayName,
        item.quantity,
        item.priceMinor,
        archive.bytes.length,
      ]),
    );
    stage = 'restore';
    final target = open(WorkspaceBackup.activeDatabase(scope));
    await WorkspaceBackup(
      factory,
      target.management,
      selectionKey: scope,
    ).restoreBeforeSetup(archive.bytes, phrase, confirm: (_) async => true);
    outcome = {};
  } catch (error) {
    outcome['stage'] = stage;
    outcome['errorType'] = error.runtimeType.toString();
    outcome['message'] = error.toString();
  } finally {
    if (outcome.isNotEmpty) {
      web.document.documentElement!.setAttribute(
        'data-m5132-result',
        jsonEncode(outcome),
      );
    }
    runApp(const SizedBox.shrink());
  }
}
