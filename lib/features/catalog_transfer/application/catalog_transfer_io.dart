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
    await access.authorizeCurrent();
    if (!stillOpen() ||
        generation != database.generation ||
        grant != access.generation) {
      throw const AppError('m59ReviewAgain');
    }
    return bytes;
  }

  Future<bool> save(
    CatalogArtifact file, {
    required bool Function() stillOpen,
  }) async {
    await access.authorizeCurrent();
    final generation = database.generation, grant = access.generation;
    void check() {
      access.requireAccess();
      if (!stillOpen() ||
          generation != database.generation ||
          grant != access.generation) {
        throw const AppError('m59ReviewAgain');
      }
    }

    check();
    if (kIsWeb) {
      downloadBrowserFile(file.name, file.format.mime, file.bytes);
      return true;
    }
    Future<void> cancel(String? token) async {
      if (token != null) {
        await platform.channelCall('cancelReportExport', {'token': token});
      }
    }

    final target = await access.systemInteraction(
      () => platform.callNullable<String>('chooseReportExport', {
        'displayName': file.name,
        'mime': file.format.mime,
      }),
      discard: cancel,
    );
    if (target == null) return false;
    try {
      await access.authorizeCurrent();
      check();
      return await platform.call<bool>('writeCatalogFile', {
        'token': target,
        'bytes': file.bytes,
      });
    } finally {
      await cancel(target);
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
          !mapping.values.every(type.fields.contains)) {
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
