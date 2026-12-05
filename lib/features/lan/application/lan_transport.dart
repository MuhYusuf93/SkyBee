import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/domain/app_error.dart';

typedef LanJson = Map<String, dynamic>;

const lanPort = 41755;
const lanRequestLimit = 65536;
final _secretPattern = RegExp(r'^[a-f0-9]{64}$');

String lanSecret() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String lanHash(String value) => sha256.convert(utf8.encode(value)).toString();
bool isLanSecret(Object? value) =>
    value is String && _secretPattern.hasMatch(value);

bool lanEquals(String left, String right) {
  if (left.length != right.length) return false;
  var difference = 0;
  for (var i = 0; i < left.length; i++) {
    difference |= left.codeUnitAt(i) ^ right.codeUnitAt(i);
  }
  return difference == 0;
}

bool privateLanAddress(InternetAddress address) {
  if (address.type != InternetAddressType.IPv4) return false;
  final bytes = address.rawAddress;
  return bytes[0] == 10 ||
      bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31 ||
      bytes[0] == 192 && bytes[1] == 168;
}

/// Manual Android campaigns use a new DB and an independent wrapped workspace.
KasirPlatform lanStorage([KasirPlatform platform = const KasirPlatform()]) {
  if (platform.fixtureNamespace.isNotEmpty ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    return platform;
  }
  const database = String.fromEnvironment('KASIR_FIXTURE_DATABASE');
  final number = RegExp(
    r'^m5_acceptance_([0-9]{10,20})\.db$',
  ).firstMatch(database)?.group(1);
  return number == null
      ? platform
      : KasirPlatform(fixtureNamespace: 'test-m51-$number');
}

Future<String?> readLanSecret(KasirPlatform platform, String name) async {
  try {
    return await platform.key(name, allowCreate: false);
  } on PlatformException catch (error) {
    if (error.code == 'key_missing') return null;
    rethrow;
  }
}

/// Generated once per installation. The native wrapper protects the private
/// key at rest and excludes it from database archives and Android backup.
final class LanTlsIdentity {
  LanTlsIdentity(this.certificate, this.privateKey);
  final String certificate, privateKey;

  static LanTlsIdentity generate() {
    final pair = CryptoUtils.generateEcKeyPair();
    final key = pair.privateKey as ECPrivateKey;
    final csr = X509Utils.generateEccCsrPem(
      {'CN': 'SkyBee LAN'},
      key,
      pair.publicKey as ECPublicKey,
    );
    final certificate = X509Utils.generateSelfSignedCertificate(
      key,
      csr,
      3650,
      serialNumber: '1',
    );
    return LanTlsIdentity(
      certificate,
      CryptoUtils.encodeEcPrivateKeyToPem(key),
    );
  }

  String get pin => sha256
      .convert(
        base64Decode(
          certificate
              .split(RegExp(r'\r?\n'))
              .where((line) => !line.startsWith('---'))
              .join(),
        ),
      )
      .toString();

  SecurityContext context() => SecurityContext()
    ..minimumTlsProtocolVersion = TlsProtocolVersion.tls1_2
    ..useCertificateChainBytes(utf8.encode(certificate))
    ..usePrivateKeyBytes(utf8.encode(privateKey));

  LanJson toJson() => {'cert': certificate, 'key': privateKey};
}

Future<LanJson> readLanJson(Stream<List<int>> stream, int limit) async {
  final bytes = await stream
      .fold<List<int>>([], (all, part) {
        if (all.length + part.length > limit) throw const FormatException();
        return all..addAll(part);
      })
      .timeout(const Duration(seconds: 8));
  return jsonDecode(utf8.decode(bytes)) as LanJson;
}

/// A literal private address plus the owner-supplied certificate fingerprint.
/// No system roots, redirects, DNS lookups, proxy or cleartext fallback.
final class LanEndpoint {
  LanEndpoint(this.address, this.port, this.pin, this.store, this.authority) {
    if (port < 1 || port > 65535 || !isLanSecret(pin)) {
      throw const FormatException();
    }
  }

  factory LanEndpoint.fromJson(LanJson value) => LanEndpoint(
    value['address'] as String,
    value['port'] as int,
    value['pin'] as String,
    value['store'] as String,
    value['authority'] as String,
  );
  final String address, pin, store, authority;
  final int port;

  LanJson toJson() => {
    'address': address,
    'port': port,
    'pin': pin,
    'store': store,
    'authority': authority,
  };

  Future<LanJson> call(
    String action,
    LanJson body, {
    bool allowLoopbackForTest = false,
    InternetAddress? sourceAddress,
  }) async {
    final ip = InternetAddress.tryParse(address);
    if (ip == null ||
        !privateLanAddress(ip) && !(allowLoopbackForTest && ip.isLoopback)) {
      throw const AppError('m55PrivateAddress');
    }
    final security = SecurityContext(withTrustedRoots: false)
      ..minimumTlsProtocolVersion = TlsProtocolVersion.tls1_2;
    bool verify(X509Certificate cert) {
      final now = DateTime.now();
      return lanEquals(sha256.convert(cert.der).toString(), pin) &&
          now.isAfter(cert.startValidity) &&
          now.isBefore(cert.endValidity);
    }

    final client = HttpClient(context: security)
      ..findProxy = ((_) => 'DIRECT')
      ..connectionTimeout = const Duration(seconds: 5)
      ..badCertificateCallback = (cert, _, _) => verify(cert);
    if (sourceAddress != null) {
      client.connectionFactory = (_, proxyHost, proxyPort) async {
        if (proxyHost != null || proxyPort != null) {
          throw const AppError('m55DirectDisconnected');
        }
        final task = await Socket.startConnect(
          ip,
          port,
          sourceAddress: sourceAddress,
        );
        Socket? raw;
        var cancelled = false;
        final tls = task.socket.then<Socket>((socket) async {
          raw = socket;
          try {
            if (cancelled) throw const SocketException('Connection cancelled');
            // HttpClient treats a direct custom socket as ready for HTTP.
            // Complete TLS and pin validation before handing it that socket.
            final secure = await SecureSocket.secure(
              socket,
              host: ip.address,
              context: security,
              onBadCertificate: verify,
            );
            final certificate = secure.peerCertificate;
            if (cancelled || certificate == null || !verify(certificate)) {
              secure.destroy();
              throw const HandshakeException('Host certificate did not match');
            }
            return secure;
          } catch (_) {
            socket.destroy();
            rethrow;
          }
        });
        return ConnectionTask.fromSocket(tls, () {
          cancelled = true;
          task.cancel();
          raw?.destroy();
        });
      };
    }
    try {
      final request = await client
          .postUrl(
            Uri(
              scheme: 'https',
              host: ip.address,
              port: port,
              path: '/v1/$action',
            ),
          )
          .timeout(const Duration(seconds: 8));
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      final bytes = utf8.encode(
        jsonEncode({...body, 'store': store, 'authority': authority}),
      );
      if (bytes.length > lanRequestLimit) throw const FormatException();
      request.contentLength = bytes.length;
      request.add(bytes);
      final response = await request.close().timeout(
        const Duration(seconds: 12),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw const AppError('m55Unavailable');
      }
      final result = await readLanJson(response, 262144);
      if (result['error'] case final String error) throw AppError(error);
      return result;
    } finally {
      client.close(force: true);
    }
  }
}
