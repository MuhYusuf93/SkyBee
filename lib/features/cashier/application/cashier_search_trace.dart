/// Isolated fixture instrumentation. Only fixed phase names and elapsed
/// microseconds are recorded, without search text, product facts or account data.
abstract final class CashierSearchTrace {
  static const enabled =
      bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
      bool.fromEnvironment('KASIR_M511_SEARCH_TRACE');
  static void Function(String phase)? onPhase;

  static void mark(String phase) {
    if (enabled) onPhase?.call(phase);
  }
}
