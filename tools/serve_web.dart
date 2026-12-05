import 'dart:io';

/// Serves the built M5.6 test workspace on loopback for desktop or adb reverse.
Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 8765 : int.tryParse(args.single);
  final build = Directory('build/web');
  if (port == null ||
      port < 1024 ||
      port > 65535 ||
      !File('${build.path}/index.html').existsSync()) {
    stderr.writeln(
      'Jalankan flutter build web, lalu dart tools/serve_web.dart [port 1024–65535].',
    );
    exitCode = 1;
    return;
  }
  final root = await build.resolveSymbolicLinks();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('SkyBee Kasir Web · http://127.0.0.1:${server.port}/');
  await for (final request in server) {
    _serve(request, root);
  }
}

Future<void> _serve(HttpRequest request, String root) async {
  final response = request.response;
  try {
    if (request.method != 'GET' && request.method != 'HEAD') {
      response.statusCode = HttpStatus.methodNotAllowed;
      response.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
      return;
    }
    final parts = request.uri.pathSegments;
    if (parts.any(
      (part) => part == '..' || part.contains(RegExp(r'[/\\:\x00]')),
    )) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    final name = parts.isEmpty
        ? 'index.html'
        : parts.join(Platform.pathSeparator);
    final file = File('$root${Platform.pathSeparator}$name');
    final prefix = '$root${Platform.pathSeparator}';
    if (!await file.exists() ||
        !(await file.resolveSymbolicLinks()).startsWith(prefix)) {
      response.statusCode = HttpStatus.notFound;
      return;
    }
    const types = {
      'css': 'text/css',
      'html': 'text/html; charset=utf-8',
      'js': 'text/javascript',
      'mjs': 'text/javascript',
      'json': 'application/json',
      'wasm': 'application/wasm',
      'png': 'image/png',
      'svg': 'image/svg+xml',
      'otf': 'font/otf',
      'ttf': 'font/ttf',
      'woff2': 'font/woff2',
    };
    final extension = name.split('.').last;
    response.headers.set(
      HttpHeaders.contentTypeHeader,
      types[extension] ?? 'application/octet-stream',
    );
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    response.contentLength = await file.length();
    if (request.method == 'GET') await response.addStream(file.openRead());
  } on FileSystemException {
    response.statusCode = HttpStatus.internalServerError;
  } finally {
    await response.close();
  }
}
