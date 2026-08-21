import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/device_model.dart';
import '../fingerprint/device_classifier.dart';
import 'banner_probe.dart';
import 'mdns_discovery.dart';
import 'onvif_discovery.dart';
import 'snmp_probe.dart';

/// Zenginleştirme sırasında hangi probe'ların çalıştırılacağı.
@immutable
class EnrichmentOptions {
  const EnrichmentOptions({
    this.collectBanners = true,
    this.discoverOnvif = true,
    this.discoverMdns = true,
    this.querySnmp = false,
    this.snmpCommunity = 'public',
    this.gatewayIp,
  });

  /// HTTP/RTSP banner toplama.
  final bool collectBanners;

  /// ONVIF WS-Discovery ile kamera arama.
  final bool discoverOnvif;

  /// mDNS (Bonjour) ile yazıcı ve medya cihazı arama. ONVIF gibi pasif ve
  /// güvenlidir; varsayılan açık.
  final bool discoverMdns;

  /// SNMP sorgusu. **Varsayılan kapalı** — kurumsal ağlarda güvenlik
  /// alarmı üretebilir, kullanıcı bilinçli olarak açmalıdır.
  final bool querySnmp;

  final String snmpCommunity;

  /// Ağ geçidi adresi; router sınıflandırmasında kullanılır.
  final String? gatewayIp;

  bool get isAnyEnabled =>
      collectBanners || discoverOnvif || discoverMdns || querySnmp;

  EnrichmentOptions copyWith({
    bool? collectBanners,
    bool? discoverOnvif,
    bool? discoverMdns,
    bool? querySnmp,
    String? snmpCommunity,
    String? gatewayIp,
  }) {
    return EnrichmentOptions(
      collectBanners: collectBanners ?? this.collectBanners,
      discoverOnvif: discoverOnvif ?? this.discoverOnvif,
      discoverMdns: discoverMdns ?? this.discoverMdns,
      querySnmp: querySnmp ?? this.querySnmp,
      snmpCommunity: snmpCommunity ?? this.snmpCommunity,
      gatewayIp: gatewayIp ?? this.gatewayIp,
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
    BannerProbe bannerProbe = const BannerProbe(),
    OnvifDiscovery onvifDiscovery = const OnvifDiscovery(),
    MdnsDiscovery mdnsDiscovery = const MdnsDiscovery(),
    SnmpProbe? snmpProbe,
  }) : _bannerProbe = bannerProbe,
       _onvifDiscovery = onvifDiscovery,
       _mdnsDiscovery = mdnsDiscovery,
       _snmpProbe = snmpProbe;

  final BannerProbe _bannerProbe;
  final OnvifDiscovery _onvifDiscovery;
  final MdnsDiscovery _mdnsDiscovery;
  final SnmpProbe? _snmpProbe;

  /// Aynı anda çalışacak probe sayısı.
  ///
  /// Banner okuma keşiften ağırdır (bağlantı kurulur, veri okunur);
  /// düşük tutulmazsa yavaş cihazlar zaman aşımına uğrar.
  static const int _concurrency = 12;

  /// Cihazlar için sinyal toplar. Anahtar: IP adresi.
  ///
  /// [onProgress] tamamlanan cihaz sayısını bildirir.
  Future<Map<String, DeviceSignals>> collectSignals(
    List<Device> devices, {
    EnrichmentOptions options = const EnrichmentOptions(),
    bool Function()? isCancelled,
    void Function(int completed, int total)? onProgress,
  }) async {
    final signals = <String, DeviceSignals>{};
    if (!options.isAnyEnabled || devices.isEmpty) return signals;

    void add(String ip, DeviceSignals value) {
      final existing = signals[ip];
      signals[ip] = existing == null ? value : existing.merge(value);
    }

    // --- ONVIF: tüm ağa tek multicast, cihaz başına maliyet yok ---------
    if (options.discoverOnvif && !(isCancelled?.call() ?? false)) {
      final cameras = await _onvifDiscovery.discover(isCancelled: isCancelled);
      for (final camera in cameras) {
        add(
          camera.ip,
          DeviceSignals(
            banners: [camera.bannerText],
            confirmedProtocols: const {'onvif'},
            model: camera.displayModel,
          ),
        );
      }
      debugPrint('ONVIF keşfi ${cameras.length} kamera buldu.');
    }

    // --- mDNS: tüm ağa tek multicast, cihaz başına maliyet yok ----------
    if (options.discoverMdns && !(isCancelled?.call() ?? false)) {
      final services = await _mdnsDiscovery.discover(isCancelled: isCancelled);
      for (final service in services) {
        add(
          service.ip,
          DeviceSignals(
            banners: [service.bannerText],
            confirmedProtocols: service.protocols,
          ),
        );
      }
      debugPrint('mDNS keşfi ${services.length} cihaz buldu.');
    }

    // --- Ağ geçidi işareti ----------------------------------------------
    if (options.gatewayIp != null) {
      add(options.gatewayIp!, const DeviceSignals(isGateway: true));
    }

    // --- Cihaz başına probe'lar -----------------------------------------
    var completed = 0;
    final queue = List<Device>.of(devices);

    Future<void> worker() async {
      while (queue.isNotEmpty) {
        if (isCancelled?.call() ?? false) return;
        final device = queue.removeAt(0);

        if (options.collectBanners && device.openPorts.isNotEmpty) {
          final result = await _bannerProbe.probe(device.ip, device.openPorts);
          if (result.banners.isNotEmpty) add(device.ip, result);
        }

        if (options.querySnmp && _snmpProbe != null) {
          final info = await _snmpProbe.probe(device.ip);
          if (info != null) {
            add(
              device.ip,
              DeviceSignals(
                banners: [info.sysDescr],
                confirmedProtocols:
                    info.looksLikeSwitch ? const {'snmp_switch'} : const {},
                model: info.shortModel,
              ),
            );
          }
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
