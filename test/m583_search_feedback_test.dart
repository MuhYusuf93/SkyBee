import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog/presentation/live_product_overlay.dart';
import 'package:kasir_app/features/catalog/presentation/warehouse_catalog_picker.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Warehouse retains results if separate facet loading fails', (
    tester,
  ) async {
    final observer = RouteObserver<ModalRoute<dynamic>>();
    final products = Completer<WarehouseSearchPage<String>>();
    final facets = Completer<CatalogFacetPage>();
    await tester.pumpWidget(
      Provider<RouteObserver<ModalRoute<dynamic>>>.value(
        value: observer,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorObservers: [observer],
          home: WarehouseCatalogPicker<String>(
            initial: DeepSearchRequest(query: 'Rice'),
            currency: CurrencyPolicy.forCode('IDR'),
            load: (_, _) => products.future,
            facet: (_, _, _, _) => facets.future,
            label: (item) => item,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 460));
    expect(find.byType(ProductSearchSkeleton), findsOneWidget);

    products.complete((products: ['Fixture rice'], next: null));
    await tester.pumpAndSettle();
    expect(find.byType(ProductSearchSkeleton), findsNothing);
    expect(find.text('Fixture rice'), findsOneWidget);
    expect(find.text('Filter · Loading…'), findsOneWidget);

    facets.completeError(const AppError('selectionUnavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Fixture rice'), findsOneWidget);
    expect(find.text('Filter · Loading…'), findsNothing);
    expect(find.textContaining('Filter · '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
