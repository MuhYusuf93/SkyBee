import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';

import 'm5172_fixture.dart';

/// All drafts are computed through the same service as the app. The workload
/// has multiple compensation revisions and a mix of final/draft/payment states.
Future<Map<String, Object?>> payrollBenchmark(
  AppServices app,
  int workers,
  int months, {
  int? finalizationsPerPeriod,
  void Function(String phase, int milliseconds)? progress,
}) async {
  const ids = IdGenerator();
  final payroll = app.payroll;
  final total = Stopwatch()..start();
  await app.management.configure('Synthetic payroll scale', '0001', '0001');
  await app.management.unlock('0001');
  await app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.custom,
    ),
  );
  final components = <PayrollComponentInput>[];
  for (final (name, basis, rate) in [
    ('Synthetic meal', PayrollBasis.fixed, 120000),
    ('Synthetic transport', PayrollBasis.basePercent, 400),
    ('Synthetic allowance', PayrollBasis.fixed, 80000),
  ]) {
    final id = await payroll.saveComponent(
      PayrollComponent(
        name,
        PayrollLineKind.income,
        basis,
        rate,
        recurring: true,
      ),
      'Synthetic scale template',
    );
    components.add((
      id: id,
      amount: null,
      reason: 'Synthetic administrative schedule',
    ));
  }
  final employees = <Employee>[];
  for (var i = 0; i < workers; i++) {
    final staff = await app.employees.create(
      ids.next(),
      EmployeeInput(
        name: 'Synthetic scale staff ${i + 1}',
        job: i.isEven ? 'Stock' : 'Service',
        startsOn: '2026-01-01',
      ),
    );
    employees.add(staff);
    await payroll.saveRate(
      staff.id,
      staff.period,
      CalendarDate('2026-01-01'),
      PayrollRate(
        PayrollRateBasis.monthly,
        2900000 + i * 1000,
        PayrollProration.calendar,
      ),
      'Synthetic initial rate',
      expectedRevision: 0,
    );
    if (i.isEven) {
      await payroll.saveRate(
        staff.id,
        staff.period,
        CalendarDate('2026-07-16'),
        PayrollRate(
          PayrollRateBasis.monthly,
          3100000 + i * 1000,
          PayrollProration.calendar,
        ),
        'Synthetic mid-cycle rate',
        expectedRevision: 1,
      );
    }
  }
  final setupMs = total.elapsedMilliseconds;
  progress?.call('setup', setupMs);
  final collect = <int>[];
  final oneEmployee = <int>[];
  final paging = <int>[];
  final draftStageUs = <String, int>{};
  var rss = ProcessInfo.currentRss;
  var finalized = 0;
  String? lastSlip;
  for (var month = 1; month <= months; month++) {
    final first = CalendarDate(
      DateTime.utc(2026, month).toIso8601String().substring(0, 10),
    );
    final end = CalendarDate(
      DateTime.utc(2026, month + 1, 0).toIso8601String().substring(0, 10),
    );
    final period = await payroll.createPeriod(
      ids.next().value,
      PayrollPeriod(
        first: first,
        last: end,
        frequency: PayrollFrequency.monthly,
        source: PayrollSource.manual,
      ),
    );
    final input = PayrollInput(components: components);
    final prepared = {
      for (final staff in employees)
        staff.id: (
          id: ids.next().value,
          employmentPeriod: staff.period,
          input: input,
        ),
    };
    final stage = Stopwatch()..start();
    final outcome = await payroll.createDrafts(
      period,
      prepared,
      onTiming: (phase, us) =>
          draftStageUs.update(phase, (sum) => sum + us, ifAbsent: () => us),
    );
    requirePayrollFixture(
      outcome.values.every((error) => error == null),
      'batch drafts',
    );
    collect.add(stage.elapsedMicroseconds);
    stage.reset();
    final single = prepared.entries.first;
    final recomputed = await payroll.saveDraft(
      single.value.id,
      period,
      single.key,
      single.value.employmentPeriod,
      input,
      operation: ids.next().value,
      expectedRevision: 1,
    );
    oneEmployee.add(stage.elapsedMicroseconds);
    stage.reset();
    String? cursor = '';
    var seen = 0;
    while (cursor != null) {
      final page = await payroll.slips(period, after: cursor);
      seen += page.rows.length;
      cursor = page.next;
    }
    requirePayrollFixture(seen == workers, 'all pages');
    paging.add(stage.elapsedMicroseconds);
    await app.management.reauthenticate('0001', 'payroll');
    final proof = app.management.claimFresh('payroll');
    try {
      for (final (index, item) in prepared.values.indexed) {
        if (finalizationsPerPeriod == null
            ? index % 4 == 3
            : index >= finalizationsPerPeriod) {
          continue;
        }
        final slip = await payroll.finalize(
          item.id,
          index == 0 ? recomputed.revision : 1,
          ids.next().value,
          proof,
        );
        finalized++;
        if (index == 0) {
          await payroll.pay(
            slip.id,
            slip.revision,
            ids.next().value,
            end,
            750000,
            method: PayrollMethod.transfer,
          );
          await payroll.adjust(
            slip.id,
            slip.revision,
            ids.next().value,
            kind: PayrollLineKind.income,
            amount: 10000,
            label: 'Synthetic correction',
            reason: 'Synthetic prior balance correction',
            proof: proof,
          );
          lastSlip = slip.id;
        }
      }
    } finally {
      app.management.releaseClaim(proof);
    }
    final current = ProcessInfo.currentRss;
    if (current > rss) rss = current;
    progress?.call('period-$month', total.elapsedMilliseconds);
  }
  final export = await payroll.detail(lastSlip!);
  final pdfTimes = <int>[];
  for (var i = 0; i < 4; i++) {
    final watch = Stopwatch()..start();
    final pdf = await payrollPdf(
      export,
      language: i.isEven ? 'id' : 'en',
      issuedOn: '2027-01-05',
    );
    requirePayrollFixture(pdf.length > 900, 'scale PDF');
    pdfTimes.add(watch.elapsedMicroseconds);
  }
  Map<String, Object?> measure(List<int> raw) {
    final samples = raw.skip(1).toList()..sort();
    return {
      'firstUs': raw.first,
      'warmUs': raw.skip(1).toList(),
      'p50Us': samples.isEmpty ? null : samples[(samples.length - 1) ~/ 2],
      'p95Us': samples.isEmpty
          ? null
          : samples[(samples.length * 95 + 99) ~/ 100 - 1],
    };
  }

  final result = {
    'employees': workers,
    'months': months,
    'slips': months * workers,
    'finalized': finalized,
    'setupMs': setupMs,
    'totalMs': total.elapsedMilliseconds,
    'rssAtMeasuredCheckpoints': rss,
    'batch': measure(collect),
    'individual': measure(oneEmployee),
    'pageAll': measure(paging),
    'renderPdf': measure(pdfTimes),
  };
  debugPrint('M5172_BENCHMARK ${jsonEncode(result)}');
  debugPrint('M5172_DRAFT_STAGES ${jsonEncode(draftStageUs)}');
  return result;
}
