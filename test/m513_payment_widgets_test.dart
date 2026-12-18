import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  for (final language in ['id', 'en']) {
    testWidgets(
      'M513 ${language.toUpperCase()} dropdown keeps legacy choices and independent fee disclosure',
      (tester) async {
        final locale = Locale(language);
        final labels = await AppLocalizations.delegate.load(locale);
        final root = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('m513_ui_'),
        ))!;
        final (database, app, cart) = (await tester.runAsync(() async {
          final database = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${root.path}/fixture.db',
          );
          final app = AppServices(database);
          return (database, app, CartProvider(app.cart));
        }))!;
        final observer = RouteObserver<ModalRoute<dynamic>>();
        tester.view
          ..physicalSize = const Size(320, 700)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        try {
          final options = await tester.runAsync(() async {
            await app.management.configure('SYNTHETIC UI', '0001', '0001');
            await app.management.unlock('0001');
            final settings = await app.paymentSettings.readMethods();
            await app.paymentSettings.saveCapabilities(
              custom: true,
              fees: true,
              revision: settings.revision,
            );
            for (final method in [
              const PaymentInstrument(
                id: '',
                kind: PaymentKind.qris,
                name: 'QRIS Outlet',
                order: 3,
              ),
              const PaymentInstrument(
                id: '',
                kind: PaymentKind.debitCard,
                name: 'Terminal Debit Fixture dengan Nama Panjang',
                order: 2,
              ),
            ]) {
              await app.paymentSettings.saveMethod(
                method,
                generation: database.generation,
              );
            }
            final profile = await app.settings.storeProfile();
            await app.settings.saveStoreUiPreferences(
              profile.values.ui.copyWith(qris: language == 'id'),
              expectedRevision: profile.revision,
            );
            final shopCurrency = CurrencyPolicy.forCode('IDR');
            final sku = await app.inventory.create(
              ProductInput(
                name: 'Synthetic service',
                sellingPrice: Money(10000, 'IDR', 0),
              ),
              initialQuantity: 4,
              unitCost: CostAmount.fromRupiah(Rupiah(1000)),
            );
            if (language == 'id') {
              await app.paymentSettings.saveAdmin(
                AdminRule(
                  revision: 0,
                  enabled: true,
                  label: 'Layanan Fixture',
                  currency: shopCurrency,
                  fixed: 2000,
                ),
                generation: database.generation,
              );
            }
            await cart.open();
            await cart.add(sku);
            return app.settings.preferences();
          });
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                Provider<AppServices>.value(value: app),
                Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                  value: observer,
                ),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
                ChangeNotifierProvider(
                  create: (_) => LocaleProvider(app.settings, options!),
                ),
              ],
              child: MaterialApp(
                locale: locale,
                theme: kasirTheme(),
                navigatorObservers: [observer],
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: child!,
                ),
                home: CheckoutScreen(cart: cart),
              ),
            ),
          );
          final picker = find.byType(DropdownButtonFormField<String>).first;
          CheckoutProvider form() =>
              picker.evaluate().single.read<CheckoutProvider>();
          for (
            var attempt = 0;
            attempt < 100 &&
                !form().methods.any((m) => m.name.startsWith('Terminal Debit'));
            attempt++
          ) {
            await tester.pump(const Duration(milliseconds: 30));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 15)),
            );
          }
          expect(
            form().methods.any((m) => m.name.startsWith('Terminal Debit')),
            true,
          );
          expect(find.text(labels.m54CheckoutMethod), findsOneWidget);
          expect(form().methodId, isNull);
          expect(
            find.textContaining('Layanan Fixture'),
            language == 'id' ? findsOneWidget : findsNothing,
          );
          await tester.pump();
          expect(form().shortcuts.qris, language == 'id');
          final button = find.descendant(
            of: picker,
            matching: find.byType(DropdownButton<String>),
          );
          final items = tester
              .widget<DropdownButton<String>>(button)
              .items!
              .map((item) => item.value)
              .toList();
          final customQris = form().methods
              .where((method) => method.name == 'QRIS Outlet')
              .firstOrNull;
          expect(items.take(1), ['cash']);
          expect(items, containsAll(['transfer', 'split', 'debt']));
          expect(items.contains('qris'), language == 'id');
          expect(
            customQris != null && items.contains(customQris.id),
            language == 'id',
          );
          expect(items, isNot(contains('other')));
          final totalBefore = cart.snapshot!.total.amountMinor;
          await tester.ensureVisible(picker);
          await tester.tap(picker);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(find.text(labels.m56Split), findsWidgets);
          final custom = find
              .text('Terminal Debit Fixture dengan Nama Panjang')
              .hitTestable()
              .last;
          await tester.tap(custom);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(
            form().methodId,
            form().methods
                .singleWhere(
                  (method) => method.name.startsWith('Terminal Debit'),
                )
                .id,
          );
          expect(cart.snapshot!.total.amountMinor, totalBefore);
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          cart.dispose();
          var closed = false;
          final close = database.close().whenComplete(() => closed = true);
          for (var attempt = 0; attempt < 160 && !closed; attempt++) {
            await tester.pump(const Duration(milliseconds: 30));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 12)),
            );
          }
          await close;
          await tester.runAsync(() => root.delete(recursive: true));
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}
