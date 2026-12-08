part of 'settings_service.dart';

enum SetupHint { search, receipt, debt, reports, checklist }

typedef SetupChecklist = ({
  bool hasProducts,
  bool hasSales,
  bool hasPrinter,
  bool hasLocalBackup,
  bool hasGroups,
  bool groupsEnabled,
  bool usesPin,
  int taskPattern,
});

/// Progress derives from this workspace. A dismissal changes the local
/// tutorial preference without changing the profile or any business facts.
extension SetupGuidance on SettingsService {
  Future<bool> firstProductNeeded() async {
    if (database.schemaVersion < 59) return false;
    return database.read((db) async {
      final result = (await db.rawQuery('''
        SELECT profile_template_version > 0 AND NOT EXISTS(
          SELECT 1 FROM products WHERE is_deleted=0
        ) AS needs_product FROM store_feature_policy WHERE id=1
      ''')).single;
      return result['needs_product'] == 1;
    });
  }

  Future<SetupChecklist?> setupChecklist() async {
    if (database.schemaVersion < 59) return null;
    return database.read((db) async {
      await access.authorize(db);
      final result = (await db.rawQuery('''
        SELECT EXISTS(SELECT 1 FROM products WHERE is_deleted=0) AS products,
          EXISTS(SELECT 1 FROM sale_transactions) AS sales,
          EXISTS(SELECT 1 FROM printer_profiles) AS printer,
          EXISTS(SELECT 1 FROM local_backups) AS backups,
          EXISTS(SELECT 1 FROM product_groups WHERE archived=0) AS groups,
          product_groups_enabled, management_mode, task_pattern
        FROM store_feature_policy WHERE id=1 AND profile_template_version>0
      ''')).singleOrNull;
      await access.authorize(db);
      if (result == null) return null;
      return (
        hasProducts: result['products'] == 1,
        hasSales: result['sales'] == 1,
        hasPrinter: result['printer'] == 1,
        hasLocalBackup: result['backups'] == 1,
        hasGroups: result['groups'] == 1,
        groupsEnabled: result['product_groups_enabled'] == 1,
        usesPin: result['management_mode'] == 'pin',
        taskPattern: result['task_pattern'] as int,
      );
    });
  }

  Future<bool> setupHintVisible(SetupHint hint, {bool? dismiss}) async {
    if (database.schemaVersion < 59) return false;
    try {
      return await database.read((db) async {
        final adaptive = await db.rawQuery(
          'SELECT 1 FROM store_feature_policy WHERE id=1 AND profile_template_version>0',
        );
        if (adaptive.isEmpty) return false;
        final deviceScope = await _storeUiScope(db);
        final scope = sha256
            .convert(utf8.encode('adaptive-setup:${hint.name}:$deviceScope'))
            .toString();
        const platform = KasirPlatform();
        if (dismiss != null) {
          final flag = dismiss ? 1 : 0;
          if (kIsWeb) {
            writeBrowserPreference('store-ui:$scope', '$flag');
          } else {
            await platform.call<bool>('storeUiWrite', {
              'scope': scope,
              'flags': flag,
            });
          }
          return !dismiss;
        }
        return kIsWeb
            ? readBrowserPreference('store-ui:$scope') != '1'
            : await platform.callNullable<int>('storeUiRead', {
                    'scope': scope,
                  }) !=
                  1;
      });
    } on MissingPluginException {
      return false;
    }
  }
}
