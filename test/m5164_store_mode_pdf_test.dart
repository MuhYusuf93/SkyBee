import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/features/settings/presentation/settings_focus.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/features/settings/presentation/store_profile_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late DatabaseCoordinator db;
  late AppServices app;
  late ManagementSessionProvider session;
  setUp(() async {
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    app = AppServices(db);
    await app.management.configure('Synthetic settings', '0001', '0001');
    await app.settings.storeProfile();
    session = ManagementSessionProvider(app.management);
    expect(await session.unlock('0001'), isTrue);
  });

  testWidgets(
    'Indonesian Settings opens bundled PDF and saves it if no viewer exists',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      try {
        messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
          if (call.method == 'protectedScreen') return true;
          calls.add(call);
          return switch (call.method) {
            'openStoreModePdf' => false,
            'chooseReportExport' => 'synthetic-destination',
            'writeRecoverySheet' => true,
            _ => throw StateError('Unexpected PDF platform call'),
          };
        });
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              ChangeNotifierProvider.value(value: session),
            ],
            child: MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              locale: const Locale('id'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(2)),
                child: child!,
              ),
              home: const SettingsFocus(
                target: 'store.preset.compare',
                child: StoreProfileScreen(),
              ),
            ),
          ),
        );
        expect(
          settingsEntries
              .singleWhere((entry) => entry.id == 'store.preset')
              .group,
          SettingsGroup.catalog,
        );
        final compare = find.byType(StoreModeComparisonButton);
        for (
          var frame = 0;
          frame < 500 && compare.evaluate().isEmpty;
          frame++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(
          compare,
          findsOneWidget,
          reason: tester
              .widgetList<Text>(find.byType(Text))
              .map((text) => text.data)
              .join(' | '),
        );
        await tester.ensureVisible(compare);
        final accessibility = tester.ensureSemantics();
        try {
          await tester.pump();
          expect(
            find.bySemanticsLabel('Bandingkan mode operasional'),
            findsOneWidget,
          );
        } finally {
          accessibility.dispose();
        }
        await tester.tap(compare);
        await tester.pumpAndSettle();
        expect(calls.map((c) => c.method), ['openStoreModePdf']);
        expect(calls.single.arguments['name'], 'skybee-store-modes-id.pdf');
        final original = calls.single.arguments['bytes'] as Uint8List;
        expect(ascii.decode(original.take(5).toList()), '%PDF-');
        expect(
          find.textContaining('Penampil PDF tidak tersedia'),
          findsOneWidget,
        );
        await tester.tap(find.text('Simpan PDF'));
        await tester.pumpAndSettle();
        expect(calls.map((c) => c.method), [
          'openStoreModePdf',
          'chooseReportExport',
          'writeRecoverySheet',
        ]);
        expect(calls[1].arguments['mime'], 'application/pdf');
        expect(calls[2].arguments['token'], 'synthetic-destination');
        expect(calls[2].arguments['bytes'], original);
        expect(find.text('PDF perbandingan disimpan.'), findsOneWidget);
        expect(find.byType(StoreProfileScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
        messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        await drainWidgetDatabase(tester, db.close);
      }
    },
  );
}
