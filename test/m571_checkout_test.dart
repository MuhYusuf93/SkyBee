import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Matcher reason(String key) =>
    isA<AppError>().having((error) => error.message, 'message', key);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late DatabaseCoordinator database;
  late AppServices app;

  Future<void> open(String path, {int? version}) async {
    database = version == null
        ? DatabaseCoordinator(factory: databaseFactoryFfi, databasePath: path)
        : DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: path,
            schemaVersion: version,
          );
    app = AppServices(database);
  }

  Future<void> configure() async {
    await app.management.configure('Synthetic checkout store', '0001', '0001');
    await app.management.unlock('0001');
  }

  test(
    'M571 V61 database snapshot retains cashier preferences and QRIS draft',
    () async {
      final directory = await Directory.systemTemp.createTemp('kasir_m571_');
      final path = '${directory.path}/v61.db';
      await open(path, version: 61);
      try {
        await configure();
        await database.transaction(
          (db) => db.insert('m5_store', {'id': 1, 'store_id': 'fixture-m571'}),
        );
        final baseline = await app.settings.storeProfile();
        final original = baseline.values.ui.copyWith(
          favorites: false,
          debts: true,
          returns: true,
        );
        await app.settings.saveStoreUiPreferences(
          original,
          expectedRevision: baseline.revision,
        );
        final draft = await app.cart.open();
        await app.cart.saveInput(
          draft.id,
          draft.revision,
          CheckoutInput(
            mode: PaymentMode.partial,
            cash: true,
            tender: Rupiah(1000),
            tenderRaw: '1000',
            nonCash: NonCashTender(NonCashMethod.qris, Rupiah(4000)),
            memberOptIn: true,
            customer: const CustomerChoice(name: 'Unprepared legacy draft'),
          ),
        );
        await database.read(BackupValidation.validateWeb);
        await database.close();
        final restored = '${directory.path}/restored.db';
        await File(path).copy(restored);
        await open(restored);
        final profile = await app.settings.storeProfile();
        expect(profile.values.ui.flags, original.flags);
        expect(profile.values.ui.checkoutFlags, 15);
        final saved = await app.cart.open();
        expect(saved.id, draft.id);
        expect(saved.input.nonCash?.method, NonCashMethod.qris);
        expect(saved.input.nonCash?.amount.amountMinor, 4000);
        expect(saved.input.memberPrepared, isFalse);
        expect(saved.input.customer.name, 'Unprepared legacy draft');
        await database.read(BackupValidation.validateWeb);
        await database.read((db) async {
          expect(await db.getVersion(), 62);
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
        await app.management.unlock('0001');
        final costWasRequired = (await app.settings.featurePolicy()).cost;
        for (final showQris in [false, true]) {
          final current = await app.settings.storeProfile();
          await app.settings.saveStoreUiPreferences(
            current.values.ui.copyWith(qris: showQris),
            expectedRevision: current.revision,
            checkoutOnly: true,
          );
          expect((await app.settings.featurePolicy()).cost, costWasRequired);
        }
      } finally {
        await database.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'M571 audit and member force visibility through profile revision and reset',
    () async {
      await open(inMemoryDatabasePath);
      try {
        await configure();
        final customPreset = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        );
        await app.settings.applyStoreProfile(customPreset);
        final defaultProfile = await app.settings.storeProfile();
        expect(defaultProfile.values.ui.checkoutFlags, 15);
        final staleReset = await app.settings.previewStoreProfile(reset: true);
        await app.settings.saveStoreUiPreferences(
          defaultProfile.values.ui.copyWith(
            qris: false,
            member: false,
            cashRecording: false,
            mandatoryMember: true,
          ),
          expectedRevision: defaultProfile.revision,
          checkoutOnly: true,
        );
        final custom = await app.settings.storeProfile();
        expect(custom.status, StoreProfileStatus.customized);
        expect(custom.values.ui.member, isTrue);
        expect(custom.values.ui.cashRecording, isFalse);
        await expectLater(
          app.settings.applyStoreProfile(staleReset),
          throwsA(reason('m53PolicyChanged')),
        );
        final cash = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.audit,
          cash.policy.revision,
        );
        final forced = await app.settings.storeProfile();
        expect(forced.values.ui.cashRecording, isTrue);
        await app.settings.saveStoreUiPreferences(
          forced.values.ui.copyWith(
            cashRecording: false,
            mandatoryMember: false,
          ),
          expectedRevision: forced.revision,
          checkoutOnly: true,
        );
        final releasedMember = await app.settings.storeProfile();
        expect(releasedMember.values.ui.member, isTrue);
        expect(releasedMember.values.ui.mandatoryMember, isFalse);
        expect(releasedMember.values.ui.cashRecording, isTrue);
        final context = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.off,
          context.policy.revision,
        );
        expect(
          (await app.settings.storeProfile()).values.ui.cashRecording,
          isTrue,
        );
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(reset: true),
        );
        expect((await app.settings.storeProfile()).values.ui.checkoutFlags, 15);
      } finally {
        await database.close();
      }
    },
  );

  test(
    'M571 commit rechecks policy and prepared identities survive failure and retry',
    () async {
      await open(inMemoryDatabasePath);
      try {
        await configure();
        final sku = await app.inventory.create(
          ProductInput(name: 'Synthetic item', sellingPrice: Rupiah(12000)),
          stockTracking: false,
          referenceCost: CostAmount.fromMoney(Rupiah(3000)),
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, sku);
        final old = await app.checkout.memberOptions();
        expect(old.$2.mandatoryMember, isFalse);
        Future<Object?> searchEpoch() => database.read((db) async {
          final rows = await db.query('deep_membership_epoch');
          return rows.single;
        });
        final epochBeforePolicy = await searchEpoch();
        final profile = await app.settings.storeProfile();
        await app.settings.saveStoreUiPreferences(
          profile.values.ui.copyWith(mandatoryMember: true, credit: false),
          expectedRevision: profile.revision,
          checkoutOnly: true,
        );
        expect(await searchEpoch(), epochBeforePolicy);
        await expectLater(
          app.checkout.submit(draft.id, draft.revision, const CheckoutInput()),
          throwsA(reason('m571SelectMember')),
        );
        await expectLater(
          app.checkout.prepareMember(
            draft.id,
            const MemberInput(name: 'New', phone: ''),
          ),
          throwsA(reason('m53MemberPhoneRequired')),
        );
        final member = await app.checkout.prepareMember(
          draft.id,
          const MemberInput(name: 'New', phone: '081230000005'),
        );
        final input = CheckoutInput(
          mode: PaymentMode.partial,
          paid: Rupiah(2000),
          memberPrepared: true,
          customer: CustomerChoice(name: member.name, phone: member.phone),
        );
        await app.cart.saveInput(draft.id, draft.revision, input);
        expect((await app.cart.open()).input.memberPrepared, isTrue);
        final fault = CheckoutService(
          database,
          app.checkout.store,
          testStage: (stage) async {
            if (stage == 'customer') throw StateError('Fixture rollback');
          },
        );
        await expectLater(
          fault.submit(draft.id, draft.revision, input),
          throwsStateError,
        );
        await database.read((db) async {
          expect(await db.query('customers'), isEmpty);
          expect(await db.query('sale_transactions'), isEmpty);
        });
        final result = await app.checkout.submit(
          draft.id,
          draft.revision,
          input,
        );
        expect(result.outstanding, 10000);
        var next = await app.cart.next(draft.id);
        expect(next.input.memberPrepared, isFalse);
        expect(next.input.customer.id, isNull);
        expect(next.input.customer.name, isEmpty);
        expect(
          (await app.checkout.submit(draft.id, draft.revision, input)).id,
          result.id,
        );
        await database.read((db) async {
          expect(await db.query('customers'), hasLength(1));
          expect(await db.query('sale_transactions'), hasLength(1));
        });
        final id = await database.read((db) async {
          final rows = await db.query('customers');
          return EntityId(rows.single['id'] as String);
        });
        next = await app.cart.add(next.id, sku);
        final full = await app.checkout.submit(
          next.id,
          next.revision,
          CheckoutInput(customer: CustomerChoice(id: id)),
        );
        expect(full.outstanding, 0);
        expect(full.customerName, member.name);
      } finally {
        await database.close();
      }
    },
  );
}
