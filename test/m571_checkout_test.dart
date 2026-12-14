import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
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
        await open(restored, version: 62);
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
        final stock = await app.settings.featurePolicy();
        final legacyPreview = await app.settings.previewStoreProfile(
          changes: profile.values.copyWith(
            ui: profile.values.ui.copyWith(qris: false),
          ),
        );
        expect(legacyPreview.status, StoreProfileStatus.migrated);
        expect(legacyPreview.templateVersion, profile.templateVersion);
        await app.settings.applyStoreProfile(legacyPreview);
        for (final showQris in [false, true, false]) {
          final current = await app.settings.storeProfile();
          await app.settings.saveStoreUiPreferences(
            current.values.ui.copyWith(qris: showQris, cashRecording: false),
            expectedRevision: current.revision,
            checkoutOnly: true,
          );
          final next = await app.settings.storeProfile();
          expect(next.status, StoreProfileStatus.migrated);
          expect(next.origin, isNull);
          expect(next.values.columns, profile.values.columns);
          expect((await app.settings.featurePolicy()).values, stock.values);
          expect(
            await app.checkout.memberIdentityMode(),
            profile.values.identity,
          );
        }
        await database.close();
        await open(restored);
        await app.management.unlock('0001');
        final reopened = await app.settings.storeProfile();
        expect(reopened.values.ui.qris, isFalse);
        expect(reopened.values.ui.cashRecording, isFalse);
        expect(reopened.values.ui.flags, original.flags);
        final toggled = reopened.values.ui.copyWith(
          detailedProductForm: true,
          requirePurchaseCost: true,
          requireInitialStock: true,
        );
        await app.settings.saveStoreUiPreferences(
          toggled,
          expectedRevision: reopened.revision,
        );
        final form = await app.settings.storeProfile();
        expect(form.values.ui.flags, toggled.flags);
        expect(form.values.ui.checkoutFlags, reopened.values.ui.checkoutFlags);
        await app.settings.saveStoreUiPreferences(
          form.values.ui.copyWith(requirePurchaseCost: false),
          expectedRevision: form.revision,
        );
        expect((await app.settings.featurePolicy()).values, stock.values);
        await expectLater(
          app.settings.previewStoreProfile(reset: true),
          throwsA(reason('storeProfileChooseTemplate')),
        );
        final drawer = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.audit,
          drawer.storePolicy.revision,
        );
        final forced = await app.settings.storeProfile();
        expect(forced.values.ui.cashRecording, isTrue);
        expect(forced.status, StoreProfileStatus.migrated);
        expect(forced.origin, isNull);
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
      var day = DateTime.utc(2026, 12, 12, 3);
      app = AppServices(database, clock: StoreClock(now: () => day));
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
        expect(custom.origin, StoreProfileTemplate.custom);
        expect(custom.values.ui.member, isTrue);
        expect(custom.values.ui.cashRecording, isFalse);
        await expectLater(
          app.settings.applyStoreProfile(staleReset),
          throwsA(reason('m53PolicyChanged')),
        );
        final notes = await app.cashDrawer.open(
          operationKey: 'm571-notes',
          expected: await app.cashDrawer.context(),
          opening: null,
          reason: 'Synthetic voluntary notes',
        );
        final cash = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.audit,
          cash.storePolicy.revision,
          applyFromNextSession: true,
        );
        final scheduled = await app.cashDrawer.context();
        expect(scheduled.policy.mode, CashDrawerMode.notes);
        expect(scheduled.storePolicy.mode, CashDrawerMode.audit);
        expect(scheduled.cashRecordingShortcutRequired, isTrue);
        expect(await app.settings.cashRecordingShortcutRequired(), isTrue);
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
        final zero = CashPieces(scheduled.currency, const {});
        await app.cashDrawer.close(
          session: notes,
          revision: scheduled.session!.balance.revision,
          operationKey: 'm571-notes-close',
          observed: zero,
          reason: 'Synthetic voluntary close',
        );
        final audit = await app.cashDrawer.open(
          operationKey: 'm571-audit',
          expected: await app.cashDrawer.context(),
          opening: zero,
          reason: 'Synthetic mandatory audit',
        );
        final context = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.notes,
          context.storePolicy.revision,
          applyFromNextSession: true,
        );
        final active = await app.cashDrawer.context();
        expect(active.policy.mode, CashDrawerMode.audit);
        expect(active.storePolicy.mode, CashDrawerMode.notes);
        expect(active.cashRecordingShortcutRequired, isTrue);
        expect(await app.settings.cashRecordingShortcutRequired(), isTrue);
        await app.settings.saveStoreUiPreferences(
          releasedMember.values.ui.copyWith(cashRecording: false),
          expectedRevision: releasedMember.revision,
          checkoutOnly: true,
        );
        expect(
          (await app.settings.storeProfile()).values.ui.cashRecording,
          isTrue,
        );
        final beforeDowngrade = await app.settings.storeProfile();
        final downgrade = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
          changes: StoreProfileValues.defaults(StoreProfileTemplate.simple)
              .copyWith(
                ui: StoreProfileValues.defaults(
                  StoreProfileTemplate.simple,
                ).ui.copyWith(cashRecording: false, qris: false),
              ),
        );
        expect(downgrade.values.ui.cashRecording, isTrue);
        expect(downgrade.before.revision, beforeDowngrade.revision);
        await app.settings.applyStoreProfile(downgrade);
        expect(
          await app.settings.profileAllows(StoreProfileFeature.cashAudit),
          isFalse,
        );
        expect((await app.cashDrawer.context()).session!.id, audit);
        expect((await app.settings.storeProfile()).values.ui.qris, isFalse);
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(reset: true),
        );
        expect((await app.settings.storeProfile()).values.ui.checkoutFlags, 14);
        day = day.add(const Duration(days: 1));
        final rolled = await app.cashDrawer.context();
        expect(rolled.policy.mode, CashDrawerMode.off);
        expect(rolled.unclosedOlder, 1);
        expect(rolled.cashRecordingShortcutRequired, isTrue);
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.close(
          session: audit,
          revision: active.session!.balance.revision,
          operationKey: 'm571-audit-close',
          observed: null,
          reason: 'Synthetic prior-day closure',
          ownerException: true,
        );
        expect(await app.settings.cashRecordingShortcutRequired(), isFalse);
        expect(
          (await app.cashDrawer.context()).cashRecordingShortcutRequired,
          isFalse,
        );
        final reset = await app.settings.storeProfile();
        expect(reset.origin, StoreProfileTemplate.simple);
        expect(reset.values.ui.cashRecording, isTrue);
        await app.settings.saveStoreUiPreferences(
          reset.values.ui.copyWith(cashRecording: false),
          expectedRevision: reset.revision,
          checkoutOnly: true,
        );
        expect(
          (await app.settings.storeProfile()).values.ui.cashRecording,
          isFalse,
        );
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.custom,
          ),
        );
        final selected = await app.settings.storeProfile();
        expect(selected.values.ui.cashRecording, isFalse);
        await app.settings.saveStoreUiPreferences(
          selected.values.ui.copyWith(cashRecording: true),
          expectedRevision: selected.revision,
          checkoutOnly: true,
        );
        final unlocked = await app.settings.storeProfile();
        final hide = await app.settings.previewStoreProfile(
          changes: unlocked.values.copyWith(
            ui: unlocked.values.ui.copyWith(cashRecording: false),
          ),
        );
        expect(hide.values.ui.cashRecording, isFalse);
        final configured = await app.cashDrawer.context();
        await app.management.reauthenticate('0001', 'security');
        await app.cashDrawer.configure(
          CashDrawerMode.audit,
          configured.storePolicy.revision,
        );
        expect((await app.settings.storeProfile()).revision, unlocked.revision);
        await expectLater(
          app.settings.applyStoreProfile(hide),
          throwsA(reason('m53PolicyChanged')),
        );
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
