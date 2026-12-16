import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  test(
    'M510 adaptive checkout interleaves with catalog posting and backup',
    () async {
      final path = await Directory(
        await getDatabasesPath(),
      ).createTemp('m510_overlap_');
      final location = '${path.path}/fixture.db';
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final leases = <int>[];
      final coordinator = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: location,
        encryption: EncryptedDatabase(
          location,
          keyName: 'm510-overlap',
          platform: platform,
        ),
        gate: const AndroidDatabaseGate(),
        onLeaseTiming: (_, duration) => leases.add(duration.inMicroseconds),
      );
      final app = AppServices(coordinator, backupPlatform: platform);
      try {
        await app.management.configure(
          'SYNTHETIC PRICING OVERLAP',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.growing,
          ),
        );
        final id = await app.inventory.create(
          ProductInput(
            name: 'Synthetic overlap target',
            sku: 'M510-OVERLAP',
            sellingPrice: Rupiah(10000),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromRupiah(Rupiah(3000)),
        );
        await app.pricing.savePromotion(
          AdaptivePromotion(
            const IdGenerator().next().value,
            1,
            'Overlap promotion',
            AdaptivePromoKind.percent,
            value: 2000,
            skus: {id.value},
          ),
          active: true,
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, id);
        expect(draft.total.amountMinor, 8000);

        // The same reviewed import path as M5.9, while a verified checkout
        // continues from the first bounded commit callback.
        final csv = StringBuffer('Name,SKU,Selling price\n');
        for (var index = 0; index < 10000; index++) {
          csv.writeln('Synthetic other $index,M510-OTHER-$index,1000');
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
        Future<CatalogImportPlan> preview() => app.inventory.previewCatalog(
          data: CatalogData.products,
          sheet: sheet,
          header: header,
          mapping: mapping,
          delimited: true,
          options: const CatalogImportOptions(),
        );
        final plan = await preview();
        var posted = 0;
        var interrupted = false;
        Future<int>? checkout;
        int? lookupUs;
        int? submitUs;
        leases.clear();
        try {
          await app.inventory.postCatalog(
            plan,
            committed: (count) => posted += count,
            progress: (_) {
              checkout ??= () async {
                final time = Stopwatch()..start();
                expect((await app.search.scan('M510-OVERLAP')).id, id);
                final lookup = time.elapsedMicroseconds;
                lookupUs = lookup;
                final sale = await app.checkout.submit(
                  draft.id,
                  draft.revision,
                  const CheckoutInput(),
                );
                expect(sale.total.amountMinor, 8000);
                final total = time.elapsedMicroseconds;
                submitUs = total - lookup;
                return total;
              }();
            },
          );
        } on AppError catch (e) {
          expect(e.message, 'm59ReviewAgain');
          interrupted = true;
        }
        final importCheckoutUs = await checkout!;
        final importMaxLeaseUs = leases.reduce(math.max);
        expect(interrupted, true);
        expect(posted, inInclusiveRange(2, 4));
        final resumed = await preview();
        expect(resumed.alreadyPosted, posted);
        expect(resumed.count(CatalogDisposition.add), 100 - posted);
        await app.inventory.postCatalog(resumed);
        draft = await app.cart.next(draft.id);
        draft = await app.cart.add(draft.id, id);
        expect(draft.total.amountMinor, 8000);

        // The checkpoint is reached after private snapshot verification, with
        // the source lease released. Checkout must finish before archive output.
        int? backupCheckoutUs;
        final backups = BackupService(
          coordinator,
          app.management,
          platform: platform,
          testStage: (stage) async {
            if (stage != 'snapshotExported') return;
            final time = Stopwatch()..start();
            final sale = await app.checkout.submit(
              draft.id,
              draft.revision,
              const CheckoutInput(),
            );
            expect(sale.total.amountMinor, 8000);
            backupCheckoutUs = time.elapsedMicroseconds;
          },
        );
        await platform.saveSecret(
          BackupMode.safe.keyName,
          BackupService.newRecoveryCode(),
        );
        leases.clear();
        final archive = await backups.create(verifyOutsideSourceLease: true);
        final backupMaxLeaseUs = leases.reduce(math.max);
        expect(backupCheckoutUs, isNotNull);
        expect(await BackupEnvelope.peek(archive.file), BackupEnvelope.safeV2);
        expect(archive.manifest.schema, 66);
        expect((await app.reports.reconcile()).consistent, isTrue);
        final facts = {
          'inputRows': plan.total,
          'committedBeforeRecheck': posted,
          'importCheckoutUs': importCheckoutUs,
          'importLookupUs': lookupUs,
          'importSubmitUs': submitUs,
          'importMaxLeaseUs': importMaxLeaseUs,
          'backupCheckoutUs': backupCheckoutUs,
          'backupMaxLeaseUs': backupMaxLeaseUs,
          'saleMinor': 8000,
        };
        debugPrint('M510_PRICING_RESULT ${jsonEncode(facts)}');
      } finally {
        await coordinator.close();
        await path.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
