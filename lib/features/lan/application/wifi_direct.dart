import 'dart:io';

import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';
import 'lan_transport.dart';

/// The verified IPv4 path for one Android Wi-Fi Direct group. The group and
/// interface are platform observations, not values supplied by a QR code.
final class WifiDirectPath {
  WifiDirectPath.fromJson(Map<Object?, Object?> json)
    : local = InternetAddress(json['local'] as String),
      owner = InternetAddress(json['owner'] as String),
      prefix = json['prefix'] as int,
      interface = json['interface'] as String,
      group = json['group'] as String,
      ownerName = json['ownerName'] as String? {
    if (!privateLanAddress(local) ||
        !privateLanAddress(owner) ||
        prefix < 1 ||
        prefix > 30 ||
        interface.isEmpty ||
        group.isEmpty ||
        !contains(owner)) {
      throw const AppError('m55DirectDisconnected');
    }
  }

  final InternetAddress local, owner;
  final int prefix;
  final String interface, group;
  final String? ownerName;

  bool contains(InternetAddress address) {
    if (!privateLanAddress(address)) return false;
    var bits = prefix;
    for (var i = 0; bits > 0; i++, bits -= 8) {
      final shift = bits >= 8 ? 0 : 8 - bits;
      if (local.rawAddress[i] >> shift != address.rawAddress[i] >> shift) {
        return false;
      }
    }
    return true;
  }

  bool sameLink(WifiDirectPath other) =>
      local == other.local &&
      owner == other.owner &&
      prefix == other.prefix &&
      group == other.group &&
      interface == other.interface;
}

/// Owns one native session. Closing invalidates late results and leaves the
/// wrapped shop workspace, receipt operation and draft intact.
final class WifiDirectSession {
  WifiDirectSession(this.platform, {required this.host});
  final KasirPlatform platform;
  final bool host;
  final String _id = lanSecret();
  bool _closed = false;
  bool _started = false;

  Future<T?> _call<T>(
    String action, [
    Map<String, Object?> args = const {},
  ]) async {
    if (_closed) throw const AppError('m55DirectDisconnected');
    try {
      final result = await platform
          .callNullable<T>('wifiDirect$action', {'session': _id, ...args})
          .timeout(const Duration(seconds: 8));
      if (_closed) throw const AppError('m55DirectDisconnected');
      return result;
    } on PlatformException catch (error) {
      throw AppError(
        error.code.startsWith('m55Direct') ? error.code : 'm55DirectFailed',
      );
    } on MissingPluginException {
      throw const AppError('m55DirectUnsupported');
    }
  }

  Future<void> begin() async {
    // Permission UI can wait for a human. The native result is invalidated
    // when the Activity detaches, and cancel closes this Dart session.
    try {
      final granted = await platform.callNullable<bool>(
        'wifiDirectPermission',
        {'session': _id},
      );
      if (granted != true) throw const AppError('m55DirectPermission');
    } on PlatformException catch (error) {
      throw AppError(
        error.code.startsWith('m55Direct') ? error.code : 'm55DirectFailed',
      );
    } on MissingPluginException {
      throw const AppError('m55DirectUnsupported');
    }
    if (_closed) throw const AppError('m55DirectDisconnected');
    _started = true;
    await _call<bool>('Begin', {'host': host});
  }

  Future<List<({String id, String name})>> peers() async => [
    for (final peer in await _call<List<Object?>>('Peers') ?? [])
      (id: (peer as Map)['id'] as String, name: peer['name'] as String),
  ];

  Future<void> connect(String peer) async {
    await _call<bool>('Connect', {'peer': peer});
  }

  Future<WifiDirectPath?> path() async {
    final result = await _call<Map<Object?, Object?>>('Path');
    return result == null ? null : WifiDirectPath.fromJson(result);
  }

  Future<WifiDirectPath> requirePath() async =>
      await path() ?? (throw const AppError('m55DirectDisconnected'));

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (_started) {
      await platform.callNullable<Object>('wifiDirectClose', {'session': _id});
    }
  }
}
