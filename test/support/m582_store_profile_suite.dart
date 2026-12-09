import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

/// Shared host and SQLCipher assertions use only disposable namespaced files.
void m582StoreProfileSuite(
  DatabaseFactory factory,
  Future<String> Function() newPath,
) {
  test('M582 templates expose the specified identity and required fields', () {
    const presets = StoreProfileTemplate.values;
    final profiles = presets.map(StoreProfileValues.defaults).toList();
    expect(profiles.map((p) => p.features.length), [1, 8, 9, 10]);
    expect(profiles.map((p) => p.groups), [false, true, true, true]);
    expect(profiles.map((p) => p.variants), [false, true, true, true]);
    expect(profiles.map((p) => p.multipleSizes), [false, true, true, true]);
    expect(profiles.map((p) => p.wholesale), [false, true, true, true]);
    expect(profiles.map((p) => p.packaging), [false, true, true, true]);
    expect(profiles.map((p) => p.barcode), [false, true, true, true]);
    expect(profiles.map((p) => p.expiry), [false, false, true, true]);
    expect(profiles.map((p) => p.warranty), [false, false, false, true]);
    expect(profiles.map((p) => p.ui.flags), [3, 7, 63, 63]);
    expect(profiles.first.identity, MemberIdentityMode.uniqueName);
    expect(
      profiles.skip(1).map((p) => p.identity),
      everyElement(MemberIdentityMode.requiredPhone),
    );
  });

  test(
    'M582 product creation enforces applied requirements atomically',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        await app.management.configure(
          'Synthetic requirements',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final advanced = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.advanced,
        );
        await app.settings.applyStoreProfile(advanced);
        final input = ProductInput(
          name: 'Fixture item',
          sellingPrice: Rupiah(7000),
        );
        Matcher reason(String key) =>
            isA<AppError>().having((e) => e.message, 'reason', key);
        await expectLater(
          app.inventory.create(input),
          throwsA(reason('m53InitialQuantityRequired')),
        );
        await expectLater(
          app.inventory.create(input, initialQuantity: 0),
          throwsA(reason('purchasePriceIsRequiredForInitialStock')),
        );
        expect(await db.read((sql) => sql.query('products')), isEmpty);
        final id = await app.inventory.create(
          input,
          initialQuantity: 0,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        final item = await app.inventory.detail(id);
        expect(item.quantity, 0);
        expect(
          await db.read((sql) => sql.query('stock_receipt_items')),
          isEmpty,
        );
        await app.inventory.edit(
          id,
          ProductInput(name: 'Renamed fixture', sellingPrice: Rupiah(7000)),
          item.revision,
        );
        expect((await app.inventory.detail(id)).name, 'Renamed fixture');
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );

  test(
    'M582 preset revision, member identity and backup facts stay consistent',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        await app.management.configure(
          'Synthetic profile store',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        expect(app.management.isUnlocked, isTrue);
        final stock = await app.settings.featurePolicy();
        final migrated = await app.settings.storeProfile();
        expect(migrated.origin, isNull);
        expect(migrated.status, StoreProfileStatus.migrated);
        await expectLater(
          app.settings.previewStoreProfile(reset: true),
          throwsA(isA<AppError>()),
        );

        final simple = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        );
        expect((await app.settings.storeProfile()).revision, migrated.revision);
        await app.settings.applyStoreProfile(simple);
        final simpleSku = await app.inventory.create(
          ProductInput(
            name: 'Synthetic Simple product',
            sellingPrice: Rupiah(6000),
          ),
          stockTracking: false,
        );
        final disabled = isA<AppError>().having(
          (e) => e.message,
          'reason',
          'storeProfileFeatureDisabled',
        );
        await expectLater(app.inventory.createStocktake(), throwsA(disabled));
        await expectLater(
          app.promotions.save(
            product: simpleSku,
            name: 'Public promotion',
            minimum: 2,
            basisPoints: 100,
            active: true,
          ),
          throwsA(disabled),
        );
        await expectLater(
          app.settings.applyStoreProfile(simple),
          throwsA(isA<AppError>()),
        );
        final retained = await app.settings.featurePolicy();
        expect(retained.stockMode, stock.stockMode);
        expect(retained.enforced, stock.enforced);
        expect(retained.taskPattern, stock.taskPattern);

        final one = await app.members.create(
          const MemberInput(name: 'Public Customer', phone: ''),
        );
        expect(one.phone, isNull);
        expect(one.needsReview, isFalse);
        await expectLater(
          app.members.create(
            const MemberInput(name: 'public  customer', phone: '081234567890'),
          ),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'reason',
              'storeProfileMemberNameUsed',
            ),
          ),
        );
        final growing = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.growing,
        );
        expect(growing.impact.memberIdentityConflicts, 1);
        await app.settings.applyStoreProfile(growing);
        final legacy = await app.members.ownerDetail(one.id);
        expect(legacy.needsReview, isTrue);
        expect(legacy.restrictedCredit, isFalse);
        expect(
          (await app.members.update(
            one.id,
            legacy.revision,
            const MemberInput(
              name: 'Public Customer',
              phone: '',
              address: 'Synthetic address',
            ),
          )).id,
          one.id,
        );
        final two = await app.members.create(
          const MemberInput(name: 'Public Customer', phone: '081234567890'),
        );
        expect(two.id, isNot(one.id));

        final current = await app.settings.storeProfile();
        final customized = await app.settings.previewStoreProfile(
          changes: current.values.copyWith(groups: false),
        );
        await app.settings.applyStoreProfile(customized);
        expect(
          (await app.settings.storeProfile()).status,
          StoreProfileStatus.customized,
        );
        final reset = await app.settings.previewStoreProfile(reset: true);
        await app.settings.applyStoreProfile(reset);
        expect((await app.settings.storeProfile()).values.groups, isTrue);

        final sku = await app.inventory.create(
          ProductInput(name: 'Fixture SKU', sellingPrice: Rupiah(4500)),
          stockTracking: false,
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, sku);
        final receipt = await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            mode: PaymentMode.debt,
            customer: CustomerChoice(id: one.id),
          ),
        );
        expect(receipt.customerName, one.name);
        expect(receipt.customerPhone, isNull);
        await db.transaction((sql) async {
          if ((await sql.query('m5_store')).isEmpty) {
            await sql.insert('m5_store', {
              'id': 1,
              'store_id': const IdGenerator().next().value,
            });
          }
        });
        await db.read((sql) async {
          final rows = await sql.query(
            'customers',
            orderBy: 'identity_optional_phone DESC',
          );
          expect(rows.first['phone_e164'], isNull);
          expect(rows.first['identity_optional_phone'], 1);
          expect(rows.last['phone_e164'], '+6281234567890');
          await BackupValidation.validateWeb(sql);
        });
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );
  test(
    'M582 explicit local owner onboarding creates no credentials or fresh proof',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        final draft = await app.onboarding.load(forWizard: true);
        expect(draft.adaptiveSetup, isTrue);
        final staged = await app.onboarding.save(
          draft.draft.copyWith(
            name: 'Synthetic local store',
            profileTemplate: StoreProfileTemplate.simple,
            stockMode: StockMode.off,
          ),
          step: 2,
          revision: draft.revision,
        );
        expect((await app.onboarding.load(forWizard: true)).step, 2);
        await app.onboarding.finishWithoutPin(staged.revision);
        expect(await app.onboarding.needed, isFalse);
        expect(await app.management.localOwnerMode, isTrue);
        expect(await app.management.isConfigured, isFalse);
        expect(app.management.isUnlocked, isFalse);
        await expectLater(
          app.management.configure('Other', '0001', '0001'),
          throwsA(isA<AppError>()),
        );
        await app.management.enterLocalOwner();
        expect(app.management.role, ManagementRole.owner);
        await app.management.authorizeCurrent();
        expect(
          () => app.management.requireFresh('storeReset'),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          app.management.reauthenticate('0001', 'security'),
          throwsA(isA<AppError>()),
        );
        expect(await app.management.localOwnerMode, isTrue);
        await app.management.enterLocalOwner();
        final preparation = await app.management.prepareLocalOwnerPin(
          '0001',
          '0001',
        );
        expect(await app.management.isConfigured, isFalse);
        app.management.discardLocalOwnerPin(preparation.proof);
        await expectLater(
          app.management.finishLocalOwnerPin(preparation.proof),
          throwsA(isA<AppError>()),
        );
        final retry = await app.management.prepareLocalOwnerPin('0001', '0001');
        await app.management.finishLocalOwnerPin(retry.proof);
        expect(await app.management.localOwnerMode, isFalse);
        expect(await app.management.isConfigured, isTrue);
        expect(app.management.isUnlocked, isFalse);
        await app.management.unlock('0001');
        await app.management.authorizeCurrent();
        expect(
          (await app.settings.storeProfile()).origin,
          StoreProfileTemplate.simple,
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );
}
