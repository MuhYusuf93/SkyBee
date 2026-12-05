import 'package:flutter/foundation.dart';
import 'dart:io';

import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

/// Android owns the ongoing notification and CPU lease. Other platforms retain
/// the process lifetime used by the local contract harness.
class LanHostLifetime {
  LanHostLifetime(this.platform);
  final KasirPlatform platform;
  String? _owner;

  Future<void> start({required String title, required String text}) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final owner = const IdGenerator().next().value;
    _owner = owner;
    try {
      final started = await platform
          .call<bool>('lanHostStart', {
            'owner': owner,
            'title': title,
            'text': text,
          })
          .timeout(const Duration(seconds: 10));
      if (!started || _owner != owner) {
        throw const AppError('m55Unavailable');
      }
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  Future<void> stop() async {
    final owner = _owner;
    _owner = null;
    if (owner != null) {
      await platform.channelCall('lanHostStop', {'owner': owner});
    }
  }
}
