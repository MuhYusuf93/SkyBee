import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';

import 'support/encrypted_fixture_factory.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  binding.shouldPropagateDevicePointerEvents = true;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'M59 Android SAF reads a synthetic catalog and verifies its selected export',
    (tester) async {
      final action = ValueNotifier<(String, VoidCallback?)>(('M59 SAF', null));
      addTearDown(action.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ValueListenableBuilder(
                valueListenable: action,
                builder: (_, step, _) =>
                    FilledButton(onPressed: step.$2, child: Text(step.$1)),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        // Separate foreground actions give the caller a chance to regain
        // window focus after each DocumentsUI result.
        Future<void> tap(String label) async {
          final pressed = Completer<void>();
          action.value = (
            label,
            () {
              action.value = (label, null);
              pressed.complete();
            },
          );
          await pressed.future.timeout(const Duration(seconds: 55));
        }

        final factory = EncryptedFixtureFactory();
        final directory = await Directory(
          await factory.getDatabasesPath(),
        ).createTemp('m59_saf_');
        final database = DatabaseCoordinator(
          factory: factory,
          databasePath: '${directory.path}/m5_regression_593.db',
        );
        final app = AppServices(database);
        final session = ManagementSessionProvider(app.management);
        try {
          await app.management.configure('SYNTHETIC SAF', '0001', '0001');
          await app.management.unlock('0001');
          await app.settings.saveFeaturePolicy(
            const StoreFeaturePolicy(
              enforced: true,
              stockMode: StockMode.off,
              cost: false,
            ),
          );
          await tap('M59 Open catalog');
          debugPrint('M59 SAF opening input');
          final bytes = await app.catalogTransferIo.pick(stillOpen: () => true);
          expect(bytes, isNotNull);
          debugPrint('M59 SAF input bytes received');
          await tap('M59 Preview catalog');
          expect(app.management.isUnlocked, isFalse);
          await app.management.unlock('0001');
          await app.management.authorizeCurrent();
          final sheet = CatalogMapping.decode(bytes!).sheets.single;
          final header = sheet.rows.first;
          expect(sheet.rows.last.at(1)?.value, '000912');
          final plan = await app.inventory.previewCatalog(
            data: CatalogData.products,
            sheet: sheet,
            header: header,
            delimited: true,
            mapping: CatalogMapping.suggest(
              CatalogData.products,
              header,
              sheet.rows.skip(1),
            ),
            options: const CatalogImportOptions(),
          );
          expect(plan.count(CatalogDisposition.add), 1);
          debugPrint('M59 SAF input verified after owner reauthentication');
          await tap('M59 Select destination');
          final target = await app.catalogTransferIo.chooseDestination(
            CatalogArtifact(
              'SkyBee-M59-Synthetic-SAF-Output.csv',
              CatalogFileFormat.csv,
              Uint8List.fromList(
                utf8.encode(
                  'Name,SKU,Selling price\nSynthetic SAF,000912,12000\n',
                ),
              ),
            ),
            stillOpen: () => true,
          );
          expect(target, isNotNull);
          await tap('M59 Write catalog');
          expect(app.management.isUnlocked, isFalse);
          await app.management.unlock('0001');
          await app.catalogTransferIo.write(target!, stillOpen: () => true);
          debugPrint('M59 SAF output verified');
        } finally {
          session.dispose();
          await database.close();
          await factory.deleteDatabase(database.databasePath);
          await directory.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
