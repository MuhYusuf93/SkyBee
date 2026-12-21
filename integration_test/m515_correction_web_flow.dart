import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m515_missing_posting.dart';

const selection = 'm515-correction-isolated-web';
const phrase = 'synthetic corrected finance archive';
const pin = '0001';

void require(bool condition, String invariant) {
  if (!condition) throw StateError(invariant);
}

void report(Map<String, Object?> facts) {
  final json = jsonEncode(facts);
  web.document.documentElement?.setAttribute('data-m515-result', json);
  debugPrint('M515C_WEB_RESULT $json');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M515_CORRECTION_WEB')) {
    throw StateError('Isolated Web fixture required');
  }
  runApp(
    const MaterialApp(home: Scaffold(body: Text('M5.15 correction fixture'))),
  );
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: selection),
  );
  final selected = WorkspaceBackup.activeDatabase(selection);
  DatabaseCoordinator open(String path, int version) => DatabaseCoordinator(
    factory: factory,
    databasePath: path,
    schemaVersion: version,
  );
  final target = open(selected, 74);
  try {
    final recipient = AppServices(target);
    if (WorkspaceBackup.hasSelection(selection)) {
      await recipient.management.unlock(pin);
      final summary = await recipient.finance.summary();
      final drawer = summary.accounts.single['id'];
      require(
        summary.balance[drawer] == BigInt.from(600000000000),
        'Restored V73 cash',
      );
      require(
        summary.unassignedMovement == BigInt.zero,
        'Restored V73 unresolved funds',
      );
      report({
        'restored': true,
        'schema': 74,
        'archiveSchema': 73,
        'cashMinor': 600000,
        'missingPostingRejected': true,
        'targetPreserved': true,
      });
      return;
    }
    final donor = open('correction-donor.db', 74);
    try {
      final source = AppServices(donor);
      await source.management.configure('SYNTHETIC DAMAGED SOURCE', pin, pin);
      await source.management.unlock(pin);
      final item = await source.inventory.create(
        ProductInput(
          name: 'Public goods',
          sellingPrice: Money(100000, 'IDR', 0),
        ),
        initialQuantity: 4,
        unitCost: CostAmount.fromMoney(Money(40000, 'IDR', 0)),
      );
      final preview = await source.finance.previewOpening();
      await source.management.reauthenticate(pin, financePurpose);
      await source.finance.activate(
        preview,
        {},
        proof: source.management.claimFresh(financePurpose),
      );
      final cart = await source.cart.add((await source.cart.open()).id, item);
      final sale = await source.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      await donor.transaction(
        (sql) => removeFinancePosting(sql, 'sale:${sale.id.value}'),
      );
      final damaged = await WorkspaceBackup(
        factory,
        source.management,
        selectionKey: selection,
      ).create(phrase);
      await recipient.management.configure('SYNTHETIC LIVE', pin, pin);
      await recipient.management.unlock(pin);
      final restore = WorkspaceBackup(
        factory,
        recipient.management,
        selectionKey: selection,
      );
      bool prompted = false;
      await recipient.management.reauthenticate(pin, 'restore');
      final before = jsonEncode(
        await target.read(DatabaseValidation.fingerprint),
      );
      try {
        await restore.restore(
          damaged.bytes,
          phrase,
          confirm: (_) async {
            prompted = true;
            return true;
          },
        );
        throw StateError('Corrupt posting accepted');
      } on FormatException catch (failure) {
        require(
          failure.message == 'backupFinanceInvalid',
          'Wrong staged rejection: ${failure.message}',
        );
      }
      require(
        !prompted && !WorkspaceBackup.hasSelection(selection),
        'Corrupt archive reached promotion',
      );
      require(
        jsonEncode(await target.read(DatabaseValidation.fingerprint)) == before,
        'Active browser fingerprint changed',
      );

      final legacy = open('correction-legacy.db', 73);
      try {
        final app = AppServices(legacy);
        await app.management.configure('SYNTHETIC V73 ARCHIVE', pin, pin);
        await app.management.unlock(pin);
        await app.finance.saveAccount(
          generation: legacy.generation,
          name: 'Drawer',
          kind: 'drawer',
        );
        final account =
            (await app.finance.summary()).accounts.single['id'] as String;
        await app.management.reauthenticate(pin, financePurpose);
        await app.finance.map(
          generation: legacy.generation,
          method: 'cash',
          methodRevision: 0,
          previousEpoch: null,
          account: account,
          accountRevision: 1,
          proof: app.management.claimFresh(financePurpose),
        );
        final stock = await app.inventory.create(
          ProductInput(
            name: 'Public goods',
            sellingPrice: Money(100000, 'IDR', 0),
          ),
          initialQuantity: 4,
          unitCost: CostAmount.fromMoney(Money(40000, 'IDR', 0)),
        );
        final setup = await app.finance.previewOpening();
        await app.management.reauthenticate(pin, financePurpose);
        await app.finance.activate(setup, {
          account: 500000,
        }, proof: app.management.claimFresh(financePurpose));
        final draft = await app.cart.add((await app.cart.open()).id, stock);
        await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            cash: true,
            tender: Money(100000, 'IDR', 0),
            tenderRaw: '100000',
          ),
        );
        final archive = await WorkspaceBackup(
          factory,
          app.management,
          selectionKey: selection,
        ).create(phrase);
        await recipient.management.reauthenticate(pin, 'restore');
        await restore.restore(
          archive.bytes,
          phrase,
          confirm: (name) async => name == 'SYNTHETIC V73 ARCHIVE',
        );
      } finally {
        await legacy.close();
      }
    } finally {
      await donor.close();
    }
  } on Object catch (error) {
    report({'restored': false, 'failure': error.toString()});
    rethrow;
  } finally {
    await target.close();
  }
}
