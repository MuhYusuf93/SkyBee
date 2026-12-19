import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/experiment/product_photos.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/m5132_photo_samples.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'Applying any real store preset leaves product photos OFF',
    () async {
      final root = await Directory.systemTemp.createTemp('m5132_profiles_');
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/settings.db',
        ),
      );
      final photos = ProductPhotos(Directory('${root.path}/assets'));
      try {
        await app.management.configure(
          'SYNTHETIC PHOTO SETTINGS',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        for (final preset in StoreProfileTemplate.values) {
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: preset),
          );
          await photos.loadEnabled();
          expect(photos.enabled, isFalse, reason: preset.name);
        }
      } finally {
        photos.dispose();
        await app.database.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(seconds: 45)),
  );

  (Directory, AppServices, ProductPhotos, PhotoPair)? fixture;
  if (photoExperiment) {
    setUpAll(() async {
      final root = await Directory.systemTemp.createTemp('m5132_settings_');
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/settings.db',
        ),
      );
      final photos = ProductPhotos(Directory('${root.path}/assets'));
      final original = encodePhoto(
        image.encodeJpg(photoSample(0, width: 240, height: 180)),
      );
      fixture = (root, app, photos, original);
      await app.management.configure(
        'SYNTHETIC PHOTO SETTINGS',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await photos.replace('example', original);
    });
    tearDownAll(() async {
      if (fixture case final value?) {
        final (root, app, photos, _) = value;
        photos.dispose();
        await app.database.close();
        await root.delete(recursive: true);
      }
    });
  }

  testWidgets(
    'Owner search opens the persisted photo toggle without deleting assets',
    (tester) async {
      final (root, app, photos, original) = fixture!;
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              ChangeNotifierProvider<ProductPhotos>.value(value: photos),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: const MaterialApp(
              locale: Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: SettingsScreen(),
            ),
          ),
        );
        final search = find.byKey(settingsSearchKey);
        await waitSettings(
          tester,
          () =>
              search.evaluate().isNotEmpty &&
              tester
                      .widget<TextField>(
                        find.descendant(
                          of: search,
                          matching: find.byType(TextField),
                        ),
                      )
                      .enabled ==
                  true,
          'photo settings search enabled',
        );
        await tester.enterText(search, 'gambar barang');
        await tester.pumpAndSettle();
        final result = find.byKey(
          const ValueKey('settings-result-catalog.experimentalPhotos'),
        );
        expect(result.hitTestable(), findsOneWidget);
        await tester.tap(result);
        await tester.pumpAndSettle();
        final toggle = find.byKey(const ValueKey('photo-settings-enabled'));
        await waitSettings(
          tester,
          () =>
              toggle.evaluate().isNotEmpty &&
              tester.widget<SwitchListTile>(toggle).onChanged != null,
          'photo toggle ready after owner gate',
        );
        expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
        await tester.tap(toggle);
        await waitSettings(
          tester,
          () => photos.enabled,
          'explicit owner opt-in',
        );
        final reopened = ProductPhotos(photos.root);
        await tester.runAsync(reopened.loadEnabled);
        expect(reopened.enabled, isTrue);
        await tester.tap(toggle);
        await waitSettings(
          tester,
          () => !photos.enabled,
          'explicit owner opt-out',
        );
        await tester.runAsync(reopened.loadEnabled);
        expect(reopened.enabled, isFalse);
        expect(
          await tester.runAsync(() => reopened.bytes('example', master: true)),
          original.master,
        );
        reopened.dispose();
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
        photos.dispose();
        fixture = null;
      }
    },
    timeout: const Timeout(Duration(seconds: 60)),
    skip: !photoExperiment,
  );
}
