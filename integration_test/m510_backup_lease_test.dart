import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

enum CheckoutTiming { none, during, after }

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  test(
    'M510 compares matched snapshots and checkout across source lease release',
    () async {
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m510_snapshot_comparison_');
      try {
        final matches = <String, Object?>{};
        const focused = bool.fromEnvironment('KASIR_M510_BACKUP_FOCUS');
        for (final (label, schema, products, repriced) in [
          if (!focused) ('schema65Empty', 65, 2, false),
          if (!focused) ('schema66Empty', 66, 2, false),
          ('schema66Pricing', 66, 2, true),
          ('schema66Large', 66, 10001, true),
        ]) {
          matches[label] = await _compareSnapshot(
            await Directory('${root.path}/$label').create(),
            schema: schema,
            products: products,
            repriced: repriced,
            focused: focused,
          );
          debugPrint('M510_BACKUP_CASE $label ${jsonEncode(matches[label])}');
        }
        debugPrint(
          'M510_PRICING_RESULT ${jsonEncode({'profile': kProfileMode, 'caseCount': matches.length})}',
        );
      } finally {
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

Future<int> _saleCount(Database db) async => Sqflite.firstIntValue(
  await db.rawQuery('SELECT count(*) FROM sale_transactions'),
)!;

Future<Map<String, Object?>> _compareSnapshot(
  Directory directory, {
  required int schema,
  required int products,
  required bool repriced,
  required bool focused,
}) async {
  final location = '${directory.path}/workspace.db';
  final platform = KasirPlatform(
    fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
  );
  const leaseLabel = #m510BackupLease;
  final leases = <String, List<({int wait, int held})>>{};
  var captureSource = false;
  Completer<void>? sourceReleased;
  final coordinator = DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: location,
    schemaVersion: schema,
    encryption: EncryptedDatabase(
      location,
      keyName: 'm510-backup',
      platform: platform,
    ),
    gate: const AndroidDatabaseGate(),
    onLeaseTiming: (wait, held) {
      if (Zone.current[leaseLabel] case final String label) {
        final isSource = label == 'backup' && captureSource;
        (leases[isSource ? 'source' : label] ??= []).add((
          wait: wait.inMicroseconds,
          held: held.inMicroseconds,
        ));
        if (isSource) {
          captureSource = false;
          sourceReleased!.complete();
        }
      }
    },
  );
  final app = AppServices(coordinator, backupPlatform: platform);
  final code = BackupService.newRecoveryCode();
  const envelope = BackupEnvelope.safeV2;
  try {
    await app.management.configure('SYNTHETIC SNAPSHOT', '0001', '0001');
    await app.management.unlock('0001');
    final target = await app.inventory.create(
      ProductInput(
        name: 'Synthetic target',
        sku: 'TARGET',
        sellingPrice: Rupiah(10000),
      ),
      stockTracking: false,
      referenceCost: CostAmount.fromRupiah(Rupiah(3000)),
    );
    // Match catalog rows and column values across the schema controls. SQL
    // only seeds unrelated products. All price and checkout writes use services.
    await coordinator.transaction((sql) async {
      final seed = (await sql.query('products')).single;
      final values = Map.of(seed)
        ..remove('id')
        ..remove('sku')
        ..remove('name')
        ..remove('normalized_name')
        ..remove('compact_name');
      await sql.rawInsert(
        '''WITH RECURSIVE seq(n) AS (
        VALUES(1) UNION ALL SELECT n+1 FROM seq WHERE n<?
        ) INSERT INTO products(id,sku,name,normalized_name,compact_name,
        ${values.keys.join(',')})
        SELECT '52000000-0000-4000-8000-' || printf('%012d', n),
        'UNRELATED-' || n,'Unrelated ' || n,'unrelated ' || n,'unrelated' || n,
        ${List.filled(values.length, '?').join(',')} FROM seq''',
        [products - 1, ...values.values],
      );
    });
    if (repriced) {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.growing,
        ),
      );
      await app.pricing.savePromotion(
        AdaptivePromotion(
          const IdGenerator().next().value,
          1,
          'Snapshot promo',
          AdaptivePromoKind.percent,
          value: 2000,
          skus: {target.value},
        ),
        active: true,
      );
    }

    Future<Map<String, int>> snapshot(CheckoutTiming timing) async {
      leases.clear();
      final expectedSales = await coordinator.read(_saleCount);
      final ready = Completer<void>();
      sourceReleased = Completer<void>();
      var finished = false;
      var beganSource = false;
      var verificationEndUs = 0;
      CartSnapshot? draft;
      if (timing != CheckoutTiming.none) {
        draft = await app.cart.open();
        draft = await app.cart.add(draft.id, target);
        expect(draft.total.amountMinor, 8000);
      }
      final clock = Stopwatch()..start();
      Future<int>? checkout;
      final submitting = draft;
      if (submitting != null) {
        final trigger = timing == CheckoutTiming.during
            ? ready
            : sourceReleased!;
        checkout = trigger.future.then((_) async {
          expect(sourceReleased!.isCompleted, timing == CheckoutTiming.after);
          final start = clock.elapsedMicroseconds;
          final sale = await runZoned(
            () => app.checkout.submit(
              submitting.id,
              submitting.revision,
              const CheckoutInput(),
            ),
            zoneValues: {leaseLabel: 'checkout'},
          );
          expect(sale.total.amountMinor, 8000);
          expect(finished, isFalse);
          return clock.elapsedMicroseconds - start;
        });
      }
      final service = BackupService(
        coordinator,
        app.management,
        platform: platform,
        testStage: (stage) async {
          if (stage == 'snapshotExported') {
            expect(sourceReleased!.isCompleted, isTrue);
            verificationEndUs = clock.elapsedMicroseconds;
          }
        },
      );
      var sourceEntryUs = 0;
      final archive = await runZoned(
        () => service.create(
          code: code,
          verifyOutsideSourceLease: true,
          checkAuthorization: () async {
            if (beganSource) return;
            beganSource = true;
            sourceEntryUs = clock.elapsedMicroseconds;
            captureSource = true;
            ready.complete();
          },
        ),
        zoneValues: {leaseLabel: 'backup'},
      );
      finished = true;
      final backupUs = clock.elapsedMicroseconds;
      final checkoutUs = await checkout;
      expect(archive.manifest.schema, schema);
      final files = archive.manifest.values['files'] as Map;
      final bytes = (files['database.db'] as Map)['bytes'] as int;
      expect(await BackupEnvelope.peek(archive.file), envelope);
      final unpacked = Directory('${directory.path}/unpacked');
      await BackupService.authenticateEnvelope(
        platform,
        archive.file,
        unpacked,
        envelope,
        code,
        bytes + 65536,
      );
      final key = await BackupService.portableDatabaseKey(
        code,
        archive.manifest.id,
        envelope: envelope,
      );
      final copy = await EncryptedDatabase.openFile(
        '${unpacked.path}/database.db',
        key,
        readOnly: true,
      );
      try {
        await DatabaseValidation.integrity(copy);
        await EncryptedDatabase.envelopeIntegrity(copy);
        expect(await _saleCount(copy), expectedSales);
      } finally {
        await copy.close();
        await unpacked.delete(recursive: true);
      }
      final source = leases['source']!.single;
      final post = leases['checkout'];
      await coordinator.read((sql) async {
        await DatabaseValidation.integrity(sql);
        expect(
          await _saleCount(sql),
          expectedSales + (checkoutUs == null ? 0 : 1),
        );
      });
      if (checkoutUs != null) {
        expect((await app.reports.reconcile()).consistent, isTrue);
        await app.cart.next(submitting!.id);
      }
      return {
        'sourceUs': source.held,
        'sourceWaitUs': source.wait,
        'verifyOutsideUs': verificationEndUs - sourceEntryUs - source.held,
        'backupUs': backupUs,
        'snapshotBytes': bytes,
        'checkoutUs': ?checkoutUs,
        if (post != null)
          'checkoutWaitUs': post.fold(0, (sum, lease) => sum + lease.wait),
        if (post != null)
          'checkoutHeldUs': post.fold(0, (sum, lease) => sum + lease.held),
      };
    }

    final result = <String, Object?>{
      'products': products,
      'rules': repriced ? 1 : 0,
      'sourceFileBytes': await File(location).length(),
      'tables': await coordinator.read(
        (sql) async => Sqflite.firstIntValue(
          await sql.rawQuery(
            "SELECT count(*) FROM sqlite_master WHERE type='table'",
          ),
        ),
      ),
    };
    if (!focused || products == 2) {
      result['control'] = await snapshot(CheckoutTiming.none);
    }

    // Independent stages against the same source schema and catalog. They
    // expose SQLCipher and fingerprint costs without changing production code.
    final probe = '${directory.path}/probe.db';
    final probeKey = await BackupService.portableDatabaseKey(
      code,
      'comparison',
      envelope: envelope,
    );
    if (!focused || products == 2) {
      result['stages'] = await coordinator.exclusive((sql) async {
        Future<int> measure(Future<void> Function() operation) async {
          final clock = Stopwatch()..start();
          await operation();
          return clock.elapsedMicroseconds;
        }

        final integrity = await measure(() async {
          await EncryptedDatabase.requireCipher(sql);
          await DatabaseValidation.integrity(sql);
        });
        final export = await measure(
          () => EncryptedDatabase.export(sql, probe, probeKey),
        );
        late Map<String, Object?> expected;
        final fingerprint = await measure(() async {
          expected = await DatabaseValidation.fingerprint(
            sql,
            batchMetadata: true,
          );
        });
        if (focused) {
          expect(
            expected,
            await DatabaseValidation.fingerprint(sql),
            reason: 'The fast path preserves the complete digest',
          );
        }
        final copy = await EncryptedDatabase.openFile(
          probe,
          probeKey,
          readOnly: true,
        );
        try {
          await EncryptedDatabase.envelopeIntegrity(copy);
          expect(
            jsonEncode(
              await DatabaseValidation.fingerprint(copy, batchMetadata: true),
            ),
            jsonEncode(expected),
          );
        } finally {
          await copy.close();
        }
        return {
          'integrityUs': integrity,
          'exportUs': export,
          'fingerprintUs': fingerprint,
        };
      });
    }
    if (products > 2) {
      result['during'] = await snapshot(CheckoutTiming.during);
      result['after'] = await snapshot(CheckoutTiming.after);
    }
    return result;
  } finally {
    await coordinator.close();
  }
}
