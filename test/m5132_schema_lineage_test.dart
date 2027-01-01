import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_security_error.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/product_photo_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('skybee-lineage'),
  );
  tearDown(() async => root.delete(recursive: true));

  DatabaseCoordinator open(String name, {int version = Schema.version}) =>
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/$name.db',
        schemaVersion: version,
      );

  final invalid = isA<DatabaseSecurityError>().having(
    (error) => error.code,
    'code',
    'storeSchemaLineageMismatch',
  );

  for (final source in [
    0,
    92,
    Schema.pinFreeManagementVersion,
    productPhotoVersion,
  ]) {
    test(
      'V$source to V${Schema.version} uses canonical migration and reopens',
      () async {
        Map<String, Object?>? before;
        if (source != 0) {
          final previous = open('candidate', version: source);
          await previous.transaction(
            (db) => db.update('store_settings', {'name': 'Existing shop'}),
          );
          before = await previous.read(DatabaseValidation.fingerprint);
          await previous.close();
        }
        Map<String, Object?>? after;
        for (var attempt = 0; attempt < 2; attempt++) {
          final candidate = open('candidate');
          try {
            await candidate.read((db) async {
              expect(await db.getVersion(), Schema.version);
              await Schema.verifyReleaseLineage(db, await db.getVersion());
              await DatabaseValidation.integrity(db);
              expect(
                (await db.query(
                  'store_settings',
                )).single['product_photos_enabled'],
                0,
              );
              expect(await db.query('product_photos'), isEmpty);
              expect(await db.query('management_pin_free_entry'), isEmpty);
              if (source != 0) {
                expect(
                  (await db.query('store_settings')).single['name'],
                  'Existing shop',
                );
              }
              final current = await DatabaseValidation.fingerprint(db);
              if (before != null) {
                final oldTables = Map.of(before['tables'] as Map)
                  ..remove('store_settings');
                final newTables = Map.of(current['tables'] as Map)
                  ..remove('store_settings');
                if (source < productPhotoVersion) {
                  newTables.remove('product_photos');
                }
                if (source == 92) newTables.remove('management_pin_free_entry');
                expect(newTables, oldTables);
              }
              if (after != null) expect(current, after);
              after = current;
            });
          } finally {
            await candidate.close();
          }
        }
      },
    );
  }

  for (final mixed in [false, true]) {
    test(
      'rejects ${mixed ? 'mixed' : 'photo-only'} V93 before migration',
      () async {
        final path = '${root.path}/historical.db';
        final old = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: Schema.pinFreeManagementVersion,
            onCreate: (db, _) async {
              await Schema.migrate(
                db,
                0,
                mixed ? Schema.pinFreeManagementVersion : 92,
              );
              for (final sql in productPhotoMigration) {
                await db.execute(sql);
              }
            },
          ),
        );
        await old.update('store_settings', {
          'name': 'Synthetic historical shop',
          'product_photos_enabled': 1,
        });
        await old.close();
        final original = await File(path).readAsBytes();
        final readOnly = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(readOnly: true),
        );
        try {
          await expectLater(
            Schema.verifyReleaseLineage(readOnly, await readOnly.getVersion()),
            throwsA(invalid),
          );
        } finally {
          await readOnly.close();
        }
        final rejected = open('historical');
        try {
          // SQLite FFI may wrap exceptions raised by its onUpgrade callback.
          await expectLater(
            rejected.read((db) => db.getVersion()),
            throwsA(anything),
          );
        } finally {
          await rejected.close();
        }
        expect(await File(path).readAsBytes(), original);
      },
    );
  }

  test(
    'PIN choices, both verifiers and role rights survive the V93 upgrade',
    () async {
      final baseline = open('roles', version: Schema.pinFreeManagementVersion);
      final previous = AppServices(baseline);
      await previous.management.configure('Synthetic roles', '3641', '3641');
      await previous.management.reauthenticate('3641', 'security');
      await previous.management.setTaskPattern(
        3,
        warehousePin: '6052',
        confirmation: '6052',
      );
      await previous.management.reauthenticate(
        '3641',
        PinFreeRoleAccess.freshPurpose,
      );
      await previous.management.setPinFreeRoleEntry(
        ManagementRole.warehouse,
        true,
      );
      await baseline.close();
      final current = open('roles');
      final management = AppServices(current).management;
      try {
        expect(
          await management.allowsPinFreeRoleEntry(ManagementRole.owner),
          isFalse,
        );
        await management.enterPinFreeRole(ManagementRole.warehouse);
        await management.authorizeCurrent(
          capability: ManagementCapability.inventory,
        );
        await expectLater(
          management.authorizeCurrent(),
          throwsA(isA<AppError>()),
        );
        await management.reauthenticate('3641', PinFreeRoleAccess.freshPurpose);
        await management.setPinFreeRoleEntry(ManagementRole.owner, true);
        await management.enterPinFreeRole(ManagementRole.owner);
        await management.authorizeCurrent();
        await expectLater(
          management.setPinFreeRoleEntry(ManagementRole.warehouse, false),
          throwsA(
            isA<AppError>().having(
              (error) => error.message,
              'code',
              'm51FreshAuthenticationRequired',
            ),
          ),
        );
        await management.reauthenticate('3641', PinFreeRoleAccess.freshPurpose);
        await management.setPinFreeRoleEntry(ManagementRole.warehouse, false);
        expect(
          await management.allowsPinFreeRoleEntry(ManagementRole.warehouse),
          isFalse,
        );
        await management.unlock('6052', role: ManagementRole.warehouse);
        await management.reauthenticate('3641', PinFreeRoleAccess.freshPurpose);
        await management.setPinFreeRoleEntry(ManagementRole.owner, false);
        expect(
          await management.allowsPinFreeRoleEntry(ManagementRole.owner),
          isFalse,
        );
      } finally {
        await current.close();
      }
    },
  );
}
