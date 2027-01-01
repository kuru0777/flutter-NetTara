import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

enum CameraErrorKind {
  /// Kameraya bağlanılamadı.
  unreachable,

  /// Kullanıcı adı ya da şifre yanlış.
  wrongPassword,

  /// Şifre doğru ama bu kullanıcının ayar değiştirme yetkisi yok.
  forbidden,

  /// Kamera bu dili konuşmuyor.
  unsupported,

  /// Kamera yeni adresi kabul etmedi.
  rejected,

  /// O adreste seçilenden başka bir cihaz yanıt verdi.
  otherDevice,

  /// Yeni adresi başka bir cihaz kullanıyor.
  addressTaken,

  /// Kameranın ağına bu cihazdan ulaşılamıyor.
  needsComputer,

  /// Windows'un yönetici izni verilmedi.
  permissionDeclined,

  /// Bilgisayara geçici adres verilemedi.
  temporaryAddressFailed,
}

class CameraException implements Exception {
  const CameraException(this.kind, [this.detail]);

  final CameraErrorKind kind;
  final String? detail;

  @override
  String toString() => 'CameraException(${kind.name}, $detail)';
}

@immutable
class CameraResponse {
  const CameraResponse(this.status, this.body, {this.location});

  final int status;
  final String body;

  /// Yönlendirilen adres; izlenmez, yalnız HTTPS istendiği anlaşılır.
  final String? location;

  bool get isOk => status >= 200 && status < 300;
}

/// Tek bir kameranın web sunucusuyla konuşur ve HTTP Digest ile giriş yapar.
///
/// `HttpClient`ın kendi girişi kullanılmaz: 401'den sonra isteği gövdesiz
/// yineler, ayar yazan istek boş gider. Şifre bir kez denenir; kameralar
/// birkaç yanlış denemede kilitlenir.
class CameraHttp {
  CameraHttp({
    required this.host,
    required this.port,
    required this.user,
    required this.password,
    InternetAddress? sourceAddress,
    this.timeout = const Duration(seconds: 8),
  }) {
    _client
      ..connectionTimeout = const Duration(seconds: 4)
      ..findProxy = ((_) => 'DIRECT')
      // Bağlantı yerel ağda, adı belli tek cihaza kurulur; kameraların
      // sertifikası her zaman kendi ürettikleridir.
      ..badCertificateCallback = ((_, certHost, _) => certHost == host);
    if (sourceAddress != null) {
      _client.connectionFactory = (uri, _, _) async =>
          ConnectionTask.fromSocket(_connectFrom(sourceAddress, uri), () {});
    }
  }

  final String host;
  final int port;
  final String user;
  final String password;
  final Duration timeout;
  final _client = HttpClient();

  _Challenge? _challenge;
  var _count = 0;

  static bool isSecure(int port) => port == 443 || port == 8443;

  Future<Socket> _connectFrom(InternetAddress source, Uri uri) async {
    final socket = await Socket.connect(
      uri.host,
      uri.port,
      sourceAddress: source,
      timeout: const Duration(seconds: 4),
    );
    if (uri.scheme != 'https') return socket;
    return SecureSocket.secure(
      socket,
      host: uri.host,
      onBadCertificate: (_) => true,
    );
  }

  /// [login] kapalıysa 401 yanıtı olduğu gibi döner.
  Future<CameraResponse> send(
    String method,
    String path, {
    String? body,
    String contentType = 'application/xml; charset=utf-8',
    bool login = true,
  }) async {
    final uri = Uri.parse(
      '${isSecure(port) ? 'https' : 'http'}://$host:$port$path',
    );
    var (response, challenges) = await _once(method, uri, body, contentType);
    if (response.status != 401 || !login) return response;

    // Yeni soru ya da süresi dolmuş anahtar: bir kez yanıtlanır.
    final next = _Challenge.pick(challenges);
    if (next == null) {
      throw const CameraException(CameraErrorKind.unsupported, 'login');
    }
    if (_challenge != null && !next.stale) {
      throw const CameraException(CameraErrorKind.wrongPassword);
    }
    _challenge = next;
    _count = 0;
    (response, _) = await _once(method, uri, body, contentType);
    if (response.status == 401) {
      throw const CameraException(CameraErrorKind.wrongPassword);
    }
    return response;
  }

  Future<(CameraResponse, List<String>)> _once(
    String method,
    Uri uri,
    String? body,
    String contentType,
  ) => () async {
    final request = await _client.openUrl(method, uri);
    request.followRedirects = false;
    final challenge = _challenge;
    if (challenge != null) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        challenge.answer(
          method: method,
          uri: uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path,
          user: user,
          password: password,
          count: ++_count,
        ),
      );
    }
    if (body != null) {
      final bytes = utf8.encode(body);
      request.headers.set(HttpHeaders.contentTypeHeader, contentType);
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final bytes = [await for (final chunk in response) ...chunk];
    return (
      CameraResponse(
        response.statusCode,
        // Bozuk bir harf bütün yanıtı düşürmesin.
        utf8.decode(bytes, allowMalformed: true),
        location: response.headers.value(HttpHeaders.locationHeader),
      ),
      response.headers[HttpHeaders.wwwAuthenticateHeader] ?? const <String>[],
    );
  }().timeout(timeout);

  void close() => _client.close(force: true);
}

/// Sunucunun giriş sorusu.
class _Challenge {
  const _Challenge({
    required this.realm,
    required this.nonce,
    required this.hash,
    required this.algorithm,
    required this.qop,
    required this.opaque,
    required this.stale,
  });

  final String realm;
  final String nonce;
  final Hash hash;
  final String? algorithm;
  final bool qop;
  final String? opaque;
  final bool stale;

  static final _pair = RegExp(r'(\w+)\s*=\s*(?:"((?:[^"\\]|\\.)*)"|([^\s,]+))');

  /// Sunulanlardan bilinen ilk Digest sorusu.
  static _Challenge? pick(List<String> headers) {
    for (final header in headers) {
      for (final part in header.split(
        RegExp(r'(?<=\S)\s*,\s*(?=(?:Digest|Basic)\s)', caseSensitive: false),
      )) {
        final text = part.trim();
        if (!text.toLowerCase().startsWith('digest ')) continue;
        final fields = {
          for (final m in _pair.allMatches(text.substring(7)))
            m.group(1)!.toLowerCase(): m.group(2) ?? m.group(3)!,
        };
        final algorithm = fields['algorithm'];
        final hash = switch (algorithm?.toUpperCase()) {
          null || 'MD5' => md5,
          'SHA-256' => sha256,
          _ => null,
        };
        final nonce = fields['nonce'];
        if (hash == null || nonce == null) continue;
        return _Challenge(
          realm: fields['realm'] ?? '',
          nonce: nonce,
          hash: hash,
          algorithm: algorithm,
          qop: (fields['qop'] ?? '')
              .split(',')
              .any((q) => q.trim().toLowerCase() == 'auth'),
          opaque: fields['opaque'],
          stale: fields['stale']?.toLowerCase() == 'true',
        );
      }
    }
    return null;
  }

  String answer({
    required String method,
    required String uri,
    required String user,
    required String password,
    required int count,
    String? clientNonce,
  }) {
    String h(String text) => '${hash.convert(utf8.encode(text))}';
    final ha1 = h('$user:$realm:$password');
    final ha2 = h('$method:$uri');
    final nc = count.toRadixString(16).padLeft(8, '0');
    final cnonce = clientNonce ?? _randomHex();
    final response = qop
        ? h('$ha1:$nonce:$nc:$cnonce:auth:$ha2')
        : h('$ha1:$nonce:$ha2');
    final name = user.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    return [
      'Digest username="$name"',
      'realm="$realm"',
      'nonce="$nonce"',
      'uri="$uri"',
      if (algorithm != null) 'algorithm=$algorithm',
      if (qop) ...['qop=auth', 'nc=$nc', 'cnonce="$cnonce"'],
      'response="$response"',
      if (opaque != null) 'opaque="$opaque"',
    ].join(', ');
  }

  static String _randomHex() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 8; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}

/// RFC 7616'daki örnekle sınanabilsin diye.
@visibleForTesting
String digestAnswer(
  String challenge, {
  required String method,
  required String uri,
  required String user,
  required String password,
  required String clientNonce,
}) => _Challenge.pick([challenge])!.answer(
  method: method,
  uri: uri,
  user: user,
  password: password,
  count: 1,
  clientNonce: clientNonce,
);
