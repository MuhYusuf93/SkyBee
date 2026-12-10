import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog/presentation/catalog_facet_picker.dart';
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
    var facetCalls = 0;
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
            facet: (_, _, _, _) {
              facetCalls++;
              return facets.future;
            },
            label: (item) => item,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(ProductSearchSkeleton), findsOneWidget);

    products.complete((products: ['Fixture rice'], next: null));
    await tester.pumpAndSettle();
    expect(find.byType(ProductSearchSkeleton), findsNothing);
    expect(find.text('Fixture rice'), findsOneWidget);
    expect(find.text('Filter · Loading…'), findsOneWidget);
    expect(facetCalls, 0);

    await tester.pump(automaticFacetDelay);
    expect(facetCalls, 1);
    facets.completeError(const AppError('selectionUnavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Fixture rice'), findsOneWidget);
    expect(find.text('Filter · Loading…'), findsNothing);
    expect(find.textContaining('Filter · '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Leaving a result before the facet delay skips all facet reads', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    final route = RouteObserver<ModalRoute<dynamic>>();
    var facetCalls = 0;
    await tester.pumpWidget(
      Provider<RouteObserver<ModalRoute<dynamic>>>.value(
        value: route,
        child: MaterialApp(
          navigatorKey: nav,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorObservers: [route],
          home: const Scaffold(),
        ),
      ),
    );
    unawaited(
      nav.currentState!.push(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => WarehouseCatalogPicker<String>(
            initial: DeepSearchRequest(query: 'Rice'),
            currency: CurrencyPolicy.forCode('IDR'),
            load: (_, _) async => (products: ['Fixture rice'], next: null),
            facet: (_, _, _, _) async {
              facetCalls++;
              return const CatalogFacetPage([], hasMore: false);
            },
            label: (item) => item,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Fixture rice'), findsOneWidget);
    expect(facetCalls, 0);
    nav.currentState!.pop();
    await tester.pump();
    await tester.pump(automaticFacetDelay);
    expect(facetCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Warehouse can restore edited Scoped query after leaving Global',
    (tester) async {
      final observer = RouteObserver<ModalRoute<dynamic>>();
      final group = EntityId('00000000-0000-4000-8000-000000000001');
      final requests = <DeepSearchRequest>[];
      final globalResponse = Completer<WarehouseSearchPage<String>>();
      await tester.pumpWidget(
        Provider<RouteObserver<ModalRoute<dynamic>>>.value(
          value: observer,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorObservers: [observer],
            home: WarehouseCatalogPicker<String>(
              group: group,
              initial: DeepSearchRequest(query: 'original'),
              currency: CurrencyPolicy.forCode('IDR'),
              load: (request, _) async {
                requests.add(request);
                if (request.groupId == null) return globalResponse.future;
                return (products: ['Scoped result'], next: null);
              },
              facet: (_, _, _, _) async =>
                  const CatalogFacetPage([], hasMore: false),
              label: (item) => item,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField).first, 'scoped edit');
      await tester.pump(const Duration(milliseconds: 320));
      await tester.pumpAndSettle();
      expect(requests.last.query, 'scoped edit');
      expect(requests.last.groupId, group);
      await tester.tap(find.widgetWithText(TextButton, 'Catalogue search'));
      await tester.pump();
      expect(requests.last.query, 'original');
      expect(requests.last.groupId, isNull);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Return to group'));
      await tester.pumpAndSettle();
      expect(requests.last.query, 'scoped edit');
      expect(requests.last.groupId, group);
      globalResponse.complete((products: ['Stale global result'], next: null));
      await tester.pumpAndSettle();
      expect(find.text('Scoped result'), findsOneWidget);
      expect(find.text('Stale global result'), findsNothing);
      await tester.pump(automaticFacetDelay);
      await tester.pumpAndSettle();
    },
  );
}
