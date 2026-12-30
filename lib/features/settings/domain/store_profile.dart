import '../../../core/domain/app_error.dart';
import 'store_feature_policy.dart';
import '../../pricing/domain/adaptive_pricing_features.dart';
import '../../attendance/domain/work_attendance.dart';
import 'store_ui_preferences.dart';

enum StoreProfileTemplate { simple, growing, advanced, custom }

enum StoreProfileStatus { migrated, preset, customized, customTemplate }

/// The legacy choice remains in force until an owner applies a new profile.
enum MemberIdentityMode { legacyPhone, uniqueName, requiredPhone }

/// Optional capabilities without a legacy SQL or UI preference.
enum StoreProfileFeature {
  categories,
  suppliers,
  singleSize,
  purchaseCost,
  initialStock,
  promotions,
  shelves,
  cashAudit,
  advancedStocktake,
  supplierFinance,
}

/// Immutable comparison values for the full profile-owned configuration.
/// Stock, tasks, security, and hardware preferences belong to their services.
final class StoreProfileValues {
  StoreProfileValues({
    required this.wholesale,
    required this.packaging,
    required this.barcode,
    required this.expiry,
    required this.warranty,
    required this.groups,
    required this.variants,
    required this.multipleSizes,
    required this.ui,
    required this.identity,
    required Iterable<StoreProfileFeature> features,
    this.adaptivePricing = 0,
    this.employees = false,
    this.attendanceFlags = 0,
    this.payroll = false,
    this.employeeAnalytics = false,
    this.payrollFinance = false,
  }) : features = Set.unmodifiable(features);

  /// Applying a preset to an existing store preserves independent cashier
  /// and checkout preferences. Pass no preferences when creating a store.
  factory StoreProfileValues.defaults(
    StoreProfileTemplate template, {
    StoreUiPreferences? currentUi,
  }) {
    final simple = template == StoreProfileTemplate.simple;
    final advanced = template == StoreProfileTemplate.advanced;
    final custom = template == StoreProfileTemplate.custom;
    final required = advanced || custom;
    return StoreProfileValues(
      employees: custom,
      payroll: custom,
      employeeAnalytics: custom,
      payrollFinance: custom,
      attendanceFlags: custom ? AttendanceFlags.all : 0,
      adaptivePricing: simple
          ? AdaptivePricingFeature.simple
          : required
          ? AdaptivePricingFeature.advanced
          : AdaptivePricingFeature.growing,
      wholesale: !simple,
      packaging: !simple,
      barcode: !simple,
      expiry: required,
      warranty: custom,
      groups: !simple,
      variants: !simple,
      multipleSizes: !simple,
      ui: (currentUi ?? const StoreUiPreferences()).copyWith(
        debts: custom,
        returns: custom,
        detailedProductForm: required,
        requirePurchaseCost: required,
        requireInitialStock: required,
      ),
      identity: simple
          ? MemberIdentityMode.uniqueName
          : MemberIdentityMode.requiredPhone,
      features: [
        StoreProfileFeature.singleSize,
        if (!simple) ...const [
          StoreProfileFeature.categories,
          StoreProfileFeature.suppliers,
          StoreProfileFeature.purchaseCost,
          StoreProfileFeature.initialStock,
          StoreProfileFeature.promotions,
          StoreProfileFeature.shelves,
          StoreProfileFeature.advancedStocktake,
        ],
        if (required) StoreProfileFeature.supplierFinance,
        if (custom) StoreProfileFeature.cashAudit,
      ],
    );
  }

  factory StoreProfileValues.fromRow(Map<String, Object?> row) {
    final legacy = StoreFeaturePolicy.fromRow(row);
    final flags = row['profile_features'] as int;
    return StoreProfileValues(
      employees: row['employee_management_enabled'] == 1,
      payroll: row['payroll_enabled'] == 1,
      employeeAnalytics: row['employee_analytics_enabled'] == 1,
      payrollFinance: row['payroll_finance_enabled'] == 1,
      attendanceFlags: row['attendance_flags'] as int? ?? 0,
      adaptivePricing: row['adaptive_pricing_flags'] as int? ?? 0,
      wholesale: legacy.wholesale,
      packaging: legacy.packaging,
      barcode: legacy.barcode,
      expiry: legacy.expiry,
      warranty: legacy.warranty,
      groups: legacy.productGroups,
      variants: legacy.productVariants,
      multipleSizes: legacy.productMultiSize,
      ui: StoreUiPreferences.fromFlags(
        row['store_ui_flags'] as int,
        checkout: row['checkout_flags'] as int? ?? 15,
      ),
      identity: MemberIdentityMode.values.byName(
        row['member_identity_mode'] as String,
      ),
      features: StoreProfileFeature.values.where(
        (feature) => flags & (1 << feature.index) != 0,
      ),
    );
  }

  final int adaptivePricing;
  final int attendanceFlags;
  final bool employees, payroll, employeeAnalytics, payrollFinance;
  final bool wholesale, packaging, barcode, expiry, warranty;
  final bool groups, variants, multipleSizes;
  final StoreUiPreferences ui;
  final MemberIdentityMode identity;
  final Set<StoreProfileFeature> features;

  StoreProfileValues copyWith({
    bool? employees,
    bool? payroll,
    bool? employeeAnalytics,
    bool? payrollFinance,
    int? attendanceFlags,
    int? adaptivePricing,
    bool? wholesale,
    bool? packaging,
    bool? barcode,
    bool? expiry,
    bool? warranty,
    bool? groups,
    bool? variants,
    bool? multipleSizes,
    StoreUiPreferences? ui,
    MemberIdentityMode? identity,
    Iterable<StoreProfileFeature>? features,
  }) => StoreProfileValues(
    employees: employees ?? this.employees,
    payroll: (employees ?? this.employees) && (payroll ?? this.payroll),
    employeeAnalytics:
        (employees ?? this.employees) &&
        (employeeAnalytics ?? this.employeeAnalytics),
    payrollFinance:
        (employees ?? this.employees) &&
        (payroll ?? this.payroll) &&
        (payrollFinance ?? this.payrollFinance),
    attendanceFlags: (employees ?? this.employees)
        ? attendanceFlags ?? this.attendanceFlags
        : 0,
    adaptivePricing: adaptivePricing ?? this.adaptivePricing,
    wholesale: wholesale ?? this.wholesale,
    packaging: packaging ?? this.packaging,
    barcode: barcode ?? this.barcode,
    expiry: expiry ?? this.expiry,
    warranty: warranty ?? this.warranty,
    groups: groups ?? this.groups,
    variants: variants ?? this.variants,
    multipleSizes: multipleSizes ?? this.multipleSizes,
    ui: ui ?? this.ui,
    identity: identity ?? this.identity,
    features: features ?? this.features,
  );

  bool allows(StoreProfileFeature feature) => features.contains(feature);

  void validate() {
    if (!AttendanceFlags.valid(attendanceFlags) ||
        (!employees &&
            (attendanceFlags != 0 || payroll || employeeAnalytics)) ||
        (!payroll && payrollFinance)) {
      throw const AppError('attendanceInvalidPolicy');
    }
    if ((ui.requirePurchaseCost && !allows(StoreProfileFeature.purchaseCost)) ||
        (ui.requireInitialStock && !allows(StoreProfileFeature.initialStock))) {
      throw const AppError('storeProfileHiddenRequired');
    }
  }

  Map<String, Object?> get columns => {
    'wholesale_visible': wholesale ? 1 : 0,
    'packaging_visible': packaging ? 1 : 0,
    'barcode_visible': barcode ? 1 : 0,
    'expiry_visible': expiry ? 1 : 0,
    'warranty_visible': warranty ? 1 : 0,
    'product_groups_enabled': groups ? 1 : 0,
    'product_variants_enabled': variants ? 1 : 0,
    'product_multi_size_enabled': multipleSizes ? 1 : 0,
    'store_ui_flags': ui.flags,
    'member_identity_mode': identity.name,
    'profile_features': features.fold<int>(
      0,
      (mask, feature) => mask | (1 << feature.index),
    ),
  };

  Map<String, Object?> get comparison => {
    ...columns,
    'employee_management_enabled': employees ? 1 : 0,
    'payroll_enabled': payroll ? 1 : 0,
    'employee_analytics_enabled': employeeAnalytics ? 1 : 0,
    'payroll_finance_enabled': payrollFinance ? 1 : 0,
    'attendance_flags': attendanceFlags,
    'adaptive_pricing_flags': adaptivePricing,
    'checkout_flags': ui.checkoutFlags,
  };
}

extension StoreProfileRecommendations on StoreProfileTemplate {
  /// Recommendations apply during onboarding only.
  StockMode get recommendedStock => switch (this) {
    StoreProfileTemplate.simple => StockMode.off,
    StoreProfileTemplate.growing => StockMode.partial,
    _ => StockMode.all,
  };

  int get recommendedTasks => switch (this) {
    StoreProfileTemplate.simple || StoreProfileTemplate.growing => 1,
    _ => 3,
  };
}

final class StoreProfile {
  StoreProfile.fromRow(Map<String, Object?> row)
    : origin = row['profile_origin'] == null
          ? null
          : StoreProfileTemplate.values.byName(row['profile_origin'] as String),
      status = StoreProfileStatus.values.byName(
        row['profile_status'] as String,
      ),
      templateVersion = row['profile_template_version'] as int,
      revision = row['revision'] as int,
      values = StoreProfileValues.fromRow(row);

  final StoreProfileTemplate? origin;
  final StoreProfileStatus status;
  final int templateVersion, revision;
  final StoreProfileValues values;
}

typedef StoreProfileImpact = ({
  int products,
  int groups,
  int trackedWithoutKnownCost,
  int memberIdentityConflicts,
});

/// Confirmation binds the exact proposal and its impact to the current store.
final class StoreProfilePreview {
  const StoreProfilePreview({
    required this.before,
    required this.origin,
    required this.status,
    required this.templateVersion,
    required this.values,
    required this.impact,
    required this.generation,
    this.manualFinance,
    this.investors,
  });
  final StoreProfile before;
  final StoreProfileTemplate? origin;
  final StoreProfileStatus status;
  final int templateVersion, generation;
  final StoreProfileValues values;
  final StoreProfileImpact impact;
  final ({int? override, int before, int after})? manualFinance;
  final ({int? override, bool before, bool after})? investors;
}
