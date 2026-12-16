import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_platform/kasir_platform.dart';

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
        const platform = KasirPlatform();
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

        await tap('M59 Open catalog');
        final bytes = await platform.call<Uint8List>('pickCatalogFile');
        final workbook = CatalogMapping.decode(bytes);
        expect(workbook.sheets.single.rows.last.at(1)?.value, '000912');
        debugPrint('M59 SAF input verified');
        await tap('M59 Select destination');
        final target = await platform.call<String>('chooseReportExport', {
          'displayName': 'SkyBee-M59-Synthetic-SAF-Output.csv',
          'mime': 'text/csv',
        });
        try {
          await tap('M59 Write catalog');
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
          debugPrint('M59 SAF output verified');
        } finally {
          await platform.channelCall('cancelReportExport', {'token': target});
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
