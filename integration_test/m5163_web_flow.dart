import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5163_WEB_FIXTURE')) {
    throw StateError('Isolated M5.16.3 Web fixture required');
  }
  try {
    for (final label in [AppLocalizationsId(), AppLocalizationsEn()]) {
      if (localizedMessage(label, 'businessPeriodClose') !=
              label.businessPeriodClose ||
          localizedMessage(label, 'checkoutWaitingDatabase') !=
              label.checkoutWaitingDatabase ||
          localizedMessage(label, 'm59PendingOnPage') !=
              label.m59PendingOnPage ||
          localizedMessage(label, 'operationPreparingReport') !=
              label.operationPreparingReport) {
        throw StateError('Web localization resolution lost');
      }
    }
    const marker = 'm5163-refined-catalog-verified';
    if (web.window.sessionStorage.getItem(marker) == null) {
      final factory = createDatabaseFactoryFfiWeb(
        options: SqfliteFfiWebOptions(indexedDbName: 'm5163-staging-fixture'),
      );
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: 'catalog.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('Synthetic catalog WEB', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(
            enforced: true,
            stockMode: StockMode.off,
            cost: false,
          ),
        );
        const rows = 5000;
        final csv = StringBuffer('Name,SKU,Selling price\n');
        for (var i = 0; i < rows; i++) {
          csv.writeln(
            'Synthetic browser row $i,${i == rows - 1 ? 'WEB0' : 'WEB$i'},25000',
          );
        }
        final sheet = CatalogMapping.decode(
          Uint8List.fromList(utf8.encode(csv.toString())),
        ).sheets.single;
        final header = sheet.rows.first;
        final mapping = CatalogMapping.suggest(
          CatalogData.products,
          header,
          sheet.rows.skip(1),
        );
        final session = CatalogPreviewSession();
        Future<CatalogImportPlan> preview(int offset) =>
            app.inventory.previewCatalog(
              data: CatalogData.products,
              sheet: sheet,
              header: header,
              mapping: mapping,
              options: const CatalogImportOptions(),
              delimited: true,
              offset: offset,
              session: session,
            );
        final first = await preview(0);
        final last = await preview(rows - 100);
        if (first.total != rows ||
            last.nextOffset != rows ||
            first.rows.first.message != 'm59FileDuplicate' ||
            last.rows.last.message != 'm59FileDuplicate') {
          throw StateError('Web preview lost cross-page duplicate information');
        }
        var open = true;
        CatalogPostingProgress? status;
        try {
          await app.inventory.postCatalog(
            first,
            stillOpen: () => open,
            committed: (_) => open = false,
            postingStatus: (value) => status = value,
          );
        } on Object {
          if (status?.phase != CatalogPostingPhase.stopped) rethrow;
        }
        final reviewed = await preview(0);
        if (status?.approved != 99 ||
            status?.stored != 1 ||
            status?.remaining != 98 ||
            reviewed.alreadyPosted != 1) {
          throw StateError('Web partial posting counts differ from receipts');
        }
        final committed = await app.inventory.postCatalog(
          reviewed,
          postingStatus: (value) => status = value,
        );
        if (committed != 98 ||
            status?.remaining != 0 ||
            (await preview(0)).alreadyPosted != 99) {
          throw StateError('Web catalog partial publication/replay incorrect');
        }
        final reportControl = ReportExportControl();
        final date = CalendarDate('2026-12-01');
        final report = await app.reportExport.create(
          await app.reports.period(date, date),
          xlsx: false,
          control: reportControl,
        );
        try {
          if (reportControl.rows < 99 ||
              report.browserCsv?.isNotEmpty != true) {
            throw StateError(
              'Web report did not prepare the catalog export rows',
            );
          }
        } finally {
          await report.dispose();
        }
        web.window.sessionStorage.setItem(
          marker,
          jsonEncode({
            'rows': rows,
            'posted': committed + 1,
            'partialStored': 1,
            'partialPending': 98,
            'reportRows': reportControl.rows,
            'localeId': true,
            'localeEn': true,
          }),
        );
      } finally {
        await db.close();
      }
    }
    final catalog = jsonDecode(web.window.sessionStorage.getItem(marker)!);
    web.document.documentElement?.setAttribute(
      'data-m5163-result',
      jsonEncode({'pass': true, 'schema': 84, 'catalog': catalog}),
    );
  } catch (error) {
    web.document.documentElement?.setAttribute(
      'data-m5163-result',
      jsonEncode({
        'pass': false,
        'stage': 'M5.16.3 Web staging',
        'error': error.toString(),
      }),
    );
  }
}
