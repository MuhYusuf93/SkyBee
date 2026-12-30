import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/employee_schema.dart';
import '../../../data/database/attendance_schema.dart';
import '../../../data/database/payroll_schema.dart';
import '../../../data/database/payroll_finance_schema.dart';
import '../../management/application/management_service.dart';
import '../data/onboarding_store.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/domain/store_profile.dart';
import '../domain/onboarding_draft.dart';
import '../../address/domain/store_address.dart';

/// Persists only whitelisted non-secret draft values. Completion is one SQL
/// transaction so failure cannot leave a usable PIN with half-applied setup.
final class OnboardingService {
  const OnboardingService(this.database, this.access, {this.completion});
  final DatabaseCoordinator database;
  final ManagementService access;

  /// An explicitly composed exploration package may atomically complete a
  /// genuine setup in an encrypted shadow. False uses the ordinary finish.
  final Future<bool> Function(int revision)? completion;
  Future<bool> get needed => database.read(OnboardingStore.needsSetup);
  Future<OnboardingProgress> load({bool forWizard = false}) =>
      database.transaction((dbTxn) async {
        await OnboardingStore.requireFresh(dbTxn);
        if ((await dbTxn.query('onboarding_progress')).isEmpty) {
          await dbTxn.insert('onboarding_progress', {
            'id': 1,
            'draft_json': const OnboardingDraft().encode(),
            'step': 1,
            'revision': 1,
            'pins_ready': 0,
            if (database.schemaVersion >= 59) 'adaptive_setup': 1,
          });
        }
        final progress = await OnboardingStore.progress(dbTxn);
        if (!forWizard || progress.adaptiveSetup) return progress;
        final draft = progress.draft;
        final changedModel = draft.taskPattern != 1;
        if (!changedModel && draft.selfManaged && progress.step != 2) {
          return progress;
        }
        // Keep the persisted step IDs used by PIN preparation and the Windows/
        // Android setup fixtures. An obsolete model step resumes on Security.
        // Prepared multi-role credentials must be recreated for the new draft.
        if (changedModel) await dbTxn.delete('onboarding_credentials');
        await dbTxn.update('onboarding_progress', {
          'draft_json': draft
              .copyWith(taskPattern: 1, selfManaged: true)
              .encode(),
          'step': changedModel || progress.step == 2 ? 3 : progress.step,
          'revision': progress.revision + 1,
          if (changedModel) ...{'pins_ready': 0, 'preparation_id': null},
        }, where: 'id=1');
        return OnboardingStore.progress(dbTxn);
      });
  Future<OnboardingProgress> save(
    OnboardingDraft value, {
    required int step,
    required int revision,
  }) => database.transaction((dbTxn) async {
    final previous = await OnboardingStore.expect(dbTxn, revision);
    value.validateBounds();
    if (step < 1 || step > 7) throw const AppError('m53SetupDraftInvalid');
    final changedPattern = value.taskPattern != previous.draft.taskPattern;
    final ready = previous.pinsReady && !changedPattern;
    final localReview =
        step == 4 && previous.adaptiveSetup && value.deferOwnerPin;
    if (step > 3 && !ready && !localReview) {
      throw const AppError('m53SetupPinsRequired');
    }
    if (step > 1) {
      value.addressParts?.validate();
      final region =
          (await dbTxn.query(
                'store_settings',
                columns: ['phone_region'],
              )).single['phone_region']
              as String;
      value.identity(region);
    }
    if (changedPattern) await dbTxn.delete('onboarding_credentials');
    await dbTxn.update('onboarding_progress', {
      'draft_json': value.encode(),
      'step': step,
      'revision': revision + 1,
      'pins_ready': ready ? 1 : 0,
      if (changedPattern) 'preparation_id': null,
    }, where: 'id=1');
    return OnboardingStore.progress(dbTxn);
  });

  Future<void> finish(int revision) async {
    if (completion != null && await completion!(revision)) {
      access.lock();
      return;
    }
    await _finish(revision);
  }

  Future<void> finishWithoutPin(int revision) =>
      _finish(revision, localOwner: true);

  Future<void> _finish(int revision, {bool localOwner = false}) => database
      .transaction((dbTxn) async {
        final current = await OnboardingStore.expect(dbTxn, revision);
        final template = current.draft.profileTemplate;
        if (localOwner
            ? !current.adaptiveSetup ||
                  (current.step != 2 &&
                      !(current.step == 4 && current.draft.deferOwnerPin)) ||
                  current.draft.taskPattern != 1 ||
                  template == null
            : !current.pinsReady || current.step != 7) {
          throw const AppError('m53SetupPinsRequired');
        }
        final region =
            (await dbTxn.query(
                  'store_settings',
                  columns: ['phone_region'],
                )).single['phone_region']
                as String;
        final identity = current.draft.identity(region);
        final address = current.draft.addressParts?.persistedJson();
        final credentials = await dbTxn.query('onboarding_credentials');
        final expected = current.draft.taskPattern == 3 ? 2 : 1;
        if (!localOwner &&
            (credentials.length != expected ||
                !credentials.any((r) => r['role'] == 'owner') ||
                (expected == 2 &&
                    !credentials.any((r) => r['role'] == 'warehouse')))) {
          throw const AppError('m53SetupPinsRequired');
        }
        for (final row
            in localOwner ? const <Map<String, Object?>>[] : credentials) {
          final values = Map<String, Object?>.from(row)..remove('role');
          await dbTxn.insert(
            row['role'] == 'owner'
                ? 'management_credentials'
                : 'warehouse_credentials',
            values,
          );
        }
        await dbTxn.update('store_settings', {
          'name': identity.name,
          'address': identity.address,
          if (StoreAddress.supports(database.schemaVersion))
            StoreAddress.column: address,
          'contact_number': identity.contact,
        }, where: 'id=1');
        final policyRevision =
            (await dbTxn.query(
                  'store_feature_policy',
                  columns: ['revision'],
                )).single['revision']
                as int;
        final profile = template == null
            ? null
            : current.draft.profileValues ??
                  StoreProfileValues.defaults(template);
        profile?.validate();
        await dbTxn.update('store_feature_policy', {
          ...current.draft.policy(policyRevision).values,
          if (profile != null) ...{
            ...profile.columns,
            if (database.schemaVersion >= employeeManagementVersion)
              'employee_management_enabled': profile.employees ? 1 : 0,
            if (database.schemaVersion >= attendanceVersion)
              'attendance_flags': profile.attendanceFlags,
            if (database.schemaVersion >= payrollVersion)
              'payroll_enabled': profile.payroll ? 1 : 0,
            if (database.schemaVersion >= payrollFinanceVersion) ...{
              'payroll_finance_enabled': profile.payrollFinance ? 1 : 0,
              'employee_analytics_enabled': profile.employeeAnalytics ? 1 : 0,
            },
            if (database.schemaVersion >= 66)
              'adaptive_pricing_flags': profile.adaptivePricing,
            'cost_visible': profile.ui.requirePurchaseCost ? 1 : 0,
            'profile_origin': template!.name,
            'profile_status':
                (current.draft.profileValues != null
                        ? StoreProfileStatus.customized
                        : template == StoreProfileTemplate.custom
                        ? StoreProfileStatus.customTemplate
                        : StoreProfileStatus.preset)
                    .name,
            'profile_template_version': StoreProfileSettings.templateVersionFor(
              database.schemaVersion,
            ),
          },
          if (localOwner) 'management_mode': 'localOwner',
          'onboarding_completed': 1,
          'revision': policyRevision + 1,
        }, where: 'id=1');
        await dbTxn.rawUpdate(
          'UPDATE management_access_epoch SET revision=revision+1 WHERE id=1',
        );
        if (profile != null) {
          await dbTxn.rawInsert(
            'INSERT OR IGNORE INTO m5_store(id,store_id) VALUES(1,?)',
            [const IdGenerator().next().value],
          );
        }
        await access.audit(dbTxn, 'onboarding_completed');
        await dbTxn.delete('onboarding_credentials');
        await dbTxn.delete('onboarding_progress');
      }, inventoryChanged: true)
      .then((_) => access.lock());
}
