import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m513_refund_fix_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'V70 to V71 preserves incoming facts and records independent payouts and audited fees',
    () async {
      final result = await m513RefundFixFixture(
        Directory.systemTemp,
        (path, schema) => DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
          schemaVersion: schema,
        ),
        verifyExports: (app) async {
          final range = await app.reports.currentMonth();
          final csv = await app.reportExport.create(
            range,
            xlsx: false,
            control: ReportExportControl(),
          );
          try {
            final text = await csv.file.readAsString();
            expect(text, contains('refund_processing_fees_confirmed_minor'));
            expect(text, contains('refund_processing_fees_unknown_count'));
            expect(
              text,
              contains('gross_profit_after_estimated_processing_micros'),
            );
            expect(text, contains('Transfer Mandiri'));
          } finally {
            await csv.dispose();
          }
          for (final language in ['id', 'en']) {
            final book = await app.reportExport.create(
              range,
              xlsx: true,
              language: language,
              control: ReportExportControl(),
            );
            try {
              final archive = ZipDecoder().decodeBytes(
                await book.file.readAsBytes(),
              );
              final cells = archive.files
                  .where(
                    (file) =>
                        file.name.startsWith('xl/') &&
                        file.name.endsWith('.xml'),
                  )
                  .map((file) => utf8.decode(file.content))
                  .join();
              final labels = await AppLocalizations.delegate.load(
                Locale(language),
              );
              expect(cells, contains(labels.m513AfterFees));
              expect(cells, contains(labels.m513ConfirmedRefundFees));
              expect(cells, contains(labels.m513UnknownRefundFees));
            } finally {
              await book.dispose();
            }
          }
        },
      );
      expect(result['confirmedMinor'], 2500);
    },
  );

  test('profit metric wording in English and Indonesian', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final id = await AppLocalizations.delegate.load(const Locale('id'));
    expect(
      en.m513AfterFees,
      'Merchandise gross profit after estimated payment fees',
    );
    expect(
      id.m513AfterFees,
      'Laba kotor barang setelah estimasi biaya transaksi',
    );
  });
}
