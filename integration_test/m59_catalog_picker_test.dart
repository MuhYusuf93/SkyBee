import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_platform/kasir_platform.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'M59 Android SAF reads a synthetic catalog and verifies its selected export',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('SYNTHETIC M59 SAF'))),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        const platform = KasirPlatform();
        await Future<void>.delayed(const Duration(seconds: 2));
        final bytes = await platform.call<Uint8List>('pickCatalogFile');
        final workbook = CatalogMapping.decode(bytes);
        expect(workbook.sheets.single.rows.last.at(1)?.value, '000912');
        await Future<void>.delayed(const Duration(seconds: 2));
        final target = await platform.call<String>('chooseReportExport', {
          'displayName': 'SkyBee-M59-Synthetic-SAF-Output.csv',
          'mime': 'text/csv',
        });
        try {
          await Future<void>.delayed(const Duration(seconds: 2));
          expect(
            await platform.call<bool>('writeCatalogFile', {
              'token': target,
              'bytes': Uint8List.fromList(
                utf8.encode(
                  'Name,SKU,Selling price\nSynthetic SAF,000912,12000\n',
                ),
              ),
            }),
            isTrue,
          );
        } finally {
          await platform.channelCall('cancelReportExport', {'token': target});
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
