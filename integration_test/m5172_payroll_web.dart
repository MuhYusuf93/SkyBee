import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import 'support/m5172_fixture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5172_WEB_FIXTURE')) {
    throw StateError('An isolated browser workspace is required');
  }
  if (const bool.fromEnvironment('SKYBEE_M5172_PDF_LAYOUT')) {
    await _layout();
    return;
  }
  const scope = 'm5172-synthetic-payroll';
  const refinement = bool.fromEnvironment('KASIR_M5172_REFINEMENT');
  const phrase = 'Synthetic sample for the payroll archive fixture';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: scope),
  );
  final clock = StoreClock(
    now: () => DateTime.utc(2026, 12, 30, 11),
    elapsedMilliseconds: () => 0,
  );
  AppServices open(String path) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: path),
    clock: clock,
  );
  final recipient = open(WorkspaceBackup.activeDatabase(scope));
  final donor = open('m5172-payroll-donor.db');
  var stage = 'provision';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      stage = 'read promoted payroll after workspace reload';
      final ids =
          jsonDecode(web.window.sessionStorage.getItem('m5172-fixture-ids')!)
              as List;
      await recipient.management.unlock('0001');
      await assertPayrollFixture(
        recipient,
        ids[0] as String,
        ids[1] as String,
        ids[2] as String,
        ids[3] as String,
        correction: refinement,
      );
      final slip = await recipient.payroll.detail(ids[0] as String);
      final pdf = await payrollPdf(
        slip,
        language: 'id',
        issuedOn: '2026-12-30',
        includeAttendance: true,
      );
      final xlsx = payrollWorkbook([slip], language: 'id');
      requirePayrollFixture(
        pdf.length > 1000 && xlsx.length > 1000,
        'payslip bytes',
      );
      web.document.documentElement!.setAttribute(
        'data-m5172-pdf',
        base64Encode(pdf),
      );
      if (refinement) {
        final historic = await recipient.payroll.detail(slip.id, revision: 2);
        final historicPdf = await payrollPdf(
          historic,
          language: 'en',
          issuedOn: '2026-12-30',
        );
        web.document.documentElement!.setAttribute(
          'data-m5172-historical-pdf',
          base64Encode(historicPdf),
        );
      }
      web.document.documentElement!.setAttribute(
        'data-m5172-xlsx',
        base64Encode(xlsx),
      );
      web.document.documentElement!.setAttribute(
        'data-m5172-result',
        jsonEncode({
          'pass': true,
          'authenticatedArchivePromoted': true,
          'authenticInvalidRejected': true,
          'recipientIntact': true,
          'pdfSize': pdf.length,
          'xlsxSize': xlsx.length,
        }),
      );
      runApp(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: const Scaffold(
            body: Center(child: StoreModeComparisonButton()),
          ),
        ),
      );
      return;
    }
    const draft = OnboardingDraft(
      name: 'Synthetic browser payroll',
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
    await recipient.management.configure(
      'Synthetic browser recipient',
      '0001',
      '0001',
    );
    await recipient.management.unlock('0001');
    stage = 'create test payroll and backup';
    final data = await seedPayrollFixture(donor);
    if (refinement) await correctFixtureAdvance(donor, data.slip);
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
    final badPayment = refinement
        ? null
        : await withInvalidPayrollAmount(
            donor,
            payment: true,
            archive: () => source.create(phrase),
          );
    final badAdvance = refinement
        ? null
        : await withInvalidPayrollAmount(
            donor,
            payment: false,
            archive: () => source.create(phrase),
          );
    if (refinement) {
      await omitFixtureComponent(donor, data.draft);
    } else {
      await corruptPayrollFixture(donor, data.slip);
    }
    final bad = await source.create(phrase);
    stage = 'reject an inconsistent authenticated archive';
    final generation = recipient.database.generation;
    for (final entry in [bad, ?badPayment, ?badAdvance]) {
      await recipient.management.reauthenticate('0001', 'restore');
      try {
        await target.restore(entry.bytes, phrase, confirm: (_) async => true);
        throw StateError('Business validator accepted an invalid archive');
      } on FormatException catch (error) {
        requirePayrollFixture(
          error.message == 'backupPayrollInvalid',
          'staging business error',
        );
      }
      requirePayrollFixture(
        recipient.database.generation == generation &&
            !WorkspaceBackup.hasSelection(scope),
        'preserved browser workspace',
      );
    }
    stage = 'restore verified payroll';
    web.window.sessionStorage.setItem(
      'm5172-fixture-ids',
      jsonEncode([data.slip, data.draft, data.unpaid, data.reversed]),
    );
    await recipient.management.reauthenticate('0001', 'restore');
    await target.restore(good.bytes, phrase, confirm: (_) async => true);
  } catch (error, stack) {
    web.document.documentElement!.setAttribute(
      'data-m5172-result',
      jsonEncode({
        'pass': false,
        'stage': stage,
        'error': error is FormatException ? error.message : error.toString(),
        'trace': stack.toString().split('\n').take(8).join('\n'),
      }),
    );
  }
}

Future<void> _layout() async {
  final lines = [
    for (var i = 1; i <= 80; i++)
      PayrollLine(
        label: 'Synthetic component $i · Équipe de vente',
        kind: PayrollLineKind.income,
        rate: 10000,
        numerator: 3,
        denominator: 2,
        source: 'Synthetic work item $i',
      ),
  ];
  final totals = PayrollTotals(lines);
  final slip = PayrollSlip.fromRow({
    'id': '00000000-0000-4000-8000-000000005172',
    'employee_id': 'fixture',
    'period_id': 'fixture',
    'employment_period': 1,
    'revision': 1,
    'state': 'draft',
    'recorded_at': 0,
    'reason': '',
    'input': jsonEncode(const PayrollInput().toJson()),
    'snapshot': jsonEncode({
      'store': 'Synthetic Payroll Layout',
      'first': '2026-12-01',
      'last': '2026-12-31',
      'name':
          '=1+1 · Synthetic María de la Concepción Widjaja with a long name spanning the Slip heading width',
      'code': 'SYNTHETIC-01',
      'job': 'Penyelia toko · Équipe de vente',
      'currency': 'IDR',
      'currencyScale': 0,
      'units': const PayrollUnits().toJson(),
      'review': [],
      'lines': lines.map((line) => line.toJson()).toList(),
      'net': totals.net,
    }),
  });
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 128, 128),
    ui.Paint()..color = const ui.Color(0xffffffff),
  );
  canvas.drawCircle(
    const ui.Offset(64, 64),
    36,
    ui.Paint()..color = const ui.Color(0xff285993),
  );
  final picture = recorder.endRecording();
  final logo = await picture.toImage(128, 128);
  try {
    final pdf = await payrollPdf(
      slip,
      language: 'en',
      issuedOn: '2026-12-30',
      logo: logo,
    );
    final xlsx = payrollWorkbook([slip], language: 'en');
    web.document.documentElement!.setAttribute(
      'data-m5172-pdf',
      base64Encode(pdf),
    );
    web.document.documentElement!.setAttribute(
      'data-m5172-xlsx',
      base64Encode(xlsx),
    );
    web.document.documentElement!.setAttribute(
      'data-m5172-result',
      jsonEncode({
        'pass': true,
        'draft': true,
        'logo': true,
        'lines': lines.length,
        'net': totals.net,
      }),
    );
  } finally {
    logo.dispose();
    picture.dispose();
  }
}
