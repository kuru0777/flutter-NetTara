import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';
import 'multicast_socket.dart';

/// ONVIF WS-Discovery ile bulunan bir cihaz.
@immutable
class OnvifDevice {
  const OnvifDevice({
    required this.ip,
    this.model,
    this.manufacturer,
    this.serviceUrls = const [],
    this.scopes = const [],
    this.mac,
    this.possibleMac,
  });

  /// `onvif://www.onvif.org/MAC/...` kapsamı.
  final String? mac;

  /// Cihaz kimliğinin (UUID) sonundaki adres.
  final String? possibleMac;

  final String ip;

  /// `onvif://www.onvif.org/name/...` kapsamından okunan model adı.
  final String? model;

  /// `onvif://www.onvif.org/hardware/...` kapsamından okunan üretici.
  final String? manufacturer;

  /// Cihazın yayınladığı servis adresleri.
  final List<String> serviceUrls;

  /// Ham ONVIF kapsam (scope) listesi.
  final List<String> scopes;

  /// Sınıflandırıcıya verilecek banner metni.
  String get bannerText =>
      ['ONVIF', ?manufacturer, ?model, ...scopes].join(' ');

  String? get displayModel {
    if (manufacturer != null && model != null) return '$manufacturer $model';
    return model ?? manufacturer;
  }
}

/// ONVIF uyumlu kameraları ağ üzerinde keşfeder.
///
/// TCP port taraması bir cihazın kamera *olabileceğini* söyler; ONVIF
/// keşfinde kameranın kendisi "ben bir kameram, modelim şu" diye yanıt
/// verir. Bu, kamera tespitindeki en yüksek getirili sinyaldir.
///
/// Yöntem: WS-Discovery `Probe` mesajı 239.255.255.250:3702 multicast
/// adresine gönderilir, gelen `ProbeMatch` yanıtları toplanır.
class OnvifDiscovery {
  const OnvifDiscovery({
    this.timeout = const Duration(seconds: 4),
    this.retries = 2,
  });

  /// Yanıtların toplanacağı süre.
  final Duration timeout;

  /// Probe mesajının kaç kez gönderileceği.
  ///
  /// UDP güvenilir değildir ve tek paket kaybolabilir; kablosuz ağlarda
  /// tekrar göndermek bulunma oranını belirgin artırır.
  final int retries;

  static final _multicastAddress = InternetAddress('239.255.255.250');
  static const _multicastPort = 3702;

  /// WS-Discovery Probe mesajı (ONVIF NetworkVideoTransmitter tipi).
  static String _probeMessage(String messageId) =>
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<e:Envelope xmlns:e="http://www.w3.org/2003/05/soap-envelope" '
      'xmlns:w="http://schemas.xmlsoap.org/ws/2004/08/addressing" '
      'xmlns:d="http://schemas.xmlsoap.org/ws/2005/04/discovery" '
      'xmlns:dn="http://www.onvif.org/ver10/network/wsdl">'
      '<e:Header>'
      '<w:MessageID>uuid:$messageId</w:MessageID>'
      '<w:To e:mustUnderstand="true">'
      'urn:schemas-xmlsoap-org:ws:2005:04:discovery</w:To>'
      '<w:Action e:mustUnderstand="true">'
      'http://schemas.xmlsoap.org/ws/2005/04/discovery/Probe</w:Action>'
      '</e:Header>'
      '<e:Body><d:Probe><d:Types>dn:NetworkVideoTransmitter</d:Types>'
      '</d:Probe></e:Body></e:Envelope>';

  /// Ağdaki ONVIF cihazlarını arar.
  ///
  /// Multicast engellenmişse veya soket açılamazsa boş liste döner —
  /// keşif tamamlayıcıdır, taramayı çökertmemelidir.
  ///
  /// [isCancelled] verilirse tarama iptal edildiğinde bekleme erken biter;
  /// aksi halde her çağrı tam [timeout] süresi kadar bloke eder.
  Future<List<OnvifDevice>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) async {
    RawDatagramSocket? socket;
    final found = <String, OnvifDevice>{};

    try {
      socket = await bindMulticastSocket(localIp: bindAddress, hops: 2);

      final completer = Completer<void>();
      final subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;

        final payload = utf8.decode(datagram.data, allowMalformed: true);
        final device = parseProbeMatch(payload, datagram.address.address);
        if (device != null) found[device.ip] = device;
      }, onError: (Object _) {});

      for (var attempt = 0; attempt < retries; attempt++) {
        if (isCancelled?.call() ?? false) break;
        final message = _probeMessage('nettara-$attempt-${found.length}');
        socket.send(utf8.encode(message), _multicastAddress, _multicastPort);
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }

      // Bekleme süre dolunca ya da tarama iptal edilince biter.
      final deadline = Timer(timeout, () {
        if (!completer.isCompleted) completer.complete();
      });
      Timer? cancelPoll;
      if (isCancelled != null) {
        cancelPoll = Timer.periodic(const Duration(milliseconds: 200), (_) {
          if (isCancelled() && !completer.isCompleted) completer.complete();
        });
      }

      await completer.future;
      deadline.cancel();
      cancelPoll?.cancel();
      await subscription.cancel();
    } on SocketException catch (e) {
      // Kurumsal ağlarda multicast sık sık engellenir; Android'de
      // bazı cihazlar multicast lock ister.
      debugPrint('ONVIF keşfi yapılamadı: $e');
    } catch (e) {
      debugPrint('ONVIF keşfinde beklenmedik hata: $e');
    } finally {
      socket?.close();
    }

    return found.values.toList(growable: false);
  }

  // Kimlik ProbeMatch içindedir; başlıktaki mesaj numarası da UUID taşır.
  static final _endpointRegex = RegExp(
    r'<[^>]*EndpointReference[^>]*>\s*<[^>]*Address[^>]*>([^<]+)<',
    caseSensitive: false,
  );
  static final _xAddrsRegex = RegExp(
    r'<[^>]*XAddrs[^>]*>([^<]+)<',
    caseSensitive: false,
  );
  static final _scopesRegex = RegExp(
    r'<[^>]*Scopes[^>]*>([^<]+)<',
    caseSensitive: false,
  );
  static final _ipInUrlRegex = RegExp(r'https?://(\d{1,3}(?:\.\d{1,3}){3})');

  /// ProbeMatch yanıtını ayrıştırır. Test edilebilirlik için public.
  ///
  /// [sourceAddress] datagramın geldiği adrestir; XAddrs içindeki adres
  /// bazı cihazlarda yanlış (ör. 0.0.0.0) olduğu için yedek olarak kullanılır.
  @visibleForTesting
  static OnvifDevice? parseProbeMatch(String xml, String sourceAddress) {
    if (!xml.contains('ProbeMatch')) return null;

    final serviceUrls = _xAddrsRegex
        .allMatches(xml)
        .expand((m) => (m.group(1) ?? '').trim().split(RegExp(r'\s+')))
        .where((url) => url.isNotEmpty)
        .toList(growable: false);

    final scopes = _scopesRegex
        .allMatches(xml)
        .expand((m) => (m.group(1) ?? '').trim().split(RegExp(r'\s+')))
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    // Cihazın gerçek adresi: önce XAddrs, olmazsa datagram kaynağı.
    var ip = sourceAddress;
    for (final url in serviceUrls) {
      final match = _ipInUrlRegex.firstMatch(url);
      final candidate = match?.group(1);
      if (candidate != null && candidate != '0.0.0.0') {
        ip = candidate;
        break;
      }
    }

    return OnvifDevice(
      ip: ip,
      model: _scopeValue(scopes, 'name'),
      manufacturer: _scopeValue(scopes, 'hardware'),
      serviceUrls: serviceUrls,
      scopes: scopes,
      mac: macFromText(
        _scopeValue(scopes, 'MAC') ?? _scopeValue(scopes, 'mac') ?? '',
      ),
      possibleMac: macFromUuid(_endpointRegex.firstMatch(xml)?.group(1) ?? ''),
    );
  }

  /// `onvif://www.onvif.org/name/DS-2CD2143G0` -> `DS-2CD2143G0`
  static String? _scopeValue(List<String> scopes, String key) {
    for (final scope in scopes) {
      final marker = '/$key/';
      final index = scope.indexOf(marker);
      if (index == -1) continue;
      final value = scope.substring(index + marker.length).trim();
      if (value.isEmpty) continue;
      // Kapsam değerleri URL kodlu gelir (boşluk yerine %20).
      return Uri.decodeComponent(value);
    }
    return null;
  }
}
