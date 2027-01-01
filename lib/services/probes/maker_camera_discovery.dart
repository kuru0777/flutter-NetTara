import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/ip_utils.dart';
import '../../utils/mac_text.dart';
import '../fingerprint/device_classifier.dart';
import 'multicast_lock.dart';
import 'multicast_socket.dart';

enum CameraMaker {
  hikvision('Hikvision'),
  dahua('Dahua');

  const CameraMaker(this.vendor);

  final String vendor;
}

/// Üreticinin kendi aramasına yanıt veren kamera ya da kayıt cihazı.
@immutable
class MakerCamera {
  const MakerCamera({
    required this.maker,
    required this.ip,
    required this.kind,
    this.mac,
    this.model,
  });

  final CameraMaker maker;

  /// Cihazın ayarında yazan adres; bu ağın aralığında olmayabilir.
  final String ip;
  final String? mac;
  final String? model;

  /// Kataloğun `protocol` kuralındaki etiket: `maker_camera`,
  /// `maker_recorder`, `maker_switch` ya da türü belirsizse `maker_other`.
  final String kind;

  /// Aynı cihazın yinelenen yanıtlarını eler. Kutudan yeni çıkan kameraların
  /// hepsi aynı adreste durur; yalnız adrese bakmak onları tek cihaz sayardı.
  String get key => mac ?? ip;

  DeviceSignals get signals => DeviceSignals(
    banners: [maker.vendor, ?model],
    confirmedProtocols: {kind},
    model: model,
    mac: mac,
  );
}

/// Kameraları üreticilerinin arama diliyle bulur: Hikvision SADP (UDP 37020)
/// ve Dahua DHIP (UDP 37810).
///
/// ONVIF'e göre iki üstünlüğü var. Yeni yazılımlarda ONVIF kapalı gelir, bu
/// aramalar ise açıktır. ONVIF yanıtı soran cihaza doğrudan döner, yani
/// yanlış ağdaki kameranınki çoğu zaman ulaşmaz; burada yanıt bütün ağa
/// yayınlanabilir. Yalnız "kimsin" sorulur, hiçbir ayar değiştirilmez.
class MakerCameraDiscovery {
  const MakerCameraDiscovery({
    this.timeout = const Duration(seconds: 4),
    this.hikvisionPort = 37020,
    this.dahuaPort = 37810,
    this.hikvisionGroup = '239.255.255.250',
    this.dahuaGroups = const ['239.255.255.251', '255.255.255.255'],
  });

  final Duration timeout;
  final int hikvisionPort;
  final int dahuaPort;
  final String hikvisionGroup;

  /// Dahua hem grup hem yayın adresinden sorulur; switch grubu kesebilir.
  final List<String> dahuaGroups;

  Future<List<MakerCamera>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) => withMulticastLock(() async {
    final found = <String, MakerCamera>{};
    await Future.wait([
      _ask(
        port: hikvisionPort,
        targets: [hikvisionGroup],
        queries: [hikvisionQuery],
        parse: parseHikvision,
        bindAddress: bindAddress,
        isCancelled: isCancelled,
        found: found,
      ),
      _ask(
        port: dahuaPort,
        targets: dahuaGroups,
        // uni 1: yanıt doğrudan bize. uni 0: yanıt gruba yayınlanır.
        queries: [dahuaQuery(unicast: true), dahuaQuery(unicast: false)],
        parse: parseDahua,
        bindAddress: bindAddress,
        isCancelled: isCancelled,
        found: found,
      ),
    ]);
    return found.values.toList(growable: false);
  });

  Future<void> _ask({
    required int port,
    required List<String> targets,
    required List<Uint8List> queries,
    required MakerCamera? Function(Uint8List data, String source) parse,
    required String? bindAddress,
    required bool Function()? isCancelled,
    required Map<String, MakerCamera> found,
  }) async {
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    try {
      final open = socket = await _open(port, bindAddress);
      final addresses = [for (final t in targets) InternetAddress(t)];
      final interface = await interfaceOf(bindAddress);
      for (final group in addresses.where((a) => a.isMulticast)) {
        try {
          open.joinMulticast(group, interface);
        } catch (e) {
          // Gruba katılamazsak doğrudan gelen yanıtlar yine okunur.
          debugPrint('${group.address} dinlenemiyor: $e');
        }
      }

      subscription = open.listen((event) {
        if (event != RawSocketEvent.read) return;
        for (
          var datagram = open.receive();
          datagram != null;
          datagram = open.receive()
        ) {
          final camera = parse(datagram.data, datagram.address.address);
          if (camera != null) found[camera.key] = camera;
        }
      }, onError: (Object _) {});

      final watch = Stopwatch()..start();
      var sent = 0;
      while (watch.elapsed < timeout) {
        if (isCancelled?.call() ?? false) break;
        // İlk saniye içinde üç kez: kablosuzda tek paket kaybolabilir.
        if (sent < 3 && watch.elapsedMilliseconds >= sent * 400) {
          sent++;
          for (final target in addresses) {
            for (final query in queries) {
              try {
                open.send(query, target, port);
              } catch (e) {
                debugPrint('${target.address}:$port sorulamadı: $e');
              }
            }
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } catch (e) {
      debugPrint('Üretici araması yapılamadı (UDP $port): $e');
    } finally {
      await subscription?.cancel();
      socket?.close();
    }
  }

  /// Yayınlanan yanıt yalnız üreticinin kendi portunda duyulur. Port başka
  /// bir programdaysa (SADP, ConfigTool) boş bir porttan sorulur.
  static Future<RawDatagramSocket> _open(int port, String? localIp) async {
    try {
      return await bindMulticastSocket(localIp: localIp, hops: 2, port: port);
    } on SocketException catch (e) {
      debugPrint('UDP $port dolu: $e');
      return bindMulticastSocket(localIp: localIp, hops: 2);
    }
  }

  // --- Hikvision (SADP) ---------------------------------------------------

  @visibleForTesting
  static final Uint8List hikvisionQuery = utf8.encode(
    '<?xml version="1.0" encoding="utf-8"?>'
    '<Probe><Uuid>6E657474-6172-4100-8000-000000000001</Uuid>'
    '<Types>inquiry</Types></Probe>',
  );

  @visibleForTesting
  static MakerCamera? parseHikvision(Uint8List data, String source) {
    final xml = utf8.decode(data, allowMalformed: true);
    if (!xml.contains('<ProbeMatch')) return null;
    String? tag(String name) => _clean(
      RegExp(
        '<$name>([^<]*)</$name>',
        caseSensitive: false,
      ).firstMatch(xml)?.group(1),
    );
    final ip = _usableIp(tag('IPv4Address'), source);
    if (ip == null) return null;
    final model = tag('DeviceDescription');
    return MakerCamera(
      maker: CameraMaker.hikvision,
      ip: ip,
      mac: macFromText(tag('MAC') ?? ''),
      model: model,
      kind: hikvisionKind(model ?? ''),
    );
  }

  /// Hikvision, HiLook ve HiWatch model adından tür.
  @visibleForTesting
  static String hikvisionKind(String model) {
    final name = model.toUpperCase();
    if (RegExp(r'NVR|DVR|XVR').hasMatch(name) ||
        RegExp(r'^I?DS-[6-9]\d').hasMatch(name)) {
      return 'maker_recorder';
    }
    if (RegExp(r'^DS-3[ET]').hasMatch(name)) return 'maker_switch';
    if (RegExp(r'^I?DS-2|IPC|PTZ|CAM').hasMatch(name)) return 'maker_camera';
    return 'maker_other';
  }

  // --- Dahua (DHIP) -------------------------------------------------------

  /// 32 baytlık DHIP başlığı ve JSON soru.
  @visibleForTesting
  static Uint8List dahuaQuery({required bool unicast}) {
    final body = utf8.encode(
      '{ "method" : "DHDiscover.search", '
      '"params" : { "mac" : "", "uni" : ${unicast ? 1 : 0} } }\n',
    );
    final header = ByteData(32)
      ..setUint32(0, 0x20000000)
      ..setUint32(4, 0x44484950) // "DHIP"
      ..setUint32(16, body.length, Endian.little)
      ..setUint32(24, body.length, Endian.little);
    return Uint8List.fromList([...header.buffer.asUint8List(), ...body]);
  }

  @visibleForTesting
  static MakerCamera? parseDahua(Uint8List data, String source) {
    // Başlıktan sonraki ilk '{'; kimi yazılım sonuna sıfır ekler.
    final start = data.indexOf(0x7B);
    final end = data.lastIndexOf(0x7D);
    if (start < 0 || end <= start) return null;
    final Object? json;
    try {
      json = jsonDecode(
        utf8.decode(data.sublist(start, end + 1), allowMalformed: true),
      );
    } on FormatException {
      return null;
    }
    // Kendi sorumuz da gruptan bize döner; içinde deviceInfo yoktur.
    if (json case {
      'params': {'deviceInfo': final Map<Object?, Object?> info},
    }) {
      String? text(Object? value) => value is String ? _clean(value) : null;
      final v4 = info['IPv4Address'];
      final ip = _usableIp(text(v4 is Map ? v4['IPAddress'] : null), source);
      if (ip == null) return null;
      final model = text(info['DeviceType']);
      return MakerCamera(
        maker: CameraMaker.dahua,
        ip: ip,
        mac: macFromText(text(json['mac']) ?? text(info['mac']) ?? ''),
        model: model,
        kind: dahuaKind('${text(info['DeviceClass']) ?? ''} ${model ?? ''}'),
      );
    }
    return null;
  }

  @visibleForTesting
  static String dahuaKind(String text) {
    final name = text.toUpperCase();
    if (RegExp(r'NVR|DVR|XVR|HCVR|EVS|NVS').hasMatch(name)) {
      return 'maker_recorder';
    }
    if (RegExp(r'\b(IPC|SD|PTZ|TPC|ITC|IPMEGCAM)|CAM').hasMatch(name)) {
      return 'maker_camera';
    }
    return 'maker_other';
  }

  // --- Ortak --------------------------------------------------------------

  static String? _clean(String? value) {
    final text = value?.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ').trim();
    if (text == null || text.isEmpty) return null;
    return text.length > 80 ? text.substring(0, 80) : text;
  }

  /// Cihazın söylediği adres; boş ya da anlamsızsa paketin geldiği adres.
  static String? _usableIp(String? said, String source) {
    for (final candidate in [?said, source]) {
      final value = IpUtils.tryParseIpv4(candidate);
      if (value == null) continue;
      final first = value >> 24;
      if (first == 0 || first >= 224) continue;
      return IpUtils.formatIpv4(value);
    }
    return null;
  }
}
