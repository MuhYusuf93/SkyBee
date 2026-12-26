import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';

Map<String, dynamic> _catalog(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  for (final labels in [AppLocalizationsId(), AppLocalizationsEn()]) {
    final language = labels.localeName;
    test('every unparameterized ARB message resolves in $language', () {
      final catalog = _catalog(language);
      final mismatches = <String>[];
      for (final MapEntry(:key, :value) in catalog.entries) {
        if (key.startsWith('@') || catalog['@$key']?['placeholders'] != null) {
          continue;
        }
        final actual = localizedMessage(labels, key);
        if (actual != value) mismatches.add(key);
      }
      expect(
        mismatches,
        isEmpty,
        reason: '${mismatches.length} catalog mismatches',
      );
    });

    test('all typed messages interpolate exact copy in $language', () {
      final samples = <String, (String, String, String)>{
        'financeTaxBatchEligible': (
          labels.financeTaxBatchEligible('12,345.67', 3, 1),
          'Memenuhi syarat: 12,345.67 dari 3 komponen. 1 saldo tercatat tidak dapat dialokasikan pada tanggal ini.',
          'Eligible: 12,345.67 across 3 components. 1 recorded balances cannot be allocated on this date.',
        ),
        'financeTaxOverpayment': (
          labels.financeTaxOverpayment('12,345.67'),
          'Lebih setor tercatat atau pemulihan belum pasti: 12,345.67. Tinjau sumber sebelum mencatat koreksi.',
          'Recorded overpayment or unresolved recovery: 12,345.67. Review the source before recording a correction.',
        ),
        'retryAfterSeconds': (
          labels.retryAfterSeconds(7),
          'Coba lagi dalam 7 detik.',
          'Try again in 7 seconds.',
        ),
        'expiredUnits': (
          labels.expiredUnits(7),
          '7 unit kedaluwarsa',
          '7 expired units',
        ),
        'stockSummary': (
          labels.stockSummary(7, 3, 1),
          'Stok fisik 7 • Layak jual 3 • Kedaluwarsa 1',
          'Physical stock 7 • Saleable 3 • Expired 1',
        ),
        'productSummary': (
          labels.productSummary('Box', 3, 1),
          'Box • Stok 3 • Layak jual 1',
          'Box • Stock 3 • Saleable 1',
        ),
        'sellingPriceAmount': (
          labels.sellingPriceAmount('12,345.67'),
          'Harga jual 12,345.67',
          'Selling price 12,345.67',
        ),
        'averageCostAmount': (
          labels.averageCostAmount('12,345.67'),
          'Harga beli rata-rata 12,345.67',
          'Average purchase price 12,345.67',
        ),
        'storeCodeValue': (
          labels.storeCodeValue('000719'),
          'Kode 000719',
          'Code 000719',
        ),
        'barcodeValue': (
          labels.barcodeValue('000719'),
          'Barcode 000719',
          'Barcode 000719',
        ),
        'batchUnits': (
          labels.batchUnits(7, '2026-12-27'),
          '7 unit • 2026-12-27',
          '7 units • 2026-12-27',
        ),
        'stockChange': (
          labels.stockChange(7, '12,345.67'),
          '7 unit • 12,345.67',
          '7 units • 12,345.67',
        ),
        'm31ConversionPreview': (
          labels.m31ConversionPreview('Box', '12', '84'),
          'Box dus/box × 12 pcs = 84 pcs',
          'Box boxes × 12 pcs = 84 pcs',
        ),
        'm53ReminderPrivateBody': (
          labels.m53ReminderPrivateBody('Synthetic supplier'),
          'Synthetic supplier · Buka melalui akses Kelola.',
          'Synthetic supplier · Open with management access.',
        ),
        'm54PurchaseInputCost': (
          labels.m54PurchaseInputCost('Box', 'kg'),
          'Harga beli Box / kg',
          'Purchase price Box / kg',
        ),
        'm54PurchaseSupplier': (
          labels.m54PurchaseSupplier('Synthetic partner'),
          'Supplier Synthetic partner',
          'Supplier Synthetic partner',
        ),
        'm54PurchaseTotal': (
          labels.m54PurchaseTotal('Box'),
          'Total Box',
          'Total Box',
        ),
        'm54PurchaseBatch': (
          labels.m54PurchaseBatch('Box'),
          'Batch Box',
          'Batch Box',
        ),
        'm54PurchaseExpiry': (
          labels.m54PurchaseExpiry('Box'),
          'Kedaluwarsa Box',
          'Expiry Box',
        ),
        'm56CustomerCount': (
          labels.m56CustomerCount(7),
          '7 pelanggan',
          '7 customers',
        ),
        'm56VisitCount': (labels.m56VisitCount(7), '7 kunjungan', '7 visits'),
        'm573KnownCoverage': (
          labels.m573KnownCoverage('86.6'),
          'HPP diketahui 86.6%',
          'COGS known for 86.6%',
        ),
        'scheduledBackupDue': (
          labels.scheduledBackupDue('23:30'),
          'Cadangan data toko dijadwalkan pukul 23:30.',
          'The store backup was scheduled for 23:30.',
        ),
        'scheduledBackupDeadline': (
          labels.scheduledBackupDeadline('23:30'),
          'Batas penundaan: 23:30.',
          'Snooze deadline: 23:30.',
        ),
        'scheduledBackupSnoozeUntil': (
          labels.scheduledBackupSnoozeUntil('23:30'),
          'Tunda hingga 23:30',
          'Snooze until 23:30',
        ),
        'scheduledBackupPostponed': (
          labels.scheduledBackupPostponed('23:30'),
          'Backup ditunda hingga 23:30.',
          'Backup snoozed until 23:30.',
        ),
        'scheduledBackupHourCount': (
          labels.scheduledBackupHourCount(7),
          '7 jam',
          '7 hours',
        ),
      };
      final catalog = _catalog(language);
      final typed = {
        for (final key in catalog.keys)
          if (key.startsWith('@') &&
              catalog[key] is Map &&
              catalog[key]['placeholders'] != null)
            key.substring(1),
      };
      expect(samples.keys.toSet(), typed);
      for (final MapEntry(key: key, value: (actual, id, en))
          in samples.entries) {
        expect(actual, language == 'id' ? id : en, reason: key);
      }
      final id = language == 'id';
      expect(
        labels.retryAfterSeconds(1),
        id ? 'Coba lagi dalam 1 detik.' : 'Try again in 1 second.',
      );
      expect(
        localizedMessage(labels, 'retryAfterSeconds:bad'),
        'retryAfterSeconds:bad',
      );
      expect(
        labels.expiredUnits(1),
        id ? '1 unit kedaluwarsa' : '1 expired unit',
      );
      expect(labels.batchUnits(1, '2026-12-27'), '1 unit • 2026-12-27');
      expect(labels.m56CustomerCount(1), id ? '1 pelanggan' : '1 customer');
      expect(labels.m56VisitCount(1), id ? '1 kunjungan' : '1 visit');
    });

    test(
      'plain text and direct-only typed keys keep their fallback in $language',
      () {
        for (final key in [
          'Free-form note',
          'x',
          '',
          'retiredKey',
          'stockSummary',
        ]) {
          expect(localizedMessage(labels, key), key);
        }
      },
    );
  }

  testWidgets(
    'encoded plural and the same semantic key follow the active locale',
    (tester) async {
      const key = 'retryAfterSeconds:7';
      Future<void> render(String code) => tester.pumpWidget(
        MaterialApp(
          locale: Locale(code),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) {
              expect(
                () => tr(context, 'retryAfterSeconds:bad'),
                throwsFormatException,
              );
              return Column(
                children: [
                  Text(tr(context, key)),
                  Text(message(context, 'retryAfterSeconds:1')),
                  Text(tr(context, 'checkoutSaving')),
                ],
              );
            },
          ),
        ),
      );
      await render('id');
      await tester.pumpAndSettle();
      final id = AppLocalizationsId();
      expect(find.text(id.retryAfterSeconds(7)), findsOneWidget);
      expect(find.text(id.retryAfterSeconds(1)), findsOneWidget);
      expect(find.text(id.checkoutSaving), findsOneWidget);
      await render('en');
      await tester.pumpAndSettle();
      final en = AppLocalizationsEn();
      expect(find.text(en.retryAfterSeconds(7)), findsOneWidget);
      expect(find.text(en.retryAfterSeconds(1)), findsOneWidget);
      expect(find.text(en.checkoutSaving), findsOneWidget);
      expect(find.text(id.checkoutSaving), findsNothing);
    },
  );
}
