import 'dart:convert';

import '../../../core/domain/app_error.dart';

typedef AddressRegion = ({String id, String name});

/// Store-owned address values. Display names are snapshots so receipts and
/// restored stores remain readable even when a reference release renames a region.
final class StoreAddress {
  const StoreAddress({
    this.detail = '',
    this.postalCode = '',
    this.regions = const [],
  });

  final String detail, postalCode;
  final List<AddressRegion> regions;
  static const column = 'address_structure';
  static const detailLimit = 500;
  static final _postal = RegExp(r'^[0-9]{5}$');
  static final _draftPostal = RegExp(r'^[0-9]{0,5}$');
  static final _regionCodes = [
    RegExp(r'^[0-9]{2}$'),
    RegExp(r'^[0-9]{2}\.[0-9]{2}$'),
    RegExp(r'^[0-9]{2}\.[0-9]{2}\.[0-9]{2}$'),
    RegExp(r'^[0-9]{2}\.[0-9]{2}\.[0-9]{2}\.[0-9]{4}$'),
  ];

  static bool isPostalCode(String value) => _postal.hasMatch(value);
  bool get hasStructure => postalCode.isNotEmpty || regions.isNotEmpty;
  static bool supports(int schemaVersion) => schemaVersion >= 63;

  StoreAddress copyWith({
    String? detail,
    String? postalCode,
    List<AddressRegion>? regions,
  }) => StoreAddress(
    detail: detail ?? this.detail,
    postalCode: postalCode ?? this.postalCode,
    regions: regions == null ? this.regions : List.unmodifiable(regions),
  );

  String get formatted => [
    if (detail.trim().isNotEmpty) detail.trim(),
    for (final region in regions.reversed) region.name,
    if (isPostalCode(postalCode)) postalCode,
  ].join(', ');

  void validate({bool draft = false}) {
    if (postalCode.isNotEmpty &&
        !(draft ? _draftPostal : _postal).hasMatch(postalCode)) {
      throw const AppError('m572PostalIncomplete');
    }
    if (detail.runes.length > detailLimit || regions.length > 4) {
      throw const AppError('m572AddressInvalid');
    }
    for (var level = 0; level < regions.length; level++) {
      final region = regions[level];
      if (!_regionCodes[level].hasMatch(region.id) ||
          region.name.isEmpty ||
          region.name != region.name.trim() ||
          region.name.runes.length > 100 ||
          (level > 0 && !region.id.startsWith('${regions[level - 1].id}.'))) {
        throw const AppError('m572AddressInvalid');
      }
    }
  }

  Map<String, Object> toJson() => {
    'detail': detail,
    'postal': postalCode,
    'regions': [
      for (final region in regions) [region.id, region.name],
    ],
  };

  String? persistedJson() {
    validate();
    return hasStructure ? jsonEncode(toJson()) : null;
  }

  factory StoreAddress.fromJson(Object? json, {bool draft = false}) {
    if (json is! Map<String, dynamic> || json.length != 3) {
      throw const AppError('m572AddressInvalid');
    }
    try {
      final regionRows = json['regions'] as List;
      if (regionRows.length > 4) throw const FormatException();
      final result = StoreAddress(
        detail: json['detail'] as String,
        postalCode: json['postal'] as String,
        regions: List.unmodifiable(
          regionRows.map((row) {
            final parts = row as List;
            if (parts.length != 2) throw const FormatException();
            return (id: parts[0] as String, name: parts[1] as String);
          }),
        ),
      );
      result.validate(draft: draft);
      return result;
    } on Object {
      throw const AppError('m572AddressInvalid');
    }
  }

  /// Rows from older releases continue to use their exact free-text address.
  factory StoreAddress.fromSettings(Map<String, Object?> settings) {
    final stored = settings[column];
    final address = settings['address'] as String? ?? '';
    if (stored == null) return StoreAddress(detail: address);
    if (stored is! String || stored.length > 8192) {
      throw const AppError('m572AddressInvalid');
    }
    final value = StoreAddress.fromJson(jsonDecode(stored));
    if (!value.hasStructure || value.formatted != address) {
      throw const AppError('m572AddressInvalid');
    }
    return value;
  }
}
