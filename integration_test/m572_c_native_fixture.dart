import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/management/application/owner_pin_recovery_sheet.dart';
import 'package:kasir_app/features/management/presentation/owner_pin_recovery.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Exercises Package C through the same scoped SQLCipher services and native
/// recovery UI, without opening an installed store's database or credentials.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated onboarding fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.7.2-C fixture'))));
  await WidgetsBinding.instance.endOfFrame;
  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-c-$nonce');
  final status = File('${databases.parent.path}/cache/m572-c-$nonce.json');
  final keyNamespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: keyNamespace);
  final opened = <DatabaseCoordinator>[];
  final checks = <String>[];
  const sampleName = 'Toko Sintetis M5.7.2';
  const testCode = '0123456789ABCDEF0123456789ABCDEF';
  const pin = '7777';
  var stage = 'initialize';
  Map<String, Object?> result;

  AppServices workspace(String name) {
    final directory = Directory('${root.path}/$name')
      ..createSync(recursive: true);
    final path = '${directory.path}/workspace.db';
    final cipher = EncryptedDatabase(path, keyName: name, platform: platform);
    final db = DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      encryption: cipher,
    );
    opened.add(db);
    return AppServices(db, backupPlatform: platform);
  }

  Future<void> close(AppServices app) async {
    await app.database.close();
    opened.remove(app.database);
  }

  try {
    stage = 'review-resume-address-and-optional-pin';
    var local = workspace('local');
    var initial = await local.onboarding.load(forWizard: true);
    var draft = await local.onboarding.save(
      initial.draft
          .copyWith(name: sampleName)
          .withAddress(
            const StoreAddress(detail: 'Jalan Sintetis', postalCode: '10'),
          ),
      step: 1,
      revision: initial.revision,
    );
    await close(local);
    local = workspace('local');
    final resumed = await local.onboarding.load(forWizard: true);
    _require(resumed.draft.storeAddress.postalCode == '10');
    final chosen = resumed.draft
        .withAddress(resumed.draft.storeAddress.copyWith(postalCode: ''))
        .copyWith(
          profileTemplate: StoreProfileTemplate.simple,
          deferOwnerPin: true,
        );
    draft = await local.onboarding.save(
      chosen,
      step: 4,
      revision: resumed.revision,
    );
    _require(draft.draft.address == 'Jalan Sintetis' && !draft.pinsReady);
    await close(local);
    local = workspace('local');
    draft = await local.onboarding.load(forWizard: true);
    _require(draft.step == 4 && draft.draft.deferOwnerPin);
    await local.onboarding.finishWithoutPin(draft.revision);
    _require(
      await local.management.localOwnerMode && !await local.onboarding.needed,
    );
    _require((await local.settings.cashierInfo())['name'] == sampleName);
    checks.add(stage);

    stage = 'multi-role-and-acknowledgment';
    final source = workspace('source');
    initial = await source.onboarding.load(forWizard: true);
    draft = await source.onboarding.save(
      initial.draft.copyWith(
        name: sampleName,
        taskPattern: 3,
        profileTemplate: StoreProfileTemplate.advanced,
      ),
      step: 2,
      revision: initial.revision,
    );
    try {
      await source.onboarding.finishWithoutPin(draft.revision);
      throw StateError('multi_role_requires_pin');
    } on AppError catch (failure) {
      _require(failure.message == 'm53SetupPinsRequired');
    }
    final proof = await source.management.prepareOnboardingPins(
      revision: draft.revision,
      ownerPin: pin,
      confirmation: pin,
      warehousePin: '0002',
      warehouseConfirmation: '0002',
    );
    _require(!await source.management.isConfigured);
    await source.management.acknowledgeOnboardingRecovery(proof.proof);
    draft = await source.onboarding.load(forWizard: true);
    _require(draft.pinsReady && draft.step == 4);
    draft = await source.onboarding.save(
      draft.draft,
      step: 7,
      revision: draft.revision,
    );
    await source.onboarding.finish(draft.revision);
    _require((await source.settings.featurePolicy()).taskPattern == 3);
    checks.add(stage);

    stage = 'existing-store-archive-first-and-sqlcipher';
    await source.management.unlock(pin);
    final backupCode = 'ab' * 32;
    final backup = await source.backups.create(code: backupCode);
    final target = workspace('restored');
    initial = await target.onboarding.load(forWizard: true);
    _require(
      await target.backups.identifyBeforeSetup(backup.file) ==
          BackupEnvelope.safeV2,
    );
    final preview = await target.backups.inspectBeforeSetup(
      backup.file,
      backupCode,
    );
    try {
      _require(
        preview.summary['name'] == sampleName && initial.draft.name.isEmpty,
      );
      await target.backups.restoreBeforeSetup(preview, confirmed: true);
    } finally {
      await preview.dispose();
    }
    _require(!await target.onboarding.needed && !target.management.isUnlocked);
    await target.management.unlock(pin);
    await target.database.read((db) async {
      await EncryptedDatabase.requireCipher(db);
      await DatabaseValidation.integrity(db);
      _require(await db.getVersion() == Schema.version);
    });
    checks.add(stage);

    stage = 'owner-pdf-and-email-data';
    final sheet = OwnerPinRecoverySheet(
      AppLocalizationsId(),
      sampleName,
      '14 Desember 2026 10.30',
      testCode,
    );
    _require(
      !sheet.emailBody.contains(testCode) &&
          sheet.printLines.contains(testCode),
    );
    final pdf = await sheet.pdf();
    final length = pdf.length;
    _require(
      length < 512 * 1024 && latin1.decode(pdf.sublist(0, 8)) == '%PDF-1.4',
    );
    pdf.fillRange(0, pdf.length, 0);
    checks.add(stage);
    result = {
      'result': 'PASS',
      'stage': stage,
      'checks': checks,
      'schema': Schema.version,
      'pdfBytes': length,
    };
  } on Object catch (failure) {
    result = {
      'result': 'FAIL',
      'stage': stage,
      'kind': failure.runtimeType.toString(),
      if (failure is AppError) 'error': failure.message,
    };
  }
  try {
    for (final database in opened) {
      await database.close();
    }
    final secrets = Directory('${databases.parent.path}/no_backup');
    if (await secrets.exists()) {
      await for (final entity in secrets.list(followLinks: false)) {
        final filename = entity.uri.pathSegments.last;
        if (entity is File && filename.startsWith('secret-$keyNamespace-')) {
          await const KasirPlatform().removeSecret(filename.substring(7));
        }
      }
    }
    if (await root.exists()) await root.delete(recursive: true);
  } on Object catch (failure) {
    result = {
      'result': 'FAIL',
      'stage': 'scoped-cleanup',
      'kind': failure.runtimeType.toString(),
    };
  }
  if (result['result'] == 'PASS') {
    runApp(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: OwnerPinRecovery(
                code: testCode,
                store: sampleName,
                created: DateTime(2026, 12, 14, 10, 30),
                acknowledgment: (_) => const SizedBox(),
              ),
            ),
          ),
        ),
      ),
    );
    await WidgetsBinding.instance.endOfFrame;
  }
  await status.writeAsString(jsonEncode(result), flush: true);
}

void _require(bool condition) {
  if (!condition) throw StateError('fixture_assertion');
}
