import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/platform/browser_tools.dart';
import '../../../data/database/database_coordinator.dart';
import '../../management/application/management_service.dart';
import 'catalog_document.dart';
import 'catalog_export.dart';
import 'catalog_mapping.dart';

/// The native provider has only created an empty document at this point.
final class CatalogExportTarget {
  const CatalogExportTarget._(
    this._file,
    this._token,
    this._databaseGeneration,
    this._accessGeneration,
  );
  final CatalogArtifact _file;
  final String _token;
  final int _databaseGeneration, _accessGeneration;
}

/// Gates local document choices and output. No picker, staging data, mapping
/// values or exported catalog uses a synchronization endpoint.
final class CatalogTransferIo {
  const CatalogTransferIo(this.database, this.access, this.platform);
  final DatabaseCoordinator database;
  final ManagementService access;
  final KasirPlatform platform;

  Future<Uint8List?> pick({required bool Function() stillOpen}) async {
    await access.authorizeCurrent();
    final generation = database.generation, grant = access.generation;
    final bytes = kIsWeb
        ? await pickBrowserFile('.xlsx,.csv,.tsv', CatalogLimits.fileBytes)
        : await access.systemInteraction(
            () => platform.callNullable<Uint8List>('pickCatalogFile'),
          );
    // A system picker may have suspended the owner session. Its bounded input
    // may cross that suspension, with authorization required again before use.
    _checkCurrent(generation, grant, stillOpen);
    return bytes;
  }

  Future<void> download(
    CatalogArtifact file, {
    required bool Function() stillOpen,
  }) async {
    final generation = database.generation, grant = access.generation;
    await access.authorizeCurrent();
    _checkCurrent(generation, grant, stillOpen);
    downloadBrowserFile(file.name, file.format.mime, file.bytes);
  }

  Future<CatalogExportTarget?> chooseDestination(
    CatalogArtifact file, {
    required bool Function() stillOpen,
  }) async {
    await access.authorizeCurrent();
    final generation = database.generation, grant = access.generation;
    _checkCurrent(generation, grant, stillOpen);
    final target = await access.systemInteraction(
      () => platform.callNullable<String>('chooseReportExport', {
        'displayName': file.name,
        'mime': file.format.mime,
      }),
      discard: _cancel,
    );
    if (target == null) return null;
    try {
      _checkCurrent(generation, grant, stillOpen);
    } catch (_) {
      await _cancel(target);
      rethrow;
    }
    return CatalogExportTarget._(file, target, generation, grant);
  }

  Future<void> write(
    CatalogExportTarget target, {
    required bool Function() stillOpen,
  }) async {
    try {
      await access.authorizeCurrent();
      _checkCurrent(
        target._databaseGeneration,
        target._accessGeneration,
        stillOpen,
      );
      final verified = await platform.call<bool>('writeCatalogFile', {
        'token': target._token,
        'bytes': target._file.bytes,
      });
      if (!verified) throw const AppError('m59FileWriteFailed');
    } finally {
      await cancel(target);
    }
  }

  Future<void> cancel(CatalogExportTarget target) => _cancel(target._token);

  Future<void> _cancel(String? token) async {
    if (token != null) {
      await platform.channelCall('cancelReportExport', {'token': token});
    }
  }

  void _checkCurrent(int generation, int grant, bool Function() stillOpen) {
    if (!stillOpen() ||
        generation != database.generation ||
        grant != access.generation) {
      throw const AppError('m59ReviewAgain');
    }
  }

  String _key(CatalogData type, CatalogRow header) => sha256
      .convert(
        utf8.encode(
          jsonEncode([
            type.name,
            for (final cell in header.cells)
              CatalogMapping.normalize(cell?.value ?? ''),
          ]),
        ),
      )
      .toString();

  Future<void> storeMapping(
    CatalogData type,
    CatalogRow header,
    Map<int, CatalogField> mapping,
  ) async {
    await access.authorizeCurrent();
    final key = _key(type, header);
    final value = jsonEncode(
      mapping.map((index, field) => MapEntry(index.toString(), field.name)),
    );
    if (kIsWeb) {
      writeBrowserPreference('catalog-mapping:$key', value);
      return;
    }
    await platform.call<bool>('catalogMappingSave', {
      'key': key,
      'mapping': value,
    });
  }

  Future<Map<int, CatalogField>?> loadMapping(
    CatalogData type,
    CatalogRow header,
  ) async {
    await access.authorizeCurrent();
    final key = _key(type, header);
    final value = kIsWeb
        ? readBrowserPreference('catalog-mapping:$key')
        : await platform.callNullable<String>('catalogMappingLoad', {
            'key': key,
          });
    if (value == null) return null;
    await access.authorizeCurrent();
    try {
      final decoded = jsonDecode(value) as Map<String, dynamic>;
      final mapping = decoded.map(
        (index, field) => MapEntry(
          int.parse(index),
          CatalogField.values.byName(field as String),
        ),
      );
      if (mapping.keys.any((i) => i < 0 || i >= CatalogLimits.columns) ||
          mapping.values.toSet().length != mapping.length ||
          !mapping.values.every(type.mappingFields.contains)) {
        return null;
      }
      return mapping;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    } on TypeError {
      return null;
    }
  }
}
