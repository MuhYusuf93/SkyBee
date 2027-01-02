part of 'settings_service.dart';

/// Profile and legacy preference writes share the policy row and its revision.
extension StoreProfileSettings on SettingsService {
  static int templateVersionFor(int schema) => schema >= payrollFinanceVersion
      ? 7
      : schema >= payrollVersion
      ? 6
      : schema >= attendanceVersion
      ? 5
      : schema >= employeeManagementVersion
      ? 4
      : (schema >= 66 ? 3 : 2);

  Future<StoreProfile> storeProfile() async {
    await _importStoreUiPreferences();
    return database.read(_profileOn);
  }

  Future<StoreProfile> _profileOn(DatabaseExecutor db) async =>
      StoreProfile.fromRow(
        (await db.query('store_feature_policy', where: 'id=1')).single,
      );

  /// Presentation only. This does not grant drawer or audit capabilities.
  Future<bool> cashRecordingShortcutRequired() => database.schemaVersion >= 62
      ? database.read(CashDrawerLedger.shortcutRequiredOn)
      : Future.value(false);

  Future<bool> cashRecordingShortcutVisible() => database.schemaVersion < 62
      ? Future.value(true)
      : database.read((db) async {
          final row = (await db.query(
            'store_feature_policy',
            columns: ['checkout_flags'],
            where: 'id=1',
          )).single;
          final flags = row['checkout_flags'] as int;
          return flags & StoreUiPreferences.cashRecordingBit != 0 ||
              await CashDrawerLedger.shortcutRequiredOn(db);
        });

  bool _preserveLegacyProfile(
    StoreProfile current,
    StoreProfileTemplate? origin,
    StoreProfileValues values,
  ) =>
      origin == null &&
      current.origin == null &&
      mapEquals(current.values.columns, values.columns) &&
      current.values.employees == values.employees &&
      current.values.payroll == values.payroll &&
      current.values.payrollFinance == values.payrollFinance &&
      current.values.employeeAnalytics == values.employeeAnalytics &&
      current.values.attendanceFlags == values.attendanceFlags &&
      current.values.adaptivePricing == values.adaptivePricing;

  Future<StoreProfilePreview> previewStoreProfile({
    StoreProfileTemplate? template,
    StoreProfileValues? changes,
    bool reset = false,
  }) async {
    await _importStoreUiPreferences();
    return database.read((db) async {
      await access.authorize(db);
      final current = await _profileOn(db);
      final origin = reset ? current.origin : template ?? current.origin;
      if ((reset && (origin == null || changes != null || template != null)) ||
          (!reset && changes == null && template == null)) {
        throw const AppError('storeProfileChooseTemplate');
      }
      var values =
          changes ??
          StoreProfileValues.defaults(origin!, currentUi: current.values.ui);
      if (database.schemaVersion < employeeManagementVersion) {
        values = values.copyWith(employees: false);
      }
      if (database.schemaVersion < attendanceVersion) {
        values = values.copyWith(attendanceFlags: 0);
      }
      if (database.schemaVersion < payrollVersion) {
        values = values.copyWith(payroll: false);
      }
      if (database.schemaVersion < payrollFinanceVersion) {
        values = values.copyWith(
          employeeAnalytics: false,
          payrollFinance: false,
        );
      }
      if (database.schemaVersion >= 62 &&
          !values.ui.cashRecording &&
          await CashDrawerLedger.shortcutRequiredOn(db)) {
        values = values.copyWith(ui: values.ui.copyWith(cashRecording: true));
      }
      values.validate();
      if (current.values.payroll && !values.payroll) {
        await PayrollService.preflightDisable(db, database.schemaVersion);
      }
      final keepLegacy = _preserveLegacyProfile(current, origin, values);
      final status = switch ((origin, changes != null)) {
        _ when keepLegacy => current.status,
        (_, true) => StoreProfileStatus.customized,
        (StoreProfileTemplate.custom, false) =>
          StoreProfileStatus.customTemplate,
        (_, false) => StoreProfileStatus.preset,
      };
      ({int? override, int before, int after})? manualFinance;
      if (database.schemaVersion >= manualFinanceVersion &&
          (template != null || reset) &&
          changes == null) {
        final override =
            (await db.query(
                  'finance_manual_policy',
                  columns: ['flags'],
                  where: 'id=1',
                )).single['flags']
                as int?;
        manualFinance = (
          override: override,
          before: override ?? manualFinanceDefaultFlags(current.origin?.name),
          after: manualFinanceDefaultFlags(origin?.name),
        );
      }
      final preview = StoreProfilePreview(
        before: current,
        origin: origin,
        status: status,
        templateVersion: keepLegacy
            ? current.templateVersion
            : templateVersionFor(database.schemaVersion),
        values: values,
        impact: await _profileImpactOn(db, values),
        generation: database.generation,
        manualFinance: manualFinance,
        investors:
            database.schemaVersion >= investorVersion &&
                (template != null || reset) &&
                changes == null
            ? await _investorPresetPreview(db, current.origin, origin)
            : null,
      );
      await access.authorize(db);
      return preview;
    });
  }

  Future<({int? override, bool before, bool after})> _investorPresetPreview(
    DatabaseExecutor db,
    StoreProfileTemplate? before,
    StoreProfileTemplate? after,
  ) async {
    final enabled =
        (await db.query(
              'store_feature_policy',
              columns: ['investor_enabled'],
              where: 'id=1',
            )).single['investor_enabled']
            as int?;
    return (
      override: enabled,
      before: enabled == null
          ? investorDefaultEnabled(before?.name)
          : enabled == 1,
      after: enabled == null
          ? investorDefaultEnabled(after?.name)
          : enabled == 1,
    );
  }

  Future<void> applyStoreProfile(
    StoreProfilePreview preview, {
    bool preserveUnrelatedCost = false,
    ({ExpiryPreferences before, ExpiryPreferences after})? expiryPreferences,
  }) {
    final keepLegacy = _preserveLegacyProfile(
      preview.before,
      preview.origin,
      preview.values,
    );
    return database.transaction(
      (dbTxn) async {
        await access.authorize(dbTxn);
        final current = await _profileOn(dbTxn);
        if (current.revision != preview.before.revision ||
            database.generation != preview.generation ||
            (database.schemaVersion >= 62 &&
                !preview.values.ui.cashRecording &&
                await CashDrawerLedger.shortcutRequiredOn(dbTxn)) ||
            await _profileImpactOn(dbTxn, preview.values) != preview.impact) {
          throw const AppError('m53PolicyChanged');
        }
        preview.values.validate();
        if (current.values.payroll && !preview.values.payroll) {
          await PayrollService.preflightDisable(dbTxn, database.schemaVersion);
        }
        if (database.schemaVersion >= attendanceVersion &&
            preview.values.attendanceFlags != current.values.attendanceFlags) {
          await AttendanceService.preflightPolicyOn(
            dbTxn,
            preview.values.attendanceFlags,
          );
          final flags = preview.values.attendanceFlags;
          await dbTxn.rawUpdate(
            '''
            UPDATE attendance_policy SET mode=CASE
              WHEN (? & 2)=0 THEN 'free'
              WHEN mode='shift' AND (? & 4)=0 THEN 'fixed'
              ELSE mode END, revision=revision+1 WHERE id=1
          ''',
            [flags, flags],
          );
        }
        final updated = await dbTxn.update(
          'store_feature_policy',
          {
            ...preview.values.columns,
            if (database.schemaVersion >= employeeManagementVersion)
              'employee_management_enabled': preview.values.employees ? 1 : 0,
            if (database.schemaVersion >= attendanceVersion)
              'attendance_flags': preview.values.attendanceFlags,
            if (database.schemaVersion >= payrollVersion)
              'payroll_enabled': preview.values.payroll ? 1 : 0,
            if (database.schemaVersion >= payrollFinanceVersion) ...{
              'payroll_finance_enabled': preview.values.payrollFinance ? 1 : 0,
              'employee_analytics_enabled': preview.values.employeeAnalytics
                  ? 1
                  : 0,
            },
            if (database.schemaVersion >= 66)
              'adaptive_pricing_flags': preview.values.adaptivePricing,
            if (database.schemaVersion >= 62)
              'checkout_flags': preview.values.ui.checkoutFlags,
            if (!keepLegacy &&
                (!preserveUnrelatedCost ||
                    preview.before.values.ui.requirePurchaseCost !=
                        preview.values.ui.requirePurchaseCost))
              'cost_visible': preview.values.ui.requirePurchaseCost ? 1 : 0,
            'profile_origin': preview.origin?.name,
            'profile_status': preview.status.name,
            'profile_template_version': preview.templateVersion,
            'revision': current.revision + 1,
          },
          where: 'id=1 AND revision=?',
          whereArgs: [current.revision],
        );
        if (updated != 1) throw const AppError('m53PolicyChanged');
        if (expiryPreferences case final change?) {
          if (database.schemaVersion < Schema.expiryHandlingVersion ||
              !preview.values.expiry ||
              await expiryPreferencesOn(dbTxn) != change.before) {
            throw const AppError('m53PolicyChanged');
          }
          if (change.before.days != change.after.days &&
              !expiryWarningOptions.contains(change.after.days)) {
            throw const AppError('m53PolicyChanged');
          }
          await dbTxn.rawInsert(
            'INSERT OR IGNORE INTO m5_store(id,store_id) VALUES(1,?)',
            [const Uuid().v4()],
          );
          await dbTxn.update('m5_store', {
            'expiry_warning_days': change.after.days,
            'expiry_reminders_enabled': change.after.reminders ? 1 : 0,
          }, where: 'id=1');
        }
        if (database.schemaVersion >= attendanceHistoryVersion &&
            preview.values.attendanceFlags != current.values.attendanceFlags) {
          await AttendanceService.recordCalendarPolicyOn(dbTxn, access.clock);
        }
        if (preview.manualFinance case final manual?) {
          final rows = await dbTxn.update(
            'finance_manual_policy',
            {'flags': null},
            where: manual.override == null
                ? 'id=1 AND flags IS NULL'
                : 'id=1 AND flags=?',
            whereArgs: manual.override == null ? null : [manual.override!],
          );
          if (rows != 1) throw const AppError('m53PolicyChanged');
        }
        await access.audit(dbTxn, 'store_profile_changed');
        await access.authorize(dbTxn);
        access.touch();
      },
      expectedGeneration: preview.generation,
      inventoryChanged: !keepLegacy,
    );
  }

  Future<StoreProfileImpact> _profileImpactOn(
    DatabaseExecutor db,
    StoreProfileValues values,
  ) async {
    final identityConflict = switch (values.identity) {
      MemberIdentityMode.uniqueName =>
        '''
        EXISTS(SELECT 1 FROM customers peer
          WHERE peer.normalized_name=c.normalized_name AND peer.id<>c.id)
        ''',
      _ => 'c.phone_e164 IS NULL',
    };
    final result = (await db.rawQuery('''
      SELECT (SELECT COUNT(*) FROM products WHERE is_deleted=0) products,
        (SELECT COUNT(*) FROM product_groups WHERE archived=0) groups,
        (SELECT COUNT(*) FROM products
          WHERE is_deleted=0 AND stock_tracking_enabled=1 AND cost_complete=0) unknown_cost,
        (SELECT COUNT(*) FROM customers c
          WHERE c.is_deleted=0 AND ($identityConflict)) conflict_members
    ''')).single;
    return (
      products: result['products'] as int,
      groups: result['groups'] as int,
      trackedWithoutKnownCost: values.ui.requirePurchaseCost
          ? result['unknown_cost'] as int
          : 0,
      memberIdentityConflicts: result['conflict_members'] as int,
    );
  }

  /// Read the legacy platform snapshot outside SQL. Publish the whole snapshot
  /// once, conditioned on the same installation and DB generation.
  Future<void> _importStoreUiPreferences() async {
    if (database.schemaVersion < 59) {
      throw StateError('storeProfileRequiresMigration');
    }
    final snapshot = await database.read((db) async {
      final row = (await db.query(
        'store_feature_policy',
        columns: ['store_ui_flags'],
        where: 'id=1',
      )).single;
      return row['store_ui_flags'] != null
          ? null
          : (scope: await _storeUiScope(db), generation: database.generation);
    });
    if (snapshot == null) return;
    final legacy = await _readLegacyStoreUi(snapshot.scope);
    await database.transaction((dbTxn) async {
      if (snapshot.scope != await _storeUiScope(dbTxn)) {
        throw const AppError('m53PolicyChanged');
      }
      await dbTxn.update('store_feature_policy', {
        'store_ui_flags': legacy.flags,
      }, where: 'id=1 AND store_ui_flags IS NULL');
    }, expectedGeneration: snapshot.generation);
  }

  Future<void> _writeProfileUi(
    StoreUiPreferences value,
    int? expectedRevision, {
    required bool checkoutOnly,
  }) async {
    await _importStoreUiPreferences();
    await database.transaction((dbTxn) async {
      await access.authorize(dbTxn);
      final current = await _profileOn(dbTxn);
      if (expectedRevision != null && current.revision != expectedRevision) {
        throw const AppError('m53PolicyChanged');
      }
      if (database.schemaVersion >= 62 &&
          !value.cashRecording &&
          await CashDrawerLedger.shortcutRequiredOn(dbTxn)) {
        value = value.copyWith(cashRecording: true);
      }
      if (current.values.ui.flags == value.flags &&
          current.values.ui.checkoutFlags == value.checkoutFlags) {
        return;
      }
      if ((value.requirePurchaseCost &&
              !current.values.allows(StoreProfileFeature.purchaseCost)) ||
          (value.requireInitialStock &&
              !current.values.allows(StoreProfileFeature.initialStock))) {
        throw const AppError('storeProfileHiddenRequired');
      }
      await dbTxn.update(
        'store_feature_policy',
        {
          'store_ui_flags': value.flags,
          if (database.schemaVersion >= 62)
            'checkout_flags': value.checkoutFlags,
          if (current.origin != null)
            'profile_status': StoreProfileStatus.customized.name,
          if (current.status != StoreProfileStatus.migrated &&
              current.values.ui.requirePurchaseCost !=
                  value.requirePurchaseCost)
            'cost_visible': value.requirePurchaseCost ? 1 : 0,
          'revision': current.revision + 1,
        },
        where: 'id=1 AND revision=?',
        whereArgs: [current.revision],
      );
      await access.audit(dbTxn, 'store_ui_preferences_changed');
      await access.authorize(dbTxn);
      access.touch();
    }, inventoryChanged: !checkoutOnly);
  }
}
