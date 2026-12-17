import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'lan_transport.dart';
import 'wifi_direct.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/domain/deep_search.dart';

const _alias = 'lan-warehouse-v1';

/// Route-owned state, durably stored in an installation-local wrapped file.
/// It never creates local receipt, inventory, ledger or checkout rows.
final class LanWarehouse {
  LanWarehouse(
    this.platform, {
    @visibleForTesting this.allowLoopbackForTest = false,
  });
  final KasirPlatform platform;
  final bool allowLoopbackForTest;
  LanJson _state = {};
  Future<void>? _submission;
  bool _supportsSelection = false;
  WifiDirectSession? _direct;
  WifiDirectPath? _selectedPath;
  bool _directSelected = false;
  bool get directSelected => _directSelected;
  bool get directLinkSelected => _selectedPath != null;
  bool get supportsSelection => _supportsSelection;
  bool _supportsUnits = false;
  bool get supportsUnits => _supportsUnits;
  bool _supportsAdaptiveSearch = false;
  bool _supportsDeepSearch = false;
  bool _supportsExactCatalogCode = false;
  bool get supportsDeepSearch => _supportsDeepSearch;
  bool get supportsAdaptiveSearch => _supportsAdaptiveSearch;
  bool get configured => _state['endpoint'] != null;
  bool get paired => _state['paired'] == true;
  String? get operation => _state['operation'] as String?;
  String? get result => _state['result'] as String?;
  String? get receipt => _state['receipt'] as String?;
  String? get address => _state['lanAddressKnown'] == false
      ? null
      : _state['endpoint']?['address'] as String?;
  List<LanJson> get lines => List.unmodifiable(
    (_state['lines'] as List<dynamic>? ?? []).cast<LanJson>().map(
      Map<String, dynamic>.unmodifiable,
    ),
  );
  String? get currency => _state['currency'] as String?;
  String? get zone => _state['zone'] as String?;

  static Future<bool> hasConfiguration(KasirPlatform platform) async {
    final value = await readLanSecret(platform, _alias);
    return value != null && (jsonDecode(value) as LanJson)['endpoint'] != null;
  }

  Future<void> load() async {
    final value = await readLanSecret(platform, _alias);
    _state = value == null ? {} : jsonDecode(value) as LanJson;
    _directSelected = _state['directSelected'] == true;
  }

  Future<void> _save(LanJson next) async {
    await platform.saveSecret(_alias, jsonEncode(next));
    _state = next;
  }

  /// Switch only the route. The installation, pin, token and all draft facts
  /// remain the same. A restored Direct preference needs fresh Android pairing.
  Future<void> selectTransport(WifiDirectSession? session) async {
    if (_submission != null) throw const AppError('m55Checking');
    final path = await session?.requirePath();
    if (session?.host == true || path != null && path.local == path.owner) {
      throw const AppError('m55DirectWrongOwner');
    }
    final previous = _direct;
    if (configured) await _save({..._state, 'directSelected': session != null});
    _direct = session;
    _selectedPath = path;
    _directSelected = session != null;
    if (previous != session) await previous?.close();
  }

  Future<void> releaseDirect() async {
    final previous = _direct;
    _direct = null;
    _selectedPath = null;
    await previous?.close();
  }

  Future<WifiDirectPath> _verifiedPath() async {
    final session = _direct;
    final selected = _selectedPath;
    if (session == null ||
        selected == null ||
        !selected.sameLink(await session.requirePath())) {
      throw const AppError('m55DirectDisconnected');
    }
    return selected;
  }

  Future<LanJson> _call(String action, LanJson body) async {
    final stored = _state['endpoint'] as LanJson;
    final path = _directSelected ? await _verifiedPath() : null;
    if (path == null && address == null) {
      throw const AppError('m55PrivateAddress');
    }
    final endpoint = LanEndpoint.fromJson({
      ...stored,
      if (path != null) 'address': path.owner.address,
    });
    return endpoint.call(
      action,
      {...body, 'token': _state['token']},
      allowLoopbackForTest: allowLoopbackForTest,
      sourceAddress: path?.local,
    );
  }

  Future<void> pair(String invitation) async {
    if (configured) throw const AppError('m55Access');
    if (invitation.length > 256) throw const FormatException();
    final parts = invitation.trim().split('|');
    if (parts.length != 7 || parts[0] != 'SKYBEE1' || !isLanSecret(parts[6])) {
      throw const FormatException();
    }
    final endpoint = LanEndpoint(
      parts[1],
      int.parse(parts[2]),
      parts[3],
      EntityId(parts[4]).value,
      EntityId(parts[5]).value,
    );
    _checkAddress(endpoint.address);
    if (_directSelected &&
        (await _verifiedPath()).owner.address != endpoint.address) {
      throw const AppError('m55DirectWrongOwner');
    }
    await _save({
      'endpoint': endpoint.toJson(),
      'token': lanSecret(),
      'directSelected': _directSelected,
      'lanAddressKnown': !_directSelected,
      'code': parts[6],
    });
    await retryPair();
  }

  Future<void> retryPair() async {
    if (!configured || paired) return;
    final response = await _call('pair', {'code': _state['code']});
    if (response['paired'] != true) throw const AppError('m55Unavailable');
    await _save({..._state, 'paired': true}..remove('code'));
  }

  void _checkAddress(String address) {
    final ip = InternetAddress.tryParse(address);
    if (ip == null ||
        !privateLanAddress(ip) && !(allowLoopbackForTest && ip.isLoopback)) {
      throw const AppError('m55PrivateAddress');
    }
  }

  Future<void> moveAddress(String address) async {
    _checkAddress(address);
    await _save({
      ..._state,
      'endpoint': {..._state['endpoint'] as LanJson, 'address': address},
      'lanAddressKnown': true,
    });
  }

  Future<LanJson> catalog(
    String query, {
    List<dynamic>? after,
    String? revision,
    ProductSelectionFilter filter = ProductSelectionFilter.none,
    bool suggestions = false,
  }) async {
    if (suggestions && !_supportsAdaptiveSearch) {
      throw const AppError('m58SearchVersion');
    }
    if (filter.packagingName != null && !_supportsUnits) {
      throw const AppError('m511UnitsDisabled');
    }
    final adaptive =
        _supportsAdaptiveSearch &&
        (after == null || (revision?.startsWith('m58:') ?? false));
    final result = await _call('catalog', {
      'unitsVersion': 1,
      'query': query,
      'after': after,
      'revision': revision,
      'filter': filter.toJson(),
      if (adaptive && query.trim().isNotEmpty)
        'search': suggestions ? 'suggestion1' : 'catalogue1',
    });
    _supportsSelection = result['selectionVersion'] == 1;
    _supportsUnits = result['unitsVersion'] == 1;
    if (filter.packagingName != null && !_supportsUnits) {
      throw const AppError('m511UnitsDisabled');
    }
    _supportsAdaptiveSearch = result['searchVersion'] == 1;
    _supportsDeepSearch = result['deepSearchVersion'] == 1;
    _supportsExactCatalogCode = result['exactCatalogCodeVersion'] == 1;
    if (adaptive && query.trim().isNotEmpty && !_supportsAdaptiveSearch) {
      throw const AppError('m58SearchVersion');
    }
    if (filter.active && !_supportsSelection) {
      throw const AppError('selectionUnavailable');
    }
    return result;
  }

  Future<LanJson> deepCatalog(
    DeepSearchRequest request, {
    List<dynamic>? after,
    String? revision,
    CatalogFacet? facet,
    String prefix = '',
    CatalogFacetCursor? facetAfter,
    String? exactCode,
  }) async {
    if (!_supportsDeepSearch) throw const AppError('m58SearchVersion');
    if (request.selection.packagingName != null && !_supportsUnits) {
      throw const AppError('m511UnitsDisabled');
    }
    final result = await _call('catalog-deep', {
      'version': 1,
      'unitsVersion': 1,
      'request': request.toJson(),
      'after': after,
      'revision': revision,
      if (facet != null) 'facet': facet.name,
      if (facet != null) 'prefix': prefix,
      if (facetAfter != null)
        'facetAfter': catalogFacetPositionJson(facetAfter),
      'exactCode': ?exactCode,
    });
    if (result['version'] != 1) throw const AppError('m58SearchVersion');
    _supportsUnits = result['unitsVersion'] == 1;
    if (request.selection.packagingName != null && !_supportsUnits) {
      throw const AppError('m511UnitsDisabled');
    }
    return result;
  }

  Future<LanJson?> exactProduct(String code) async {
    if (!_supportsExactCatalogCode) return null;
    final result = await deepCatalog(DeepSearchRequest(), exactCode: code);
    if (result['exactCatalogCodeVersion'] != 1) {
      throw const AppError('m58SearchVersion');
    }
    return (result['products'] as List).cast<LanJson>().singleOrNull;
  }

  Future<LanJson> filterMasters(
    String kind,
    String query,
    LanJson? after, {
    String? selectedId,
  }) {
    if (!_supportsSelection) throw const AppError('selectionUnavailable');
    return _call('filter-masters', {
      'kind': kind,
      'query': query,
      'after': after,
      'selected': selectedId,
    });
  }

  Future<void> saveLines(
    List<LanJson> next, {
    required String currency,
    required String zone,
  }) async {
    if (!paired || operation != null || _submission != null) {
      throw const AppError('m55Checking');
    }
    if (next.length > 100) throw const AppError('m53ReceiptDraftLimit');
    if (next.isNotEmpty &&
        lines.isNotEmpty &&
        (this.currency != currency || this.zone != zone)) {
      throw const AppError('m53ReceiptDraftChanged');
    }
    await _save({
      ..._state,
      'lines': next,
      'currency': currency,
      'zone': zone,
      'result': null,
      'receipt': null,
    });
  }

  /// Persist the exact wire payload before the first send. Every retry, even
  /// after process death, reads those same bytes and operation ID.
  Future<void> submit() => _submission ??= _submit().whenComplete(() {
    _submission = null;
  });

  Future<void> _submit() async {
    if (!paired) throw const AppError('m55Access');
    final checking = operation != null;
    final stored = checking
        ? jsonDecode(_state['payload'] as String) as LanJson
        : null;
    final sendingUnits = stored != null
        ? stored['unitsVersion'] == 1
        : lines.any((line) => line['unitId'] != null);
    if (sendingUnits && (await catalog(''))['unitsVersion'] != 1) {
      throw const AppError('m511UnitsDisabled');
    }
    if (!checking) {
      if (lines.isEmpty) throw const AppError('m53ReceiptDraftEmpty');
      final payload = jsonEncode({
        'currency': currency,
        'zone': zone,
        'lines': lines,
        if (sendingUnits) 'unitsVersion': 1,
      });
      if (utf8.encode(payload).length > lanRequestLimit ~/ 2) {
        throw const AppError('m53ReceiptDraftLimit');
      }
      await _save({
        ..._state,
        'operation': const IdGenerator().next().value,
        'payload': payload,
        'operationViaDirect': _directSelected,
        'result': null,
      });
    }
    final payload = _state['payload'] as String;
    final status =
        checking && (_directSelected || _state['operationViaDirect'] == true)
        ? await _call('receipt-status', {
            'id': operation,
            'hash': lanHash(payload),
          })
        : null;
    final response = status == null || status['known'] == false
        ? await _call('receipt', {'id': operation, 'payload': payload})
        : status;
    final receipt = response['receipt'] as String?;
    final rejection = response['rejection'] as String?;
    if ((receipt == null) == (rejection == null)) {
      throw const AppError('m55Unavailable');
    }
    await _save({
      ..._state,
      'operation': null,
      'payload': null,
      'operationViaDirect': null,
      if (receipt != null) 'lines': <LanJson>[],
      'result': rejection ?? 'm53ReceiptStatusPosted',
      'receipt': receipt,
    });
  }

  /// An ambiguous operation remains available for reconciliation until the
  /// owner explicitly resolves it outside the client; no payload is replayed.
  Future<void> disconnect({required bool ownerReconciled}) async {
    if (_submission != null || operation != null && !ownerReconciled) {
      throw const AppError('m55Checking');
    }
    await platform.removeSecret(_alias);
    _state = {};
    _directSelected = false;
    await releaseDirect();
  }
}
