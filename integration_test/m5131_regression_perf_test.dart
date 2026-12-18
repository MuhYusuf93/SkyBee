import 'm511_cashier_ui_test.dart' as catalog;
import 'm513_payment_test.dart' as checkout;

/// Replays the published low-end product search and checkout workloads from
/// the same profile APK and scope used for their original acceptance.
void main() {
  if (!const bool.fromEnvironment('KASIR_M511_SEARCH_ONLY') ||
      !const bool.fromEnvironment('KASIR_M513_PERF')) {
    throw StateError('Select the original profile benchmark workloads');
  }
  catalog.main();
  checkout.main();
}
