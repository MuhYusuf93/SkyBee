import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_app/features/printer/presentation/receipt_content_screen.dart';
import 'package:kasir_app/features/printer/presentation/receipt_preview.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m572_receipt_content_facts.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  AppServices open(String path, {int? schema}) => AppServices(
    schema == null
        ? DatabaseCoordinator(factory: databaseFactoryFfi, databasePath: path)
        : DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: path,
            schemaVersion: schema,
          ),
  );

  final structured = <String, Object?>{
    'address': receiptFixtureAddress.formatted,
    StoreAddress.column: receiptFixtureAddress.persistedJson(),
    'contact_number': receiptFixtureContact,
    'receipt_footer': receiptFixtureFooter,
  };
  for (var mask = 0; mask <= 15; mask++) {
    test('D-08 content composition mask $mask', () {
      final prefs = ReceiptContentPreferences(mask);
      final result = prefs.compose(structured);
      expect(result, {
        'address': (mask & 1) == 0
            ? null
            : (mask & 2) != 0
            ? receiptFixtureAddress.formatted
            : receiptFixtureAddress.copyWith(postalCode: '').formatted,
        'contact': (mask & 4) != 0 ? receiptFixtureContact : null,
        'footer': (mask & 8) != 0 ? receiptFixtureFooter : null,
      });
    });
  }

  test(
    'D-08 legacy postal text is kept and blank optional content is omitted',
    () {
      const preferences = ReceiptContentPreferences(13);
      const legacy = 'Jalan Sintetis, lokasi 10110';
      final store = {
        'address': legacy,
        'contact_number': '  ',
        'receipt_footer': '',
      };
      expect(preferences.keepsLegacyPostalText(store), isTrue);
      expect(preferences.compose(store), {
        'address': legacy,
        'contact': null,
        'footer': null,
      });
      expect(preferences.compose({'address': ' '}), {
        'address': null,
        'contact': null,
        'footer': null,
      });
      final hidden = preferences.withVisibility(
        ReceiptContentOption.address,
        false,
      );
      expect(hidden.keepsLegacyPostalText(store), isFalse);
      expect(
        hidden.withVisibility(ReceiptContentOption.address, true).mask,
        preferences.mask,
      );
    },
  );

  test(
    'D-08 V63 upgrade preserves old receipts and new prints use saved preferences',
    () async {
      final root = await Directory.systemTemp.createTemp('kasir_d08_');
      final path = '${root.path}/m5_regression_d08.db';
      var app = open(path, schema: 63);
      try {
        await configureReceiptFixture(app);
        final old = await sellReceiptFixture(app, 'Original item');
        final oldJson = await receiptFixtureSnapshot(app, old);
        await app.database.close();

        app = open(path);
        await app.management.unlock('0001');
        final configuration = await app.receiptContent.load();
        expect(configuration.preferences.mask, 15);
        expect(configuration.profile.dots, 192);
        expect(await receiptFixtureSnapshot(app, old), oldJson);
        final oldRows = jsonDecode(oldJson) as Map<String, dynamic>;
        expect(oldRows['address'], receiptFixtureAddress.formatted);
        expect(oldRows['contact'], receiptFixtureContact);
        expect(oldRows['footer'], receiptFixtureFooter);

        const draft = ReceiptContentPreferences(1);
        final example = configuration.preview(
          draft,
          language: 'id',
          exampleNumber: 'CONTOH',
          exampleItem: 'Contoh barang',
        );
        final short = receiptFixtureAddress.copyWith(postalCode: '').formatted;
        final addressLine = example.lines.singleWhere(
          (line) => line.text == short,
        );
        final text = example.painter(addressLine);
        expect(text.computeLineMetrics().length, greaterThan(1));
        expect(text.didExceedMaxLines, isFalse);
        text.dispose();
        expect(
          example.lines.any((line) => line.text == receiptFixtureContact),
          isFalse,
        );
        expect((await app.receiptContent.load()).preferences.mask, 15);
        expect(
          await app.database.read((db) => db.query('print_jobs')),
          isEmpty,
        );

        await app.receiptContent.save(
          draft,
          expectedMask: 15,
          expectedGeneration: configuration.generation,
        );
        await expectLater(
          app.receiptContent.save(
            ReceiptContentPreferences.defaults,
            expectedMask: 15,
            expectedGeneration: configuration.generation,
          ),
          throwsA(isA<AppError>()),
        );
        final sale = await sellReceiptFixture(app, 'Subsequent item');
        final current =
            jsonDecode(await receiptFixtureSnapshot(app, sale))
                as Map<String, dynamic>;
        expect(current['address'], short);
        expect(current['contact'], isNull);
        expect(current['footer'], isNull);

        final currentLayout = (await app.printing.preview(sale)).layout;
        expect(
          currentLayout.lines.map((line) => line.text),
          contains(addressLine.text),
        );
        expect(
          currentLayout.lines.singleWhere((line) => line.text == short).align,
          addressLine.align,
        );
        expect(currentLayout.profile.toJson(), example.profile.toJson());
        final job = await app.printing.prepare(
          old,
          copy: true,
          management: true,
        );
        final queued =
            jsonDecode((await app.printing.job(job))['snapshot_json'] as String)
                as Map<String, dynamic>;
        for (final field in ['address', 'contact', 'footer']) {
          expect(queued[field], oldRows[field]);
        }
        expect(await receiptFixtureSnapshot(app, old), oldJson);
        final saved = await app.settings.load();
        expect(saved['address'], receiptFixtureAddress.formatted);
        expect(
          saved[StoreAddress.column],
          receiptFixtureAddress.persistedJson(),
        );
        expect((await app.receiptPolicy.policy()).required, isFalse);
        await app.database.read(DatabaseValidation.integrity);
        await app.database.close();

        app = open(path);
        await expectLater(app.receiptContent.load(), throwsA(isA<AppError>()));
        await app.management.unlock('0001');
        expect((await app.receiptContent.load()).preferences.mask, draft.mask);
        await app.management.reauthenticate('0001', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '1234',
          confirmation: '1234',
        );
        await app.management.unlock('1234', role: ManagementRole.warehouse);
        await expectLater(app.receiptContent.load(), throwsA(isA<AppError>()));
        await expectLater(
          app.receiptContent.save(
            ReceiptContentPreferences.defaults,
            expectedMask: draft.mask,
            expectedGeneration: app.database.generation,
          ),
          throwsA(isA<AppError>()),
        );
      } finally {
        await app.database.close();
        await databaseFactoryFfi.deleteDatabase(path);
        await root.delete();
      }
    },
  );

  testWidgets(
    'D-08 live preview and dependent postal switch never write before save',
    (tester) async {
      final (root, path, app) = (await tester.runAsync(() async {
        final root = await Directory.systemTemp.createTemp('kasir_d08_ui_');
        final path = '${root.path}/m5_regression_d08_widget.db';
        final app = open(path);
        await configureReceiptFixture(app);
        return (root, path, app);
      }))!;
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ReceiptContentScreen(),
            ),
          ),
        );
        final preview = find.byType(ReceiptPreview);
        for (
          var attempt = 0;
          preview.evaluate().isEmpty && attempt < 150;
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 15)),
          );
          await tester.pump();
        }
        Finder option(String name) =>
            find.byKey(ValueKey('receipt-content-$name'));
        List<String> lines() => tester
            .widget<ReceiptPreview>(preview)
            .layout
            .lines
            .map((line) => line.text)
            .toList();
        expect(lines(), contains(receiptFixtureAddress.formatted));
        await tester.ensureVisible(option('postalCode'));
        await tester.tap(option('postalCode'));
        await tester.pumpAndSettle();
        expect(
          lines(),
          contains(receiptFixtureAddress.copyWith(postalCode: '').formatted),
        );
        await tester.tap(option('address'));
        await tester.pumpAndSettle();
        expect(option('postalCode'), findsNothing);
        await tester.tap(option('address'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(option('postalCode')).value,
          isFalse,
        );
        await tester.ensureVisible(option('contact'));
        await tester.tap(option('contact'));
        await tester.pumpAndSettle();
        expect(lines(), isNot(contains(receiptFixtureContact)));
        int? mask;
        await drainWidgetDatabase(tester, () async {
          mask = (await app.receiptContent.load()).preferences.mask;
          expectSync(
            await app.database.read((db) => db.query('sale_transactions')),
            isEmpty,
          );
          expectSync(
            await app.database.read((db) => db.query('print_jobs')),
            isEmpty,
          );
        });
        expect(mask, 15);
        await tester.tap(find.byKey(const ValueKey('receipt-content-save')));
        await tester.pump();
        await drainWidgetDatabase(tester, () async {
          mask = (await app.receiptContent.load()).preferences.mask;
        });
        expect(mask, 9);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await databaseFactoryFfi.deleteDatabase(path);
          await root.delete();
        });
      }
    },
  );
}
