import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/loyalty/presentation/loyalty_settings_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/payments/presentation/payment_settings_screen.dart';
import 'package:kasir_app/features/printer/presentation/receipt_content_screen.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

import 'widget_database_fixture.dart';

const settingsSearchKey = ValueKey('settings-search');

Map<String, int> settingsTimings(List<int> samples) {
  final sorted = samples.toList()..sort();
  return {
    'n': sorted.length,
    'medianUs': sorted[(sorted.length - 1) ~/ 2],
    'p95Us': sorted[(sorted.length * 0.95).ceil() - 1],
    'maxUs': sorted.last,
  };
}

Future<void> waitSettings(
  WidgetTester tester,
  bool Function() ready,
  String detail,
) async {
  final wait = Stopwatch()..start();
  while (!ready() && wait.elapsed < const Duration(seconds: 20)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 8)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(ready(), isTrue, reason: detail);
}

Future<Map<String, Object?>> exerciseSettingsUi(
  WidgetTester tester,
  AppServices app, {
  required bool recordPerformance,
}) async {
  final locale = ValueNotifier(const Locale('en'));
  final navigator = GlobalKey<NavigatorState>();
  final search = find.byKey(settingsSearchKey);
  Finder result(String id) => find.byKey(ValueKey('settings-result-$id'));
  bool ready() {
    if (search.evaluate().isEmpty) return false;
    final editor = find.descendant(
      of: search,
      matching: find.byType(TextField),
    );
    return tester.widget<TextField>(editor).enabled == true;
  }

  void pushSettings() {
    unawaited(
      navigator.currentState!.push<void>(
        MaterialPageRoute(builder: (_) => const SettingsScreen()),
      ),
    );
  }

  Future<void> enter(String text) async {
    await tester.enterText(search, text);
    await tester.pump();
  }

  Future<void> select(String id) async {
    final target = result(id);
    expect(target, findsOneWidget);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 350));
  }

  try {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: app),
          ChangeNotifierProvider(
            create: (_) => ManagementSessionProvider(app.management),
          ),
        ],
        child: ValueListenableBuilder(
          valueListenable: locale,
          builder: (_, language, _) => MaterialApp(
            navigatorKey: navigator,
            locale: language,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(),
          ),
        ),
      ),
    );
    final opening = Stopwatch()..start();
    pushSettings();
    await tester.pump();
    await waitSettings(tester, ready, 'cold Settings form');
    opening.stop();
    await tester.pump(const Duration(milliseconds: 400));
    for (final group in SettingsGroup.values) {
      final tile = tester.widget<ExpansionTile>(
        find.byKey(ValueKey('settings-group-${group.name}')),
      );
      expect(tile.controller?.isExpanded, isFalse, reason: group.name);
    }
    expect(
      find.byKey(const ValueKey('settings-m53ResetTitle')),
      findsOneWidget,
    );

    debugPrint('M5131_STAGE hierarchy');
    final coldIndex = Stopwatch()..start();
    final index = SettingsSearchIndex();
    coldIndex.stop();
    final hot = <int>[], frames = <int>[];
    const inputs = [
      ('r', null),
      ('re', null),
      ('res', null),
      ('rest', 'backup.restore'),
      ('restroe', 'backup.restore'),
      ('tore', 'backup.restore'),
      ('loyaltu', 'customers.loyalty'),
      ('loyalti', null),
      ('biometirk', 'security.biometric'),
      ('backup schedule', 'backup.schedule'),
      ('admin fee', 'payments.admin'),
      ('member wajib', 'customers.required'),
      ('printer usb', 'receipts.printer'),
      ('zzwrongword', null),
      ('', null),
    ];
    Future<void> sample(
      List<(String, String?)> inputs,
      List<int> cpuTimings,
      List<int> uiTimings,
    ) async {
      for (var pass = 0; pass < (recordPerformance ? 4 : 1); pass++) {
        for (final (query, expected) in inputs) {
          final cpu = Stopwatch()..start();
          final matches = index.search(
            query,
            (entry) => entry.available((
              schema: app.database.schemaVersion,
              web: false,
            )),
          );
          cpu.stop();
          if (pass > 0) cpuTimings.add(cpu.elapsedMicroseconds);
          if (expected != null) {
            expect(matches.map((entry) => entry.id), contains(expected));
          }
          final visible = Stopwatch()..start();
          await enter(query);
          if (query.isEmpty) {
            expect(
              find.byKey(const ValueKey('settings-group-store')),
              findsOneWidget,
            );
          } else if (matches.isEmpty) {
            expect(find.text('No settings found'), findsOneWidget);
          } else {
            // At least the top rendered row has completed layout and is hittable.
            expect(result(matches.first.id).hitTestable(), findsOneWidget);
            if (expected != null) expect(result(expected), findsOneWidget);
          }
          visible.stop();
          if (pass > 0) uiTimings.add(visible.elapsedMicroseconds);
        }
      }
    }

    await sample(inputs, hot, frames);
    final conditionalHot = <int>[], conditionalFrames = <int>[];
    await sample(
      const [
        ('backup schedul', 'backup.schedule'),
        ('tanpa pin', 'security.owner.pinSetup'),
        ('fee calculation type', 'payments.admin.rule'),
        ('minimum biaya admin', 'payments.admin.minimum'),
        ('tarif biaya admin', 'payments.admin.rate'),
        ('poin saat promo', 'customers.loyalty.promo'),
        ('tier grace period', 'customers.loyalty.grace'),
        ('rolling tier duration', 'customers.loyalty.rollingMonths'),
        ('label dimensions', 'receipts.labels'),
      ],
      conditionalHot,
      conditionalFrames,
    );
    debugPrint('M5131_STAGE typing samples');
    if (recordPerformance) {
      for (final (query, id, route, key) in [
        (
          'percentage admin fee',
          'payments.admin.rate',
          AdministrationSettingsScreen,
          'settingsAdminNeedsPercent',
        ),
        (
          'points with promo',
          'customers.loyalty.promo',
          LoyaltySettingsScreen,
          'm512AllowPromo',
        ),
      ]) {
        await enter(query);
        await select(id);
        await waitSettings(
          tester,
          () => find.byType(route).evaluate().isNotEmpty,
          query,
        );
        final target = tr(tester.element(find.byType(route)), key);
        await waitSettings(
          tester,
          () => find.text(target).hitTestable().evaluate().isNotEmpty,
          target,
        );
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 350));
        await waitSettings(
          tester,
          () => result(id).hitTestable().evaluate().isNotEmpty,
          'return to $id',
        );
      }
    }
    await enter('');
    final store = find.byKey(const ValueKey('settings-group-store'));
    await tester.ensureVisible(store);
    await tester.tap(
      find.descendant(of: store, matching: find.text('Store & Operations')),
    );
    await tester.pump(const Duration(milliseconds: 350));
    final name = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Store name',
    );
    expect(name, findsOneWidget);
    await tester.enterText(name, 'Synthetic unsaved name');
    await enter('store name');
    await select('store.name');
    await waitSettings(
      tester,
      () => name.hitTestable().evaluate().isNotEmpty,
      'inline identity anchor',
    );
    expect(
      tester.widget<TextField>(name).controller?.text,
      'Synthetic unsaved name',
    );
    expect(find.text('Return to search results'), findsOneWidget);
    debugPrint('M5131_STAGE inline anchor');
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 350));
    expect(result('store.name'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    debugPrint('M5131_STAGE back to search');
    await enter('footer');
    await select('receipts.footer');
    await waitSettings(
      tester,
      () => find.byType(ReceiptContentScreen).evaluate().isNotEmpty,
      'receipt editor',
    );
    final footer = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText ==
              tr(
                tester.element(find.byType(ReceiptContentScreen)),
                'receiptFooterOptional',
              ),
    );
    await waitSettings(
      tester,
      () => footer.evaluate().isNotEmpty,
      'footer anchor',
    );
    expect(footer.hitTestable(), findsOneWidget);
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await waitSettings(
      tester,
      () => result('receipts.footer').hitTestable().evaluate().isNotEmpty,
      'return to same results',
    );

    debugPrint('M5131_STAGE footer route');
    locale.value = const Locale('id');
    await tester.pump();
    expect(
      find.descendant(
        of: result('receipts.footer'),
        matching: find.text('Ucapan pada struk (opsional)'),
      ),
      findsOneWidget,
    );
    await enter('admin fee');
    final editable = find.descendant(
      of: search,
      matching: find.byType(EditableText),
    );
    tester
        .state<EditableTextState>(editable)
        .performAction(TextInputAction.search);
    await tester.pump();
    await enter('');
    final recent = find
        .byKey(const ValueKey('settings-recent-0'))
        .hitTestable();
    await waitSettings(
      tester,
      () =>
          recent.evaluate().isNotEmpty &&
          find
              .descendant(of: recent, matching: find.text('admin fee'))
              .evaluate()
              .isNotEmpty,
      'successful query becomes a suggestion',
    );
    await tester.tap(recent);
    await tester.pump();
    expect(result('payments.admin'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings-recent-0')), findsNothing);

    debugPrint('M5131_STAGE history suggestion');
    String? storeName;
    List<String> savedHistory = const [];
    await drainWidgetDatabase(tester, () async {
      final scope = await app.settings.settingsSearchScope();
      savedHistory = await SettingsSearchHistory(
        scope,
        platform: app.backupPlatform,
      ).read();
      storeName = await app.settings.storeName();
    });
    expect(storeName, 'SYNTHETIC SETTINGS SEARCH');
    expect(savedHistory, contains('admin fee'));
    expect(savedHistory, isNot(contains('zzwrongword')));
    debugPrint('M5131_STAGE local preference');
    app.management.lock();
    await tester.pump();
    await waitSettings(
      tester,
      () => search.evaluate().isEmpty,
      'owner settings masked on lock',
    );
    expect(result('payments.admin'), findsNothing);
    expect(tester.takeException(), isNull);

    return {
      'schema': app.database.schemaVersion,
      'entries': settingsEntries.length,
      'coldOpenUs': opening.elapsedMicroseconds,
      'coldIndexUs': coldIndex.elapsedMicroseconds,
      if (recordPerformance) 'indexed': settingsTimings(hot),
      if (recordPerformance) 'visible': settingsTimings(frames),
      if (recordPerformance)
        'correctedIndexed': settingsTimings(conditionalHot),
      if (recordPerformance)
        'correctedVisible': settingsTimings(conditionalFrames),
      'ui': true,
    };
  } finally {
    debugPrint('M5131_STAGE cleanup');
    await tester.pumpWidget(const SizedBox());
    locale.dispose();
  }
}
