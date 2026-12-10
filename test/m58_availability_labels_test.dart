import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_availability_label.dart';
import 'package:kasir_app/l10n/app_localizations.dart';

void main() {
  for (final language in ['id', 'en']) {
    testWidgets('Cashier availability reasons in $language', (tester) async {
      CashierProduct product({
        int physical = 0,
        int saleable = 0,
        int expired = 0,
        int reserved = 0,
        bool tracks = true,
        bool archived = false,
        bool referenceExpired = false,
      }) => CashierProduct(
        {
          'stock_tracking_enabled': tracks ? 1 : 0,
          'stock_quantity': physical,
          'is_deleted': archived ? 1 : 0,
          'reference_expired': referenceExpired ? 1 : 0,
        },
        saleable,
        expiredStock: expired,
        reservedStock: reserved,
      );

      final fixtures = [
        product(),
        product(physical: 5, saleable: 1, expired: 2, reserved: 2),
        product(tracks: false),
        product(tracks: false, referenceExpired: true),
        product(archived: true),
      ];
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  for (final item in fixtures)
                    Text(cashierAvailabilityLabel(context, item, requested: 2)),
                ],
              ),
            ),
          ),
        ),
      );
      final expected = language == 'id'
          ? [
              'Stok layak jual: 0 · Stok habis',
              'Stok layak jual: 1 · Stok kedaluwarsa · Stok dicadangkan · Stok layak jual tidak mencukupi.',
              '999 — Stok fiktif (tidak dilacak)',
              'Stok kedaluwarsa',
              'Barang diarsipkan. Pulihkan dahulu.',
            ]
          : [
              'Saleable stock: 0 · Out of stock',
              'Saleable stock: 1 · Expired stock · Stock reserved · Insufficient saleable stock.',
              '999 — Fictitious stock (not tracked)',
              'Expired stock',
              'Product is archived. Restore it first.',
            ];
      for (final label in expected) {
        expect(find.text(label), findsOneWidget);
      }
    });
  }
}
