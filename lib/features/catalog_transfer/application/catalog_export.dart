import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;

import '../../../core/domain/app_error.dart';
import '../../../data/database/database_coordinator.dart';
import '../../inventory/domain/product_attributes.dart';
import '../../management/application/management_service.dart';
import 'catalog_document.dart';
import 'catalog_mapping.dart';

enum CatalogFileFormat {
  csv('text/csv'),
  xlsx('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');

  const CatalogFileFormat(this.mime);
  final String mime;
}

typedef CatalogOutputSheet = ({String name, List<List<String?>> rows});

final class CatalogArtifact {
  CatalogArtifact(this.name, this.format, this.bytes);
  final String name;
  final CatalogFileFormat format;
  final Uint8List bytes;
}

abstract final class CatalogFileEncoder {
  static const _sheetNs =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const _officeRels =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  static const _packageRels =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  static const _ct =
      'http://schemas.openxmlformats.org/package/2006/content-types';

  static Uint8List encode(
    List<CatalogOutputSheet> sheets,
    CatalogFileFormat format,
  ) {
    if (sheets.isEmpty || sheets.length > CatalogLimits.sheets) catalogLimit();
    if (format == CatalogFileFormat.csv) {
      final csv = StringBuffer('\ufeff');
      for (final row in sheets.single.rows) {
        csv.writeln(
          row
              .map((cell) {
                var value = cell ?? '';
                if (CatalogMapping.requiresCsvEscape(value)) value = "'$value";
                return '"${value.replaceAll('"', '""')}"';
              })
              .join(','),
        );
        if (csv.length > CatalogLimits.fileBytes) catalogLimit();
      }
      return _bounded(Uint8List.fromList(utf8.encode(csv.toString())));
    }
    final archive = Archive();
    var expanded = 0;
    void add(String path, String xml) {
      final data = utf8.encode(xml);
      expanded += data.length;
      if (expanded > CatalogLimits.xmlBytes || data.length > 16 * 1024 * 1024) {
        catalogLimit();
      }
      archive.addFile(ArchiveFile.bytes(path, data));
    }

    add(
      '[Content_Types].xml',
      '<Types xmlns="$_ct">'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
          '${[for (var i = 1; i <= sheets.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}'
          '</Types>',
    );
    add(
      '_rels/.rels',
      '<Relationships xmlns="$_packageRels">'
          '<Relationship Id="rId1" Type="$_officeRels/officeDocument" Target="xl/workbook.xml"/>'
          '</Relationships>',
    );
    add(
      'xl/_rels/workbook.xml.rels',
      '<Relationships xmlns="$_packageRels">'
          '${[for (var i = 1; i <= sheets.length; i++) '<Relationship Id="rId$i" Type="$_officeRels/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}'
          '</Relationships>',
    );
    add(
      'xl/workbook.xml',
      '<workbook xmlns="$_sheetNs" xmlns:r="$_officeRels"><sheets>'
          '${[for (var i = 0; i < sheets.length; i++) '<sheet name="${_xml(sheets[i].name)}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}'
          '</sheets></workbook>',
    );
    for (var i = 0; i < sheets.length; i++) {
      final sheet = sheets[i];
      final xml = StringBuffer('<worksheet xmlns="$_sheetNs"><sheetData>');
      for (var r = 0; r < sheet.rows.length; r++) {
        final number = r + 1;
        final row = sheet.rows[r];
        xml.write('<row r="$number">');
        for (var col = 0; col < row.length; col++) {
          final value = row[col];
          if (value == null || value.isEmpty) continue;
          xml.write(
            '<c r="${_column(col)}$number" t="inlineStr">'
            '<is><t xml:space="preserve">${_xml(value)}</t></is></c>',
          );
        }
        xml.write('</row>');
        if (xml.length > 16 * 1024 * 1024) catalogLimit();
      }
      xml.write('</sheetData></worksheet>');
      add('xl/worksheets/sheet${i + 1}.xml', xml.toString());
    }
    return _bounded(ZipEncoder().encodeBytes(archive));
  }

  static Uint8List _bounded(Uint8List bytes) {
    if (bytes.length > CatalogLimits.fileBytes) catalogLimit();
    return bytes;
  }

  static String _column(int index) {
    var i = index + 1;
    var result = '';
    while (i > 0) {
      i--;
      result = String.fromCharCode(65 + i % 26) + result;
      i ~/= 26;
    }
    return result;
  }

  static String _xml(String value) {
    if (RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]').hasMatch(value)) {
      throw const AppError('m59Value');
    }
    return const HtmlEscape(HtmlEscapeMode.attribute).convert(value);
  }
}

/// Keyset pages release the DB lease before compression and picker IO. A
/// revision change rejects a mixed-time export instead of dropping/adding rows.
final class CatalogExportService {
  const CatalogExportService(this.database, this.access);
  final DatabaseCoordinator database;
  final ManagementService access;

  Future<CatalogArtifact> create(
    CatalogData data,
    CatalogFileFormat format,
    String language, {
    bool template = false,
    bool Function()? stillOpen,
  }) async {
    await access.authorizeCurrent();
    final generation = database.generation,
        revision = database.revision,
        grant = access.generation;
    void requireCurrent() {
      access.requireAccess();
      if (generation != database.generation ||
          grant != access.generation ||
          revision != database.revision ||
          (stillOpen != null && !stillOpen())) {
        throw const AppError('m59ReviewAgain');
      }
    }

    final types =
        data == CatalogData.products && format == CatalogFileFormat.xlsx
        ? [
            CatalogData.categories,
            CatalogData.suppliers,
            CatalogData.shelves,
            CatalogData.groups,
            data,
          ]
        : [data];
    final output = <CatalogOutputSheet>[];
    var cells = 0;
    var characters = 0;
    for (final type in types) {
      final includeUnits =
          type == CatalogData.products && database.schemaVersion >= 68;
      final fields = includeUnits ? type.mappingFields : type.fields;
      final rows = <List<String?>>[
        [
          includeUnits ? CatalogMapping.unitsMarker : CatalogMapping.marker,
          for (final field in fields) field.label(language),
        ],
      ];
      if (!template) {
        var last = '';
        while (true) {
          await database.allowQueuedContinuations();
          final next = await database.read((db) async {
            await access.authorize(db);
            requireCurrent();
            return db.rawQuery(_query(type, includeUnits: includeUnits), [
              last,
            ]);
          });
          for (final row in next) {
            final formatted = [
              type.name,
              for (final field in fields) _value(type, field, row),
            ];
            for (final cell in formatted.whereType<String>()) {
              characters += cell.length;
              cells++;
            }
            if (rows.length >= CatalogLimits.rows ||
                cells > CatalogLimits.cells ||
                characters > CatalogLimits.fileBytes) {
              catalogLimit();
            }
            rows.add(formatted);
          }
          if (next.length < 200) break;
          last = next.last['id'] as String;
        }
      }
      output.add((name: _sheetName(type, language), rows: rows));
    }
    final bytes = await compute(_encode, (output, format));
    await access.authorizeCurrent();
    requireCurrent();
    final stamp = access.clock.now
        .toLocal()
        .toIso8601String()
        .replaceAll(RegExp(r'[-:]'), '')
        .replaceFirst('T', '-')
        .substring(0, 15);
    final prefix = template ? 'SkyBee-Template-$language' : 'SkyBee-Katalog';
    return CatalogArtifact(
      '$prefix-${data.name}-$stamp.${format.name}',
      format,
      bytes,
    );
  }

  static Uint8List _encode(
    (List<CatalogOutputSheet>, CatalogFileFormat) input,
  ) => CatalogFileEncoder.encode(input.$1, input.$2);

  static String _sheetName(CatalogData data, String language) => switch (data) {
    CatalogData.products => language == 'id' ? 'Barang' : 'Products',
    CatalogData.categories => language == 'id' ? 'Kategori' : 'Categories',
    CatalogData.shelves => language == 'id' ? 'Rak' : 'Shelves',
    CatalogData.suppliers => 'Suppliers',
    CatalogData.members => 'Members',
    CatalogData.groups => language == 'id' ? 'Kelompok' : 'Product groups',
  };

  static String _query(CatalogData type, {required bool includeUnits}) {
    if (type == CatalogData.products) {
      return '''SELECT p.*,settings.currency_code,settings.currency_scale,
          c.name AS category_name,s.name AS supplier_name,h.name AS shelf_name,
          g.name AS group_name,v.label AS variant_name,ref.cost_micros AS purchase_reference,
          ref.pack_size AS reference_pack_size,ref.pack_label AS reference_pack_label
          ${includeUnits ? ''', (SELECT json_group_array(json_object(
            'id', u.id, 'label', u.label, 'alias', u.alias, 'factor', u.factor,
            'priceMinor', u.price_minor, 'barcode', u.barcode, 'active', u.active,
            'purchase', u.purchase_enabled, 'sale', u.sale_enabled)) FROM (
              SELECT * FROM product_units WHERE product_id=p.id AND legacy=0 ORDER BY id COLLATE BINARY
            ) u) AS unit_definitions''' : ''}
        FROM products p
        JOIN store_settings settings ON settings.id=1
        LEFT JOIN categories c ON c.id=p.category_id
        LEFT JOIN suppliers s ON s.id=p.master_supplier_id
        LEFT JOIN shelves h ON h.id=p.shelf_id
        LEFT JOIN product_groups g ON g.id=p.product_group_id
        LEFT JOIN product_group_variants v ON v.id=p.product_group_variant_id
        LEFT JOIN product_purchase_references ref ON ref.product_id=p.id
        WHERE p.is_deleted=0 AND p.id COLLATE BINARY>? ORDER BY p.id COLLATE BINARY LIMIT 200''';
    }
    final (table, active) = switch (type) {
      CatalogData.categories => ('categories', 'is_deleted=0'),
      CatalogData.suppliers => ('suppliers', 'is_deleted=0'),
      CatalogData.shelves => ('shelves', 'is_deleted=0'),
      CatalogData.members => ('customers', 'is_deleted=0'),
      CatalogData.groups => ('product_groups', 'archived=0'),
      CatalogData.products => throw StateError('Unexpected catalog type'),
    };
    return 'SELECT * FROM $table WHERE $active AND id COLLATE BINARY>? ORDER BY id COLLATE BINARY LIMIT 200';
  }

  static String? _value(
    CatalogData data,
    CatalogField field,
    Map<String, Object?> row,
  ) {
    if (data != CatalogData.products) {
      final key = switch (field) {
        CatalogField.recordId => 'id',
        CatalogField.name => 'name',
        CatalogField.phone =>
          data == CatalogData.members ? 'phone_number' : 'contact_number',
        CatalogField.address => 'address',
        CatalogField.email => 'email',
        CatalogField.website => 'website',
        CatalogField.attribute => 'attribute_label',
        _ => throw StateError('Unexpected master field'),
      };
      return row[key] as String?;
    }
    final scale = row['currency_scale'] as int;
    final tracked = row['stock_tracking_enabled'] != 0;
    final referencePack = row['reference_pack_size'];
    final hasMatchingPack =
        referencePack == row['pack_size'] &&
        row['reference_pack_label'] == row['pack_label'];
    final value = switch (field) {
      CatalogField.recordId => row['id'],
      CatalogField.name => row['name'],
      CatalogField.sku => row['sku'],
      CatalogField.barcode => row['barcode'],
      CatalogField.price => _decimal(
        row['selling_price_rupiah'] as int?,
        scale,
      ),
      CatalogField.cost => _decimal(
        (tracked
                ? referencePack == null
                      ? row['purchase_reference']
                      : null
                : row['reference_cost_micros'])
            as int?,
        scale + 6,
      ),
      CatalogField.packCost =>
        !tracked || referencePack == null || !hasMatchingPack
            ? null
            : _decimal(row['purchase_reference'] as int?, scale + 6),
      CatalogField.stock => null,
      CatalogField.tracking => tracked ? '1' : '0',
      CatalogField.currency => row['currency_code'],
      CatalogField.category => row['category_name'],
      CatalogField.categoryId => row['category_id'],
      CatalogField.supplier => row['supplier_name'],
      CatalogField.supplierId => row['master_supplier_id'],
      CatalogField.shelf => row['shelf_name'],
      CatalogField.shelfId => row['shelf_id'],
      CatalogField.group => row['group_name'],
      CatalogField.groupId => row['product_group_id'],
      CatalogField.variant => row['variant_name'],
      CatalogField.distinction => row['product_group_distinction'],
      CatalogField.unit => row['base_unit_label'] ?? 'pcs',
      CatalogField.packLabel => row['pack_label'],
      CatalogField.packSize => row['pack_size'],
      CatalogField.multipleUnits =>
        row['unit_definitions'] == '[]' ? null : row['unit_definitions'],
      CatalogField.wholesale => _decimal(
        row['wholesale_price_minor'] as int?,
        scale,
      ),
      CatalogField.size => ProductAttributes.fromRow(row).sizeText('en'),
      CatalogField.sizeUnit => ProductAttributes.fromRow(row).unit,
      CatalogField.minStock => row['min_stock'],
      CatalogField.expiry => tracked ? null : row['reference_expiry_date'],
      CatalogField.expiryEnabled => row['expiry_enabled'],
      CatalogField.warranty => row['warranty_months'],
      CatalogField.note => row['product_note'],
      CatalogField.lowStock => row['low_stock_enabled'],
      _ => throw StateError('Unexpected product field'),
    };
    return value?.toString();
  }

  static String? _decimal(int? value, int scale) {
    if (value == null) return null;
    final digits = value.toString().padLeft(scale + 1, '0');
    if (scale == 0) return digits;
    final end = digits.length - scale;
    return '${digits.substring(0, end)}.${digits.substring(end)}';
  }
}
