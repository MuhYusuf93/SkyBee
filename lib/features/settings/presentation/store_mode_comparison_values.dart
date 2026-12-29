import '../../pricing/domain/adaptive_pricing_features.dart';
import '../../attendance/domain/work_attendance.dart';
import '../domain/store_profile.dart';

/// Projects the same defaults used to create or apply an operating mode.
Map<String, String> storeModeComparisonValues(StoreProfileTemplate mode) {
  final values = StoreProfileValues.defaults(mode);
  String state(bool value) => value ? 'm572SetupOn' : 'm572SetupOff';
  return {
    'storeProfile${switch (mode) {
          StoreProfileTemplate.simple => 'Simple',
          StoreProfileTemplate.growing => 'Growing',
          StoreProfileTemplate.advanced => 'Advanced',
          StoreProfileTemplate.custom => 'Custom',
        }}':
        'm572Mode${switch (mode) {
          StoreProfileTemplate.simple => 'Simple',
          StoreProfileTemplate.growing => 'Growing',
          StoreProfileTemplate.advanced => 'Advanced',
          StoreProfileTemplate.custom => 'Custom',
        }}Example',
    'm53TaskPattern': 'm53Pattern${mode.recommendedTasks}',
    'm53StockMode': 'm53Stock${mode.recommendedStock.name}',
    'storeProfileIdentity': switch (values.identity) {
      MemberIdentityMode.legacyPhone => 'storeProfileLegacyPhone',
      MemberIdentityMode.uniqueName => 'storeProfileUniqueName',
      MemberIdentityMode.requiredPhone => 'storeProfileRequiredPhone',
    },
    'storeProfileWholesale': state(values.wholesale),
    for (final (index, feature) in AdaptivePricingFeature.values.indexed)
      [
        'm510TieredWholesale',
        'm510Categories',
        'm510SpecialPrices',
        'm510ProductPromos',
        'm510TransactionPromos',
        'm510PackagePromos',
        'm510Scheduling',
      ][index]: state(
        feature.enabled(values.adaptivePricing),
      ),
    'barcodeOptional': state(values.barcode),
    'stockAndExpiryWarnings': state(values.expiry),
    'storeProfileWarranty': state(values.warranty),
    'm56RequireCost': state(values.ui.requirePurchaseCost),
    'm56RequireStock': state(values.ui.requireInitialStock),
    'm572ModeCreditShortcut': state(values.ui.debts),
    'm572ModeReturnsShortcut': state(values.ui.returns),
    'storeProfileCashAudit': state(
      values.allows(StoreProfileFeature.cashAudit),
    ),
    'employeeManagement': state(values.employees),
    'payrollSettings': state(values.payroll),
    for (final (flag, key) in [
      (AttendanceFlags.attendance, 'attendanceTitle'),
      (AttendanceFlags.schedule, 'attendanceSchedules'),
      (AttendanceFlags.shift, 'attendanceShifts'),
      (AttendanceFlags.breaks, 'attendanceBreaks'),
      (AttendanceFlags.leave, 'attendanceLeaveRequests'),
      (AttendanceFlags.overtime, 'attendanceOvertime'),
    ])
      key: state(values.attendanceFlags & flag != 0),
  };
}
