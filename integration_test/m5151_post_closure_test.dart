import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_recovery_schema.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('KASIR_FINANCE_CORRECTION_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^[0-9]{10,20}$').hasMatch(run)) {
    throw StateError('Isolated finance correction fixture required');
  }
  testWidgets(
    'V76 recovery across two process restarts and native archive acceptance',
    (tester) async {
      await tester.runAsync(() async {
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        final root = Directory('${parent.path}/finance-correction-$run');
        await root.create();
        final state = File('${root.path}/restart.json');
        final clock = StoreClock(
          now: () => DateTime.utc(2026, 12, 22, 4),
          elapsedMilliseconds: () => 0,
        );
        DatabaseCoordinator open(
          String name, [
          int schema = manualFinanceRecoveryVersion,
        ]) {
          final path = '${root.path}/$name.db';
          return DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: schema,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              keyName: 'finance-correction-$run-$name',
              platform: platform,
            ),
          );
        }

        AppServices app(DatabaseCoordinator database) =>
            AppServices(database, clock: clock, backupPlatform: platform);
        Future<void> interrupt(String marker, Map<String, Object?> step) async {
          await state.writeAsString(jsonEncode(step), flush: true);
          debugPrint(marker);
          await Completer<void>().future;
        }

        final workspace = open('source');
        final source = app(workspace);
        final service = source.finance;
        final generation = workspace.generation;
        Future<String> openAccount(String name, String kind) async {
          final id = correctionId();
          await service.saveAccount(
            generation: generation,
            name: name,
            kind: kind,
            opening: (operation: id, minor: 0),
            proof: await manualProof(source),
          );
          return id;
        }

        if (!await state.exists()) {
          final old = open('source', 73);
          final (archived, drawer) = await seedArchivedResidual(app(old));
          await old.close();
          final v75 = open('source', 75);
          final fingerprints =
              (await v75.read(DatabaseValidation.fingerprint))['tables'] as Map;
          await v75.close();
          final migrated =
              (await workspace.read(DatabaseValidation.fingerprint))['tables']
                  as Map;
          expect({
            for (final name in fingerprints.keys) name: migrated[name],
          }, fingerprints);
          await source.management.unlock(correctionPin);
          await enableManual(source, cashier: 3);
          final bank = await openAccount('Liquid funds', 'bank');
          final input = manualInput(
            ManualFinanceKind.income,
            bank,
            amount: 1000000,
          );
          await service.prepareManualAttempt(
            ManualFinanceAttempt.post(input),
            generation: generation,
          );
          await expectLater(
            service.detail('manual:${input.operation}', generation),
            throwsA(isA<AppError>()),
          );
          await workspace.close();
          await interrupt('M5151C_RESTART_BEFORE', {
            'step': 1,
            'operation': input.operation,
            'drawer': drawer,
            'bank': bank,
            'archived': archived,
            'migratedTables': fingerprints.length,
          });
          return;
        }

        final data =
            jsonDecode(await state.readAsString()) as Map<String, dynamic>;
        final operation = data['operation'] as String,
            drawer = data['drawer'] as String,
            bank = data['bank'] as String,
            archived = data['archived'] as String;
        await source.management.unlock(correctionPin);
        final recovered = await service.manualRecovery();
        expect(recovered?.id, operation);
        if (data['step'] == 1) {
          expect(recovered?.state, ManualFinanceAttemptState.pending);
          await service.submitManualAttempt(operation, generation: generation);
          await workspace.close();
          await interrupt('M5151C_RESTART_AFTER', {...data, 'step': 2});
          return;
        }

        final recipient = open('recipient');
        try {
          expect(recovered?.state, ManualFinanceAttemptState.committed);
          final committed = await service.submitManualAttempt(
            operation,
            generation: generation,
          );
          expect(committed.id, operation);
          expect(
            (await service.journal(
              filter: const FinanceHistoryFilter(kind: 'income'),
            )).entries.length,
            1,
          );
          await service.finishManualAttempt(operation, generation: generation);

          Future<void> post(ManualFinanceInput input) =>
              service.postManual(input, generation: generation);
          final expense = manualInput(
            ManualFinanceKind.expense,
            bank,
            amount: 250000,
          );
          await post(expense);
          final detail = await service.detail(
            'manual:${expense.operation}',
            generation,
          );
          final replacement = manualInput(
            ManualFinanceKind.expense,
            bank,
            amount: 200000,
          );
          final current = await service.summary();
          final preview = previewManualFinance(
            current,
            replacement,
            detail.lines,
          );
          expect(preview[bank]?.before.recorded, financeMicros(750000));
          expect(
            preview[bank]!.before.recorded + preview[bank]!.change,
            financeMicros(800000),
          );
          final changed = manualInput(
            ManualFinanceKind.expense,
            drawer,
            amount: 200000,
          );
          final effects = previewManualFinance(current, changed, detail.lines);
          expect(effects[bank]?.change, financeMicros(250000));
          expect(effects[drawer]?.change, financeMicros(-200000));
          final stale = ManualFinanceAttempt.post(
            replacement,
            replaces: expense.operation,
            reason: 'Correct amount',
            preview: preview.map((key, value) => MapEntry(key, value.before)),
          );
          await service.prepareManualAttempt(stale, generation: generation);
          final extra = manualInput(ManualFinanceKind.income, bank);
          await post(extra);
          await expectLater(
            service.submitManualAttempt(
              stale.id,
              generation: generation,
              proof: await manualProof(source),
            ),
            throwsA(isA<AppError>()),
          );
          expect(
            (await service.manualRecovery())?.state,
            ManualFinanceAttemptState.failed,
          );
          await service.finishManualAttempt(
            stale.id,
            generation: generation,
            discard: true,
          );

          final fresh = manualInput(
            ManualFinanceKind.expense,
            bank,
            amount: 200000,
          );
          final freshPreview = previewManualFinance(
            await service.summary(),
            fresh,
            detail.lines,
          );
          final correction = ManualFinanceAttempt.post(
            fresh,
            replaces: expense.operation,
            reason: 'Correct amount',
            preview: freshPreview.map(
              (key, value) => MapEntry(key, value.before),
            ),
          );
          Future<void> perform(ManualFinanceAttempt attempt) async {
            await service.prepareManualAttempt(attempt, generation: generation);
            final result = await service.submitManualAttempt(
              attempt.id,
              generation: generation,
              proof: attempt.needsProof ? await manualProof(source) : null,
            );
            expect(result.state, ManualFinanceAttemptState.committed);
            await service.finishManualAttempt(
              attempt.id,
              generation: generation,
            );
          }

          await perform(correction);
          await perform(
            ManualFinanceAttempt.reverse(
              correctionId(),
              extra.operation,
              'Duplicate invoice',
            ),
          );

          await service.saveManualCategory(
            generation: generation,
            kind: ManualFinanceKind.expense,
            name: 'Fuel',
            archived: false,
          );
          final fuel =
              (await service.manualCategories()).singleWhere(
                    (row) => row['name'] == 'Fuel',
                  )['id']
                  as String;
          final currency = CurrencyPolicy.forCode('IDR');
          final counted = CashPieces(currency, {50000: 4});
          await source.management.reauthenticate(correctionPin, 'security');
          await source.cashDrawer.configure(
            CashDrawerMode.audit,
            (await source.cashDrawer.context()).storePolicy.revision,
          );
          await source.cashDrawer.open(
            operationKey: correctionId(),
            expected: await source.cashDrawer.context(),
            opening: counted,
            reason: '',
          );
          final session = (await source.cashDrawer.context()).session!.id.value;
          final physical = manualInput(
            ManualFinanceKind.expense,
            drawer,
            amount: 50000,
            category: fuel,
            session: session,
            pieces: CashPieces(currency, {50000: 1}),
          );
          await post(physical);
          final drawerState = (await source.cashDrawer.context()).session!;
          await source.cashDrawer.close(
            session: drawerState.id,
            revision: drawerState.balance.revision,
            operationKey: correctionId(),
            observed: CashPieces(currency, {50000: 3}),
            reason: 'End of shift',
          );
          final beforeMetadata = await workspace.read(
            DatabaseValidation.fingerprint,
          );
          final metadata = ManualFinanceAttempt.metadata(
            correctionId(),
            physical.operation,
            revision: 0,
            category: 'seed:utilities',
            note: 'Electricity',
            reason: 'Correct physical receipt classification',
          );
          await perform(metadata);
          await service.saveManualCategory(
            generation: generation,
            kind: ManualFinanceKind.expense,
            id: fuel,
            name: 'Fuel',
            archived: true,
            revision: 1,
          );
          final afterMetadata = await workspace.read(
            DatabaseValidation.fingerprint,
          );
          for (final table in [
            'finance_manual_transactions',
            'finance_manual_lines',
            'finance_manual_postings',
            'cash_drawer_events',
            'cash_drawer_sessions',
            'cash_drawer_closures',
            'cash_drawer_balances',
          ]) {
            expect(
              (afterMetadata['tables'] as Map)[table],
              (beforeMetadata['tables'] as Map)[table],
              reason: table,
            );
          }
          final classified = await service.detail(
            'manual:${physical.operation}',
            generation,
          );
          expect(classified.manual?['category_id'], fuel);
          expect(classified.manual?['effective_category_id'], 'seed:utilities');
          expect(
            classified.metadata.single['reason'],
            'Correct physical receipt classification',
          );
          final corrected = await service.journal(
            filter: const FinanceHistoryFilter(status: 'corrected'),
          );
          expect(
            corrected.entries.map((row) => row['source_id']),
            containsAll([expense.operation, physical.operation]),
          );
          expect(
            (await service.journal(
              filter: const FinanceHistoryFilter(
                status: 'active',
                manual: false,
              ),
            )).entries,
            isEmpty,
          );
          expect(
            (await service.journal(
              filter: const FinanceHistoryFilter(status: 'reversal'),
            )).entries,
            hasLength(2),
          );
          expect(
            (await service.journal(
              filter: const FinanceHistoryFilter(category: 'seed:utilities'),
            )).entries.single['source_id'],
            physical.operation,
          );

          for (final kind in [
            ManualFinanceKind.capital,
            ManualFinanceKind.withdrawal,
          ]) {
            await perform(ManualFinanceAttempt.post(manualInput(kind, bank)));
          }
          final wallet = await openAccount('Wallet', 'wallet');
          await perform(
            ManualFinanceAttempt.post(
              manualInput(
                ManualFinanceKind.transfer,
                bank,
                destination: wallet,
              ),
            ),
          );
          final pending = ManualFinanceAttempt.post(
            manualInput(ManualFinanceKind.expense, bank),
          );
          await service.prepareManualAttempt(pending, generation: generation);
          expect(
            (await service.summary()).archivedRecordedTotal,
            financeMicros(100000),
          );
          expect(
            (await service.summary()).archivedResiduals.single['id'],
            archived,
          );
          await workspace.read(FinanceValidation.validate);

          final target = app(recipient);
          await target.management.configure(
            'SYNTHETIC RECIPIENT',
            correctionPin,
            correctionPin,
          );
          await target.management.unlock(correctionPin);
          final safe = BackupService.newRecoveryCode();
          await platform.saveSecret(BackupMode.safe.keyName, safe);
          final safeArchive = await source.backups.create();
          final safeInspection = await target.backups.inspect(
            safeArchive.file,
            safe,
          );
          await safeInspection.dispose();
          await source.backups.selectMode(
            BackupMode.simple,
            acknowledged: true,
          );
          final archive = await source.backups.create();
          final inspection = await target.backups.inspect(archive.file, '');
          expect(inspection.mode, BackupMode.simple);
          expect(inspection.manifest.schema, manualFinanceRecoveryVersion);
          await target.management.reauthenticate(correctionPin, 'restore');
          try {
            await target.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
          } finally {
            await inspection.dispose();
          }
          await target.management.unlock(correctionPin);
          final targetGeneration = recipient.generation;
          expect(await target.finance.manualRecovery(), isNull);
          await expectLater(
            target.finance.submitManualAttempt(
              pending.id,
              generation: targetGeneration,
            ),
            throwsA(isA<AppError>()),
          );
          await target.finance.submitManualAttempt(
            operation,
            generation: targetGeneration,
          );
          final currentTarget = await target.finance.summary();
          expect(currentTarget.balance, (await service.summary()).balance);
          expect(currentTarget.archivedRecordedTotal, financeMicros(100000));
          final targetDetail = await target.finance.detail(
            'manual:${physical.operation}',
            targetGeneration,
          );
          expect(targetDetail.metadata, classified.metadata);
          expect(
            await target.finance.manualPolicy(),
            await service.manualPolicy(),
          );
          expect(
            await target.finance.manualCategories(),
            await service.manualCategories(),
          );
          final sourceFacts =
              (await workspace.read(DatabaseValidation.fingerprint))['tables']
                  as Map;
          final targetBefore = await recipient.read(
            DatabaseValidation.fingerprint,
          );
          for (final table in [
            'finance_manual_transactions',
            'finance_manual_lines',
            'finance_manual_postings',
            'finance_manual_metadata',
            'cash_drawer_events',
            'cash_drawer_closures',
          ]) {
            expect(
              (targetBefore['tables'] as Map)[table],
              sourceFacts[table],
              reason: table,
            );
          }
          await recipient.read(DatabaseValidation.integrity);
          await recipient.read(FinanceValidation.validate);

          await workspace.transaction((db) async {
            final sql =
                (await db.rawQuery(
                      "SELECT sql FROM sqlite_master WHERE name='finance_manual_metadata_no_update'",
                    )).single.values.single
                    as String;
            await db.execute('DROP TRIGGER finance_manual_metadata_no_update');
            await db.rawUpdate(
              "UPDATE finance_manual_metadata SET category_id='seed:transport'",
            );
            await db.execute(sql);
          });
          final damaged = await source.backups.create();
          await expectLater(
            target.backups.inspect(damaged.file, ''),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'message',
                'backupFinanceInvalid',
              ),
            ),
          );
          expect(
            await recipient.read(DatabaseValidation.fingerprint),
            targetBefore,
          );
          debugPrint(
            'M5151C_RESULT ${jsonEncode({'schema': 76, 'migratedTables': data['migratedTables'], 'previewMinor': 800000, 'metadataOnly': true, 'actualRestarts': 2, 'committedRetryPostedOnce': true, 'simpleRestore': true, 'safeInspected': true, 'corruptRejected': true, 'targetPreserved': true, 'historyFilters': true, 'integrity': true})}',
          );
        } finally {
          await workspace.close();
          await recipient.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 22)),
  );
}
