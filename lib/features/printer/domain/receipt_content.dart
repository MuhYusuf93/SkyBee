import '../../address/domain/store_address.dart';

enum ReceiptContentOption { address, postalCode, contact, footer }

/// Store-level visibility. A hidden postal code option retains its stored bit.
final class ReceiptContentPreferences {
  const ReceiptContentPreferences(this.mask);
  static const column = 'receipt_content_flags';
  static const defaults = ReceiptContentPreferences(15);

  final int mask;

  static bool supports(int schemaVersion) => schemaVersion >= 64;
  static bool isValid(Object? value) =>
      value is int && value >= 0 && value <= 15;

  static ReceiptContentPreferences fromSettings(Map<String, Object?> store) {
    final mask = store[column];
    if (mask == null) return defaults;
    if (!isValid(mask)) throw const FormatException('receiptContentInvalid');
    return ReceiptContentPreferences(mask as int);
  }

  bool includes(ReceiptContentOption option) => mask & (1 << option.index) != 0;

  ReceiptContentPreferences withVisibility(
    ReceiptContentOption option,
    bool visible,
  ) {
    final bit = 1 << option.index;
    return ReceiptContentPreferences(visible ? mask | bit : mask & ~bit);
  }

  static String? _present(Object? raw) {
    final text = raw as String?;
    return text == null || text.trim().isEmpty ? null : text;
  }

  bool keepsLegacyPostalText(Map<String, Object?> store) =>
      includes(ReceiptContentOption.address) &&
      !includes(ReceiptContentOption.postalCode) &&
      store[StoreAddress.column] == null &&
      _present(store['address']) != null;

  /// Resolve the final strings before generating either a preview or a sale
  /// snapshot. Free-text addresses have no authoritative postal-code boundary.
  Map<String, Object?> compose(Map<String, Object?> store) {
    final String? address;
    if (!includes(ReceiptContentOption.address)) {
      address = null;
    } else if (!includes(ReceiptContentOption.postalCode) &&
        store[StoreAddress.column] != null) {
      address = _present(
        StoreAddress.fromSettings(store).copyWith(postalCode: '').formatted,
      );
    } else {
      address = _present(store['address']);
    }
    return {
      'address': address,
      'contact': includes(ReceiptContentOption.contact)
          ? _present(store['contact_number'])
          : null,
      'footer': includes(ReceiptContentOption.footer)
          ? _present(store['receipt_footer'])
          : null,
    };
  }
}
