import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../fingerprint/device_classifier.dart';

/// Açık portlara bağlanıp cihazın kendini nasıl tanıttığını okur.
///
/// TCP portunun açık olması cihazın *ne olduğunu* söylemez; 80 portu hem
/// kamerada hem yazıcıda hem router'da açıktır. Banner okuma, tahmini
/// kanıta çeviren en ucuz adımdır.
class BannerProbe {
  const BannerProbe({
    this.timeout = const Duration(milliseconds: 1500),
    this.maxResponseBytes = 8192,
  });

  final Duration timeout;

  /// Yanıtın okunacak azami boyutu.
  ///
  /// Bazı cihazlar bağlantıyı kapatmadan sürekli veri gönderir; sınır
  /// olmadan probe asla bitmez.
  final int maxResponseBytes;

  /// Bir cihazın açık portlarından banner toplar.
  Future<DeviceSignals> probe(String ip, List<int> openPorts) async {
    final banners = <String>[];
    final protocols = <String>{};
    String? model;
    String? software;

    // RTSP kamera tespitinde en güçlü sinyaldir; önce o denenir.
    if (openPorts.contains(554)) {
      final rtsp = await _probeRtsp(ip);
      if (rtsp != null) {
        banners.add(rtsp);
        protocols.add('rtsp');
        final server = _extractServer(rtsp);
        if (server != null && !_genericServer.hasMatch(server)) {
          model ??= server;
        }
      }
    }

    for (final port in _httpPorts(openPorts)) {
      final http = await _probeHttp(ip, port, secure: _isTlsPort(port));
      if (http == null) continue;
      banners.add(identityText(http));
      model ??= describe(http);
      software ??= _extractServer(http);
    }

    return DeviceSignals(
      banners: banners,
      confirmedProtocols: protocols,
      model: model,
      software: software,
    );
  }

  static const _httpCandidates = [80, 8080, 8000, 443, 8443, 8899, 631, 5000];

  static Iterable<int> _httpPorts(List<int> openPorts) =>
      _httpCandidates.where(openPorts.contains).take(3);

  static bool _isTlsPort(int port) => port == 443 || port == 8443;

  /// RTSP OPTIONS isteği gönderir.
  ///
  /// Yanıttaki `RTSP/1.0` satırı cihazın bir video kaynağı olduğunu
  /// kanıtlar; `Server:` başlığı çoğu zaman modeli de verir.
  Future<String?> _probeRtsp(String ip) async {
    Socket? socket;
    try {
      socket = await Socket.connect(ip, 554, timeout: timeout);
      socket.write(
        'OPTIONS rtsp://$ip:554 RTSP/1.0\r\n'
        'CSeq: 1\r\n'
        'User-Agent: NetTara\r\n\r\n',
      );
      await socket.flush();
      return await _readResponse(socket);
    } catch (e) {
      debugPrint('RTSP probe başarısız ($ip): $e');
      return null;
    } finally {
      socket?.destroy();
    }
  }

  /// Ana sayfayı ister. Sayfa aynı cihazda başka bir yola gönderiyorsa bir
  /// kez izlenir: giriş ekranının başlığı çoğu zaman modelin kendisidir.
  Future<String?> _probeHttp(String ip, int port, {bool secure = false}) async {
    final first = await _get(ip, port, '/', secure: secure);
    if (first == null) return null;
    final path = redirectPath(first, ip: ip, port: port, secure: secure);
    if (path == null) return first;
    final second = await _get(ip, port, path, secure: secure);
    return second == null ? first : '$first\r\n$second';
  }

  /// Yanıt aynı cihazın aynı portuna yönlendiriyorsa gidilecek yol.
  @visibleForTesting
  static String? redirectPath(
    String response, {
    required String ip,
    required int port,
    required bool secure,
  }) {
    if (!RegExp(r'^HTTP/1\.\d 30[12378]').hasMatch(response)) return null;
    final value = _locationHeader.firstMatch(response)?.group(1)?.trim();
    if (value == null) return null;
    final base = Uri(scheme: secure ? 'https' : 'http', host: ip, port: port);
    final target = Uri.tryParse(value);
    if (target == null) return null;
    final uri = base.resolveUri(target);
    final sameDevice =
        uri.scheme == base.scheme && uri.host == ip && uri.port == base.port;
    if (!sameDevice || uri.path.isEmpty || uri.path == '/') return null;
    return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
  }

  /// HTTP GET isteğiyle başlıkları ve sayfanın başını alır.
  Future<String?> _get(
    String ip,
    int port,
    String path, {
    required bool secure,
  }) async {
    Socket? socket;
    try {
      if (secure) {
        socket = await SecureSocket.connect(
          ip,
          port,
          timeout: timeout,
          // Gömülü cihazların neredeyse tamamı kendi imzaladığı sertifika
          // kullanır; doğrulama yapılırsa hiçbir kameraya bağlanılamaz.
          // Bağlantı yalnızca banner okumak için kullanılıyor, veri
          // gönderilmiyor.
          onBadCertificate: (_) => true,
        );
      } else {
        socket = await Socket.connect(ip, port, timeout: timeout);
      }

      socket.write(
        'GET $path HTTP/1.1\r\n'
        'Host: $ip\r\n'
        'User-Agent: NetTara\r\n'
        'Connection: close\r\n\r\n',
      );
      await socket.flush();
      return await _readResponse(socket);
    } catch (e) {
      debugPrint('HTTP probe başarısız ($ip:$port): $e');
      return null;
    } finally {
      socket?.destroy();
    }
  }

  /// Soketten sınırlı miktarda veri okur.
  Future<String?> _readResponse(Socket socket) async {
    final buffer = <int>[];
    final completer = Completer<void>();

    late StreamSubscription<List<int>> subscription;
    subscription = socket.listen(
      (data) {
        buffer.addAll(data);
        if (buffer.length >= maxResponseBytes && !completer.isCompleted) {
          completer.complete();
        }
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
      onError: (Object _) {
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );

    try {
      await completer.future.timeout(timeout);
    } on TimeoutException {
      // Kısmi yanıt da işe yarar.
    } finally {
      await subscription.cancel();
    }

    if (buffer.isEmpty) return null;
    final bytes = buffer.length > maxResponseBytes
        ? buffer.sublist(0, maxResponseBytes)
        : buffer;
    // Gömülü cihazlar sık sık geçersiz UTF-8 döndürür.
    return utf8.decode(bytes, allowMalformed: true);
  }

  static final _serverHeader = RegExp(
    r'^server:\s*(.+)$',
    caseSensitive: false,
    multiLine: true,
  );

  static final _locationHeader = RegExp(
    r'^location:\s*(\S+)',
    caseSensitive: false,
    multiLine: true,
  );

  static final _realm = RegExp(
    r'^www-authenticate:.*realm="([^"]{1,80})"',
    caseSensitive: false,
    multiLine: true,
  );

  /// Cihaz hakkında bir şey söylemeyen sayfa başlıkları ve sunucu adları.
  static final _genericTitle = RegExp(
    r'^(\d{3}\b.*|index.*|home|ana ?sayfa|(user )?log ?in|giriş|welcome|document|'
    r'(the )?web-?based (configurator|management).*|configurator|untitled.*|redirect.*|object moved|(moved|found|loading|please wait)\b.*|'
    r'web ?(server|page|ui|interface|service)?|.*(nginx|apache|iis windows).*)$',
    caseSensitive: false,
  );
  static final _genericServer = RegExp(
    r'^(nginx|apache|lighttpd|boa|goahead|mini_httpd|micro_httpd|uhttpd|'
    r'thttpd|httpd|microsoft-|webserver|web server|server|unknown|cloudflare)',
    caseSensitive: false,
  );

  /// Süslü başlıklardaki noktalama ve karşılama sözü: `.::Welcome to X::.`
  static final _decoration = RegExp(
    r'^[\s.:\-|*=]*(welcome to (the )?)?|[\s:\-|*=]+\.*$',
    caseSensitive: false,
  );

  /// Sınıflandırmada kullanılacak metin: başlık satırları, sayfa başlığı ve
  /// parola penceresinin adı.
  ///
  /// Sayfanın gövdesi bilerek alınmaz. Koddaki `switch` ve `wireless`
  /// kelimeleri cihazın türü sanılıyor, modem switch diye görünüyordu.
  @visibleForTesting
  static String identityText(String response) => [
    for (final m in _serverHeader.allMatches(response)) m.group(0)!.trim(),
    for (final m in _realm.allMatches(response)) m.group(1)!.trim(),
    for (final m in _titleTag.allMatches(response)) m.group(1)!.trim(),
  ].join('\n');

  /// Yanıttan cihazı en iyi anlatan ad: sayfa başlığı, parola penceresinin
  /// adı, sonra sunucu yazılımı. Hepsi genelse null.
  @visibleForTesting
  static String? describe(String response) {
    final titles = [
      for (final m in _titleTag.allMatches(response))
        m.group(1)!.trim().replaceAll(_decoration, ''),
    ].where((t) => t.isNotEmpty && !_genericTitle.hasMatch(t));
    final realm = _realm.firstMatch(response)?.group(1)?.trim();
    final server = _extractServer(response);
    if (titles.isNotEmpty) return titles.last;
    if (realm != null &&
        realm.isNotEmpty &&
        !_genericTitle.hasMatch(realm) &&
        !_genericServer.hasMatch(realm)) {
      return realm;
    }
    return server == null || _genericServer.hasMatch(server) ? null : server;
  }

  static final _titleTag = RegExp(
    r'<title[^>]*>([^<]{1,120})</title>',
    caseSensitive: false,
  );

  /// `Server:` başlığındaki değeri döndürür.
  @visibleForTesting
  static String? extractServer(String response) => _extractServer(response);

  static String? _extractServer(String response) {
    final match = _serverHeader.firstMatch(response);
    final value = match?.group(1)?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  /// HTML `<title>` içeriğini döndürür.
  @visibleForTesting
  static String? extractTitle(String response) => _extractTitle(response);

  static String? _extractTitle(String response) {
    final match = _titleTag.firstMatch(response);
    final value = match?.group(1)?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }
}
