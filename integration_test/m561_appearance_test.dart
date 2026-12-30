import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../test/support/m561_appearance_cases.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated and paused Android runner');
  }

  for (final language in ['id', 'en']) {
    testWidgets(
      'ten display combinations in $language',
      (tester) async {
        await exerciseDisplayMatrix(tester, language: language);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  test(
    'native device settings round-trip without changing checkout or store SQL',
    () async {
      final serial = DateTime.now().microsecondsSinceEpoch;
      final private = KasirPlatform(fixtureNamespace: 'test-m51-$serial');
      final other = PlatformAppearanceStore(
        KasirPlatform(fixtureNamespace: 'test-m51-${serial + 1}'),
      );
      final native = PlatformAppearanceStore(private);
      final defaultValue = await const PlatformAppearanceStore().read();
      final factory = EncryptedFixtureFactory();
      final path =
          '${await factory.getDatabasesPath()}/m5_regression_561_$serial.db';
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      final app = AppServices(db);
      var now = DateTime.utc(2026, 12, 29, 22, 59);
      final controller = AppearanceController(native, now: () => now);
      AppearanceController? reopened;

      try {
        await app.management.configure('Synthetic appearance', '8041', '8041');
        await app.management.unlock('8041');
        final product = await app.inventory.create(
          ProductInput(
            name: 'Sample rice',
            sellingPrice: Money(20000, 'IDR', 0),
            barcode: '56107062789',
          ),
          initialQuantity: 5,
          unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
        final draft = await app.cart.open();
        final basket = await app.cart.add(draft.id, product);
        final revision = await db.read(
          (sql) => sql.rawQuery('PRAGMA user_version'),
        );
        const legacy = AppearancePreferences(
          theme: AppearanceTheme.scheduled,
          font: AppearanceFont.large,
          lightStart: 360,
          darkStart: 1080,
        );
        final json = legacy.toJson()..remove('palette');
        expect(
          await private.call<bool>('appearanceWrite', {
            'namespace': private.fixtureNamespace,
            'value': jsonEncode(json),
          }),
          isTrue,
        );
        await controller.load();
        expect(controller.preferences, legacy);
        expect(controller.mode, ThemeMode.dark);
        await controller.save(
          legacy.copyWith(palette: AppearancePalette.royalIndigo),
        );
        final saved = controller.preferences;
        controller.setActive(false);

        reopened = AppearanceController(native, now: () => now);
        await reopened.load();
        expect(reopened.preferences, saved);
        expect(reopened.mode, ThemeMode.dark);
        now = now.add(const Duration(minutes: 1));
        reopened.refreshClock();
        expect(reopened.mode, ThemeMode.light);
        expect(reopened.preferences.palette, AppearancePalette.royalIndigo);
        expect(await other.read(), isNull);
        expect(await const PlatformAppearanceStore().read(), defaultValue);
        expect(
          await db.read((sql) => sql.rawQuery('PRAGMA user_version')),
          revision,
        );
        final prior = await db.read((sql) => sql.query('sale_transactions'));
        expect(prior, isEmpty);
        final result = await app.checkout.submit(
          basket.id,
          basket.revision,
          const CheckoutInput(),
        );
        expect(result.total.amountMinor, 20000);
        final sales = await db.read((sql) => sql.query('sale_transactions'));
        expect(sales, hasLength(1));
        expect(await native.read(), saved);
        debugPrint(
          'M561_APPEARANCE_RESULT {"combinationsPerLocale":10,"locales":2,"legacy":true,"reopen":true,"scheduledBoundary":true,"checkout":true}',
        );
      } finally {
        controller.dispose();
        reopened?.dispose();
        expect(
          await private.call<bool>('appearanceClearFixture', {
            'namespace': private.fixtureNamespace,
          }),
          isTrue,
        );
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
