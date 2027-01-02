import 'package:uuid/uuid.dart';
import '../../../data/database/schema.dart';
import '../../../core/time/store_clock.dart';
import '../../../core/domain/value_types.dart' show CalendarDate;
import '../domain/expiry_preferences.dart';
import '../../../data/database/manual_finance_schema.dart';
import '../../../data/database/investor_schema.dart';
import '../../../data/database/employee_schema.dart';
import '../../../data/database/attendance_schema.dart';
import '../../../data/database/payroll_schema.dart';
import '../../../data/database/payroll_finance_schema.dart';
import '../../payroll/application/payroll_service.dart';
import '../../attendance/application/attendance_service.dart';
import '../../address/domain/store_address.dart';
import '../../../core/domain/app_error.dart';
import 'package:dlibphonenumber/dlibphonenumber.dart';
import '../../../core/money/money.dart';
import '../../../data/database/database_coordinator.dart';
import '../../management/application/management_service.dart';
import '../domain/store_feature_policy.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'dart:convert';
import '../../../data/database/product_photo_schema.dart';
import 'package:crypto/crypto.dart';
import '../domain/store_ui_preferences.dart';
import '../domain/store_profile.dart';
import 'package:flutter/foundation.dart';
import '../../../core/platform/browser_tools.dart';
import '../../cash_drawer/application/cash_drawer_ledger.dart';

part 'store_profile_settings.dart';
part 'setup_guidance.dart';

/// Basic store forms only. Printer/logo/Drive/consent remain their milestones.
final class SettingsService {
  const SettingsService(this.database, this.access);
  final DatabaseCoordinator database;
  final ManagementService access;

  // The private preference is keyed by installation so a different store or
  // a reset starts with compatible defaults. It is outside the business schema.
  Future<String> _storeUiScope(DatabaseExecutor db) async {
    final hasPointer = (await db.rawQuery(
      "SELECT 1 FROM sqlite_master "
      "WHERE type='table' AND name='active_installation'",
    )).isNotEmpty;
    final active = hasPointer
        ? ((await db.query(
                'active_installation',
                where: 'id=1',
              )).singleOrNull?['installation_id']
              as String?)
        : null;
    final id =
        active ??
        (await db.query(
              'installation_metadata',
              columns: ['id'],
              limit: 2,
            )).singleOrNull?['id']
            as String? ??
        '';
    if (id.isEmpty) throw const AppError('m3OperationFailed');
    return sha256.convert(utf8.encode(id)).toString();
  }

  Future<bool> profileAllows(StoreProfileFeature feature) => database.read(
    (db) => profileAllowsOn(db, database.schemaVersion, feature),
  );

  /// Evaluate this on the writer's transaction when starting a new optional
  /// workflow. Previously saved facts and drafts retain their normal paths.
  static Future<bool> profileAllowsOn(
    DatabaseExecutor db,
    int schemaVersion,
    StoreProfileFeature feature,
  ) async {
    if (schemaVersion < 59) return true;
    final row = (await db.query(
      'store_feature_policy',
      columns: ['profile_features'],
      where: 'id=1',
    )).single;
    return (row['profile_features'] as int) & (1 << feature.index) != 0;
  }

  Future<StoreUiPreferences> storeUiPreferences() async {
    if (database.schemaVersion >= 59) return (await storeProfile()).values.ui;
    return _readLegacyStoreUi(await database.read(_storeUiScope));
  }

  Future<StoreUiPreferences> _readLegacyStoreUi(String scope) async {
    try {
      final flags = kIsWeb
          ? int.tryParse(readBrowserPreference('store-ui:$scope') ?? '')
          : await const KasirPlatform().callNullable<int>('storeUiRead', {
              'scope': scope,
            });
      return flags == null
          ? const StoreUiPreferences()
          : StoreUiPreferences.fromFlags(flags);
    } on MissingPluginException {
      return const StoreUiPreferences();
    }
  }

  Future<void> saveStoreUiPreferences(
    StoreUiPreferences value, {
    int? expectedRevision,
    bool checkoutOnly = false,
  }) {
    if (database.schemaVersion >= 59) {
      return _writeProfileUi(
        value,
        expectedRevision,
        checkoutOnly: checkoutOnly,
      );
    }
    return database.read((db) async {
      await access.authorize(db);
      final scope = await _storeUiScope(db);
      await access.authorize(db);
      if (kIsWeb) {
        writeBrowserPreference('store-ui:$scope', value.flags.toString());
        access.touch();
        return;
      }
      final saved = await const KasirPlatform().call<bool>('storeUiWrite', {
        'scope': scope,
        'flags': value.flags,
      });
      if (!saved) throw const AppError('m3OperationFailed');
      access.touch();
    });
  }

  /// Only presentation switches are public. Protected configuration edits and
  /// previews still authorize before and after the serialized database read.
  Future<StoreFeaturePolicy> featurePolicy() => database.read(policyOn);
  static Future<StoreFeaturePolicy> policyOn(DatabaseExecutor db) async {
    final version =
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    if (version < 15) return const StoreFeaturePolicy();
    return StoreFeaturePolicy.fromRow(
      (await db.query('store_feature_policy', where: 'id=1')).single,
    );
  }

  Future<CalendarDate> storeCalendarToday() =>
      database.read((db) => storeCalendarTodayOn(db, access.clock));

  static Future<CalendarDate> storeCalendarTodayOn(
    DatabaseExecutor db,
    StoreClock clock,
  ) async {
    final store = (await db.query(
      'store_settings',
      columns: ['time_zone'],
      where: 'id=1',
    )).single;
    return clock.today(store['time_zone'] as String);
  }

  Future<ExpiryPreferences> expiryPreferences() => database.read((db) async {
    await access.authorize(db);
    final value = await expiryPreferencesOn(db);
    await access.authorize(db);
    return value;
  });

  Future<bool> hasRecordedExpiry() => database.read((db) async {
    await access.authorize(db);
    final result =
        (await db.rawQuery('''
      SELECT EXISTS(SELECT 1 FROM stock_batches
        WHERE expiry_date IS NOT NULL AND remaining_quantity>0)
      OR EXISTS(SELECT 1 FROM products WHERE is_deleted=0
        AND stock_tracking_enabled=0 AND reference_expiry_date IS NOT NULL)
      OR EXISTS(SELECT 1 FROM receipt_draft_lines l JOIN receipt_drafts d
        ON d.id=l.draft_id WHERE d.status='draft' AND l.expiry_date IS NOT NULL) AS found
      ''')).single['found'] ==
        1;
    await access.authorize(db);
    return result;
  });

  static Future<StockPolicyImpact> _impactOn(DatabaseExecutor db) async {
    final row = (await db.rawQuery(
      '''SELECT
      COALESCE(SUM(stock_tracking_enabled=1),0) AS tracked,
      COALESCE(SUM(stock_tracking_enabled=0),0) AS untracked FROM products''',
    )).single;
    return StockPolicyImpact(row['tracked'] as int, row['untracked'] as int);
  }

  Future<StockPolicyImpact> stockPolicyImpact() => database.read((db) async {
    await access.authorize(db);
    final result = await _impactOn(db);
    await access.authorize(db);
    return result;
  });

  /// Compare-and-swap protects a preview from concurrent configuration changes.
  /// Conflicting products must use audited stock reconciliation first; changing
  /// a display preference is never permission to discard stock or expiry facts.
  Future<void> saveFeaturePolicy(StoreFeaturePolicy value) =>
      database.transaction((dbTxn) async {
        await access.authorize(dbTxn);
        if (database.schemaVersion < 15) {
          throw StateError('storePolicyRequiresMigration');
        }
        final current = await policyOn(dbTxn);
        if (current.revision != value.revision) {
          throw const AppError('m53PolicyChanged');
        }
        if (value.taskPattern != current.taskPattern) {
          throw const AppError('m53RoleSetupRequired');
        }
        if (value.taskPattern == 3 &&
            (!value.enforced || value.stockMode != StockMode.all)) {
          throw const AppError('m53StockModeConflict');
        }
        if (!value.cost && database.schemaVersion < 17) {
          throw const AppError('m53UnknownCostPending');
        }
        if (value.enforced &&
            (await _impactOn(dbTxn)).conflicts(value.stockMode) != 0) {
          throw const AppError('m53StockReconciliationRequired');
        }
        final profileFieldsChanged =
            value.wholesale != current.wholesale ||
            value.packaging != current.packaging ||
            value.cost != current.cost ||
            value.barcode != current.barcode ||
            value.expiry != current.expiry ||
            value.warranty != current.warranty ||
            value.productGroups != current.productGroups ||
            value.productVariants != current.productVariants ||
            value.productMultiSize != current.productMultiSize;
        final customized =
            database.schemaVersion >= 59 &&
            profileFieldsChanged &&
            (await dbTxn.query(
                  'store_feature_policy',
                  columns: ['profile_origin'],
                  where: 'id=1',
                )).single['profile_origin'] !=
                null;
        await dbTxn.update('store_feature_policy', {
          ...value.values,
          if (customized) 'profile_status': StoreProfileStatus.customized.name,
          if (database.schemaVersion >= 39)
            'warranty_visible': value.warranty ? 1 : 0,
          if (database.schemaVersion >= 58) ...{
            'product_groups_enabled': value.productGroups ? 1 : 0,
            'product_variants_enabled': value.productVariants ? 1 : 0,
            'product_multi_size_enabled': value.productMultiSize ? 1 : 0,
          },
          'revision': current.revision + 1,
        }, where: 'id=1');
        await access.audit(dbTxn, 'store_feature_policy_changed');
        await access.authorize(dbTxn);
        access.touch();
      }, inventoryChanged: true);

  /// Public phone entry metadata only, independent of UI language/currency.
  Future<String> phoneRegion() => database.read(
    (db) async => database.schemaVersion < 14
        ? 'ID'
        : (await db.query(
                'store_settings',
                columns: ['phone_region'],
              )).single['phone_region']
              as String,
  );

  Future<({int threshold, bool suppressed})> lowPricePreference(
    String currency,
  ) => database.read((db) async {
    await access.authorize(db, capability: ManagementCapability.inventory);
    CurrencyPolicy.forCode(currency);
    final rows = await db.query(
      'low_price_preferences',
      where: 'currency_code=?',
      whereArgs: [currency],
    );
    await access.authorize(db, capability: ManagementCapability.inventory);
    return (
      threshold: rows.isEmpty
          ? (currency == 'IDR' ? 100 : 1)
          : rows.single['threshold_minor'] as int,
      suppressed: rows.isNotEmpty && rows.single['suppressed'] == 1,
    );
  });

  Future<void> saveLowPricePreference(
    String currency,
    int threshold, {
    bool suppressed = false,
  }) => database.transaction((dbTxn) async {
    await access.authorize(dbTxn);
    CurrencyPolicy.forCode(currency);
    if (threshold < 0) throw const AppError('m52LowPriceThreshold');
    await dbTxn.rawInsert(
      '''INSERT INTO low_price_preferences(currency_code,threshold_minor,suppressed)
      VALUES(?,?,?) ON CONFLICT(currency_code) DO UPDATE SET threshold_minor=excluded.threshold_minor,suppressed=excluded.suppressed''',
      [currency, threshold, suppressed ? 1 : 0],
    );
    await access.audit(dbTxn, 'low_price_preference_changed');
    await access.authorize(dbTxn);
    access.touch();
  });

  /// Public receipt/header presentation; no protected financial/settings write.
  Future<Map<String, Object?>> cashierInfo() => database.read(
    (db) async => Map.unmodifiable(
      (await db.query(
        'store_settings',
        columns: ['name', 'time_zone'],
        where: 'id=1',
      )).single,
    ),
  );

  /// Public presentation context, including the authoritative store calendar.
  /// This projection never grants permission to edit protected store settings.
  Future<Map<String, Object?>> preferences() => database.read(
    (db) async => Map.unmodifiable(
      (await db.query(
        'store_settings',
        columns: [
          if (database.schemaVersion >= productPhotoVersion)
            'product_photos_enabled',
          'ui_language',
          'currency_code',
          'currency_scale',
          'time_zone',
        ],
      )).single,
    ),
  );

  /// Public UI preference only; no management authorization or business edit.
  Future<void> setLanguage(String language) =>
      database.transaction((dbTxn) async {
        if (!['id', 'en'].contains(language)) throw ArgumentError('Language');
        await dbTxn.update('store_settings', {
          'ui_language': language,
        }, where: 'id=1');
      }, inventoryChanged: true);

  /// Every product has an explicit currency-bound price, including zero. Never
  /// retag it; only non-financial masters/empty draft headers permit a change.
  Future<void> setCurrency(String code) => database.transaction((dbTxn) async {
    await access.authorize(dbTxn);
    final policy = CurrencyPolicy.forCode(code);
    final settings = (await dbTxn.query('store_settings')).single;
    if (settings['currency_code'] == code) return;
    if (await _currencyLocked(dbTxn)) {
      throw const AppError('currencyConversionRequired');
    }
    await dbTxn.update('store_settings', {
      'currency_code': code,
      'currency_scale': policy.scale,
    }, where: 'id=1');
    for (final table in ['cart_drafts']) {
      await dbTxn.update(table, {
        'currency_code': code,
        'currency_scale': policy.scale,
      });
    }
    await access.audit(dbTxn, 'currency_changed');
    await access.authorize(dbTxn);
    access.touch();
  });
  Future<bool> _currencyLocked(DatabaseExecutor db) async {
    final financial = await db.rawQuery('''SELECT
      EXISTS(SELECT 1 FROM products) OR
      EXISTS(SELECT 1 FROM stock_receipts) OR EXISTS(SELECT 1 FROM sale_transactions) OR
      EXISTS(SELECT 1 FROM payments) OR EXISTS(SELECT 1 FROM cart_draft_items) OR
      EXISTS(SELECT 1 FROM stock_history) OR EXISTS(SELECT 1 FROM price_history) OR
      EXISTS(SELECT 1 FROM inventory_operations)
      ${database.schemaVersion >= 70 ? r'''OR EXISTS(SELECT 1 FROM payment_methods WHERE fee_rule IS NOT NULL)
      OR COALESCE((SELECT json_extract(definition,'$.enabled') FROM administration_rules ORDER BY revision DESC LIMIT 1),0)''' : ''}
      ${database.schemaVersion >= payrollVersion ? '''OR EXISTS(SELECT 1 FROM payroll_rates)
      OR EXISTS(SELECT 1 FROM payroll_components) OR EXISTS(SELECT 1 FROM payroll_slips)
      OR EXISTS(SELECT 1 FROM payroll_advances)''' : ''} AS present''');
    return financial.single['present'] == 1;
  }

  /// Local Settings history follows the installation and workspace. The
  /// hashed scope and history are never written to the store database.
  Future<String> settingsSearchScope() => database.read((db) async {
    final grant = access.generation;
    await access.authorize(db);
    final workspace = database.databasePath;
    final identity = await _storeUiScope(db);
    await access.authorize(db);
    if (grant != access.generation) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    return sha256
        .convert(utf8.encode('settings-search:$workspace:$identity'))
        .toString();
  });

  /// Tour progress belongs to this installation and is never restored with a
  /// business database. Both read and write require the owner capability.
  Future<bool> operatingModelTourSeen({
    bool complete = false,
  }) => database.read((db) async {
    final grant = access.generation;
    await access.authorize(db);
    final scope = sha256
        .convert(utf8.encode('operating-model-tour:${await _storeUiScope(db)}'))
        .toString();
    await access.authorize(db);
    if (grant != access.generation) {
      throw const AppError('sessionLockedEnterPinAgain');
    }
    if (kIsWeb) {
      if (complete) writeBrowserPreference('store-ui:$scope', '1');
      return readBrowserPreference('store-ui:$scope') == '1';
    }
    const platform = KasirPlatform();
    if (complete) {
      return platform.call<bool>('storeUiWrite', {'scope': scope, 'flags': 1});
    }
    return await platform.callNullable<int>('storeUiRead', {'scope': scope}) ==
        1;
  });

  Future<Map<String, Object?>> load() async {
    access.requireAccess();
    return database.read((db) async {
      // The session may have been revoked while this read waited in queue.
      await access.authorize(db);
      final value = Map<String, Object?>.unmodifiable({
        ...(await db.query('store_settings')).single,
        'currency_locked': await _currencyLocked(db),
      });
      await access.authorize(db);
      return value;
    });
  }

  Future<String?> storeName() => database.read(
    (db) async =>
        (await db.query('store_settings', columns: ['name'])).single['name']
            as String?,
  );
  Future<void> save({
    required String name,
    required String zone,
    String? address,
    StoreAddress? addressParts,
    String? contact,
    String? footer,
    bool preserveReceiptFooter = false,
    String? phoneRegion,
  }) => database.transaction((dbTxn) async {
    await access.authorize(dbTxn);
    if (name.trim().isEmpty) throw const AppError('storeNameIsRequired');
    final region = phoneRegion?.trim().toUpperCase();
    if (region != null &&
        !PhoneNumberUtil.instance.supportedRegions.contains(region)) {
      throw const AppError('m52PhoneRegion');
    }
    try {
      access.clock.validateZone(zone.trim());
    } catch (_) {
      throw const AppError('unknownTimeZoneExampleAsiaJakarta');
    }
    var displayAddress = address?.trim();
    final addressColumns = <String, Object?>{};
    if (StoreAddress.supports(database.schemaVersion)) {
      if (addressParts != null) {
        final serialized = addressParts.persistedJson();
        displayAddress = addressParts.formatted;
        addressColumns[StoreAddress.column] = serialized;
      } else {
        // A legacy caller can update other settings without losing selected
        // regions, or change free text and retire the superseded structure.
        final current = (await dbTxn.query(
          'store_settings',
          columns: ['address', StoreAddress.column],
          where: 'id=1',
        )).single;
        if (address == current['address']) {
          displayAddress = address;
        } else if (displayAddress != current['address']) {
          addressColumns[StoreAddress.column] = null;
        }
      }
    }
    final previousZone = database.schemaVersion >= attendanceHistoryVersion
        ? (await dbTxn.query(
                'store_settings',
                columns: ['time_zone'],
                where: 'id=1',
              )).single['time_zone']
              as String
        : null;
    await dbTxn.update('store_settings', {
      'name': name.trim(),
      'time_zone': zone.trim(),
      'address': displayAddress,
      ...addressColumns,
      'contact_number': contact?.trim(),
      if (!preserveReceiptFooter) 'receipt_footer': footer?.trim(),
      if (region != null && database.schemaVersion >= 14)
        'phone_region': region,
    }, where: 'id=1');
    if (previousZone != null && previousZone != zone.trim()) {
      await AttendanceService.recordCalendarPolicyOn(
        dbTxn,
        access.clock,
        previousZone: previousZone,
      );
    }
    await access.audit(dbTxn, 'settings_changed');
    await access.authorize(dbTxn);
    access.touch();
  }, inventoryChanged: true);
}
