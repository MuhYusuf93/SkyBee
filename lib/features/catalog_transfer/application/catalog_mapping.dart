import 'dart:typed_data';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'catalog_document.dart';
import 'catalog_xlsx.dart';

enum CatalogData {
  products,
  categories,
  suppliers,
  shelves,
  members,
  groups;

  List<CatalogField> get fields => switch (this) {
    products =>
      CatalogField.values
          .where((f) => f.index <= CatalogField.lowStock.index)
          .toList(),
    categories || shelves => [CatalogField.recordId, CatalogField.name],
    suppliers => [
      CatalogField.recordId,
      CatalogField.name,
      CatalogField.phone,
      CatalogField.email,
      CatalogField.website,
    ],
    members => [
      CatalogField.recordId,
      CatalogField.name,
      CatalogField.phone,
      CatalogField.address,
    ],
    groups => [
      CatalogField.recordId,
      CatalogField.name,
      CatalogField.attribute,
    ],
  };

  String get label => 'm59Type${name[0].toUpperCase()}${name.substring(1)}';
  List<CatalogField> get exportFields =>
      this == products ? [...fields, CatalogField.multipleUnits] : fields;
  List<CatalogField> get mappingFields =>
      this == products ? [...exportFields, ...CatalogField.flatUnits] : fields;
}

enum CatalogField {
  recordId('ID sumber', 'Source ID', ['record id']),
  name('Nama', 'Name', [
    'nama produk',
    'nama barang',
    'nama item',
    'product name',
    'item name',
    'description',
    'nama pelanggan',
    'customer name',
    'nama member',
    'member name',
    'nama pemasok',
    'supplier name',
    'nama kategori',
    'category name',
    'nama rak',
    'shelf name',
    'nama kelompok',
    'group name',
  ]),
  sku('SKU', 'SKU', [
    'kode barang',
    'kode produk',
    'item code',
    'product code',
    'stock keeping unit',
  ]),
  barcode('Barcode', 'Barcode', ['kode batang', 'ean', 'upc', 'gtin']),
  price('Harga jual', 'Selling price', [
    'harga eceran',
    'harga retail',
    'retail price',
    'sale price',
    'unit selling price',
  ]),
  cost('Harga beli per unit dasar', 'Purchase cost per base unit', [
    'harga beli',
    'harga modal',
    'harga pokok',
    'hpp',
    'purchase price',
    'cost price',
    'unit cost',
    'cogs',
  ]),
  packCost('Harga beli per kemasan', 'Purchase cost per pack', []),
  stock('Stok awal', 'Opening stock', [
    'stok',
    'jumlah stok',
    'kuantitas',
    'qty',
    'stock',
    'stock on hand',
    'quantity',
    'on hand quantity',
  ]),
  tracking('Stok terlacak', 'Stock tracked', []),
  currency('Mata uang', 'Currency', ['currency code', 'kode mata uang']),
  category('Kategori', 'Category', ['jenis barang', 'product category']),
  categoryId('ID kategori', 'Category ID', []),
  supplier('Pemasok', 'Supplier', ['distributor', 'vendor']),
  supplierId('ID pemasok', 'Supplier ID', []),
  shelf('Rak', 'Shelf', ['lokasi barang', 'shelf location']),
  shelfId('ID rak', 'Shelf ID', []),
  group('Kelompok barang', 'Product group', [
    'kelompok produk',
    'grup',
    'group',
  ]),
  groupId('ID kelompok', 'Group ID', []),
  variant('Varian', 'Variant', ['nama varian', 'variation', 'option']),
  distinction('Pembeda varian', 'Variant distinction', []),
  unit('Unit dasar', 'Base unit', ['satuan', 'unit', 'uom']),
  packLabel('Nama kemasan', 'Pack label', [
    'package label',
    'kemasan',
    'packaging',
  ]),
  packSize('Isi kemasan (unit dasar)', 'Units per pack', [
    'isi dus',
    'isi kemasan',
    'isi pack',
    'pack size',
    'case quantity',
  ]),
  wholesale('Harga grosir', 'Wholesale price', ['bulk price']),
  size('Ukuran isi', 'Content size', [
    'net content',
    'berat',
    'weight',
    'volume',
    'isi',
  ]),
  sizeUnit('Unit ukuran isi', 'Content size unit', [
    'satuan berat',
    'weight unit',
    'volume unit',
  ]),
  minStock('Stok minimum', 'Minimum stock', ['reorder level']),
  expiry('Tanggal kedaluwarsa', 'Expiry date', [
    'expired',
    'expiration date',
    'best before',
  ]),
  expiryEnabled('Lacak kedaluwarsa', 'Track expiry', []),
  warranty('Garansi (bulan)', 'Warranty (months)', [
    'warranty months',
    'garansi bulan',
  ]),
  note('Catatan', 'Notes', ['remarks', 'keterangan']),
  lowStock('Peringatan stok rendah', 'Low stock warning', []),
  phone('Telepon', 'Phone', [
    'nomor hp',
    'no hp',
    'no wa',
    'nomor wa',
    'mobile',
    'phone number',
    'contact number',
  ]),
  address('Alamat', 'Address', []),
  email('Email', 'Email', []),
  website('Situs web', 'Website', []),
  attribute('Label atribut', 'Attribute label', []),
  multipleUnits('Multisatuan (JSON)', 'Multiple units (JSON)', [
    'unit definitions',
    'uom definitions',
  ]),
  unitLabel('Satuan tambahan', 'Additional unit', [
    'nama satuan tambahan',
    'sale unit',
    'purchase unit',
    'pack unit',
  ]),
  unitFactor('Faktor konversi', 'Conversion factor', [
    'unit conversion factor',
    'isi satuan tambahan',
    'units per carton',
  ]),
  unitPrice('Harga jual kemasan', 'Pack selling price', [
    'pack price',
    'carton price',
    'harga jual dus',
    'harga satuan tambahan',
  ]),
  unitBarcode('Barcode kemasan', 'Pack barcode', [
    'carton barcode',
    'unit barcode',
    'barcode dus',
    'gtin kemasan',
    'pack gtin',
  ]),
  unitSale('Satuan untuk penjualan', 'Sale unit enabled', ['sale enabled']),
  unitPurchase('Satuan untuk pembelian', 'Purchase unit enabled', [
    'purchase enabled',
  ]);

  const CatalogField(this.id, this.en, this.aliases);
  final String id, en;
  final List<String> aliases;
  String label(String language) => language == 'id' ? id : en;

  static const flatUnits = [
    unitLabel,
    unitFactor,
    unitPrice,
    unitBarcode,
    unitSale,
    unitPurchase,
  ];

  bool get identifier => const {
    recordId,
    sku,
    barcode,
    unitBarcode,
    phone,
    categoryId,
    supplierId,
    shelfId,
    groupId,
  }.contains(this);

  bool get numeric => const {
    price,
    cost,
    packCost,
    stock,
    packSize,
    unitFactor,
    unitPrice,
    wholesale,
    size,
    minStock,
    warranty,
  }.contains(this);
}

enum CatalogNumberStyle { review, indonesian, english }

enum CatalogDateOrder { review, dayFirst, monthFirst }

/// Only the exact, versioned SkyBee header qualifies for its round-trip rules.
/// Third-party headings receive editable suggestions regardless of brand.
abstract final class CatalogMapping {
  static const marker = 'skybee_catalog_v1';
  static const unitsMarker = 'skybee_catalog_v2';
  static final _separator = RegExp(r'[^a-z0-9]+');
  static String normalize(String value) =>
      value.toLowerCase().replaceAll(_separator, ' ').trim();

  static CatalogWorkbook decode(Uint8List bytes, {String? delimiter}) {
    if (bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4b) {
      return CatalogXlsx.read(bytes);
    }
    if (bytes.length >= 4 &&
        ((bytes[0] == 0xd0 && bytes[1] == 0xcf) ||
            (bytes[0] == 0x25 && bytes[1] == 0x50))) {
      invalidCatalog();
    }
    return CatalogDelimited.read(bytes, delimiter: delimiter);
  }

  static List<CatalogField>? _officialFields(CatalogData data, CatalogRow row) {
    final fields = switch (row.at(0)?.value) {
      marker => data.fields,
      unitsMarker when data == CatalogData.products => data.exportFields,
      _ => null,
    };
    if (fields == null || row.cells.length != fields.length + 1) return null;
    return ['id', 'en'].any(
          (lang) => [
            for (var i = 0; i < fields.length; i++)
              row.at(i + 1)?.value == fields[i].label(lang),
          ].every((match) => match),
        )
        ? fields
        : null;
  }

  static bool official(CatalogData data, CatalogRow row) =>
      _officialFields(data, row) != null;

  static Map<int, CatalogField> suggest(
    CatalogData data,
    CatalogRow header,
    Iterable<CatalogRow> sample,
  ) {
    if (_officialFields(data, header) case final fields?) {
      return {for (var i = 0; i < fields.length; i++) i + 1: fields[i]};
    }
    final claims = <int, CatalogField>{};
    final headers = header.cells
        .map((cell) => normalize(cell?.value ?? ''))
        .toList();
    for (var index = 0; index < headers.length; index++) {
      final value = headers[index];
      if (value.isEmpty ||
          headers.indexOf(value) != headers.lastIndexOf(value)) {
        continue;
      }
      final fields = data.mappingFields.where(
        (field) => [
          normalize(field.en),
          normalize(field.id),
          ...field.aliases,
        ].contains(value),
      );
      final field = fields.singleOrNull;
      if (field == null) continue;
      final values = sample
          .take(8)
          .map((row) => row.at(index))
          .whereType<CatalogCell>();
      if (field.numeric &&
          values.isNotEmpty &&
          !values.any((cell) => RegExp(r'\d').hasMatch(cell.value))) {
        continue;
      }
      if (field == CatalogField.name &&
          values.isNotEmpty &&
          values.every((cell) => cell.kind == CatalogCellKind.number)) {
        continue;
      }
      claims[index] = field;
    }
    final duplicate = <CatalogField>{};
    final seen = <CatalogField>{};
    for (final field in claims.values) {
      if (!seen.add(field)) duplicate.add(field);
    }
    return claims..removeWhere((_, field) => duplicate.contains(field));
  }

  static CatalogRow? header(CatalogData data, CatalogSheet sheet) {
    CatalogRow? result;
    var score = data == CatalogData.products ? 1 : 0;
    for (var i = 0; i < sheet.rows.length && i < 30; i++) {
      final current = sheet.rows[i];
      final proposed = suggest(data, current, sheet.rows.skip(i + 1));
      if (proposed.length > score &&
          proposed.containsValue(CatalogField.name)) {
        result = current;
        score = proposed.length;
      }
    }
    return result;
  }

  static bool requiresCsvEscape(String value) =>
      value.startsWith("'") ||
      RegExp(r'^[\x00-\x20]*[=+@-]|^[\t\r\n]').hasMatch(value);

  static String? value(
    CatalogCell? cell,
    CatalogField field, {
    required bool allowCached,
    required bool officialCsv,
  }) {
    if (cell == null) return null;
    if (cell.kind == CatalogCellKind.error || (cell.formula && !allowCached)) {
      throw const AppError('m59CacheWarning');
    }
    if (field.identifier &&
        (cell.kind != CatalogCellKind.text || cell.formula)) {
      throw const AppError('m59NumericIdentifier');
    }
    var value = cell.value;
    if (officialCsv &&
        value.startsWith("'") &&
        requiresCsvEscape(value.substring(1))) {
      value = value.substring(1);
    }
    value = value.trim();
    if (value.isEmpty) return null;
    if (field.identifier &&
        RegExp(r'^[0-9]+(?:\.[0-9]+)?[Ee][+-]?[0-9]+$').hasMatch(value)) {
      throw const AppError('m59NumericIdentifier');
    }
    if (cell.kind == CatalogCellKind.number && field.numeric) {
      return CatalogValues.spreadsheetNumber(value);
    }
    return value;
  }
}

/// Locale parsing returns integer storage units and refuses equally plausible
/// readings. Spreadsheet numeric cells and SkyBee exports use invariant decimal.
abstract final class CatalogValues {
  /// OOXML uses invariant decimal/exponent notation. Shift the decimal point
  /// in the original digits so large or fractional values cannot round.
  static String spreadsheetNumber(String value) {
    final number = RegExp(
      r'^\+?(\d{1,28})(?:\.(\d{1,28}))?(?:[eE]([+-]?\d{1,2}))?$',
    ).firstMatch(value);
    if (number == null) throw const AppError('m59Value');
    final whole = number[1]!;
    final digits = whole + (number[2] ?? '');
    final point = whole.length + int.parse(number[3] ?? '0');
    if (point < -12 || point > 28) throw const AppError('m59Value');
    final (left, right) = switch (point) {
      <= 0 => ('0', ''.padRight(-point, '0') + digits),
      _ when point >= digits.length => (digits.padRight(point, '0'), ''),
      _ => (digits.substring(0, point), digits.substring(point)),
    };
    final integral = left.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final fractional = right.replaceFirst(RegExp(r'0+$'), '');
    return fractional.isEmpty ? integral : '$integral.$fractional';
  }

  static BigInt decimal(
    String value,
    int scale,
    CatalogNumberStyle style, {
    bool invariant = false,
  }) {
    BigInt? parse(String decimal, String? grouping) {
      final parts = value.split(decimal);
      if (parts.length > 2) return null;
      var whole = parts.first;
      if (grouping != null && whole.contains(grouping)) {
        final formatted = '^\\d{1,3}(?:${RegExp.escape(grouping)}\\d{3})+\$';
        if (!RegExp(formatted).hasMatch(whole)) return null;
        whole = whole.replaceAll(grouping, '');
      }
      if (!RegExp(r'^\d{1,19}$').hasMatch(whole)) return null;
      var fraction = parts.length == 1 ? '' : parts.last;
      if (parts.length == 2 && !RegExp(r'^\d{1,12}$').hasMatch(fraction)) {
        return null;
      }
      // Excel commonly pads an integer with .00. Only excess zeroes are exact.
      if (fraction.length > scale) {
        if (fraction.substring(scale).contains(RegExp('[1-9]'))) return null;
        fraction = fraction.substring(0, scale);
      }
      return BigInt.parse(whole + fraction.padRight(scale, '0'));
    }

    final us = style == CatalogNumberStyle.indonesian && !invariant
        ? null
        : parse('.', invariant ? null : ',');
    final id = style == CatalogNumberStyle.english || invariant
        ? null
        : parse(',', '.');
    if ((us == null && id == null) || (us != null && id != null && us != id)) {
      throw const AppError('m59Value');
    }
    return (us ?? id)!;
  }

  static String currencyAmount(String value, CurrencyPolicy currency) {
    final prefix = RegExp(
      r'^(Rp\.?|IDR|USD|MYR|EUR|RM|\$|€)\s*',
      caseSensitive: false,
    ).firstMatch(value);
    if (prefix == null) return value;
    final code = switch (prefix[1]!.toUpperCase()) {
      'RP' || 'RP.' => 'IDR',
      'RM' => 'MYR',
      r'$' => 'USD',
      '€' => 'EUR',
      final String code => code,
    };
    if (code != currency.code) throw const AppError('currencyMismatch');
    return value.substring(prefix.end);
  }

  static CalendarDate date(String value, CatalogDateOrder order) {
    if (RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(value)) {
      return CalendarDate(value);
    }
    final parts = RegExp(
      r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$',
    ).firstMatch(value);
    if (parts == null) throw const AppError('m59Value');
    final first = int.parse(parts[1]!);
    final second = int.parse(parts[2]!);
    final dayFirst = switch (order) {
      CatalogDateOrder.dayFirst => true,
      CatalogDateOrder.monthFirst => false,
      CatalogDateOrder.review when first > 12 || first == second => true,
      CatalogDateOrder.review when second > 12 => false,
      CatalogDateOrder.review => throw const AppError('m59Value'),
    };
    return CalendarDate(
      '${parts[3]}-${(dayFirst ? second : first).toString().padLeft(2, '0')}-${(dayFirst ? first : second).toString().padLeft(2, '0')}',
    );
  }

  static bool boolean(String value) => switch (value.toLowerCase()) {
    '1' || 'yes' || 'ya' || 'true' || 'aktif' => true,
    '0' || 'no' || 'tidak' || 'false' || 'nonaktif' => false,
    _ => throw const AppError('m59Value'),
  };
}
