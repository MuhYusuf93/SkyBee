import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_app/features/payroll/presentation/payroll_screen.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import 'support/m5172_fixture.dart';
import 'support/m5173_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5173_WEB_FIXTURE')) {
    throw StateError('Isolated browser workspace required');
  }
  const scope = 'm5173-synthetic-finance';
  const phrase = 'Synthetic safe payroll finance workspace recovery phrase';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: scope),
  );
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 30, 11),
    elapsedMilliseconds: () => 0,
  );
  AppServices open(String name) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: name),
    clock: clock,
  );
  final donor = open('separate-donor.db');
  final recipient = open(WorkspaceBackup.activeDatabase(scope));
  String stage = 'prepare';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      stage = 'reopen';
      await recipient.management.unlock('0001');
      final ids =
          jsonDecode(web.window.sessionStorage.getItem('m5173-finance-ids')!)
              as List;
      final data = (
        slip: ids[0] as String,
        correction: ids[1] as String,
        advance: ids[2] as String,
      );
      await assertPayrollJournal(recipient, data);
      await assertHistoricalExpenseChain(recipient);
      final slip = await recipient.payroll.detail(data.slip);
      final pdf = await payrollPdf(
        slip,
        language: 'id',
        issuedOn: '2026-12-30',
      );
      final xlsx = payrollWorkbook([slip], language: 'id');
      web.document.documentElement!.setAttribute(
        'data-m5172-pdf',
        base64Encode(pdf),
      );
      web.document.documentElement!.setAttribute(
        'data-m5172-xlsx',
        base64Encode(xlsx),
      );
      web.document.documentElement!.setAttribute(
        'data-m5173-result',
        jsonEncode({
          'pass': true,
          'wrongLegRejected': true,
          'relinkChronologyRejected': true,
          'relinkReopened': true,
          'safeRestore': true,
          'reopened': true,
          'pdfSize': pdf.length,
          'xlsxSize': xlsx.length,
        }),
      );
      SemanticsBinding.instance.ensureSemantics();
      runApp(
        MultiProvider(
          providers: [
            Provider.value(value: recipient),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(recipient.management),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const EmployeeAnalyticsScreen(),
          ),
        ),
      );
      return;
    }
    const draft = OnboardingDraft(
      name: 'Synthetic browser finance',
      profileTemplate: StoreProfileTemplate.custom,
    );
    final setup = await donor.onboarding.load();
    final identity = await donor.onboarding.save(
      draft,
      step: 2,
      revision: setup.revision,
    );
    final pins = await donor.management.prepareOnboardingPins(
      revision: identity.revision,
      ownerPin: '0001',
      confirmation: '0001',
    );
    await donor.management.acknowledgeOnboardingRecovery(pins.proof);
    final acknowledged = await donor.onboarding.load();
    final confirmed = await donor.onboarding.save(
      draft,
      step: 7,
      revision: acknowledged.revision,
    );
    await donor.onboarding.finish(confirmed.revision);
    await donor.management.unlock('0001');
    await recipient.management.configure('Synthetic recipient', '0001', '0001');
    await recipient.management.unlock('0001');
    stage = 'post and archive';
    final data = await seedPayrollJournal(donor, exerciseReconciliation: true);
    final source = WorkspaceBackup(
      factory,
      donor.management,
      selectionKey: scope,
    );
    final target = WorkspaceBackup(
      factory,
      recipient.management,
      selectionKey: scope,
    );
    final good = await source.create(phrase);
    await corruptHistoricalExpenseChronology(donor);
    final badLink = await source.create(phrase);
    stage = 'reject incorrect historical link chronology';
    final linkGeneration = recipient.database.generation;
    await recipient.management.reauthenticate('0001', 'restore');
    try {
      await target.restore(badLink.bytes, phrase, confirm: (_) async => true);
      throw StateError('Invalid reconciliation link was promoted');
    } on FormatException catch (error) {
      requirePayrollFixture(
        error.message == 'backupFinanceInvalid',
        'invalid reconciliation source',
      );
    }
    requirePayrollFixture(
      recipient.database.generation == linkGeneration &&
          !WorkspaceBackup.hasSelection(scope),
      'recipient remained unchanged after invalid reconciliation',
    );
    await corruptHistoricalExpenseChronology(donor, undo: true);
    await corruptPayrollJournal(donor, data.correction);
    final bad = await source.create(phrase);
    stage = 'reject incorrect journal leg';
    final generation = recipient.database.generation;
    await recipient.management.reauthenticate('0001', 'restore');
    try {
      await target.restore(bad.bytes, phrase, confirm: (_) async => true);
      throw StateError('Balance-valid, misclassified source was promoted');
    } on FormatException catch (error) {
      requirePayrollFixture(
        error.message == 'backupFinanceInvalid',
        'invalid finance source',
      );
    }
    requirePayrollFixture(
      recipient.database.generation == generation &&
          !WorkspaceBackup.hasSelection(scope),
      'unchanged recipient',
    );
    stage = 'promote valid archive';
    web.window.sessionStorage.setItem(
      'm5173-finance-ids',
      jsonEncode([data.slip, data.correction, data.advance]),
    );
    await recipient.management.reauthenticate('0001', 'restore');
    await target.restore(good.bytes, phrase, confirm: (_) async => true);
    web.window.location.reload();
  } catch (error) {
    web.document.documentElement!.setAttribute(
      'data-m5173-result',
      jsonEncode({'pass': false, 'stage': stage, 'error': error.toString()}),
    );
  }
}
