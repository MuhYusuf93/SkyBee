import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_app/features/lan/application/wifi_direct.dart';
import 'package:kasir_platform/kasir_platform.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  const platform = KasirPlatform();
  final path = <String, Object>{
    'local': '192.168.73.2',
    'owner': '192.168.73.1',
    'prefix': 24,
    'interface': 'test-group-interface',
    'group': 'fixture-a',
  };
  tearDown(
    () => messenger.setMockMethodCallHandler(KasirPlatform.channel, null),
  );

  test(
    'denied Android permission starts no discovery and touches no workspace',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
        calls.add(call.method);
        return false;
      });
      final client = WifiDirectSession(platform, host: false);
      await expectLater(
        client.begin(),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            'm55DirectPermission',
          ),
        ),
      );
      await client.close();
      expect(calls, ['wifiDirectPermission']);
    },
  );

  test(
    'cancel closes native session and a late group callback is ignored',
    () async {
      final waiting = Completer<Object?>();
      final entered = Completer<void>();
      final calls = <String>[];
      messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
        calls.add(call.method);
        if (call.method == 'wifiDirectPath') {
          entered.complete();
          return waiting.future;
        }
        return true;
      });
      final host = WifiDirectSession(platform, host: true);
      await host.begin();
      final reading = expectLater(host.path(), throwsA(isA<AppError>()));
      await entered.future;
      await host.close();
      waiting.complete(path);
      await reading;
      expect(calls, [
        'wifiDirectPermission',
        'wifiDirectBegin',
        'wifiDirectPath',
        'wifiDirectClose',
      ]);
    },
  );

  test(
    'switching transport retains the LAN endpoint, credential and ambiguous draft',
    () async {
      final stored = <String, dynamic>{
        'endpoint': LanEndpoint(
          '192.168.0.15',
          lanPort,
          lanSecret(),
          'store',
          'authority',
        ).toJson(),
        'paired': true,
        'token': lanSecret(),
        'operation': 'unresolved',
        'payload': 'retained wire payload',
        'lines': [
          {'count': 2},
        ],
      };
      var secret = jsonEncode(stored);
      var closed = false;
      messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
        switch (call.method) {
          case 'key':
            return secret;
          case 'saveSecret':
            secret = (call.arguments as Map)['secret'] as String;
            return null;
          case 'wifiDirectPath':
            return path;
          case 'wifiDirectClose':
            closed = true;
            return null;
          default:
            return true;
        }
      });
      final client = LanWarehouse(platform);
      await client.load();
      final direct = WifiDirectSession(platform, host: false);
      await direct.begin();
      await client.selectTransport(direct);
      expect(client.directSelected, isTrue);
      expect(jsonDecode(secret), {...stored, 'directSelected': true});
      await client.releaseDirect();
      expect(closed, isTrue);
      await expectLater(
        client.catalog(''),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            'm55DirectDisconnected',
          ),
        ),
      );
      final restarted = LanWarehouse(platform);
      await restarted.load();
      expect(restarted.directSelected, isTrue);
      await restarted.selectTransport(null);
      expect(jsonDecode(secret), {...stored, 'directSelected': false});
      expect(restarted.address, '192.168.0.15');
      expect(restarted.operation, 'unresolved');
    },
  );

  test(
    'changing group identity, owner or interface invalidates a live path',
    () {
      final first = WifiDirectPath.fromJson(path);
      expect(first.contains(InternetAddress('192.168.73.10')), isTrue);
      expect(first.contains(InternetAddress('192.168.74.10')), isFalse);
      for (final changed in [
        {'group': 'second'},
        {'owner': '192.168.73.9'},
        {'interface': 'second'},
      ]) {
        expect(
          first.sameLink(WifiDirectPath.fromJson({...path, ...changed})),
          isFalse,
        );
      }
      expect(
        () => WifiDirectPath.fromJson({...path, 'owner': '192.168.74.9'}),
        throwsA(isA<AppError>()),
      );
    },
  );

  test(
    'source-bound HTTP connection negotiates TLS before sending the request',
    () => HttpOverrides.runWithHttpOverrides(() async {
      final identity = LanTlsIdentity.generate();
      final loopback = InternetAddress.loopbackIPv4;
      final listener = await HttpServer.bindSecure(
        loopback,
        0,
        identity.context(),
      );
      var requests = 0;
      InternetAddress? remote;
      listener.listen((request) async {
        requests++;
        remote = request.connectionInfo!.remoteAddress;
        await request.drain<void>();
        request.response.write('{"ok":true}');
        await request.response.close();
      });
      addTearDown(() => listener.close(force: true));
      final good = LanEndpoint(
        loopback.address,
        listener.port,
        identity.pin,
        'store',
        'authority',
      );
      final bad = LanEndpoint(
        loopback.address,
        listener.port,
        lanSecret(),
        'store',
        'authority',
      );
      final source = Platform.isWindows
          ? loopback
          : InternetAddress('127.0.0.2');
      expect(
        await good.call(
          'catalog',
          {},
          allowLoopbackForTest: true,
          sourceAddress: source,
        ),
        {'ok': true},
      );
      expect(remote, source);
      await expectLater(
        bad.call(
          'catalog',
          {},
          allowLoopbackForTest: true,
          sourceAddress: source,
        ),
        throwsA(isA<HandshakeException>()),
      );
      expect(requests, 1);
    }, _RealHttpOverrides()),
  );
}

class _RealHttpOverrides extends HttpOverrides {}
