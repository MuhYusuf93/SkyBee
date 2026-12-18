import 'dart:typed_data';

import '../../../core/domain/app_error.dart';
import '../../../data/database/database_coordinator.dart';
import '../../address/domain/store_address.dart';
import '../../management/application/management_service.dart';
import '../domain/printer_profile.dart';
import '../domain/receipt_content.dart';
import 'printer_settings_service.dart';
import 'receipt_layout.dart';
import 'store_logo_service.dart';

/// The sample uses saved store values and the selected printer geometry.
/// Changing an unsaved visibility option only recomposes these in memory.
final class ReceiptContentConfiguration {
  const ReceiptContentConfiguration._(
    this._store,
    this.generation,
    this.createdAt,
    this.profile,
    this.logo,
  );

  final Map<String, Object?> _store;
  final int generation, createdAt;
  final PrinterProfile profile;
  final Uint8List? logo;

  ReceiptContentPreferences get preferences =>
      ReceiptContentPreferences.fromSettings(_store);

  String? get footer => _store['receipt_footer'] as String?;

  bool keepsLegacyPostalText(ReceiptContentPreferences choice) =>
      choice.keepsLegacyPostalText(_store);

  ReceiptLayout preview(
    ReceiptContentPreferences choice, {
    required String language,
    required String exampleNumber,
    required String exampleItem,
    String? draftFooter,
  }) => ReceiptLayout.sale({
    'name': _store['name'],
    ...choice.compose(
      draftFooter == null
          ? _store
          : {..._store, 'receipt_footer': draftFooter.trim()},
    ),
    'number': exampleNumber,
    'language': language,
    'timeZone': _store['time_zone'],
    'createdAt': createdAt,
    'currency': _store['currency_code'],
    'scale': _store['currency_scale'],
    'total': 15000,
    'paid': 15000,
    'debt': 0,
    'items': [
      {'name': exampleItem, 'price': 15000, 'quantity': 1, 'total': 15000},
    ],
  }, profile);
}

/// Saves receipt display settings without rewriting store identity or receipts.
final class ReceiptContentService {
  const ReceiptContentService(this.database, this.access);
  final DatabaseCoordinator database;
  final ManagementService access;

  void _requireSupported() {
    if (!ReceiptContentPreferences.supports(database.schemaVersion)) {
      throw const AppError('m572ReceiptContentUnavailable');
    }
  }

  Future<ReceiptContentConfiguration> load() => database.read((db) async {
    await access.authorize(db);
    _requireSupported();
    final store = (await db.query(
      'store_settings',
      columns: [
        'name',
        'address',
        StoreAddress.column,
        'contact_number',
        'receipt_footer',
        'time_zone',
        'currency_code',
        'currency_scale',
        ReceiptContentPreferences.column,
      ],
      where: 'id=1',
    )).single;
    final generation = database.generation;
    final profile = await PrinterSettingsService.selectedOn(db);
    final logo = await StoreLogoService.currentOn(db);
    await access.authorize(db);
    return ReceiptContentConfiguration._(
      Map.unmodifiable(store),
      generation,
      access.clock.milliseconds,
      profile,
      logo,
    );
  });

  Future<void> save(
    ReceiptContentPreferences preferences, {
    required int expectedMask,
    required int expectedGeneration,
    ({String? expected, String value})? footerChange,
  }) {
    final grant = access.generation;
    final mask = preferences.mask;
    const column = ReceiptContentPreferences.column;
    return database.transaction((dbTxn) async {
      await access.authorize(dbTxn);
      _requireSupported();
      if (access.generation != grant ||
          !ReceiptContentPreferences.isValid(mask)) {
        throw const AppError('m572ReceiptContentChanged');
      }
      final changed = await dbTxn.update(
        'store_settings',
        {
          column: mask,
          if (footerChange != null) 'receipt_footer': footerChange.value.trim(),
        },
        where:
            'id=1 AND $column=?${footerChange == null
                ? ''
                : footerChange.expected == null
                ? ' AND receipt_footer IS NULL'
                : ' AND receipt_footer=?'}',
        whereArgs: [expectedMask, ?footerChange?.expected],
      );
      if (changed != 1) throw const AppError('m572ReceiptContentChanged');
      await access.audit(dbTxn, 'receipt_content_changed');
      await access.authorize(dbTxn);
      if (access.generation != grant) {
        throw const AppError('m572ReceiptContentChanged');
      }
    }, expectedGeneration: expectedGeneration);
  }
}
