import 'finance_correction_schema.dart';
import 'manual_finance_schema.dart';
import 'manual_finance_recovery_schema.dart';
import 'finance_settlement_schema.dart';
import 'finance_settlement_audit_schema.dart';
import 'finance_settlement_refinement_schema.dart';
import 'investor_schema.dart';
import 'business_integrity_schema.dart';
import 'business_refinement_schema.dart';
import 'finance_schema.dart';
import 'tax_schema.dart';
import 'adaptive_pricing_schema.dart';
import 'loyalty_schema.dart';
import 'payment_schema.dart';
import 'refund_instrument_schema.dart';
import 'package:sqflite/sqflite.dart';
import 'cash_drawer_schema.dart';
import 'receipt_draft_schema.dart';
import 'lan_warehouse_schema.dart';
import 'warehouse_browse_schema.dart';
import 'stocktake_schema.dart';
import 'supplier_terms_schema.dart';
import 'supplier_finance_schema.dart';
import 'supplier_returns_schema.dart';
import 'supplier_credits_schema.dart';
import 'supplier_schedule_schema.dart';
import 'product_label_schema.dart';
import 'receipt_policy_schema.dart';
import 'operational_report_schema.dart';
import 'employee_access_schema.dart';
import 'employee_schema.dart';
import 'attendance_schema.dart';
import 'payroll_schema.dart';
import 'payroll_finance_schema.dart';
import 'sale_warranty_schema.dart';
import 'sale_receipt_code_schema.dart';
import 'sale_returns_schema.dart';
import 'sale_refund_schema.dart';
import 'qris_asset_schema.dart';
import 'checkout_settlement_schema.dart';
import 'receipt_supplier_payment_schema.dart';
import 'product_supplier_schema.dart';
import 'supplier_stock_reservation_schema.dart';
import 'supplier_return_preparation_schema.dart';
import 'receipt_photo_schema.dart';
import 'purchase_history_schema.dart';
import 'warehouse_sort_schema.dart';
import 'expiry_handling_schema.dart';
import 'member_history_schema.dart';
import 'supplier_dispatch_credit_schema.dart';
import 'product_selection_schema.dart';
import 'product_group_schema.dart';
import 'store_profile_schema.dart';
import 'deep_search_schema.dart';
import 'product_units_schema.dart';
import 'product_photo_schema.dart';
import 'database_security_error.dart';
import '../../core/domain/value_types.dart';
import '../../core/domain/app_error.dart';
import '../../core/domain/contact_validation.dart';

/// Ordered, non-destructive migrations. V1 establishes relational storage;
/// V2 adds query/FK indexes. Both fresh install and upgrade use this same path.
final class Schema {
  static const businessReportsVersion = 80;
  static const businessAnalyticsVersion = 81;
  static const pinFreeManagementVersion = 93;
  static const warehouseManagedVersion = 95;
  static const expiryHandlingVersion = 96;
  static const version = expiryHandlingVersion;

  /// A withdrawn candidate and the released database both used V93. Check
  /// their actual objects before any migration or restore can reinterpret them.
  static Future<void> verifyReleaseLineage(
    DatabaseExecutor db,
    int version,
  ) async {
    if (version < pinFreeManagementVersion || version > Schema.version) return;
    final tables = (await db.rawQuery('''
      SELECT name FROM sqlite_master WHERE type='table'
      AND name IN ('management_pin_free_entry', 'product_photos')
    ''')).map((row) => row['name']).toSet();
    final pin = await db.rawQuery(
      'PRAGMA table_info(management_pin_free_entry)',
    );
    final photo = await db.rawQuery('PRAGMA table_info(product_photos)');
    final settings = await db.rawQuery('PRAGMA table_info(store_settings)');
    final photoSetting = settings
        .where((row) => row['name'] == 'product_photos_enabled')
        .singleOrNull;
    String shape(List<Map<String, Object?>> rows) => rows
        .map(
          (row) =>
              '${row['name']}:${row['type']}:${row['notnull']}:${row['pk']}',
        )
        .join(',');

    final validPin =
        tables.contains('management_pin_free_entry') &&
        shape(pin) ==
            'id:INTEGER:0:1,installation_id:TEXT:1:0,'
                'owner_enabled:INTEGER:1:0,warehouse_enabled:INTEGER:1:0,revision:INTEGER:1:0';
    final hasExpectedPhotoObjects =
        tables.contains('product_photos') &&
        shape(photo) ==
            'product_id:TEXT:1:1,asset_id:TEXT:1:0,sha256:TEXT:1:0,'
                'bytes:INTEGER:1:0,width:INTEGER:1:0,height:INTEGER:1:0' &&
        photoSetting?['type'] == 'INTEGER' &&
        photoSetting?['notnull'] == 1 &&
        photoSetting?['dflt_value'] == '0';
    final validPhotos = version >= productPhotoVersion
        ? hasExpectedPhotoObjects
        : photo.isEmpty && photoSetting == null;
    final managed = (await db.rawQuery(
      'PRAGMA table_info(products)',
    )).where((r) => r['name'] == 'last_warehouse_managed_at').singleOrNull;
    final validManaged = version < warehouseManagedVersion
        ? managed == null
        : managed?['type'] == 'INTEGER' &&
              managed?['notnull'] == 0 &&
              managed?['dflt_value'] == null;
    if (!validManaged || !validPin || !validPhotos || settings.isEmpty) {
      throw const DatabaseSecurityError('storeSchemaLineageMismatch');
    }
  }

  /// A price for one input unit. It may outlive changes to stock tracking or
  /// master packaging without becoming an inventory or checkout cost.
  static const purchaseReferenceInvalid = '''
    typeof(cost_micros)<>'integer' OR cost_micros<0 OR
    (pack_size IS NULL AND pack_label IS NOT NULL) OR
    (pack_size IS NOT NULL AND (typeof(pack_size)<>'integer' OR pack_size<=0 OR
      pack_label IS NULL OR typeof(pack_label)<>'text' OR length(trim(pack_label))=0))''';

  static Future<void> migrate(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (newVersion > version || oldVersion > newVersion) {
      throw StateError('Versi skema tidak didukung.');
    }
    await verifyReleaseLineage(db, oldVersion);
    for (var target = oldVersion + 1; target <= newVersion; target++) {
      for (final statement in switch (target) {
        1 => _tables,
        2 => _indexes,
        3 => _management,
        4 => _currency,
        5 => _cashier,
        6 => _wholesalePackaging,
        7 => _reportingCorrections,
        8 => _peripheralsAndBackup,
        9 => _productAttributes,
        10 => _managementPolicy,
        11 => _printerTransports,
        12 => _cashTender,
        13 => _spaceMaintenance,
        14 => _operational,
        15 => _storePolicy,
        16 => _separatedAccess,
        17 => _costKnowledge,
        18 => _trackingTransitions,
        19 => _onboarding,
        20 => _cashierLock,
        21 => _tenderIntent,
        22 => _members,
        23 => _productSearch,
        24 => cashDrawerSchema,
        25 => warehouseOnsSchema,
        26 => warehouseBrowseSchema,
        27 => receiptDraftSchema,
        28 => const [
          // NULL means the old draft did not capture a stock baseline. Only
          // explicit review may capture it; migration must not guess one.
          'ALTER TABLE receipt_draft_lines ADD COLUMN stock_revision INTEGER CHECK(stock_revision IS NULL OR (typeof(stock_revision)=\'integer\' AND stock_revision>=0))',
        ],
        29 => stocktakeSchema,
        30 => supplierTermsSchema,
        31 => supplierFinanceSchema,
        32 => supplierReturnsSchema,
        33 => supplierCreditsSchema,
        34 => supplierScheduleSchema,
        35 => productLabelSchema,
        36 => receiptPolicySchema,
        37 => operationalReportSchema,
        38 => employeeAccessSchema,
        39 => saleWarrantySchema,
        40 => saleReceiptCodeSchema,
        41 => saleReturnsSchema,
        42 => saleRefundSchema,
        43 => qrisAssetSchema,
        44 => checkoutSettlementSchema,
        45 => receiptSupplierPaymentSchema,
        46 => productSupplierSchema,
        47 => supplierStockReservationSchema,
        48 => supplierReturnPreparationSchema,
        49 => receiptPhotoSchema,
        50 => purchaseHistorySchema,
        51 => warehouseSortSchema,
        52 => memberHistorySchema,
        53 => const [
          'CREATE INDEX audit_log_entity ON audit_log(entity_id,action)',
        ],
        54 => supplierDispatchCreditSchema,
        55 => lanWarehouseSchema,
        56 => productSelectionSchema,
        57 => const [
          '''ALTER TABLE receipt_drafts ADD COLUMN supplier_locked INTEGER NOT NULL DEFAULT 0
            CHECK(supplier_locked IN (0,1) AND (supplier_locked=0 OR supplier_id IS NOT NULL))''',
          '''CREATE TRIGGER receipt_draft_keep_supplier BEFORE UPDATE OF supplier_id,supplier_locked ON receipt_drafts
            WHEN NEW.supplier_locked IS NOT OLD.supplier_locked
              OR (OLD.supplier_locked=1 AND NEW.supplier_id IS NOT OLD.supplier_id)
            BEGIN SELECT RAISE(ABORT,'immutable_receipt_supplier'); END''',
        ],
        58 => productGroupSchema,
        59 => storeProfileSchema,
        60 => deepSearchSchema,
        61 => deepMembershipSchema,
        62 => checkoutPreferencesSchema,
        // Keep legacy address text for all consumers and restored stores.
        63 => const [
          'ALTER TABLE store_settings ADD COLUMN address_structure TEXT',
        ],
        // All four fields retain the existing appearance on upgraded stores.
        64 => const [
          '''ALTER TABLE store_settings ADD COLUMN receipt_content_flags
            INTEGER NOT NULL DEFAULT 15
            CHECK(typeof(receipt_content_flags)='integer' AND receipt_content_flags BETWEEN 0 AND 15)''',
        ],
        65 => const [
          '''CREATE TABLE product_purchase_references(
            product_id TEXT PRIMARY KEY NOT NULL REFERENCES products(id) ON DELETE CASCADE,
            cost_micros INTEGER NOT NULL,
            pack_size INTEGER,
            pack_label TEXT,
            CHECK(NOT ($purchaseReferenceInvalid))) WITHOUT ROWID''',
        ],
        66 => adaptivePricingSchema,
        67 => const [
          'ALTER TABLE backup_schedule ADD COLUMN daily_minute INTEGER NOT NULL DEFAULT 1260 CHECK(daily_minute BETWEEN 0 AND 1439)',
          'ALTER TABLE backup_schedule ADD COLUMN snooze_hours INTEGER NOT NULL DEFAULT 3 CHECK(snooze_hours BETWEEN 1 AND 3)',
          'ALTER TABLE backup_schedule ADD COLUMN occurrence_scope TEXT',
          'ALTER TABLE backup_schedule ADD COLUMN occurrence_deadline INTEGER',
          'ALTER TABLE backup_schedule ADD COLUMN snoozed_until INTEGER',
          'ALTER TABLE backup_schedule ADD COLUMN run_requested INTEGER NOT NULL DEFAULT 0 CHECK(run_requested IN (0,1))',
          'ALTER TABLE backup_schedule ADD COLUMN retry_at INTEGER',
          'ALTER TABLE backup_schedule ADD COLUMN anchor_wall INTEGER',
          'ALTER TABLE backup_schedule ADD COLUMN anchor_elapsed INTEGER',
          'ALTER TABLE backup_schedule ADD COLUMN anchor_boot INTEGER',
        ],
        68 => productUnitsSchema,
        69 => loyaltySchema,
        70 => paymentSchema,
        71 => refundInstrumentSchema,
        72 => taxSchema,
        financeVersion => financeSchema,
        financeCorrectionVersion => financeCorrectionMigration,
        manualFinanceVersion => manualFinanceMigration,
        manualFinanceRecoveryVersion => manualFinanceRecoverySchema,
        financeSettlementVersion => financeSettlementMigration,
        financeSettlementAuditVersion => financeSettlementAuditMigration,
        financeSettlementRefinementVersion =>
          financeSettlementRefinementMigration,
        businessReportsVersion => const [
          'ALTER TABLE store_feature_policy ADD COLUMN business_report_flags INTEGER '
              "CHECK(business_report_flags IS NULL OR typeof(business_report_flags)='integer' "
              'AND business_report_flags BETWEEN 0 AND 7)',
        ],
        businessAnalyticsVersion => const [
          'ALTER TABLE store_feature_policy ADD COLUMN business_analytics_flags INTEGER '
              "CHECK(business_analytics_flags IS NULL OR typeof(business_analytics_flags)='integer' "
              'AND business_analytics_flags BETWEEN 0 AND 31)',
          '''CREATE TABLE business_monthly_targets (
            store_id TEXT NOT NULL,
            month TEXT NOT NULL CHECK(month GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]' AND substr(month,6,2) BETWEEN '01' AND '12'),
            currency TEXT NOT NULL CHECK(currency IN ('IDR','USD','MYR','EUR')),
            metric TEXT NOT NULL CHECK(metric IN ('sales','gross','expenses','funds')),
            minor INTEGER NOT NULL CHECK(typeof(minor)='integer' AND minor BETWEEN 0 AND 9000000000000
              AND (minor>0 OR metric IN ('expenses','funds'))),
            updated_at INTEGER NOT NULL,
            PRIMARY KEY(store_id,month,currency,metric)
          )''',
        ],
        investorVersion => investorMigration,
        businessIntegrityVersion => businessIntegrityMigration,
        businessRefinementVersion => businessRefinementMigration,
        employeeManagementVersion => employeeSchema,
        attendanceVersion => attendanceSchema,
        attendanceHistoryVersion => attendanceHistorySchema,
        attendanceSwapVersion => attendanceSwapSchema,
        payrollVersion => payrollSchema,
        payrollRefinementVersion => payrollRefinementSchema,
        payrollFinanceVersion => payrollFinanceMigration,
        payrollReconciliationVersion => payrollReconciliationMigration,
        pinFreeManagementVersion => const [
          '''CREATE TABLE management_pin_free_entry(
            id INTEGER PRIMARY KEY CHECK(id=1),
            installation_id TEXT NOT NULL REFERENCES installation_metadata(id),
            owner_enabled INTEGER NOT NULL CHECK(owner_enabled IN (0,1)),
            warehouse_enabled INTEGER NOT NULL CHECK(warehouse_enabled IN (0,1)),
            revision INTEGER NOT NULL CHECK(revision>=1))''',
        ],
        productPhotoVersion => productPhotoMigration,
        // Legacy updated_at includes sales. NULL preserves that uncertainty.
        warehouseManagedVersion => const [
          '''ALTER TABLE products ADD COLUMN last_warehouse_managed_at INTEGER
            CHECK(last_warehouse_managed_at IS NULL OR
              (typeof(last_warehouse_managed_at)='integer' AND last_warehouse_managed_at>=0))''',
        ],
        expiryHandlingVersion => expiryHandlingMigration,
        _ => throw StateError('Migration tidak tersedia.'),
      }) {
        await db.execute(statement);
      }
      if (target == 15 && oldVersion == 0) {
        // Only a newly created database needs onboarding. Empty upgraded stores
        // still keep their identity, credentials and previous setup lifecycle.
        await db.execute(
          'UPDATE store_feature_policy SET onboarding_completed=0 WHERE id=1',
        );
      }
      if (target == 22) {
        // Preserve all original IDs/raw contact cells, including invalid and
        // duplicate legacy phones. Only new derived metadata is populated.
        final region =
            (await db.query(
                  'store_settings',
                  columns: ['phone_region'],
                )).single['phone_region']
                as String;
        String? cursor;
        while (true) {
          final rows = await db.rawQuery(
            '''SELECT id,
            CASE WHEN typeof(phone_number)='text' AND length(phone_number)<=128
              THEN phone_number END AS old_phone FROM customers
            ${cursor == null ? '' : 'WHERE id COLLATE BINARY>?'}
            ORDER BY id COLLATE BINARY LIMIT 100''',
            [?cursor],
          );
          if (rows.isEmpty) break;
          for (final row in rows) {
            String? phone;
            try {
              phone = ContactValidation.phone(
                row['old_phone'] as String?,
                region: region,
              );
            } on AppError {
              phone = null;
            }
            await db.update(
              'customers',
              {'phone_e164': phone, 'member_phone_region': region},
              where: 'id=?',
              whereArgs: [row['id']],
            );
          }
          cursor = rows.last['id'] as String;
        }
      }
      if (target == 14) {
        // Retain original labels, use normalized stable relations for future
        // edits; immutable sale labels are deliberately not rewritten.
        String? cursor;
        while (true) {
          final rows = await db.query(
            'products',
            columns: ['id', 'shelf_location'],
            where:
                "shelf_location IS NOT NULL AND trim(shelf_location)<>'' ${cursor == null ? '' : 'AND id COLLATE BINARY>?'}",
            whereArgs: [?cursor],
            orderBy: 'id COLLATE BINARY',
            limit: 100,
          );
          if (rows.isEmpty) break;
          for (final row in rows) {
            final name = (row['shelf_location'] as String).trim();
            final normalized = normalizeName(name);
            final old = await db.query(
              'shelves',
              columns: ['id'],
              where: 'normalized_name=?',
              whereArgs: [normalized],
            );
            final id = old.isEmpty
                ? const IdGenerator().next().value
                : old.single['id'] as String;
            if (old.isEmpty) {
              await db.insert('shelves', {
                'id': id,
                'name': name,
                'normalized_name': normalized,
                'created_at': 0,
              });
            }
            await db.update(
              'products',
              {'shelf_id': id},
              where: 'id=?',
              whereArgs: [row['id']],
            );
          }
          cursor = rows.last['id'] as String;
        }
      }
    }
    if (oldVersion == 0 && newVersion >= 10) {
      await db.execute(
        "UPDATE management_policy SET session_policy='immediate' WHERE id=1",
      );
    }
    if (newVersion == version) {
      if ((await db.rawQuery('PRAGMA foreign_key_check')).isNotEmpty ||
          (await db.rawQuery('PRAGMA quick_check')).single.values.single !=
              'ok') {
        throw StateError('Migration integrity check failed');
      }
    }
    // sqflite wraps onCreate/onUpgrade in its own transaction. Never open
    // another connection/transaction inside these callbacks.
  }

  static String _id(String name) =>
      '$name TEXT PRIMARY KEY NOT NULL CHECK(length($name) = 36)';

  /// Reconstructible ranking metadata is separate from sales and from the
  /// durable cart pointer. Cache writes do not invalidate themselves.
  static final _productSearch = [
    '''CREATE TABLE cashier_search_versions(id INTEGER PRIMARY KEY CHECK(id=1),
      catalogue_epoch INTEGER NOT NULL DEFAULT 1 CHECK(typeof(catalogue_epoch)='integer' AND catalogue_epoch>0),
      sale_epoch INTEGER NOT NULL DEFAULT 1 CHECK(typeof(sale_epoch)='integer' AND sale_epoch>0))''',
    'INSERT INTO cashier_search_versions(id) VALUES(1)',
    '''CREATE TABLE cashier_popularity_window(id INTEGER PRIMARY KEY CHECK(id=1),
      cache_revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(cache_revision)='integer' AND cache_revision>=0),
      sale_epoch INTEGER NOT NULL DEFAULT 0 CHECK(typeof(sale_epoch)='integer' AND sale_epoch>=0),
      window_from INTEGER NOT NULL DEFAULT 0 CHECK(typeof(window_from)='integer' AND window_from>=0),
      window_through INTEGER NOT NULL DEFAULT 0 CHECK(typeof(window_through)='integer' AND window_through>=window_from),
      expires_at INTEGER NOT NULL DEFAULT 0 CHECK(typeof(expires_at)='integer' AND expires_at>=window_through))''',
    'INSERT INTO cashier_popularity_window(id) VALUES(1)',
    '''CREATE TABLE cashier_product_popularity(product_id TEXT PRIMARY KEY NOT NULL
      REFERENCES products(id) ON DELETE RESTRICT,
      receipts INTEGER NOT NULL CHECK(typeof(receipts)='integer' AND receipts>0),
      net_quantity INTEGER NOT NULL CHECK(typeof(net_quantity)='integer' AND net_quantity>0))''',
    for (final table in [
      'products',
      'stock_batches',
      'categories',
      'product_aliases',
    ])
      for (final event in ['INSERT', 'UPDATE', 'DELETE'])
        '''CREATE TRIGGER search_epoch_${table}_${event.toLowerCase()}
          AFTER $event ON $table BEGIN UPDATE cashier_search_versions
          SET catalogue_epoch=catalogue_epoch+1 WHERE id=1; END''',
    '''CREATE TRIGGER search_epoch_settings AFTER UPDATE OF time_zone,currency_code,currency_scale
      ON store_settings BEGIN UPDATE cashier_search_versions SET catalogue_epoch=catalogue_epoch+1 WHERE id=1; END''',
    for (final table in ['sale_transactions', 'sale_transaction_reversals'])
      '''CREATE TRIGGER search_sale_epoch_$table AFTER INSERT ON $table BEGIN
        UPDATE cashier_search_versions SET catalogue_epoch=catalogue_epoch+1,
          sale_epoch=sale_epoch+1 WHERE id=1; END''',
  ];

  /// Stable member IDs and legacy raw phones survive upgrades. Phone indexes
  /// remain nonunique because legacy collisions need explicit owner repair.
  static final _members = [
    'ALTER TABLE customers ADD COLUMN address TEXT CHECK(address IS NULL OR length(address)<=4096)',
    "ALTER TABLE customers ADD COLUMN revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)='integer' AND revision>=0)",
    "ALTER TABLE customers ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0 CHECK(typeof(updated_at)='integer' AND updated_at>=0)",
    'ALTER TABLE customers ADD COLUMN phone_e164 TEXT COLLATE BINARY CHECK(phone_e164 IS NULL OR length(phone_e164)<=24)',
    "ALTER TABLE customers ADD COLUMN member_phone_region TEXT NOT NULL DEFAULT 'ID' CHECK(length(member_phone_region)=2)",
    'ALTER TABLE customers ADD COLUMN profile_version INTEGER NOT NULL DEFAULT 0 CHECK(profile_version IN (0,1))',
    "ALTER TABLE customers ADD COLUMN visit_count INTEGER NOT NULL DEFAULT 0 CHECK(typeof(visit_count)='integer' AND visit_count>=0)",
    'ALTER TABLE cart_drafts ADD COLUMN member_intent INTEGER NOT NULL DEFAULT 0 CHECK(member_intent IN (0,1))',
    'ALTER TABLE cart_drafts ADD COLUMN member_opt_in INTEGER NOT NULL DEFAULT 0 CHECK(member_opt_in IN (0,1))',
    "ALTER TABLE cart_drafts ADD COLUMN customer_address TEXT NOT NULL DEFAULT '' CHECK(length(customer_address)<=4096)",
    'CREATE INDEX members_phone_lookup ON customers(phone_e164 COLLATE BINARY,id COLLATE BINARY)',
    'CREATE INDEX members_raw_phone_lookup ON customers(phone_number COLLATE BINARY,id COLLATE BINARY)',
    'CREATE INDEX members_frequency ON customers(is_deleted,visit_count DESC,normalized_name COLLATE BINARY,id COLLATE BINARY)',
    '''UPDATE customers SET visit_count=(SELECT COUNT(*) FROM sale_transactions s
      WHERE s.customer_id=customers.id AND NOT EXISTS(SELECT 1 FROM sale_transaction_reversals r
        WHERE r.sale_transaction_id=s.id))''',
    '''CREATE TRIGGER member_completed_visit AFTER INSERT ON sale_transactions
      WHEN NEW.customer_id IS NOT NULL BEGIN
        UPDATE customers SET visit_count=visit_count+1 WHERE id=NEW.customer_id;
      END''',
    '''CREATE TRIGGER member_reversed_visit AFTER INSERT ON sale_transaction_reversals
      BEGIN UPDATE customers SET visit_count=visit_count-1
        WHERE id=(SELECT customer_id FROM sale_transactions WHERE id=NEW.sale_transaction_id);
      END''',
    for (final event in [
      'INSERT',
      'UPDATE OF phone_e164,phone_number,profile_version',
    ])
      '''CREATE TRIGGER member_phone_${event == 'INSERT' ? 'insert' : 'update'}
        BEFORE $event ON customers WHEN NEW.profile_version=1 AND
        (NEW.phone_e164 IS NULL OR NEW.phone_number IS NOT NEW.phone_e164 OR
          EXISTS(SELECT 1 FROM customers c WHERE c.phone_e164=NEW.phone_e164 AND c.id<>NEW.id))
        BEGIN SELECT RAISE(ABORT,'invalid_member_phone'); END''',
  ];

  /// Null means a legacy amount without declared composition. Do not guess
  /// physical notes, exact-button provenance or customer intent from its value.
  static const _tenderIntent = [
    'ALTER TABLE cart_drafts ADD COLUMN tender_details_json TEXT CHECK(tender_details_json IS NULL OR length(tender_details_json)<=16384)',
    'ALTER TABLE checkout_tenders ADD COLUMN details_json TEXT CHECK(details_json IS NULL OR length(details_json)<=16384)',
  ];

  /// Cashier authorization is separate from management. A process-local grant
  /// is bound to these persisted epochs; raw PINs never enter policy/drafts.
  static const _cashierLock = [
    """CREATE TABLE cashier_lock_policy(id INTEGER PRIMARY KEY CHECK(id=1),
      enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
      screen_lock INTEGER NOT NULL DEFAULT 0 CHECK(screen_lock IN(0,1)),
      pin_source TEXT NOT NULL DEFAULT 'owner' CHECK(pin_source IN('owner','cashier')),
      revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>0),
      gate_epoch INTEGER NOT NULL DEFAULT 0 CHECK(gate_epoch>=0))""",
    'INSERT INTO cashier_lock_policy(id) VALUES(1)',
    """CREATE TABLE cashier_credentials(id INTEGER PRIMARY KEY CHECK(id=1),
      pin_verifier BLOB NOT NULL,salt BLOB NOT NULL,kdf_name TEXT NOT NULL,kdf_parameters TEXT NOT NULL,
      failed_attempts INTEGER NOT NULL DEFAULT 0 CHECK(failed_attempts>=0),
      blocked_until INTEGER NOT NULL DEFAULT 0 CHECK(blocked_until>=0),
      last_attempt_at INTEGER NOT NULL DEFAULT 0 CHECK(last_attempt_at>=0))""",
  ];

  /// Setup credentials are staged without operational authority. Only the
  /// final atomic setup commit installs them; drafts never contain PINs/codes.
  static const _onboarding = [
    """CREATE TABLE onboarding_progress(id INTEGER PRIMARY KEY CHECK(id=1),
      draft_json TEXT NOT NULL CHECK(length(draft_json)<=16384),
      step INTEGER NOT NULL CHECK(step BETWEEN 1 AND 7),
      revision INTEGER NOT NULL CHECK(revision>0),
      pins_ready INTEGER NOT NULL DEFAULT 0 CHECK(pins_ready IN(0,1)),
      preparation_id TEXT CHECK(preparation_id IS NULL OR length(preparation_id)=36))""",
    """CREATE TABLE onboarding_credentials(role TEXT PRIMARY KEY CHECK(role IN('owner','warehouse')),
      id INTEGER NOT NULL CHECK(id=1),pin_verifier BLOB NOT NULL,salt BLOB NOT NULL,
      kdf_name TEXT NOT NULL,kdf_parameters TEXT NOT NULL,recovery_verifier BLOB NOT NULL,
      failed_attempts INTEGER NOT NULL CHECK(failed_attempts=0),
      blocked_until INTEGER NOT NULL CHECK(blocked_until=0),
      last_attempt_at INTEGER NOT NULL CHECK(last_attempt_at>=0))""",
  ];

  /// No employee identities are fabricated for historical audit records. A
  /// separate verifier prevents trying one PIN against all access levels.
  static const _separatedAccess = [
    '''CREATE TABLE warehouse_credentials(
      id INTEGER PRIMARY KEY CHECK(id=1),pin_verifier BLOB NOT NULL,salt BLOB NOT NULL,
      kdf_name TEXT NOT NULL,kdf_parameters TEXT NOT NULL,recovery_verifier BLOB NOT NULL,
      failed_attempts INTEGER NOT NULL DEFAULT 0 CHECK(failed_attempts>=0),
      blocked_until INTEGER NOT NULL DEFAULT 0 CHECK(blocked_until>=0),
      last_attempt_at INTEGER NOT NULL DEFAULT 0 CHECK(last_attempt_at>=0),
      last_pin_verified_at INTEGER CHECK(last_pin_verified_at IS NULL OR last_pin_verified_at>=0),
      last_pin_clock_seen_at INTEGER CHECK(last_pin_clock_seen_at IS NULL OR last_pin_clock_seen_at>=0))''',
    '''CREATE TABLE management_access_epoch(id INTEGER PRIMARY KEY CHECK(id=1),
      revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0))''',
    'INSERT INTO management_access_epoch(id) VALUES(1)',
    "ALTER TABLE audit_log ADD COLUMN actor_role TEXT CHECK(actor_role IS NULL OR actor_role IN ('owner','warehouse'))",
  ];

  /// Compatibility defaults preserve all existing controls and product modes.
  /// Choosing a store policy later never rewrites physical balances or history.
  static const _storePolicy = [
    '''CREATE TABLE store_feature_policy(id INTEGER PRIMARY KEY CHECK(id=1),
      stock_mode TEXT NOT NULL DEFAULT 'partial' CHECK(stock_mode IN ('off','partial','all')),
      policy_enforced INTEGER NOT NULL DEFAULT 0 CHECK(policy_enforced IN (0,1)),
      task_pattern INTEGER NOT NULL DEFAULT 1 CHECK(task_pattern IN (1,2,3)),
      wholesale_visible INTEGER NOT NULL DEFAULT 1 CHECK(wholesale_visible IN (0,1)),
      packaging_visible INTEGER NOT NULL DEFAULT 1 CHECK(packaging_visible IN (0,1)),
      cost_visible INTEGER NOT NULL DEFAULT 1 CHECK(cost_visible IN (0,1)),
      barcode_visible INTEGER NOT NULL DEFAULT 1 CHECK(barcode_visible IN (0,1)),
      expiry_visible INTEGER NOT NULL DEFAULT 1 CHECK(expiry_visible IN (0,1)),
      onboarding_completed INTEGER NOT NULL DEFAULT 1 CHECK(onboarding_completed IN (0,1)),
      revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>0),
      CHECK(task_pattern<>3 OR stock_mode='all'))''',
    'INSERT INTO store_feature_policy(id) VALUES(1)',
    '''ALTER TABLE management_credentials ADD COLUMN last_pin_verified_at INTEGER
      CHECK(last_pin_verified_at IS NULL OR last_pin_verified_at>=0)''',
    '''ALTER TABLE management_credentials ADD COLUMN last_pin_clock_seen_at INTEGER
      CHECK(last_pin_clock_seen_at IS NULL OR last_pin_clock_seen_at>=0)''',
  ];

  /// Closing tracking is a scope transition, not a fictional stock count/loss.
  /// Preserve the last physical balance and each batch before excluding them
  /// from active tracked balances. Sale/receipt facts remain untouched.
  static List<String> get _trackingTransitions => [
    """CREATE TABLE stock_tracking_changes(${_id('id')},
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      operation_key TEXT NOT NULL UNIQUE,payload_hash TEXT NOT NULL,
      inventory_operation_id TEXT UNIQUE REFERENCES inventory_operations(id) ON DELETE RESTRICT,
      stock_receipt_id TEXT REFERENCES stock_receipts(id) ON DELETE RESTRICT,
      before_tracked INTEGER NOT NULL CHECK(before_tracked IN(0,1)),
      after_tracked INTEGER NOT NULL CHECK(after_tracked IN(0,1) AND after_tracked<>before_tracked),
      before_quantity INTEGER NOT NULL CHECK(before_quantity>=0),
      before_value_micros INTEGER NOT NULL CHECK(before_value_micros>=0),
      before_cost_complete INTEGER NOT NULL CHECK(before_cost_complete IN(0,1)),
      before_reference_expiry_date TEXT,after_reference_expiry_date TEXT,
      reconciled_quantity INTEGER CHECK(reconciled_quantity IS NULL OR reconciled_quantity>=0),
      after_reference_micros INTEGER CHECK(after_reference_micros IS NULL OR after_reference_micros>=0),
      after_reference_source TEXT NOT NULL CHECK(after_reference_source IN('explicit','historical','unknown')),
      zero_confirmed INTEGER NOT NULL CHECK(zero_confirmed IN(0,1)),
      stock_revision_after INTEGER NOT NULL CHECK(stock_revision_after>0),
      reason TEXT NOT NULL CHECK(length(reason)<=1000),reason_key TEXT,created_at INTEGER NOT NULL)""",
    """CREATE TABLE stock_tracking_closed_batches(
      tracking_change_id TEXT NOT NULL REFERENCES stock_tracking_changes(id) ON DELETE RESTRICT,
      stock_batch_id TEXT NOT NULL REFERENCES stock_batches(id) ON DELETE RESTRICT,
      quantity_closed INTEGER NOT NULL CHECK(quantity_closed>0),
      PRIMARY KEY(tracking_change_id,stock_batch_id))""",
    'CREATE INDEX tracking_changes_cursor ON stock_tracking_changes(product_id,created_at DESC,id COLLATE BINARY DESC)',
    for (final table in [
      'stock_tracking_changes',
      'stock_tracking_closed_batches',
    ])
      for (final action in ['update', 'delete'])
        "CREATE TRIGGER ${table}_no_$action BEFORE ${action.toUpperCase()} ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  ];

  /// Existing numeric facts stay byte-for-byte unchanged. Legacy non-null
  /// micros become a ledger projection when cost_complete=0; callers must mask
  /// them rather than treating partial/unknown costs as a zero-valued asset.
  static List<String> get _costKnowledge => [
    for (final table in [
      'products',
      'stock_receipt_items',
      'sale_transactions',
      'sale_transaction_items',
      'stock_history',
      'reference_cost_history',
    ])
      'ALTER TABLE $table ADD COLUMN cost_complete INTEGER NOT NULL DEFAULT 1 CHECK(cost_complete IN (0,1))',
    'ALTER TABLE inventory_operations ADD COLUMN before_cost_complete INTEGER NOT NULL DEFAULT 1 CHECK(before_cost_complete IN (0,1))',
    for (final suffix in ['insert', 'update']) ...[
      'DROP TRIGGER products_untracked_$suffix',
      """CREATE TRIGGER products_untracked_$suffix BEFORE ${suffix.toUpperCase()} ON products
        WHEN NEW.stock_tracking_enabled=0 AND (NEW.stock_quantity<>999 OR NEW.inventory_value_micros<>0
        OR (NEW.cost_complete=1 AND NEW.reference_cost_micros IS NULL)
        OR (NEW.cost_complete=0 AND NEW.reference_cost_micros IS NOT NULL))
        BEGIN SELECT RAISE(ABORT,'invalid_untracked_stock'); END""",
      """CREATE TRIGGER products_empty_cost_$suffix BEFORE ${suffix.toUpperCase()} ON products
        WHEN NEW.stock_tracking_enabled=1 AND NEW.stock_quantity=0 AND NEW.cost_complete<>1
        BEGIN SELECT RAISE(ABORT,'invalid_empty_valuation'); END""",
    ],
    """CREATE TABLE valuation_reconciliations(${_id('id')},
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      inventory_operation_id TEXT NOT NULL UNIQUE REFERENCES inventory_operations(id) ON DELETE RESTRICT,
      confirmed_quantity INTEGER NOT NULL CHECK(confirmed_quantity>0),
      before_complete INTEGER NOT NULL CHECK(before_complete IN (0,1)),
      before_micros INTEGER NOT NULL CHECK(before_micros>=0),
      total_micros INTEGER NOT NULL CHECK(total_micros>=0),
      reason TEXT NOT NULL CHECK(length(trim(reason))>0),created_at INTEGER NOT NULL)""",
    'CREATE INDEX valuation_history_cursor ON valuation_reconciliations(product_id,created_at DESC,id COLLATE BINARY DESC)',
    for (final action in ['update', 'delete'])
      "CREATE TRIGGER valuation_no_$action BEFORE ${action.toUpperCase()} ON valuation_reconciliations BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  ];

  /// Legacy products/sales remain tracked. Placeholder999 exists only alongside
  /// the explicit flag and zero physical valuation; it is never backfilled by
  /// guessing a product's old quantity. All financial extensions are additive.
  static List<String> get _operational => [
    'ALTER TABLE suppliers ADD COLUMN email TEXT CHECK(email IS NULL OR length(email)<=254)',
    'ALTER TABLE suppliers ADD COLUMN website TEXT CHECK(website IS NULL OR length(website)<=2048)',
    "ALTER TABLE store_settings ADD COLUMN phone_region TEXT NOT NULL DEFAULT 'ID'",
    '''CREATE TABLE shelves(${_id('id')},name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 80),
      normalized_name TEXT NOT NULL UNIQUE, is_deleted INTEGER NOT NULL DEFAULT 0 CHECK(is_deleted=0), created_at INTEGER NOT NULL)''',
    'CREATE INDEX shelves_cursor ON shelves(normalized_name COLLATE BINARY,id COLLATE BINARY)',
    'ALTER TABLE products ADD COLUMN shelf_id TEXT REFERENCES shelves(id) ON DELETE RESTRICT',
    'ALTER TABLE products ADD COLUMN stock_tracking_enabled INTEGER NOT NULL DEFAULT 1 CHECK(stock_tracking_enabled IN (0,1))',
    "ALTER TABLE products ADD COLUMN reference_cost_micros INTEGER CHECK(reference_cost_micros IS NULL OR (typeof(reference_cost_micros)='integer' AND reference_cost_micros>=0))",
    'ALTER TABLE products ADD COLUMN reference_expiry_date TEXT',
    '''CREATE TRIGGER products_untracked_insert BEFORE INSERT ON products WHEN NEW.stock_tracking_enabled=0 AND
      (NEW.stock_quantity<>999 OR NEW.inventory_value_micros<>0 OR NEW.reference_cost_micros IS NULL)
      BEGIN SELECT RAISE(ABORT,'invalid_untracked_stock'); END''',
    '''CREATE TRIGGER products_untracked_update BEFORE UPDATE ON products WHEN NEW.stock_tracking_enabled=0 AND
      (NEW.stock_quantity<>999 OR NEW.inventory_value_micros<>0 OR NEW.reference_cost_micros IS NULL)
      BEGIN SELECT RAISE(ABORT,'invalid_untracked_stock'); END''',
    '''CREATE TABLE quantity_promotions(${_id('id')},product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 100), normalized_name TEXT NOT NULL, minimum_quantity INTEGER NOT NULL CHECK(typeof(minimum_quantity)='integer' AND minimum_quantity>0),
      basis_points INTEGER NOT NULL CHECK(typeof(basis_points)='integer' AND basis_points BETWEEN 1 AND 10000),
      active INTEGER NOT NULL CHECK(active IN (0,1)), is_deleted INTEGER NOT NULL DEFAULT 0 CHECK(is_deleted IN (0,1)),
      revision INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    'CREATE UNIQUE INDEX quantity_promotion_active ON quantity_promotions(product_id) WHERE active=1 AND is_deleted=0',
    'CREATE INDEX quantity_promotions_cursor ON quantity_promotions(is_deleted,normalized_name COLLATE BINARY,id COLLATE BINARY)',
    '''CREATE TABLE reference_cost_history(${_id('id')},product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      before_micros INTEGER,after_micros INTEGER NOT NULL CHECK(after_micros>=0),created_at INTEGER NOT NULL)''',
    "CREATE TRIGGER reference_cost_no_update BEFORE UPDATE ON reference_cost_history BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
    "CREATE TRIGGER reference_cost_no_delete BEFORE DELETE ON reference_cost_history BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
    'ALTER TABLE cart_draft_items ADD COLUMN accepted_promo_json TEXT',
    'ALTER TABLE sale_transaction_items ADD COLUMN promo_snapshot_json TEXT',
    'ALTER TABLE sale_transaction_items ADD COLUMN gross_minor INTEGER CHECK(gross_minor IS NULL OR gross_minor>=0)',
    'ALTER TABLE sale_transaction_items ADD COLUMN discount_minor INTEGER NOT NULL DEFAULT 0 CHECK(discount_minor>=0)',
    'ALTER TABLE sale_transaction_items ADD COLUMN stock_tracking_snapshot INTEGER NOT NULL DEFAULT 1 CHECK(stock_tracking_snapshot IN (0,1))',
    'ALTER TABLE sale_transaction_items ADD COLUMN reference_cost_micros_snapshot INTEGER CHECK(reference_cost_micros_snapshot IS NULL OR reference_cost_micros_snapshot>=0)',
    '''CREATE TABLE low_price_preferences(currency_code TEXT PRIMARY KEY CHECK(currency_code IN ('IDR','USD','MYR','EUR')),
      threshold_minor INTEGER NOT NULL CHECK(typeof(threshold_minor)='integer' AND threshold_minor>=0),
      suppressed INTEGER NOT NULL DEFAULT 0 CHECK(suppressed IN (0,1)))''',
  ];

  /// Local scheduling evidence only, never authority portable across restore.
  static const _spaceMaintenance = [
    '''CREATE TABLE space_maintenance(id INTEGER PRIMARY KEY CHECK(id=1),
      candidate_backup TEXT, candidate_at INTEGER, last_attempt INTEGER,
      last_success INTEGER, status TEXT NOT NULL DEFAULT 'none'
        CHECK(status IN ('none','pending','running','success','skipped','error')),
      reason TEXT, before_bytes INTEGER, after_bytes INTEGER,
      page_count INTEGER, free_pages INTEGER)''',
    "INSERT INTO space_maintenance(id) VALUES(1)",
  ];

  /// New cash facts are separate/nullable for legacy sales, never inferred.
  static const _cashTender = [
    'ALTER TABLE cart_drafts ADD COLUMN cash_input INTEGER NOT NULL DEFAULT 0 CHECK(cash_input IN (0,1))',
    'ALTER TABLE cart_drafts ADD COLUMN tender_minor INTEGER CHECK(tender_minor IS NULL OR (typeof(tender_minor)=\'integer\' AND tender_minor>=0))',
    'ALTER TABLE cart_drafts ADD COLUMN tender_raw TEXT NOT NULL DEFAULT \'\' CHECK(length(tender_raw)<=24)',
    "ALTER TABLE cart_drafts ADD COLUMN tender_input_mode TEXT NOT NULL DEFAULT 'numpad' CHECK(tender_input_mode IN ('numpad','quick'))",
    """CREATE TABLE checkout_tenders(sale_transaction_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      received_minor INTEGER NOT NULL CHECK(typeof(received_minor)='integer' AND received_minor>=0),
      applied_minor INTEGER NOT NULL CHECK(typeof(applied_minor)='integer' AND applied_minor>=0),
      change_minor INTEGER NOT NULL CHECK(typeof(change_minor)='integer' AND change_minor>=0),
      debt_minor INTEGER NOT NULL CHECK(typeof(debt_minor)='integer' AND debt_minor>=0),
      CHECK(applied_minor<=received_minor AND change_minor=received_minor-applied_minor))""",
    """CREATE TRIGGER checkout_tenders_insert_guard BEFORE INSERT ON checkout_tenders WHEN NOT EXISTS(
      SELECT 1 FROM sale_transactions s WHERE s.id=NEW.sale_transaction_id
      AND NEW.applied_minor=MIN(NEW.received_minor,s.total_rupiah)
      AND NEW.debt_minor=s.total_rupiah-NEW.applied_minor)
      BEGIN SELECT RAISE(ABORT,'invalid_tender'); END""",
    "CREATE TRIGGER checkout_tenders_no_update BEFORE UPDATE ON checkout_tenders BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
    "CREATE TRIGGER checkout_tenders_no_delete BEFORE DELETE ON checkout_tenders BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
    """CREATE TABLE cash_quick_amounts(currency_code TEXT PRIMARY KEY CHECK(currency_code IN ('IDR','USD','MYR','EUR')),
      amounts_json TEXT NOT NULL CHECK(length(amounts_json)<=512))""",
  ];

  static const _managementPolicy = [
    '''CREATE TABLE management_policy(id INTEGER PRIMARY KEY CHECK(id=1),
      session_policy TEXT NOT NULL CHECK(session_policy IN ('legacy','1m','5m','15m','immediate')))''',
    "INSERT INTO management_policy(id,session_policy) VALUES(1,'legacy')",
  ];

  /// Legacy MAC profiles remain Bluetooth. An explicit transport and cursor
  /// index prevent a USB selection from borrowing another transport's profile.
  static const _printerTransports = [
    "ALTER TABLE printer_profiles ADD COLUMN transport TEXT NOT NULL DEFAULT 'bluetooth' CHECK(transport IN ('bluetooth','usb'))",
    'CREATE INDEX printer_profiles_transport_cursor ON printer_profiles(transport,device_id COLLATE BINARY)',
  ];

  /// Additive nullable metadata: old sale facts must never inherit master edits.
  static List<String> get _productAttributes => [
    for (final table in ['products', 'sale_transaction_items']) ...[
      'ALTER TABLE $table ADD COLUMN size_milli${table == 'products' ? '' : '_snapshot'} INTEGER CHECK(size_milli${table == 'products' ? '' : '_snapshot'} IS NULL OR (typeof(size_milli${table == 'products' ? '' : '_snapshot'})=\'integer\' AND size_milli${table == 'products' ? '' : '_snapshot'} BETWEEN 1 AND 999999999999))',
      'ALTER TABLE $table ADD COLUMN size_unit${table == 'products' ? '' : '_snapshot'} TEXT CHECK((size_milli${table == 'products' ? '' : '_snapshot'} IS NULL AND size_unit${table == 'products' ? '' : '_snapshot'} IS NULL) OR (size_milli${table == 'products' ? '' : '_snapshot'} IS NOT NULL AND size_unit${table == 'products' ? '' : '_snapshot'} IS NOT NULL AND size_unit${table == 'products' ? '' : '_snapshot'} IN (\'g\',\'kg\',\'ml\',\'l\')))',
      'ALTER TABLE $table ADD COLUMN shelf_location${table == 'products' ? '' : '_snapshot'} TEXT CHECK(length(shelf_location${table == 'products' ? '' : '_snapshot'})<=80)',
      'ALTER TABLE $table ADD COLUMN product_note${table == 'products' ? '' : '_snapshot'} TEXT CHECK(length(product_note${table == 'products' ? '' : '_snapshot'})<=1000)',
    ],
  ];

  /// Side effects have their own durable identities and never create financial
  /// facts. Restore clears installation-local consent, jobs and device bindings.
  static List<String> get _peripheralsAndBackup => [
    '''CREATE TABLE active_installation(id INTEGER PRIMARY KEY CHECK(id=1),
      installation_id TEXT NOT NULL REFERENCES installation_metadata(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE receipt_assets(hash TEXT PRIMARY KEY NOT NULL, bytes BLOB NOT NULL
      CHECK(length(bytes)>0 AND length(bytes)<=4194304))''',
    '''CREATE TABLE m5_store(id INTEGER PRIMARY KEY CHECK(id=1), store_id TEXT NOT NULL,
      logo_asset TEXT REFERENCES receipt_assets(hash) ON DELETE RESTRICT,
      alert_generation INTEGER NOT NULL DEFAULT 0,
      alert_summary_delivered TEXT,
      expiry_warning_days INTEGER NOT NULL DEFAULT 5 CHECK(expiry_warning_days BETWEEN 0 AND 365),
      notifications_enabled INTEGER NOT NULL DEFAULT 0 CHECK(notifications_enabled IN (0,1)))''',
    '''CREATE TABLE printer_profiles(device_id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL,
      settings_json TEXT NOT NULL, selected INTEGER NOT NULL DEFAULT 0 CHECK(selected IN (0,1)))''',
    'CREATE UNIQUE INDEX one_selected_printer ON printer_profiles(selected) WHERE selected=1',
    '''CREATE TABLE print_receipts(sale_transaction_id TEXT PRIMARY KEY NOT NULL
      REFERENCES sale_transactions(id) ON DELETE RESTRICT, snapshot_json TEXT NOT NULL)''',
    '''CREATE TRIGGER print_receipts_no_update BEFORE UPDATE ON print_receipts
      BEGIN SELECT RAISE(ABORT,'immutable_receipt'); END''',
    '''CREATE TRIGGER print_receipts_no_delete BEFORE DELETE ON print_receipts
      BEGIN SELECT RAISE(ABORT,'immutable_receipt'); END''',
    '''CREATE TABLE print_jobs(id TEXT PRIMARY KEY NOT NULL, operation_key TEXT NOT NULL UNIQUE,
      sale_transaction_id TEXT REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      device_id TEXT NOT NULL, profile_json TEXT NOT NULL, snapshot_json TEXT NOT NULL,
      status TEXT NOT NULL CHECK(status IN ('prepared','sending','submitted','failed','unknown','cancelled')),
      created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, error_code TEXT)''',
    'CREATE INDEX print_jobs_cursor ON print_jobs(created_at DESC,id COLLATE BINARY DESC)',
    '''CREATE TABLE alert_state(notification_id INTEGER PRIMARY KEY AUTOINCREMENT,
      alert_key TEXT NOT NULL UNIQUE, product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      kind TEXT NOT NULL CHECK(kind IN ('low_stock','expiry')), body_json TEXT NOT NULL,
      active INTEGER NOT NULL CHECK(active IN (0,1)), fingerprint TEXT NOT NULL,
      delivered_fingerprint TEXT, evaluation INTEGER NOT NULL DEFAULT 0)''',
    'CREATE INDEX alert_active_cursor ON alert_state(active,notification_id)',
    '''CREATE TABLE backup_runs(id TEXT PRIMARY KEY NOT NULL, operation_key TEXT NOT NULL UNIQUE,
      origin_id TEXT NOT NULL, account_id TEXT, status TEXT NOT NULL,
      started_at INTEGER NOT NULL, completed_at INTEGER, next_target INTEGER,
      error_code TEXT, remote_id TEXT, manifest_json TEXT)''',
    'ALTER TABLE backup_runs ADD COLUMN snapshot_path TEXT',
    'CREATE INDEX backup_runs_cursor ON backup_runs(started_at DESC,id COLLATE BINARY DESC)',
    '''CREATE TABLE local_backups(id TEXT PRIMARY KEY NOT NULL,created_at INTEGER NOT NULL,
      manifest_json TEXT NOT NULL,archive_path TEXT NOT NULL,sha256 TEXT NOT NULL)''',
    'CREATE INDEX local_backups_cursor ON local_backups(created_at DESC,id COLLATE BINARY DESC)',
    '''CREATE TABLE backup_schedule(id INTEGER PRIMARY KEY CHECK(id=1), next_target INTEGER,
      last_attempt INTEGER,last_success INTEGER,error_code TEXT,zone TEXT)''',
    'INSERT INTO backup_schedule(id) VALUES(1)',
  ];

  /// Provenance links do not rewrite immutable payment facts. Legacy origins
  /// are inferred only from exact checkout keys/allocations or recorded audits;
  /// unidentifiable receipts remain explicitly unknown in reporting.
  static List<String> get _reportingCorrections => [
    "ALTER TABLE sale_transaction_reversals ADD COLUMN payload_hash TEXT NOT NULL DEFAULT ''",
    'ALTER TABLE sale_transaction_reversals ADD COLUMN goods_returned INTEGER CHECK(goods_returned IS NULL OR goods_returned=1)',
    '''CREATE TABLE checkout_payment_links(
      payment_id TEXT PRIMARY KEY REFERENCES payments(id) ON DELETE RESTRICT,
      sale_transaction_id TEXT NOT NULL UNIQUE REFERENCES sale_transactions(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE receivable_payment_links(
      payment_id TEXT PRIMARY KEY REFERENCES payments(id) ON DELETE RESTRICT)''',
    '''INSERT INTO checkout_payment_links(payment_id,sale_transaction_id)
      SELECT p.id,s.id FROM payments p JOIN payment_allocations a ON a.payment_id=p.id
      JOIN sale_transactions s ON s.id=a.sale_transaction_id
      WHERE p.kind='receipt' AND p.operation_key='checkout:'||s.checkout_key
      AND p.created_at=s.created_at AND p.customer_id IS s.customer_id
      AND p.currency_code=s.currency_code AND p.currency_scale=s.currency_scale
      AND p.amount_rupiah=a.amount_rupiah
      AND p.amount_rupiah<=s.total_rupiah
      AND (SELECT COUNT(*) FROM payment_allocations x WHERE x.payment_id=p.id)=1''',
    '''INSERT INTO receivable_payment_links(payment_id)
      SELECT p.id FROM payments p WHERE p.kind='receipt'
      AND NOT EXISTS(SELECT 1 FROM checkout_payment_links l WHERE l.payment_id=p.id)
      AND EXISTS(SELECT 1 FROM audit_log a WHERE a.action='receivable_payment' AND a.entity_id=p.id)''',
    for (final table in [
      'checkout_payment_links',
      'receivable_payment_links',
    ]) ...[
      "CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
      "CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
    ],
    '''CREATE TRIGGER checkout_payment_link_valid BEFORE INSERT ON checkout_payment_links
      WHEN EXISTS(SELECT 1 FROM receivable_payment_links l WHERE l.payment_id=NEW.payment_id)
      OR NOT EXISTS(SELECT 1 FROM payments p JOIN payment_allocations a ON a.payment_id=p.id
        JOIN sale_transactions s ON s.id=a.sale_transaction_id WHERE p.id=NEW.payment_id
        AND s.id=NEW.sale_transaction_id AND p.kind='receipt'
        AND p.operation_key='checkout:'||s.checkout_key AND p.customer_id IS s.customer_id
        AND p.currency_code=s.currency_code AND p.currency_scale=s.currency_scale
        AND p.amount_rupiah=a.amount_rupiah AND p.amount_rupiah<=s.total_rupiah
        AND (SELECT COUNT(*) FROM payment_allocations x WHERE x.payment_id=p.id)=1)
      BEGIN SELECT RAISE(ABORT,'invalid_payment_origin'); END''',
    '''CREATE TRIGGER receivable_payment_link_valid BEFORE INSERT ON receivable_payment_links
      WHEN EXISTS(SELECT 1 FROM checkout_payment_links l WHERE l.payment_id=NEW.payment_id)
      OR NOT EXISTS(SELECT 1 FROM payments p WHERE p.id=NEW.payment_id AND p.kind='receipt'
        AND p.customer_id IS NOT NULL AND p.amount_rupiah=(SELECT SUM(a.amount_rupiah)
          FROM payment_allocations a WHERE a.payment_id=p.id)
        AND NOT EXISTS(SELECT 1 FROM payment_allocations a JOIN sale_transactions s
          ON s.id=a.sale_transaction_id WHERE a.payment_id=p.id AND
          (s.customer_id IS NOT p.customer_id OR s.currency_code<>p.currency_code
            OR s.currency_scale<>p.currency_scale)))
      BEGIN SELECT RAISE(ABORT,'invalid_payment_origin'); END''',
    '''CREATE TRIGGER payment_reversal_matches BEFORE INSERT ON payments
      WHEN NEW.kind='reversal' AND NOT EXISTS(SELECT 1 FROM payments p
        WHERE p.id=NEW.reverses_payment_id AND p.kind='receipt'
        AND p.customer_id IS NEW.customer_id AND p.amount_rupiah=NEW.amount_rupiah
        AND p.currency_code=NEW.currency_code AND p.currency_scale=NEW.currency_scale)
      BEGIN SELECT RAISE(ABORT,'invalid_payment_reversal'); END''',
    '''CREATE TRIGGER reversal_allocation_matches BEFORE INSERT ON payment_allocations
      WHEN (SELECT kind FROM payments WHERE id=NEW.payment_id)='reversal'
      AND NOT EXISTS(SELECT 1 FROM payments p JOIN payment_allocations a
        ON a.payment_id=p.reverses_payment_id WHERE p.id=NEW.payment_id
        AND a.sale_transaction_id=NEW.sale_transaction_id AND a.amount_rupiah=NEW.amount_rupiah)
      BEGIN SELECT RAISE(ABORT,'invalid_reversal_allocation'); END''',
    'CREATE INDEX payments_period ON payments(kind,created_at DESC,id COLLATE BINARY DESC)',
    'CREATE INDEX sale_reversals_period ON sale_transaction_reversals(created_at DESC,id COLLATE BINARY DESC)',
  ];

  /// V6 is additive: legacy receipt conversion stays unknown (NULL), while
  /// old draft/sale modes default retail. No stock/financial value is rewritten.
  static List<String> get _wholesalePackaging => [
    "ALTER TABLE products ADD COLUMN wholesale_price_minor INTEGER CHECK(wholesale_price_minor IS NULL OR (typeof(wholesale_price_minor)='integer' AND wholesale_price_minor>0))",
    'ALTER TABLE products ADD COLUMN pack_label TEXT',
    "ALTER TABLE products ADD COLUMN pack_size INTEGER CHECK(pack_size IS NULL OR (typeof(pack_size)='integer' AND pack_size>0))",
    "ALTER TABLE products ADD COLUMN base_unit_label TEXT NOT NULL DEFAULT 'pcs'",
    for (final table in ['cart_draft_items', 'sale_transaction_items'])
      "ALTER TABLE $table ADD COLUMN pricing_mode TEXT NOT NULL DEFAULT 'retail' CHECK(pricing_mode IN ('retail','wholesale'))",
    "ALTER TABLE price_history ADD COLUMN price_kind TEXT NOT NULL DEFAULT 'retail' CHECK(price_kind IN ('retail','wholesale'))",
    'ALTER TABLE price_history ADD COLUMN before_price_minor INTEGER CHECK(before_price_minor IS NULL OR before_price_minor>=0)',
    'ALTER TABLE price_history ADD COLUMN after_price_minor INTEGER CHECK(after_price_minor IS NULL OR after_price_minor>=0)',
    // Existing NOT NULL retail columns remain for compatibility. Typed nullable
    // snapshots distinguish removal from zero; wholesale readers use ONLY these.
    "ALTER TABLE stock_receipt_items ADD COLUMN input_unit TEXT CHECK(input_unit IN ('base','pack'))",
    'ALTER TABLE stock_receipt_items ADD COLUMN input_quantity INTEGER CHECK(input_quantity IS NULL OR input_quantity>0)',
    'ALTER TABLE stock_receipt_items ADD COLUMN pack_size_snapshot INTEGER CHECK(pack_size_snapshot IS NULL OR pack_size_snapshot>0)',
    'ALTER TABLE stock_receipt_items ADD COLUMN pack_label_snapshot TEXT',
    'ALTER TABLE stock_receipt_items ADD COLUMN base_unit_snapshot TEXT',
    'ALTER TABLE stock_receipt_items ADD COLUMN input_unit_cost_micros INTEGER CHECK(input_unit_cost_micros IS NULL OR input_unit_cost_micros>=0)',
    'ALTER TABLE stock_receipt_items ADD COLUMN currency_code TEXT',
    'ALTER TABLE stock_receipt_items ADD COLUMN currency_scale INTEGER',
    for (final event in ['INSERT', 'UPDATE'])
      "CREATE TRIGGER product_pack_${event.toLowerCase()} BEFORE $event ON products WHEN NOT ((NEW.pack_label IS NULL AND NEW.pack_size IS NULL) OR (NEW.pack_label IS NOT NULL AND length(trim(NEW.pack_label))>0 AND NEW.pack_size IS NOT NULL AND NEW.pack_size>0)) BEGIN SELECT RAISE(ABORT,'invalid_pack'); END",
    "CREATE TRIGGER receipt_input_guard BEFORE INSERT ON stock_receipt_items WHEN NEW.input_unit IS NOT NULL AND (NEW.base_unit_snapshot IS NULL OR typeof(NEW.input_quantity)<>'integer' OR typeof(NEW.input_unit_cost_micros)<>'integer' OR (NEW.input_unit='pack' AND typeof(NEW.pack_size_snapshot)<>'integer') OR NEW.input_quantity IS NULL OR NEW.input_unit_cost_micros IS NULL OR NEW.currency_code IS NULL OR NEW.currency_scale IS NULL OR NEW.currency_code<>(SELECT currency_code FROM stock_receipts WHERE id=NEW.stock_receipt_id) OR NEW.currency_scale<>(SELECT currency_scale FROM stock_receipts WHERE id=NEW.stock_receipt_id) OR NEW.total_cost_micros / NEW.input_quantity <> NEW.input_unit_cost_micros OR NEW.total_cost_micros % NEW.input_quantity <> 0 OR (NEW.input_unit='base' AND (NEW.quantity<>NEW.input_quantity OR NEW.pack_size_snapshot IS NOT NULL OR NEW.pack_label_snapshot IS NOT NULL)) OR (NEW.input_unit='pack' AND (NEW.pack_size_snapshot IS NULL OR NEW.pack_label_snapshot IS NULL OR NEW.quantity / NEW.input_quantity <> NEW.pack_size_snapshot OR NEW.quantity % NEW.input_quantity <> 0))) BEGIN SELECT RAISE(ABORT,'invalid_receipt_input'); END",
  ];

  /// M3 adds durable payment input/recovery pointers and a portable prefix
  /// index. Financial facts and IDR0 legacy amounts are never rewritten.
  static const _cashier = [
    "ALTER TABLE cart_drafts ADD COLUMN payment_mode TEXT NOT NULL DEFAULT 'paid' CHECK(payment_mode IN ('paid','partial','debt'))",
    'ALTER TABLE cart_drafts ADD COLUMN paid_minor INTEGER CHECK(paid_minor IS NULL OR (typeof(paid_minor)=\'integer\' AND paid_minor>=0))',
    'ALTER TABLE cart_drafts ADD COLUMN customer_id TEXT REFERENCES customers(id) ON DELETE RESTRICT',
    'ALTER TABLE cart_drafts ADD COLUMN customer_name TEXT',
    'ALTER TABLE cart_drafts ADD COLUMN customer_phone TEXT',
    'ALTER TABLE sale_transactions ADD COLUMN payload_hash TEXT',
    'ALTER TABLE payments ADD COLUMN payload_hash TEXT',
    'CREATE TABLE cashier_state(id INTEGER PRIMARY KEY CHECK(id=1), draft_id TEXT REFERENCES cart_drafts(id) ON DELETE RESTRICT)',
    'INSERT INTO cashier_state(id) VALUES(1)',
    'CREATE INDEX customers_list ON customers(is_deleted,normalized_name COLLATE BINARY,id COLLATE BINARY)',
    "CREATE INDEX stock_batches_sale_fefo ON stock_batches(product_id,COALESCE(expiry_date,'9999-99-99') COLLATE BINARY,received_at,id COLLATE BINARY)",
    'CREATE INDEX cart_drafts_recent ON cart_drafts(updated_at DESC,id COLLATE BINARY DESC)',
    '''CREATE TABLE cashier_search_terms(
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
      term TEXT COLLATE BINARY NOT NULL, priority INTEGER NOT NULL,
      PRIMARY KEY(product_id,term,priority))''',
    'CREATE INDEX cashier_terms_prefix ON cashier_search_terms(term COLLATE BINARY,priority,product_id COLLATE BINARY)',
    'CREATE TABLE cashier_search_dirty(product_id TEXT PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE)',
    'INSERT INTO cashier_search_dirty SELECT id FROM products',
    'CREATE TRIGGER cashier_product_insert AFTER INSERT ON products BEGIN INSERT OR IGNORE INTO cashier_search_dirty VALUES(NEW.id); END',
    'CREATE TRIGGER cashier_product_edit AFTER UPDATE OF name,normalized_name,compact_name,category_id,is_deleted ON products BEGIN INSERT OR IGNORE INTO cashier_search_dirty VALUES(NEW.id); END',
    'CREATE TRIGGER cashier_alias_insert AFTER INSERT ON product_aliases BEGIN INSERT OR IGNORE INTO cashier_search_dirty VALUES(NEW.product_id); END',
    'CREATE TRIGGER cashier_alias_delete AFTER DELETE ON product_aliases BEGIN INSERT OR IGNORE INTO cashier_search_dirty VALUES(OLD.product_id); END',
    'CREATE TRIGGER cashier_category_edit AFTER UPDATE ON categories BEGIN INSERT OR IGNORE INTO cashier_search_dirty SELECT id FROM products WHERE category_id=NEW.id; END',
    "CREATE TRIGGER completed_draft_guard BEFORE UPDATE ON cart_drafts WHEN OLD.state='completed' BEGIN SELECT RAISE(ABORT,'completed_draft'); END",
    "CREATE TRIGGER completed_draft_item_insert BEFORE INSERT ON cart_draft_items WHEN (SELECT state FROM cart_drafts WHERE id=NEW.draft_id)<>'active' BEGIN SELECT RAISE(ABORT,'inactive_draft'); END",
    "CREATE TRIGGER completed_draft_item_update BEFORE UPDATE ON cart_draft_items WHEN (SELECT state FROM cart_drafts WHERE id=OLD.draft_id)<>'active' BEGIN SELECT RAISE(ABORT,'inactive_draft'); END",
    "CREATE TRIGGER completed_draft_item_delete BEFORE DELETE ON cart_draft_items WHEN (SELECT state FROM cart_drafts WHERE id=OLD.draft_id)<>'active' BEGIN SELECT RAISE(ABORT,'inactive_draft'); END",
  ];

  /// Additive metadata only: old amounts are IDR whole rupiah, never x100.
  /// Legacy *_rupiah SQL names remain compatibility storage names, now minor
  /// units tied to immutable metadata; public domain values use Money.
  static List<String> get _currency => [
    "ALTER TABLE store_settings ADD COLUMN ui_language TEXT CHECK(ui_language IN ('id','en'))",
    for (final table in [
      'store_settings',
      'products',
      'stock_receipts',
      'cart_drafts',
      'sale_transactions',
      'payments',
      'stock_history',
      'price_history',
      'inventory_operations',
    ]) ...[
      "ALTER TABLE $table ADD COLUMN currency_code TEXT NOT NULL DEFAULT 'IDR' CHECK(currency_code IN ('IDR','USD','MYR','EUR'))",
      "ALTER TABLE $table ADD COLUMN currency_scale INTEGER NOT NULL DEFAULT 0 CHECK((currency_code='IDR' AND currency_scale=0) OR (currency_code IN ('USD','MYR','EUR') AND currency_scale=2))",
    ],
    "CREATE TRIGGER store_currency_guard BEFORE UPDATE OF currency_code,currency_scale ON store_settings WHEN (NEW.currency_code<>OLD.currency_code OR NEW.currency_scale<>OLD.currency_scale) AND (EXISTS(SELECT 1 FROM products) OR EXISTS(SELECT 1 FROM stock_receipts) OR EXISTS(SELECT 1 FROM sale_transactions) OR EXISTS(SELECT 1 FROM payments) OR EXISTS(SELECT 1 FROM cart_draft_items) OR EXISTS(SELECT 1 FROM stock_history) OR EXISTS(SELECT 1 FROM price_history) OR EXISTS(SELECT 1 FROM inventory_operations)) BEGIN SELECT RAISE(ABORT,'currency_requires_conversion'); END",
    for (final table in [
      'products',
      'stock_receipts',
      'cart_drafts',
      'sale_transactions',
      'payments',
      'stock_history',
      'price_history',
      'inventory_operations',
    ])
      "CREATE TRIGGER ${table}_currency_insert BEFORE INSERT ON $table WHEN NEW.currency_code<>(SELECT currency_code FROM store_settings) OR NEW.currency_scale<>(SELECT currency_scale FROM store_settings) BEGIN SELECT RAISE(ABORT,'currency_mismatch'); END",
    'ALTER TABLE stock_history ADD COLUMN reason_key TEXT',
    'ALTER TABLE price_history ADD COLUMN reason_key TEXT',
    for (final table in ['stock_history', 'price_history'])
      'DROP TRIGGER ${table}_no_update',
    "UPDATE stock_history SET reason_key='initialStock' WHERE kind='initial' AND reason='Stok awal'",
    "UPDATE stock_history SET reason_key='receiveStock' WHERE kind='receipt' AND reason='Barang masuk'",
    "UPDATE price_history SET reason_key='priceChange' WHERE reason='Perubahan harga'",
    "UPDATE price_history SET reason_key='undoPrice' WHERE reason='Urungkan harga'",
    for (final table in ['stock_history', 'price_history'])
      "CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  ];
  static String _amount(String name, {int? initial}) =>
      '$name INTEGER NOT NULL ${initial == null ? '' : 'DEFAULT $initial'} '
      'CHECK(typeof($name) = \'integer\' AND $name >= 0)';
  static String _positive(String name) =>
      '$name INTEGER NOT NULL CHECK(typeof($name) = \'integer\' AND $name > 0)';
  static String _flag(String name, int initial) =>
      '$name INTEGER NOT NULL DEFAULT $initial CHECK($name IN (0,1))';
  static const _name = 'name TEXT NOT NULL CHECK(length(trim(name)) > 0)';
  static const _normalized =
      'normalized_name TEXT COLLATE BINARY NOT NULL '
      'CHECK(length(normalized_name) > 0)';

  static List<String> get _tables => [
    '''CREATE TABLE categories (${_id('id')}, $_name, $_normalized,
      ${_flag('is_deleted', 0)}, ${_amount('created_at')})''',
    '''CREATE TABLE suppliers (${_id('id')}, $_name, $_normalized,
      contact_number TEXT, ${_flag('is_deleted', 0)}, ${_amount('created_at')})''',
    '''CREATE TABLE customers (${_id('id')}, $_name, $_normalized,
      phone_number TEXT, ${_flag('is_deleted', 0)}, ${_amount('created_at')})''',
    '''CREATE TABLE products (${_id('id')}, $_name, $_normalized,
      compact_name TEXT NOT NULL,
      sku TEXT COLLATE BINARY NOT NULL UNIQUE CHECK(length(trim(sku)) > 0),
      barcode TEXT COLLATE BINARY UNIQUE CHECK(barcode IS NULL OR length(trim(barcode)) > 0),
      category_id TEXT REFERENCES categories(id) ON DELETE RESTRICT,
      ${_amount('selling_price_rupiah')}, ${_amount('stock_quantity', initial: 0)},
      ${_amount('inventory_value_micros', initial: 0)},
      ${_amount('min_stock', initial: 5)}, ${_flag('low_stock_enabled', 1)},
      ${_flag('expiry_enabled', 0)}, ${_flag('is_deleted', 0)},
      ${_amount('revision', initial: 0)}, ${_amount('created_at')}, ${_amount('updated_at')},
      CHECK(stock_quantity > 0 OR inventory_value_micros = 0))''',
    '''CREATE TABLE product_aliases (
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      normalized_alias TEXT COLLATE BINARY NOT NULL CHECK(length(normalized_alias) > 0),
      PRIMARY KEY(product_id, normalized_alias))''',
    '''CREATE TABLE stock_receipts (${_id('id')},
      supplier_id TEXT REFERENCES suppliers(id) ON DELETE RESTRICT,
      operation_key TEXT NOT NULL UNIQUE CHECK(length(operation_key) > 0),
      ${_amount('created_at')}, note TEXT)''',
    '''CREATE TABLE stock_receipt_items (${_id('id')},
      stock_receipt_id TEXT NOT NULL REFERENCES stock_receipts(id) ON DELETE RESTRICT,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      product_name_snapshot TEXT NOT NULL, ${_positive('quantity')},
      ${_amount('unit_cost_micros')}, ${_amount('total_cost_micros')})''',
    '''CREATE TABLE stock_batches (${_id('id')},
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      stock_receipt_item_id TEXT UNIQUE REFERENCES stock_receipt_items(id) ON DELETE RESTRICT,
      ${_positive('received_quantity')}, ${_amount('remaining_quantity')},
      expiry_date TEXT CHECK(expiry_date IS NULL OR
        (length(expiry_date) = 10 AND expiry_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')),
      ${_amount('received_at')}, CHECK(remaining_quantity <= received_quantity))''',
    // Circular references are intentional: checkout creates sale and completes
    // existing draft in one dbTxn. FK checks forbid dangling recovery references.
    '''CREATE TABLE cart_drafts (${_id('id')},
      state TEXT NOT NULL DEFAULT 'active' CHECK(state IN ('active','completed','abandoned')),
      completed_sale_transaction_id TEXT UNIQUE REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      ${_amount('revision', initial: 0)}, ${_amount('created_at')}, ${_amount('updated_at')},
      CHECK((state = 'completed' AND completed_sale_transaction_id IS NOT NULL) OR
        (state != 'completed' AND completed_sale_transaction_id IS NULL)))''',
    '''CREATE TABLE cart_draft_items (
      draft_id TEXT NOT NULL REFERENCES cart_drafts(id) ON DELETE CASCADE,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      ${_positive('quantity')}, ${_amount('accepted_price_rupiah')},
      ${_amount('product_revision')}, PRIMARY KEY(draft_id, product_id))''',
    '''CREATE TABLE sale_transactions (${_id('id')},
      checkout_key TEXT NOT NULL UNIQUE CHECK(length(checkout_key) > 0),
      draft_id TEXT NOT NULL UNIQUE REFERENCES cart_drafts(id) ON DELETE RESTRICT,
      customer_id TEXT REFERENCES customers(id) ON DELETE RESTRICT,
      customer_name_snapshot TEXT, customer_phone_snapshot TEXT,
      ${_amount('created_at')}, ${_amount('total_rupiah')}, ${_amount('cost_micros')})''',
    '''CREATE TABLE sale_transaction_items (${_id('id')},
      sale_transaction_id TEXT NOT NULL REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      product_name_snapshot TEXT NOT NULL, sku_snapshot TEXT NOT NULL, barcode_snapshot TEXT,
      ${_positive('quantity')}, ${_amount('unit_price_rupiah')},
      ${_amount('total_rupiah')}, ${_amount('cost_micros')},
      UNIQUE(sale_transaction_id, product_id))''',
    '''CREATE TABLE sale_batch_allocations (${_id('id')},
      sale_transaction_item_id TEXT NOT NULL REFERENCES sale_transaction_items(id) ON DELETE RESTRICT,
      stock_batch_id TEXT NOT NULL REFERENCES stock_batches(id) ON DELETE RESTRICT,
      ${_positive('quantity')}, UNIQUE(sale_transaction_item_id, stock_batch_id))''',
    '''CREATE TABLE payments (${_id('id')},
      operation_key TEXT NOT NULL UNIQUE CHECK(length(operation_key) > 0),
      customer_id TEXT REFERENCES customers(id) ON DELETE RESTRICT,
      kind TEXT NOT NULL CHECK(kind IN ('receipt','reversal')),
      reverses_payment_id TEXT UNIQUE REFERENCES payments(id) ON DELETE RESTRICT,
      ${_positive('amount_rupiah')}, ${_amount('created_at')}, reason TEXT,
      CHECK((kind = 'receipt' AND reverses_payment_id IS NULL) OR
        (kind = 'reversal' AND reverses_payment_id IS NOT NULL AND reason IS NOT NULL AND length(trim(reason)) > 0)))''',
    '''CREATE TABLE payment_allocations (${_id('id')},
      payment_id TEXT NOT NULL REFERENCES payments(id) ON DELETE RESTRICT,
      sale_transaction_id TEXT NOT NULL REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      ${_positive('amount_rupiah')}, UNIQUE(payment_id, sale_transaction_id))''',
    '''CREATE TABLE sale_transaction_reversals (${_id('id')},
      sale_transaction_id TEXT NOT NULL UNIQUE REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      operation_key TEXT NOT NULL UNIQUE, ${_amount('created_at')},
      reason TEXT NOT NULL CHECK(length(trim(reason)) > 0))''',
    '''CREATE TABLE stock_history (${_id('id')},
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      stock_batch_id TEXT REFERENCES stock_batches(id) ON DELETE RESTRICT,
      sale_transaction_id TEXT REFERENCES sale_transactions(id) ON DELETE RESTRICT,
      stock_receipt_id TEXT REFERENCES stock_receipts(id) ON DELETE RESTRICT,
      sale_transaction_reversal_id TEXT REFERENCES sale_transaction_reversals(id) ON DELETE RESTRICT,
      reverses_history_id TEXT UNIQUE REFERENCES stock_history(id) ON DELETE RESTRICT,
      kind TEXT NOT NULL CHECK(kind IN ('initial','receipt','sale','adjustment','waste','reversal')),
      quantity_delta INTEGER NOT NULL CHECK(typeof(quantity_delta) = 'integer'),
      value_delta_micros INTEGER NOT NULL CHECK(typeof(value_delta_micros) = 'integer'),
      ${_amount('created_at')}, reason TEXT NOT NULL,
      CHECK(quantity_delta != 0 OR value_delta_micros != 0))''',
    '''CREATE TABLE price_history (${_id('id')},
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      ${_amount('before_rupiah')}, ${_amount('after_rupiah')},
      ${_amount('created_at')}, reason TEXT NOT NULL)''',
    '''CREATE TABLE store_settings (
      id INTEGER PRIMARY KEY CHECK(id = 1), name TEXT,
      time_zone TEXT NOT NULL DEFAULT 'Asia/Jakarta', address TEXT, contact_number TEXT,
      logo_path TEXT, receipt_footer TEXT,
      ${_flag('backup_enabled', 0)}, ${_flag('notifications_enabled', 0)})''',
    'INSERT INTO store_settings(id) VALUES(1)',
    '''CREATE TABLE management_credentials (
      id INTEGER PRIMARY KEY CHECK(id = 1), pin_verifier BLOB NOT NULL,
      salt BLOB NOT NULL, kdf_name TEXT NOT NULL, kdf_parameters TEXT NOT NULL,
      recovery_verifier BLOB NOT NULL, ${_amount('failed_attempts', initial: 0)},
      ${_amount('blocked_until', initial: 0)})''',
    '''CREATE TABLE installation_metadata (
      ${_id('id')}, ${_amount('created_at')})''',
    '''CREATE TABLE legal_acceptances (${_id('id')},
      installation_id TEXT NOT NULL REFERENCES installation_metadata(id) ON DELETE RESTRICT,
      document_version TEXT NOT NULL, ${_amount('accepted_at')})''',
    '''CREATE TABLE audit_log (${_id('id')},
      installation_id TEXT NOT NULL REFERENCES installation_metadata(id) ON DELETE RESTRICT,
      mode TEXT NOT NULL CHECK(mode IN ('cashier','management','system')),
      action TEXT NOT NULL, entity_id TEXT, ${_amount('created_at')})''',
    // Immutable facts are corrected by new reversal records. Migration can
    // explicitly replace these triggers if a future schema needs redaction.
    for (final table in const [
      'sale_transactions',
      'sale_transaction_items',
      'sale_batch_allocations',
      'stock_receipts',
      'stock_receipt_items',
      'payments',
      'payment_allocations',
      'sale_transaction_reversals',
      'stock_history',
      'price_history',
      'audit_log',
      'legal_acceptances',
    ]) ...[
      "CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table BEGIN SELECT RAISE(ABORT, 'immutable_fact'); END",
      "CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table BEGIN SELECT RAISE(ABORT, 'immutable_fact'); END",
    ],
  ];

  static const _indexes = [
    'CREATE INDEX products_catalog ON products(is_deleted, normalized_name COLLATE BINARY, id COLLATE BINARY)',
    'CREATE INDEX products_category ON products(category_id)',
    'CREATE INDEX product_aliases_lookup ON product_aliases(normalized_alias, product_id)',
    'CREATE INDEX sale_transactions_history ON sale_transactions(created_at DESC, id COLLATE BINARY DESC)',
    'CREATE INDEX sale_transactions_customer_history ON sale_transactions(customer_id, created_at DESC, id COLLATE BINARY DESC)',
    'CREATE INDEX sale_transaction_items_parent ON sale_transaction_items(sale_transaction_id, id)',
    'CREATE INDEX sale_transaction_items_product ON sale_transaction_items(product_id)',
    'CREATE INDEX stock_receipts_supplier ON stock_receipts(supplier_id)',
    'CREATE INDEX stock_receipt_items_receipt ON stock_receipt_items(stock_receipt_id)',
    'CREATE INDEX stock_receipt_items_product ON stock_receipt_items(product_id)',
    'CREATE INDEX stock_batches_fefo ON stock_batches(product_id, expiry_date, received_at, id)',
    'CREATE INDEX sale_batch_allocations_batch ON sale_batch_allocations(stock_batch_id)',
    'CREATE INDEX payments_customer ON payments(customer_id, created_at DESC, id DESC)',
    'CREATE INDEX payment_allocations_sale_transaction ON payment_allocations(sale_transaction_id)',
    'CREATE INDEX stock_history_product ON stock_history(product_id, created_at DESC, id DESC)',
    'CREATE INDEX stock_history_batch ON stock_history(stock_batch_id)',
    'CREATE INDEX stock_history_sale_transaction ON stock_history(sale_transaction_id)',
    'CREATE INDEX stock_history_receipt ON stock_history(stock_receipt_id)',
    'CREATE INDEX stock_history_reversal ON stock_history(sale_transaction_reversal_id)',
    'CREATE INDEX price_history_product ON price_history(product_id, created_at DESC, id DESC)',
    'CREATE INDEX draft_items_product ON cart_draft_items(product_id)',
    'CREATE INDEX legal_acceptances_installation ON legal_acceptances(installation_id)',
    'CREATE INDEX audit_log_installation ON audit_log(installation_id, created_at DESC, id DESC)',
  ];

  /// M2 only adds columns/tables. Existing IDs, snapshots and facts survive.
  static const _management = [
    "ALTER TABLE products ADD COLUMN stock_revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(stock_revision)='integer' AND stock_revision>=0)",
    "ALTER TABLE management_credentials ADD COLUMN last_attempt_at INTEGER NOT NULL DEFAULT 0 CHECK(last_attempt_at>=0)",
    '''CREATE TABLE inventory_operations (
      id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
      operation_key TEXT NOT NULL UNIQUE,
      payload_hash TEXT NOT NULL,
      kind TEXT NOT NULL CHECK(kind IN ('initial','receipt','adjustment','waste','reversal')),
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
      stock_receipt_id TEXT REFERENCES stock_receipts(id) ON DELETE RESTRICT,
      reverses_operation_id TEXT UNIQUE REFERENCES inventory_operations(id) ON DELETE RESTRICT,
      before_quantity INTEGER NOT NULL CHECK(typeof(before_quantity)='integer' AND before_quantity>=0),
      before_value_micros INTEGER NOT NULL CHECK(typeof(before_value_micros)='integer' AND before_value_micros>=0),
      stock_revision_after INTEGER NOT NULL CHECK(stock_revision_after>0),
      created_at INTEGER NOT NULL CHECK(created_at>=0))''',
    'ALTER TABLE stock_history ADD COLUMN inventory_operation_id TEXT REFERENCES inventory_operations(id) ON DELETE RESTRICT',
    'ALTER TABLE price_history ADD COLUMN product_revision_after INTEGER',
    'CREATE INDEX inventory_operations_product ON inventory_operations(product_id, stock_revision_after DESC)',
    'CREATE INDEX inventory_operations_receipt ON inventory_operations(stock_receipt_id)',
    'CREATE INDEX stock_history_operation ON stock_history(inventory_operation_id)',
    'CREATE INDEX stock_batches_list ON stock_batches(product_id,received_at DESC,id DESC)',
    'CREATE INDEX categories_list ON categories(is_deleted,normalized_name,id)',
    'CREATE INDEX suppliers_list ON suppliers(is_deleted,normalized_name,id)',
    "CREATE TRIGGER inventory_operations_no_update BEFORE UPDATE ON inventory_operations BEGIN SELECT RAISE(ABORT, 'immutable_fact'); END",
    "CREATE TRIGGER inventory_operations_no_delete BEFORE DELETE ON inventory_operations BEGIN SELECT RAISE(ABORT, 'immutable_fact'); END",
  ];
}
