import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/l10n/localization.dart';

/// Compare first-use and repeated dispatch in a real Flutter engine. Startup
/// here begins in this fixture, before mounting the localized MaterialApp.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated localization fixture required');
  }

  testWidgets('bilingual lookup and route render in the native engine', (
    tester,
  ) async {
    const baseline = bool.fromEnvironment('KASIR_M5163_BASELINE');
    final startup = Stopwatch()..start();
    final evidence = <String, Object?>{};
    final failures = <String>[];
    var sink = 0;
    for (final language in ['id', 'en']) {
      late AppLocalizations labels;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              labels = AppLocalizations.of(context)!;
              return Scaffold(body: Text(labels.pay));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      evidence['mounted_${language}Us'] = startup.elapsedMicroseconds;
      expect(find.text(labels.pay), findsOneWidget);
      final expected = {
        'checkoutSaving': labels.checkoutSaving,
        'scheduledBackupCheckoutWaiting': labels.scheduledBackupCheckoutWaiting,
        'm3SaleMovement': labels.m3SaleMovement,
        'm51Space_insufficientSpace': labels.m51Space_insufficientSpace,
        'businessPeriodClose': labels.businessPeriodClose,
        'businessReportFeePending': labels.businessReportFeePending,
        'financeTaxBatchTitle': labels.financeTaxBatchTitle,
        'stocktakeCauseTitle': labels.stocktakeCauseTitle,
        'stocktakeCause_damaged': labels.stocktakeCause_damaged,
        'investorRole_owner': labels.investorRole_owner,
        'taxReviewRequired': labels.taxReviewRequired,
        'receiptFundingReclassify': labels.receiptFundingReclassify,
      };
      final first = Stopwatch()..start();
      final actual = expected.map(
        (key, _) => MapEntry(key, localizedMessage(labels, key)),
      );
      evidence['first_${language}Us'] = first.elapsedMicroseconds;
      for (final entry in expected.entries) {
        if (actual[entry.key] != entry.value) {
          failures.add('$language:${entry.key}');
        }
      }
      final warm = <int>[];
      for (var run = -2; run < 20; run++) {
        final watch = Stopwatch()..start();
        for (var repeat = 0; repeat < 400; repeat++) {
          for (final key in expected.keys) {
            sink += localizedMessage(labels, key).length;
          }
        }
        if (run >= 0) warm.add(watch.elapsedMicroseconds);
      }
      evidence['warm_${language}Us'] = warm;
    }
    expect(sink, greaterThan(0));
    if (!baseline) expect(failures, isEmpty);
    debugPrint(
      'M5163_L10N_RESULT ${jsonEncode({'baseline': baseline, 'mode': kDebugMode ? 'debug' : 'profile', 'warmups': 2, 'lookupsPerSample': 4800, 'mismatches': failures, ...evidence})}',
    );
  });
}
