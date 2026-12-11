part of 'settings_service.dart';

/// Profile and legacy preference writes share the policy row and its revision.
extension StoreProfileSettings on SettingsService {
  static const templateVersion = 1;

  Future<StoreProfile> storeProfile() async {
    await _importStoreUiPreferences();
    return database.read(_profileOn);
  }

  Future<StoreProfile> _profileOn(DatabaseExecutor db) async =>
      StoreProfile.fromRow(
        (await db.query('store_feature_policy', where: 'id=1')).single,
      );

  Future<bool> _cashAuditOn(DatabaseExecutor db) async =>
      (await db.query(
        'cash_drawer_policy',
        columns: ['mode'],
        where: 'id=1',
      )).single['mode'] ==
      'audit';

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
      var values = changes ?? StoreProfileValues.defaults(origin!);
      if (database.schemaVersion >= 62 && await _cashAuditOn(db)) {
        values = values.copyWith(ui: values.ui.copyWith(cashRecording: true));
      }
      values.validate();
      final status = switch ((origin, changes != null)) {
        (_, true) => StoreProfileStatus.customized,
        (StoreProfileTemplate.custom, false) =>
          StoreProfileStatus.customTemplate,
        (_, false) => StoreProfileStatus.preset,
      };
      final preview = StoreProfilePreview(
        before: current,
        origin: origin,
        status: status,
        templateVersion: templateVersion,
        values: values,
        impact: await _profileImpactOn(db, values),
        generation: database.generation,
      );
      await access.authorize(db);
      return preview;
    });
  }

  Future<void> applyStoreProfile(StoreProfilePreview preview) =>
      database.transaction(
        (dbTxn) async {
          await access.authorize(dbTxn);
          final current = await _profileOn(dbTxn);
          if (current.revision != preview.before.revision ||
              database.generation != preview.generation ||
              await _profileImpactOn(dbTxn, preview.values) != preview.impact) {
            throw const AppError('m53PolicyChanged');
          }
          preview.values.validate();
          final updated = await dbTxn.update(
            'store_feature_policy',
            {
              ...preview.values.columns,
              if (database.schemaVersion >= 62)
                'checkout_flags':
                    preview.values.ui.checkoutFlags |
                    (await _cashAuditOn(dbTxn)
                        ? StoreUiPreferences.cashRecordingBit
                        : 0),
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
          await access.audit(dbTxn, 'store_profile_changed');
          await access.authorize(dbTxn);
          access.touch();
        },
        expectedGeneration: preview.generation,
        inventoryChanged: true,
      );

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
      if (database.schemaVersion >= 62 && await _cashAuditOn(dbTxn)) {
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
          if (current.origin != null ||
              current.values.ui.checkoutFlags != value.checkoutFlags)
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
