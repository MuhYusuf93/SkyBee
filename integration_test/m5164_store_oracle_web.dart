import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/settings/application/store_mode_pdf_web.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

import '../test/support/m5164_store_oracle.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5164_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  const name = 'm5164-business-oracle-fixture';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: name),
  );
  final db = DatabaseCoordinator(factory: factory, databasePath: '$name.db');
  var now = DateTime.utc(2026, 12, 23);
  final app = AppServices(
    db,
    clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
  );
  var stage = 'posting';
  try {
    final ids = await postStoreOracle(app, (value) => now = value);
    stage = 'reconciliation';
    await verifyStoreOracle(app, ids);
    stage = 'offline assets';
    for (final language in ['id', 'en']) {
      final pdf = await rootBundle.load(
        'assets/store_modes/skybee-store-modes-$language.pdf',
      );
      final embedded = await loadStoreModePdf(language);
      final packaged = pdf.buffer.asUint8List(
        pdf.offsetInBytes,
        pdf.lengthInBytes,
      );
      if (ascii.decode(embedded.take(5).toList()) != '%PDF-' ||
          base64Encode(embedded) != base64Encode(packaged)) {
        throw StateError('Invalid bundled PDF');
      }
    }
    runApp(
      const MaterialApp(
        locale: Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: Center(child: StoreModeComparisonButton())),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _result({'pass': true, 'exactOracle': true, 'languages': 2});
    });
  } on Object catch (error) {
    _result({'pass': false, 'stage': stage, 'error': error.toString()});
  } finally {
    await db.close();
  }
}

void _result(Map<String, Object> proof) => web.document.documentElement!
    .setAttribute('data-m5164-result', jsonEncode(proof));
