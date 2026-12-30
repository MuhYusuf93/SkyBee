import '../../../data/database/manual_finance_schema.dart';
import '../../finance/application/business_report_models.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../tax/presentation/tax_settings_screen.dart';
import 'package:flutter/material.dart';

import '../../../core/presentation/native_feature_notice.dart';
import '../../../web/workspace_backup_screen.dart';
import '../../alerts/presentation/alerts_screen.dart';
import '../../attendance/presentation/attendance_settings_screen.dart';
import '../../payroll/presentation/payroll_screen.dart';
import '../../backup/presentation/backup_settings_screen.dart';
import '../../cash_drawer/presentation/cash_drawer_policy_screen.dart';
import '../../cashier/presentation/cash_rounding_screen.dart';
import '../../cashier/presentation/quick_cash_settings_screen.dart';
import '../../cashier_lock/presentation/cashier_lock_settings_screen.dart';
import '../../labels/presentation/product_label_screen.dart';
import '../../lan/presentation/lan_host_screen.dart';
import '../../loyalty/presentation/loyalty_settings_screen.dart';
import '../../management/presentation/pin_screen.dart';
import '../../management/presentation/security_settings_screen.dart';
import '../../management/presentation/task_pattern_screen.dart';
import '../../payments/presentation/payment_settings_screen.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../printer/presentation/receipt_content_screen.dart';
import '../../printer/presentation/receipt_policy_screen.dart';
import '../../printer/presentation/store_logo_screen.dart';
import '../../store_reset/presentation/store_reset_screen.dart';
import 'appearance_screen.dart';
import '../../product_photos/presentation/product_photo_settings.dart';
import 'feature_settings_screen.dart';
import 'low_price_settings_screen.dart';
import 'operational_feedback_screen.dart';
import 'qris_settings_screen.dart';
import 'settings_focus.dart';
import 'settings_language_screen.dart';
import '../domain/settings_registry.dart';
import 'store_profile_screen.dart';
import 'store_ui_preferences_screen.dart';

/// Menu navigation and search use the same editors and their existing gates.
Widget settingsDestination(SettingEntry entry, SettingsContext context) {
  final Widget editor = switch (entry.target) {
    SettingsTarget.logo => const StoreLogoScreen(),
    SettingsTarget.preset => const StoreProfileScreen(),
    SettingsTarget.attendance => const AttendanceSettingsScreen(),
    SettingsTarget.payroll when entry.id == 'store.payrollFinance' =>
      const PayrollFinanceScreen(),
    SettingsTarget.payroll => const StoreProfileScreen(
      section: SettingsTarget.payroll,
      title: 'payrollSettings',
    ),
    SettingsTarget.taskPattern => const TaskPatternScreen(),
    SettingsTarget.employees => StoreProfileScreen(
      section: SettingsTarget.employees,
      option: entry.label,
      title: entry.label,
    ),
    SettingsTarget.shortcuts => const StoreUiPreferencesScreen(),
    SettingsTarget.quickCash => const QuickCashSettingsScreen(owner: true),
    SettingsTarget.methods => const PaymentSettingsScreen(),
    SettingsTarget.taxes => const TaxSettingsScreen(),
    SettingsTarget.businessAnalytics => const BusinessAnalyticsSettingsScreen(),
    SettingsTarget.investors => const InvestorSettingsScreen(),
    SettingsTarget.businessReports => BusinessReportSettingsScreen(
      focus: switch (entry.id) {
        'finance.businessReports.details' => BusinessReportOption.details,
        'finance.businessReports.position' => BusinessReportOption.position,
        'finance.businessReports.export' => BusinessReportOption.export,
        _ => null,
      },
    ),
    SettingsTarget.finance => FinanceScreen(
      section: switch (entry.id) {
        'finance.accounts' => FinanceSection.accounts,
        'finance.opening' => FinanceSection.opening,
        'finance.mapping' => FinanceSection.mapping,
        'finance.categories' => FinanceSection.categories,
        'finance.manualPolicy' => FinanceSection.policy,
        'finance.history' => FinanceSection.history,
        'finance.payouts' => FinanceSection.payouts,
        'finance.reconciliation' => FinanceSection.reconciliation,
        'finance.settlementSettings' => FinanceSection.settlementSettings,
        'finance.recovery' => FinanceSection.recovery,
        'finance.income' ||
        'finance.expense' ||
        'finance.transfer' ||
        'finance.capital' ||
        'finance.withdrawal' ||
        'finance.special' => FinanceSection.manual,
        _ => FinanceSection.summary,
      },
      kind: switch (entry.id) {
        'finance.income' => ManualFinanceKind.income,
        'finance.expense' => ManualFinanceKind.expense,
        'finance.transfer' => ManualFinanceKind.transfer,
        'finance.capital' => ManualFinanceKind.capital,
        'finance.withdrawal' => ManualFinanceKind.withdrawal,
        _ => null,
      },
    ),
    SettingsTarget.administration => const AdministrationSettingsScreen(),
    SettingsTarget.cashPolicy => const CashDrawerPolicyScreen(),
    SettingsTarget.rounding => const CashRoundingScreen(),
    SettingsTarget.legacyQris => const QrisSettingsScreen(),
    SettingsTarget.stock => FeatureSettingsScreen(
      stockOnly: context.schema >= 59,
    ),
    SettingsTarget.catalogOptions ||
    SettingsTarget.priceOptions => StoreProfileScreen(
      section: entry.target,
      option: entry.id == 'catalog.options' || entry.id == 'pricing.controls'
          ? null
          : entry.label,
      title: entry.label,
    ),
    SettingsTarget.productPhotos => const ProductPhotoSettingsScreen(),
    SettingsTarget.productForm => const StoreUiPreferencesScreen(
      productForm: true,
    ),
    SettingsTarget.expiry => const AlertsScreen(notificationsOnly: false),
    SettingsTarget.lowPrice => const LowPriceSettingsScreen(),
    SettingsTarget.memberRequired => const StoreUiPreferencesScreen(
      memberPolicy: true,
    ),
    SettingsTarget.memberIdentity => const StoreProfileScreen(
      section: SettingsTarget.memberIdentity,
      title: 'storeProfileIdentity',
    ),
    SettingsTarget.loyalty => const LoyaltySettingsScreen(),
    SettingsTarget.receiptContent => const ReceiptContentScreen(),
    SettingsTarget.receiptPolicy =>
      context.web
          ? const NativeFeatureNotice('m53ReceiptPolicy')
          : const ReceiptPolicyScreen(),
    SettingsTarget.printer =>
      context.web
          ? const NativeFeatureNotice('settingsPrinter')
          : const PrinterSettingsScreen(),
    SettingsTarget.labelProfiles => const ProductLabelScreen.profiles(),
    SettingsTarget.language => const SettingsLanguageScreen(),
    SettingsTarget.appearance => const AppearanceScreen(),
    SettingsTarget.feedback => const OperationalFeedbackScreen(),
    SettingsTarget.notifications => const AlertsScreen(notificationsOnly: true),
    SettingsTarget.lan =>
      context.web
          ? const NativeFeatureNotice('m55Host')
          : const LanHostScreen(),
    SettingsTarget.backup => const BackupSettingsScreen(),
    SettingsTarget.webBackup => const WorkspaceBackupScreen(),
    SettingsTarget.security => const SecuritySettingsScreen(),
    SettingsTarget.cashierLock => const CashierLockSettingsScreen(),
    SettingsTarget.pin => const PinScreen(rotate: true),
    SettingsTarget.danger =>
      context.web
          ? const NativeFeatureNotice('m53ResetTitle')
          : const StoreResetScreen(),
    SettingsTarget.about ||
    SettingsTarget.identity => throw ArgumentError.value(entry.target),
  };
  return entry.anchor ? SettingsFocus(target: entry.id, child: editor) : editor;
}
