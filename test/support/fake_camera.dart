import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Bu bilgisayarın içinde çalışan taklit kamera: HTTP Digest ister, adres
/// yazılınca yeni adresinde açılır.
class FakeCamera {
  FakeCamera._(this._server, this._handler, this.port);

  static const user = 'admin';
  static const password = 'do:ğru "şifre"';

  HttpServer _server;
  final int port;
  final Future<void> Function(
    FakeCamera camera,
    HttpRequest request,
    String body,
  )
  _handler;

  /// Giriş bilgisi taşıyan isteklerden reddedilenler.
  var failedLogins = 0;
  final log = <String>[];

  static Future<FakeCamera> start(
    Future<void> Function(FakeCamera camera, HttpRequest request, String body)
    handler,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final camera = FakeCamera._(server, handler, server.port);
    camera._listen();
    return camera;
  }

  void _listen() => _server.listen((request) async {
    final body = await utf8.decodeStream(request);
    log.add('${request.method} ${request.uri}');
    await _handler(this, request, body);
    await request.response.close();
  });

  Future<void> moveTo(String ip) async {
    final old = _server;
    _server = await HttpServer.bind(InternetAddress(ip), port);
    _listen();
    await old.close();
  }

  Future<void> close() => _server.close(force: true);

  /// Digest'i doğrular; yanlışsa 401 yazar.
  bool allows(HttpRequest request) {
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    if (header != null) {
      final f = {
        for (final m in RegExp(
          r'(\w+)=(?:"((?:[^"\\]|\\.)*)"|([^\s,]+))',
        ).allMatches(header))
          m.group(1)!: m.group(2) ?? m.group(3)!,
      };
      String h(String text) => '${md5.convert(utf8.encode(text))}';
      final expected = h(
        '${h('$user:kamera:$password')}:${f['nonce']}:${f['nc']}:'
        '${f['cnonce']}:auth:${h('${request.method}:${request.uri}')}',
      );
      if (f['username'] == user &&
          f['uri'] == '${request.uri}' &&
          f['response'] == expected) {
        return true;
      }
      failedLogins++;
    }
    request.response
      ..statusCode = 401
      ..headers.add(
        HttpHeaders.wwwAuthenticateHeader,
        'Digest realm="kamera", nonce="abc123", qop="auth,auth-int", '
        'algorithm=MD5, stale="false"',
      )
      ..headers.add(HttpHeaders.wwwAuthenticateHeader, 'Basic realm="kamera"');
    return false;
  }
}
