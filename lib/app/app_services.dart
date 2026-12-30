import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/database/product_photo_schema.dart';
import '../features/product_photos/application/product_photo_service.dart';
import '../features/product_photos/application/product_photo_loader.dart';
import '../features/finance/application/finance_service.dart';
import '../features/payments/application/payment_store.dart';
import '../features/pricing/application/pricing_admin.dart';
import '../features/loyalty/application/loyalty_admin.dart';
import '../features/lan/application/lan_host.dart';
import '../features/lan/application/lan_transport.dart';
import '../features/cashier_lock/application/cashier_lock_service.dart';
import '../features/barcode/application/native_barcode_camera.dart';
import '../features/barcode/domain/barcode_camera.dart';
import '../features/cash_drawer/application/cash_drawer_service.dart';
import '../features/members/application/member_service.dart';
import '../features/archive/application/archive_purge_service.dart';
import '../features/onboarding/application/onboarding_service.dart';
import '../features/cashier/application/quick_cash_service.dart';
import '../features/cashier/application/quantity_promotion_service.dart';
import '../features/reports/application/report_export_service.dart';
import '../features/reports/application/operational_reports_service.dart';
import '../core/time/store_clock.dart';
import '../data/database/database_coordinator.dart';
import '../data/database/database_gate.dart';
import '../features/reports/application/report_work_gate.dart';
import '../features/store_reset/application/store_reset_service.dart';
import '../features/inventory/application/inventory_service.dart';
import '../features/employees/application/employee_service.dart';
import '../features/attendance/application/attendance_service.dart';
import '../features/payroll/application/payroll_service.dart';
import '../features/catalog_transfer/application/catalog_export.dart';
import '../features/catalog_transfer/application/catalog_transfer_io.dart';
import '../features/management/application/management_service.dart';
import '../features/management/application/strong_biometrics.dart';
import '../features/settings/application/settings_service.dart';
import '../features/settings/application/operational_feedback.dart';
import '../features/settings/application/qris_asset_service.dart';
import '../features/cashier/application/cashier_store.dart';
import '../features/cashier/application/cart_service.dart';
import '../features/cashier/application/checkout_service.dart';
import '../features/cashier/application/cash_rounding_service.dart';
import '../features/cashier/application/sale_returns_service.dart';
import '../features/cashier/application/sale_refund_service.dart';
import '../features/cashier/application/product_search_service.dart';
import '../features/receivables/application/receivables_service.dart';
import '../features/sale_history/application/sale_history_service.dart';
import '../features/reports/application/reports_service.dart';
import '../features/corrections/application/correction_service.dart';
import '../features/cash_drawer/application/cash_drawer_history_service.dart';
import '../features/printer/application/print_queue_service.dart';
import '../features/printer/application/receipt_policy_service.dart';
import '../features/printer/application/receipt_content_service.dart';
import '../features/printer/application/digital_receipt_service.dart';
import '../features/printer/application/printer_settings_service.dart';
import '../features/printer/application/printer_transport.dart';
import '../features/printer/application/printer_output_gate.dart';
import '../features/printer/application/recovery_print_service.dart';
import '../features/backup/application/backup_service.dart';
import '../features/backup/application/backup_scheduler.dart';
import '../features/backup/application/recovery_sheet_service.dart';
import '../features/backup/application/drive_backup_service.dart';
import '../features/alerts/application/alert_service.dart';
import '../features/alerts/application/android_stock_notifications.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../features/suppliers/application/supplier_service.dart';
import '../features/suppliers/application/supplier_reminder_service.dart';
import '../features/suppliers/application/android_supplier_reminders.dart';
import '../features/labels/application/product_label_service.dart';
import 'package:kasir_platform/kasir_platform.dart';

/// Dependency composition only, no shared cart/catalog/report state.
final class AppServices {
  final feedback = OperationalFeedback();
  AppServices(
    this.database, {
    StoreClock? clock,
    StrongBiometrics? biometrics,
    PrinterOutputGate? printerGate,
    DatabaseGate? reportGate,
    BarcodeCamera Function()? barcodeCameraFactory,
    this.supplierReminderSink,
    this.backupPlatform = const KasirPlatform(),
    this.onboardingCompletion,
  }) : reportGate = reportGate ?? defaultReportWorkGate(backupPlatform),
       printerGate = printerGate ?? defaultPrinterOutputGate(),
       barcodeCameraFactory = barcodeCameraFactory ?? NativeBarcodeCamera.new {
    management = ManagementService(
      database,
      clock ?? StoreClock(),
      biometrics: biometrics,
    );
    inventory = InventoryService(database, management);
    settings = SettingsService(database, management);
    final cashierStore = CashierStore(
      management.clock,
      cashierAccess: cashierLock,
    );
    finance = FinanceService(management, cashierStore);
    cart = CartService(database, cashierStore);
    pricing = PricingAdmin(database, management, cashierStore);
    loyalty = LoyaltyAdmin(database, management, cashierStore);
    cashDrawer = CashDrawerService(
      database,
      management,
      cashierStore,
      attendance: attendance,
    );
    cashDrawerHistory = CashDrawerHistoryService(cashDrawer);
    checkout = CheckoutService(
      database,
      cashierStore,
      onSubmitActivity: productPhotos == null
          ? null
          : photoLoader!.checkoutActivity,
    );
    digitalReceipts = DigitalReceiptService(
      database,
      cashierStore,
      management,
      backupPlatform,
    );
    cashRounding = CashRoundingService(database, cashierStore, management);
    saleReturns = SaleReturnsService(database, cashierStore, management);
    saleRefunds = SaleRefundService(database, cashierStore, management);
    paymentSettings = PaymentSettings(database, cashierStore, management);
    qrisAssets = QrisAssetService(
      database,
      management,
      cashierStore,
      backupPlatform,
    );
    search = ProductSearchService(database, cashierStore);
    receivables = ReceivablesService(database, cashierStore);
    members = MemberService(database, management, cashierStore);
    history = SaleHistoryService(database, management, cashierStore);
    reports = ReportsService(database, management);
    corrections = CorrectionService(database, management, cashierStore);
  }
  final DatabaseCoordinator database;
  final PrinterOutputGate printerGate;
  final DatabaseGate reportGate;
  final BarcodeCamera Function() barcodeCameraFactory;
  final SupplierReminderSink? supplierReminderSink;

  /// Fixtures can namespace recovery/consent records without touching retained
  /// manual-test credentials. Production uses the installation's native store.
  final KasirPlatform backupPlatform;
  late final ProductPhotoService? productPhotos =
      !kIsWeb &&
          Platform.isAndroid &&
          database.schemaVersion >= productPhotoVersion
      ? ProductPhotoService(database, management, backupPlatform)
      : null;
  late final ProductPhotoLoader? photoLoader = productPhotos == null
      ? null
      : ProductPhotoLoader(productPhotos!);
  late final archivePurge = ArchivePurgeService(
    database,
    management,
    afterProductPurge: productPhotos?.scheduleCleanup,
  );
  late final employees = EmployeeService(database, management);
  late final attendance = AttendanceService(database, management);
  late final payroll = PayrollService(database, management, attendance);

  /// Package-specific completion dependency, never a global state provider.
  final Future<bool> Function(AppServices app, int revision)?
  onboardingCompletion;
  late final ManagementService management;
  late final FinanceService finance;
  late final LoyaltyAdmin loyalty;
  late final suppliers = SupplierService(database, management);
  late final receiptContent = ReceiptContentService(database, management);
  late final receiptPolicy = ReceiptPolicyService(
    database,
    management,
    cashierLock,
  );
  late final labels = ProductLabelService(database, management);
  late final supplierReminders = SupplierReminderService(
    database,
    management.clock,
    supplierReminderSink ?? AndroidSupplierReminders(notifications.plugin),
  );
  late final onboarding = OnboardingService(
    database,
    management,
    completion: onboardingCompletion == null
        ? null
        : (revision) => onboardingCompletion!(this, revision),
  );
  late final cashierLock = CashierLockService(database, management);
  late final InventoryService inventory;
  late final catalogExport = CatalogExportService(database, management);
  late final catalogTransferIo = CatalogTransferIo(
    database,
    management,
    backupPlatform,
  );
  late final lanHost = LanHost(
    inventory,
    management,
    lanStorage(backupPlatform),
  );
  late final SettingsService settings;
  late final CartService cart;
  late final CashDrawerService cashDrawer;
  late final CashDrawerHistoryService cashDrawerHistory;
  late final CheckoutService checkout;
  late final DigitalReceiptService digitalReceipts;
  late final CashRoundingService cashRounding;
  late final SaleReturnsService saleReturns;
  late final SaleRefundService saleRefunds;
  late final QrisAssetService qrisAssets;
  late final PaymentSettings paymentSettings;
  late final ProductSearchService search;
  late final ReceivablesService receivables;
  late final MemberService members;
  late final SaleHistoryService history;
  late final ReportsService reports;
  late final CorrectionService corrections;
  late final printing = PrintQueueService(
    database,
    checkout,
    management,
    const NativePrinterTransport(),
    outputGate: printerGate,
  );
  late final quickCash = QuickCashService(
    database,
    management,
    cashierAccess: cashierLock,
  );
  late final promotions = QuantityPromotionService(database, management);
  late final PricingAdmin pricing;
  late final reportExport = ReportExportService(
    database,
    management,
    workGate: reportGate,
  );
  late final operationalReports = OperationalReportsService(
    database,
    management,
    workGate: reportGate,
  );
  late final printers = PrinterSettingsService(
    database,
    management,
    outputGate: printerGate,
  );
  late final cashierPrinters = PrinterSettingsService(
    database,
    management,
    outputGate: printerGate,
    publicAccess: true,
  );
  late final backups = BackupService(
    database,
    management,
    platform: backupPlatform,
    pausePeripherals: printing.pauseForRestore,
    resumePeripherals: printing.resumeAfterRestore,
  );
  late final recoverySheets = RecoverySheetService(backups);
  late final drive = DriveBackupService(database, management, backups);
  late final backupScheduler = _scheduledBackups();

  BackupScheduler _scheduledBackups() {
    // Use worker authority for the already-authorized job. Operational taps
    // never reuse an open Owner grant or confer it on the cashier.
    final worker = ManagementService(database, management.clock);
    final automatic = DriveBackupService(
      database,
      worker,
      BackupService(
        database,
        worker,
        platform: backupPlatform,
        workGate: backups.workGate,
      ),
      policies: drive.policies,
    );
    return BackupScheduler(database, automatic, clock: management.clock);
  }

  late final storeReset = StoreResetService(
    database,
    management,
    backups,
    pausePrinting: printing.pauseForRestore,
    resumePrinting: printing.resumeAfterRestore,
    reportGate: reportGate,
  );
  late final recoveryPrinting = RecoveryPrintService(
    database,
    management,
    backups,
    printing,
  );
  late final notifications = AndroidStockNotifications(
    FlutterLocalNotificationsPlugin(),
  );
  late final alerts = AlertService(
    database,
    management.clock,
    notifications,
    access: management,
  );
}
