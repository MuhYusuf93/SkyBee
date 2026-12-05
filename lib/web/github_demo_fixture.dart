import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

const githubDemoPin = '1111';
final _fixtureUrl = Uri.parse(
  'https://raw.githubusercontent.com/MuhYusuf93/SkyBee/2923e994cd1457b64a395f1cad93155cd5f53725/fixtures/skybee-demo.sqlite',
);
const _fixtureSha256 =
    '925ff1f88346fdaac01f1aa1bcf348272f5375e968770508524114e3d613a496';
const _fixtureBytes = 2117632;

final class DemoNotLoaded implements Exception {
  const DemoNotLoaded();
}

final class DemoDownloadFailed implements Exception {
  const DemoDownloadFailed();
}

/// Only the reviewed, commit-pinned snapshot can seed the dedicated workspace.
Future<Uint8List> githubDemoFixture() async {
  final client = http.Client();
  const timeout = Duration(seconds: 15);
  try {
    final response = await client
        .send(http.Request('GET', _fixtureUrl))
        .timeout(timeout);
    if (response.statusCode != 200) throw const DemoDownloadFailed();
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(timeout)) {
      if (buffer.length + chunk.length > _fixtureBytes) {
        throw const DemoDownloadFailed();
      }
      buffer.add(chunk);
    }
    final bytes = buffer.takeBytes();
    if (bytes.length != _fixtureBytes ||
        sha256.convert(bytes).toString() != _fixtureSha256) {
      throw const DemoDownloadFailed();
    }
    return bytes;
  } on Object {
    throw const DemoDownloadFailed();
  } finally {
    client.close();
  }
}
