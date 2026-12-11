import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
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
    result = {
      'result': 'PASS',
      'schema': 62,
      'assertedBalance': 5000,
      'cashShortcutTransitions': true,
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
