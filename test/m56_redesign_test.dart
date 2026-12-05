import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/settings/domain/store_ui_preferences.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'support/m56_redesign_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m56RedesignSuite(databaseFactoryFfi);

  test('M56 display preferences require owner access to write', () async {
    final dir = await Directory.systemTemp.createTemp('kasir_m56_preferences_');
    final database = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${dir.path}/m5_regression_m56.db',
    );
    final app = AppServices(database);
    final writes = <String, int>{};
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      switch (call.method) {
        case 'storeUiRead':
          return writes[call.arguments['scope']];
        case 'storeUiWrite':
          writes[call.arguments['scope'] as String] =
              call.arguments['flags'] as int;
          return true;
        default:
          throw MissingPluginException();
      }
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
      await database.close();
      await databaseFactoryFfi.deleteDatabase(database.databasePath);
      await dir.delete();
    });
    await app.management.configure('PUBLIC M56 PREFERENCES', '0001', '0001');
    final before = await app.settings.featurePolicy();
    final initial = await app.settings.storeUiPreferences();
    expect(initial.flags, const StoreUiPreferences().flags);
    expect([initial.debts, initial.returns], [false, false]);
    expect(
      [initial.requirePurchaseCost, initial.requireInitialStock],
      [false, false],
    );
    final existing = StoreUiPreferences.fromFlags(15);
    expect([existing.debts, existing.returns], [true, true]);
    expect(
      [existing.requirePurchaseCost, existing.requireInitialStock],
      [false, false],
    );
    const chosen = StoreUiPreferences(
      debts: false,
      returns: false,
      detailedProductForm: true,
      requirePurchaseCost: true,
      requireInitialStock: true,
    );
    app.management.lock();
    await expectLater(
      app.settings.saveStoreUiPreferences(chosen),
      throwsA(isA<AppError>()),
    );
    expect(writes, isEmpty);
    await app.management.unlock('0001');
    await app.settings.saveStoreUiPreferences(chosen);
    expect(writes, hasLength(1));
    app.management.lock();
    final saved = await app.settings.storeUiPreferences();
    expect(saved.flags, chosen.flags);
    expect(
      [saved.requirePurchaseCost, saved.requireInitialStock],
      [true, true],
    );
    expect((await app.settings.featurePolicy()).revision, before.revision);
  });
}
