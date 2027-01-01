import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/device_model.dart';
import '../../models/l2_neighbor.dart';
import '../../models/scan_progress.dart';
import '../fingerprint/device_classifier.dart';
import 'banner_probe.dart';
import 'l2_capture.dart';
import 'l2_discovery_service.dart';
import 'maker_camera_discovery.dart';
import 'mdns_discovery.dart';
import 'netbios_probe.dart';
import 'onvif_discovery.dart';
import 'snmp_probe.dart';
import 'ssdp_discovery.dart';
import 'ubiquiti_probe.dart';

/// Zenginleştirme sırasında hangi probe'ların çalıştırılacağı.
@immutable
class EnrichmentOptions {
  const EnrichmentOptions({
    this.collectBanners = true,
    this.discoverOnvif = true,
    this.discoverMdns = true,
    this.askNames = false,
    this.localProtocol,
    this.reportSilence = false,
    this.querySnmp = false,
    this.discoverLldp = false,
    this.snmpCommunity = 'public',
    this.gatewayIp,
    this.localIp,
    this.lldpTimeout = const Duration(seconds: 45),
  });

  /// HTTP/RTSP banner toplama.
  final bool collectBanners;

  /// Kamera arama: ONVIF ve üreticilerin kendi aramaları.
  final bool discoverOnvif;

  /// mDNS (Bonjour) ve UPnP ile yazıcı, televizyon, modem arama. ONVIF gibi
  /// pasif ve güvenlidir; varsayılan açık.
  final bool discoverMdns;

  /// Windows bilgisayarlara ve Ubiquiti cihazlara adlarını sor.
  final bool askNames;

  /// [localIp] adresine, yani taramayı yapan cihaza verilecek protokol
  /// etiketi (`self_mobile` ya da `self_computer`).
  final String? localProtocol;

  /// Hiçbir cihaz duyuru yapmadıysa bildir. Yalnız Windows'ta anlamlı:
  /// orada nedeni çoğu zaman güvenlik duvarıdır.
  final bool reportSilence;

  /// SNMP sorgusu. **Varsayılan kapalı** — kurumsal ağlarda güvenlik
  /// alarmı üretebilir, kullanıcı bilinçli olarak açmalıdır.
  final bool querySnmp;

  /// LLDP/CDP ile L2 komşu (switch/router/AP) keşfi. **Varsayılan kapalı** —
  /// pasif dinleme ~45 sn sürer ve ham paket yakalama (Npcap/libpcap) gerektirir;
  /// kullanıcı bilinçli açmalıdır.
  final bool discoverLldp;

  final String snmpCommunity;

  /// Ağ geçidi adresi; router sınıflandırmasında kullanılır.
  final String? gatewayIp;

  /// Yerel IPv4; LLDP yakalamada doğru arayüzü seçmek için.
  final String? localIp;

  /// LLDP/CDP dinleme süresi (switch'ler ~30-60 sn'de bir yayar).
  final Duration lldpTimeout;

  bool get isAnyEnabled =>
      collectBanners ||
      discoverOnvif ||
      discoverMdns ||
      askNames ||
      localProtocol != null ||
      querySnmp ||
      discoverLldp;

  EnrichmentOptions copyWith({
    bool? collectBanners,
    bool? discoverOnvif,
    bool? discoverMdns,
    bool? askNames,
    String? localProtocol,
    bool? reportSilence,
    bool? querySnmp,
    bool? discoverLldp,
    String? snmpCommunity,
    String? gatewayIp,
    String? localIp,
    Duration? lldpTimeout,
  }) {
    return EnrichmentOptions(
      collectBanners: collectBanners ?? this.collectBanners,
      discoverOnvif: discoverOnvif ?? this.discoverOnvif,
      discoverMdns: discoverMdns ?? this.discoverMdns,
      askNames: askNames ?? this.askNames,
      localProtocol: localProtocol ?? this.localProtocol,
      reportSilence: reportSilence ?? this.reportSilence,
      querySnmp: querySnmp ?? this.querySnmp,
      discoverLldp: discoverLldp ?? this.discoverLldp,
      snmpCommunity: snmpCommunity ?? this.snmpCommunity,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      localIp: localIp ?? this.localIp,
      lldpTimeout: lldpTimeout ?? this.lldpTimeout,
    );
  }
}

/// Bulunan cihazları protokol probe'larıyla zenginleştirir.
///
/// Amaç, TCP portundan çıkarılan *tahmini* protokol yanıtıyla *kanıta*
/// çevirmek: 554 portunun açık olması "kamera olabilir" demektir, RTSP
/// banner'ı dönmesi "kameradır" demektir.
class DeviceEnrichmentService {
  const DeviceEnrichmentService({
    this._bannerProbe = const BannerProbe(),
    this._onvifDiscovery = const OnvifDiscovery(),
    this._makerDiscovery = const MakerCameraDiscovery(),
    this._mdnsDiscovery = const MdnsDiscovery(),
    this._ssdpDiscovery = const SsdpDiscovery(),
    this._netbiosProbe = const NetbiosProbe(),
    this._ubiquitiProbe = const UbiquitiProbe(),
    this._snmpProbe,
    this._l2Capture,
  });

  final BannerProbe _bannerProbe;
  final OnvifDiscovery _onvifDiscovery;
  final MakerCameraDiscovery _makerDiscovery;
  final MdnsDiscovery _mdnsDiscovery;
  final SsdpDiscovery _ssdpDiscovery;
  final NetbiosProbe _netbiosProbe;
  final UbiquitiProbe _ubiquitiProbe;
  final SnmpProbe? _snmpProbe;

  /// Enjekte edilmezse ilk kullanımda platforma uygun yakalayıcı çözülür.
  final L2CaptureReader? _l2Capture;

  /// Aynı anda çalışacak probe sayısı.
  ///
  /// Banner okuma keşiften ağırdır (bağlantı kurulur, veri okunur);
  /// düşük tutulmazsa yavaş cihazlar zaman aşımına uğrar.
  static const int _concurrency = 12;

  /// Cihazlar için sinyal toplar. Anahtar: IP adresi.
  ///
  /// [onProgress] tamamlanan cihaz sayısını bildirir.
  ///
  /// [onMakerCameras] üretici aramasında çıkanları verir. Bunlar IP'ye göre
  /// toplanan sinyallere katılmaz: kutudan yeni çıkan kameralar aynı adresi
  /// kullanır, hangisinin ne olduğu ancak MAC ile ayrılır.
  Future<Map<String, DeviceSignals>> collectSignals(
    List<Device> devices, {
    EnrichmentOptions options = const EnrichmentOptions(),
    bool Function()? isCancelled,
    void Function(int completed, int total)? onProgress,
    void Function(List<MakerCamera> cameras)? onMakerCameras,
    void Function(List<L2Neighbor> neighbors)? onL2Neighbors,
    void Function(ScanNotice notice)? onNotice,
  }) async {
    final signals = <String, DeviceSignals>{};
    // Cihaz bulunamasa da kameralar aranır: tek kabloyla bilgisayara takılı
    // kameranın adresi taranan aralıkta olmayabilir.
    if (!options.isAnyEnabled) return signals;

    void add(String ip, DeviceSignals value) {
      final existing = signals[ip];
      signals[ip] = existing == null ? value : existing.merge(value);
    }

    // Taramayı yapan cihaz listede "tanınmayan" kalmasın.
    if (options.localIp != null && options.localProtocol != null) {
      add(
        options.localIp!,
        DeviceSignals(confirmedProtocols: {options.localProtocol!}),
      );
    }

    var announced = 0;

    // --- Ağa tek soruyla yapılan keşifler; aynı anda sorulur -------------
    Future<void> onvif() async {
      final cameras = await _onvifDiscovery.discover(
        bindAddress: options.localIp,
        isCancelled: isCancelled,
      );
      announced += cameras.length;
      for (final camera in cameras) {
        add(
          camera.ip,
          DeviceSignals(
            banners: [camera.bannerText],
            confirmedProtocols: const {'onvif'},
            model: camera.displayModel,
            mac: camera.mac,
            possibleMac: camera.possibleMac,
          ),
        );
      }
      debugPrint('ONVIF keşfi ${cameras.length} kamera buldu.');
    }

    Future<void> makers() async {
      final cameras = await _makerDiscovery.discover(
        bindAddress: options.localIp,
        isCancelled: isCancelled,
      );
      announced += cameras.length;
      onMakerCameras?.call(cameras);
      debugPrint('Üretici araması ${cameras.length} cihaz buldu.');
    }

    Future<void> mdns() async {
      final services = await _mdnsDiscovery.discover(
        bindAddress: options.localIp,
        isCancelled: isCancelled,
      );
      announced += services.length;
      for (final service in services) {
        add(
          service.ip,
          DeviceSignals(
            banners: [service.bannerText],
            confirmedProtocols: service.protocols,
            hostname: service.deviceName,
            mac: service.mac,
          ),
        );
      }
      debugPrint('mDNS keşfi ${services.length} cihaz buldu.');
    }

    Future<void> ssdp() async {
      final found = await _ssdpDiscovery.discover(
        bindAddress: options.localIp,
        isCancelled: isCancelled,
      );
      announced += found.length;
      for (final device in found) {
        add(
          device.ip,
          DeviceSignals(
            banners: [device.bannerText],
            confirmedProtocols: device.protocols,
            model: device.model,
            hostname: device.name,
            possibleMac: device.possibleMac,
          ),
        );
      }
      debugPrint('SSDP keşfi ${found.length} cihaz buldu.');
    }

    Future<void> netbios() async {
      final names = await _netbiosProbe.namesOf(
        devices.map((d) => d.ip),
        isCancelled: isCancelled,
      );
      names.forEach(
        (ip, answer) => add(
          ip,
          DeviceSignals(
            confirmedProtocols: const {'netbios'},
            hostname: answer.name,
            mac: answer.mac,
          ),
        ),
      );
      debugPrint('NetBIOS ${names.length} ad verdi.');
    }

    Future<void> ubiquiti() async {
      final found = await _ubiquitiProbe.devicesOf(
        devices.map((d) => d.ip),
        isCancelled: isCancelled,
      );
      found.forEach(
        (ip, device) => add(
          ip,
          DeviceSignals(
            confirmedProtocols: {device.protocol},
            model: device.model,
            hostname: device.name,
            mac: device.mac,
          ),
        ),
      );
      debugPrint('Ubiquiti keşfi ${found.length} cihaz buldu.');
    }

    if (!(isCancelled?.call() ?? false)) {
      await Future.wait([
        if (options.discoverOnvif) ...[onvif(), makers()],
        if (options.discoverMdns) ...[mdns(), ssdp()],
        if (options.askNames) ...[netbios(), ubiquiti()],
      ]);
    }

    if (announced == 0 &&
        options.reportSilence &&
        options.discoverOnvif &&
        options.discoverMdns &&
        !(isCancelled?.call() ?? false)) {
      onNotice?.call(const ScanNotice(ScanNoticeKind.discoverySilent));
    }

    // --- LLDP/CDP: ham L2 dinleme, cihaz başına maliyet yok -------------
    // Pasif ve yavaş (~45 sn); yalnızca kullanıcı açıkça istediğinde. Bulunan
    // komşular hem switch/router/AP sınıflandırmasına sinyal olur hem de ham
    // olarak dışarı verilir (detay paneli / topoloji).
    if (options.discoverLldp && !(isCancelled?.call() ?? false)) {
      final capture = _l2Capture ?? L2CaptureReader.forCurrentPlatform();
      final outcome = await capture.listen(
        localIp: options.localIp,
        timeout: options.lldpTimeout,
      );
      onL2Neighbors?.call(outcome.neighbors);
      L2DiscoveryService.signalsByIp(outcome.neighbors).forEach(add);
      debugPrint(
        'LLDP/CDP keşfi ${outcome.neighbors.length} komşu buldu '
        '(${outcome.status.name}).',
      );
      if (outcome.status == L2CaptureStatus.libraryMissing) {
        onNotice?.call(const ScanNotice(ScanNoticeKind.captureDriverMissing));
      } else if (outcome.status == L2CaptureStatus.error) {
        onNotice?.call(
          ScanNotice(ScanNoticeKind.captureFailed, outcome.message),
        );
      }
    }

    // --- Ağ geçidi işareti ----------------------------------------------
    if (options.gatewayIp != null) {
      add(options.gatewayIp!, const DeviceSignals(isGateway: true));
    }

    // --- Cihaz başına probe'lar -----------------------------------------
    var completed = 0;
    final known = {for (final d in devices) d.ip};
    final queue = List<Device>.of(devices);

    Future<void> worker() async {
      while (queue.isNotEmpty) {
        if (isCancelled?.call() ?? false) return;
        final device = queue.removeAt(0);

        if (options.querySnmp && _snmpProbe != null) {
          final info = await _snmpProbe.probe(device.ip);
          if (info != null) {
            add(
              device.ip,
              DeviceSignals(
                banners: [info.sysDescr],
                confirmedProtocols: info.looksLikeSwitch
                    ? const {'snmp_switch'}
                    : const {},
                model: info.shortModel,
              ),
            );
            // Modem ve switch bütün ağın MAC tablosunu tutar.
            if (device.ip == options.gatewayIp || info.looksLikeSwitch) {
              final table = await _snmpProbe.arpTable(device.ip);
              for (final MapEntry(key: ip, value: mac) in table.entries) {
                if (known.contains(ip)) add(ip, DeviceSignals(mac: mac));
              }
            }
          }
        }

        if (options.collectBanners && device.openPorts.isNotEmpty) {
          final result = await _bannerProbe.probe(device.ip, device.openPorts);
          if (result.banners.isNotEmpty) add(device.ip, result);
        }

        completed++;
        onProgress?.call(completed, devices.length);
      }
    }

    await Future.wait(
      List.generate(
        _concurrency < devices.length ? _concurrency : devices.length,
        (_) => worker(),
      ),
    );

    return signals;
  }
}
