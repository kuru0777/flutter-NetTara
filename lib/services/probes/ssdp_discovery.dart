import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';
import 'multicast_socket.dart';

/// Bir cihazın UPnP duyurusundan okunanlar.
@immutable
class SsdpDevice {
  const SsdpDevice({
    required this.ip,
    this.protocols = const {},
    this.server,
    this.location,
    this.name,
    this.manufacturer,
    this.model,
    this.possibleMac,
  });

  /// USN'deki cihaz kimliğinin sonundaki adres.
  final String? possibleMac;

  final String ip;

  /// Kataloğun tanıdığı protokol etiketleri (`ssdp_media`, `ssdp_router`…).
  final Set<String> protocols;

  /// Yanıttaki `SERVER` başlığı.
  final String? server;

  /// Cihazın kendini anlattığı XML'in adresi.
  final Uri? location;
  final String? name;
  final String? manufacturer;
  final String? model;

  /// Sınıflandırıcıya verilecek metin.
  String get bannerText =>
      [server, name, manufacturer, model].whereType<String>().join(' ');

  SsdpDevice merge(SsdpDevice other) => SsdpDevice(
    ip: ip,
    protocols: {...protocols, ...other.protocols},
    server: server ?? other.server,
    location: location ?? other.location,
    name: name ?? other.name,
    manufacturer: manufacturer ?? other.manufacturer,
    model: model ?? other.model,
    possibleMac: possibleMac ?? other.possibleMac,
  );
}

/// SSDP (UPnP, UDP 1900) ile televizyon, modem ve benzeri cihazları bulur.
///
/// Android'de MAC adresi okunamadığı için üreticiden tür çıkarılamıyor. UPnP
/// konuşan cihaz ise adını, üreticisini ve modelini kendisi söyler.
class SsdpDiscovery {
  const SsdpDiscovery({
    this.timeout = const Duration(seconds: 3),
    this.descriptionTimeout = const Duration(seconds: 2),
  });

  final Duration timeout;
  final Duration descriptionTimeout;

  static final _address = InternetAddress('239.255.255.250');
  static const _port = 1900;
  static const _maxDescription = 64 * 1024;

  static final List<int> _query = ascii.encode(
    'M-SEARCH * HTTP/1.1\r\n'
    'HOST: 239.255.255.250:1900\r\n'
    'MAN: "ssdp:discover"\r\n'
    'MX: 2\r\n'
    'ST: ssdp:all\r\n\r\n',
  );

  /// Yanıt verenleri toplar, ardından her birinin tanıtım XML'ini okur.
  /// Çok noktaya yayın engelliyse boş döner.
  Future<List<SsdpDevice>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) async {
    final found = <String, SsdpDevice>{};
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    try {
      final open = socket = await bindMulticastSocket(
        localIp: bindAddress,
        hops: 2,
      );
      subscription = open.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = open.receive();
        if (datagram == null) return;
        final device = parseResponse(
          utf8.decode(datagram.data, allowMalformed: true),
          datagram.address.address,
        );
        if (device == null) return;
        found[device.ip] = found[device.ip]?.merge(device) ?? device;
      }, onError: (Object _) {});

      final watch = Stopwatch()..start();
      open.send(_query, _address, _port);
      var repeated = false;
      while (watch.elapsed < timeout) {
        if (isCancelled?.call() ?? false) break;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        if (!repeated) {
          open.send(_query, _address, _port);
          repeated = true;
        }
      }
    } catch (e) {
      debugPrint('SSDP keşfi yapılamadı: $e');
    } finally {
      await subscription?.cancel();
      socket?.close();
    }

    if (isCancelled?.call() ?? false) return found.values.toList();
    return Future.wait(found.values.map(describe));
  }

  /// Bir M-SEARCH yanıtını okur; UPnP yanıtı değilse null.
  @visibleForTesting
  static SsdpDevice? parseResponse(String text, String sourceAddress) {
    final lines = const LineSplitter().convert(text);
    if (lines.isEmpty || !lines.first.startsWith('HTTP/1.')) return null;
    final headers = <String, String>{};
    for (final line in lines.skip(1)) {
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      headers[line.substring(0, colon).trim().toLowerCase()] = line
          .substring(colon + 1)
          .trim();
    }
    if (!headers.containsKey('st') && !headers.containsKey('usn')) return null;

    final server = headers['server'];
    return SsdpDevice(
      ip: sourceAddress,
      protocols: protocolsOf('${headers['st']} ${headers['usn']}'),
      server: server == null || server.isEmpty ? null : server,
      possibleMac: macFromUuid(headers['usn'] ?? ''),
      location: _ownLocation(headers['location'], sourceAddress),
    );
  }

  /// Cihaz yalnız kendi adresindeki sayfayı gösterebilir. Başka bir adres
  /// yazan yanıt izlenmez, yoksa ağdaki biri uygulamaya istediği adresi
  /// açtırırdı.
  static Uri? _ownLocation(String? value, String sourceAddress) {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null || uri.scheme != 'http') return null;
    return uri.host == sourceAddress ? uri : null;
  }

  @visibleForTesting
  static Set<String> protocolsOf(String types) {
    final text = types.toLowerCase();
    return {
      if (text.contains('device:internetgatewaydevice')) 'ssdp_router',
      if (text.contains('device:mediarenderer') ||
          text.contains('dial-multiscreen-org:') ||
          text.contains('roku:ecp'))
        'ssdp_media',
      if (text.contains('device:printer')) 'ssdp_printer',
    };
  }

  /// Tanıtım XML'inden adı, üreticiyi ve modeli ekler. Okunamazsa cihazı
  /// olduğu gibi döndürür.
  @visibleForTesting
  Future<SsdpDevice> describe(SsdpDevice device) async {
    final location = device.location;
    if (location == null) return device;
    final client = HttpClient()..connectionTimeout = descriptionTimeout;
    try {
      final xml = await _read(client, location).timeout(descriptionTimeout);
      String? tag(String name) {
        final match = RegExp('<$name>([^<]*)</$name>').firstMatch(xml);
        final value = match?.group(1)?.trim();
        return value == null || value.isEmpty ? null : _unescape(value);
      }

      return device.merge(
        SsdpDevice(
          ip: device.ip,
          protocols: protocolsOf(tag('deviceType') ?? ''),
          name: tag('friendlyName'),
          manufacturer: tag('manufacturer'),
          model: tag('modelName'),
        ),
      );
    } catch (e) {
      debugPrint('UPnP tanıtımı okunamadı (${device.ip}): $e');
      return device;
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> _read(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('${response.statusCode}', uri: uri);
    }
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > _maxDescription) break;
    }
    return utf8.decode(bytes, allowMalformed: true);
  }

  static String _unescape(String value) => value
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
