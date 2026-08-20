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

    // RTSP kamera tespitinde en güçlü sinyaldir; önce o denenir.
    if (openPorts.contains(554)) {
      final rtsp = await _probeRtsp(ip);
      if (rtsp != null) {
        banners.add(rtsp);
        protocols.add('rtsp');
        model ??= _extractServer(rtsp);
      }
    }

    for (final port in _httpPorts(openPorts)) {
      final http = await _probeHttp(ip, port, secure: _isTlsPort(port));
      if (http == null) continue;
      banners.add(http);
      model ??= _extractServer(http) ?? _extractTitle(http);
    }

    return DeviceSignals(
      banners: banners,
      confirmedProtocols: protocols,
      model: model,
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

  /// HTTP HEAD/GET isteğiyle sunucu başlığını ve sayfa başlığını alır.
  Future<String?> _probeHttp(String ip, int port, {bool secure = false}) async {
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
        'GET / HTTP/1.1\r\n'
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
    final bytes =
        buffer.length > maxResponseBytes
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
