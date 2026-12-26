import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';

Map<String, dynamic> _catalog(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  for (final labels in [AppLocalizationsId(), AppLocalizationsEn()]) {
    final language = labels.localeName;
    test('every unparameterized ARB message resolves in $language', () {
      final catalog = _catalog(language);
      final mismatches = <String>[];
      for (final MapEntry(:key, :value) in catalog.entries) {
        if (key.startsWith('@') || catalog['@$key']?['placeholders'] != null) {
          continue;
        }
        final actual = localizedMessage(labels, key);
        if (actual != value) mismatches.add(key);
      }
      expect(
        mismatches,
        isEmpty,
        reason: '${mismatches.length} catalog mismatches',
      );
    });

    test(
      'plain text and direct-only typed keys keep their fallback in $language',
      () {
        for (final key in [
          'Free-form note',
          'x',
          '',
          'retiredKey',
          'stockSummary',
        ]) {
          expect(localizedMessage(labels, key), key);
        }
        expect(labels.stockSummary(4, 3, 1), contains('4'));
        expect(labels.retryAfterSeconds(1), contains('1'));
        expect(labels.retryAfterSeconds(7), contains('7'));
      },
    );
  }

  testWidgets(
    'encoded plural and the same semantic key follow the active locale',
    (tester) async {
      const key = 'retryAfterSeconds:7';
      Future<void> render(String code) => tester.pumpWidget(
        MaterialApp(
          locale: Locale(code),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Column(
              children: [
                Text(tr(context, key)),
                Text(tr(context, 'checkoutSaving')),
              ],
            ),
          ),
        ),
      );
      await render('id');
      await tester.pumpAndSettle();
      final id = AppLocalizationsId();
      expect(find.text(id.retryAfterSeconds(7)), findsOneWidget);
      expect(find.text(id.checkoutSaving), findsOneWidget);
      await render('en');
      await tester.pumpAndSettle();
      final en = AppLocalizationsEn();
      expect(find.text(en.retryAfterSeconds(7)), findsOneWidget);
      expect(find.text(en.checkoutSaving), findsOneWidget);
      expect(find.text(id.checkoutSaving), findsNothing);
    },
  );
}
