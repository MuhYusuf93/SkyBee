import 'package:sqflite/sqflite.dart';

import '../domain/store_address.dart';

abstract interface class AddressLookup {
  /// A missing parent means provinces. Every other list is parent-scoped.
  Future<List<AddressRegion>> regions({
    String? parent,
    String query = '',
    String postalCode = '',
  });

  Future<List<List<AddressRegion>>> districtsForPostalCode(String code);
  Future<List<String>> postalCodesForVillage(String village);
  Future<List<AddressRegion>> villagesNamed(String name);
}

/// Both platform adapters use this schema and these bounded read-only queries.
final class SqlAddressLookup implements AddressLookup {
  SqlAddressLookup(this._open);
  final Future<Database> Function() _open;
  Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } on Object {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  static final _regencyPrefix = RegExp(
    r'^(?:(?:kabupaten|kota)(?:\s+administrasi)?|kab\.?)(?:\s+|$)',
  );

  @override
  Future<List<AddressRegion>> regions({
    String? parent,
    String query = '',
    String postalCode = '',
  }) async {
    final db = await _database();
    final regencies = parent?.length == 2;
    final cleaned = query.trim().toLowerCase();
    final filter = regencies
        ? cleaned.replaceFirst(_regencyPrefix, '')
        : cleaned;
    final prioritize =
        parent?.length == 8 && StoreAddress.isPostalCode(postalCode);
    final rows = await db.rawQuery(
      '''
      SELECT r.code,r.name FROM region r
      WHERE r.parent=? ${filter.isEmpty ? '' : 'AND instr(r.search_name,?)>0'}
      ORDER BY
        ${prioritize ? 'EXISTS(SELECT 1 FROM postal p WHERE p.code=? AND p.village=r.code) DESC,' : ''}
        r.search_name, r.code
      ''',
      [parent ?? '', if (filter.isNotEmpty) filter, if (prioritize) postalCode],
    );
    return [for (final row in rows) _region(row)];
  }

  @override
  Future<List<List<AddressRegion>>> districtsForPostalCode(String code) async {
    if (!StoreAddress.isPostalCode(code)) return const [];
    final db = await _database();
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT province.code AS province_id, province.name AS province_name,
        regency.code AS regency_id, regency.name AS regency_name,
        district.code AS district_id, district.name AS district_name
      FROM postal
      JOIN region village ON village.code=postal.village
      JOIN region district ON district.code=village.parent
      JOIN region regency ON regency.code=district.parent
      JOIN region province ON province.code=regency.parent
      WHERE postal.code=?
      ORDER BY province.search_name, regency.search_name,
        district.search_name, district.code
      ''',
      [code],
    );
    return [
      for (final row in rows)
        [
          for (final level in ['province', 'regency', 'district'])
            (
              id: row['${level}_id'] as String,
              name: row['${level}_name'] as String,
            ),
        ],
    ];
  }

  @override
  Future<List<String>> postalCodesForVillage(String village) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT code FROM postal WHERE village=? ORDER BY code',
      [village],
    );
    return [for (final row in rows) row['code'] as String];
  }

  @override
  Future<List<AddressRegion>> villagesNamed(String name) async {
    final db = await _database();
    final rows = await db.rawQuery(
      'SELECT code,name FROM region WHERE level=4 AND search_name=? ORDER BY code',
      [name.trim().toLowerCase()],
    );
    return [for (final row in rows) _region(row)];
  }

  static AddressRegion _region(Map<String, Object?> row) =>
      (id: row['code'] as String, name: row['name'] as String);
}
