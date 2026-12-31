import 'package:flutter/foundation.dart';

import '../utils/ip_utils.dart';
import 'device_model.dart';

/// Bir tarama turunun tüm parametreleri.
///
/// Eskiden subnet listesi ve port listesi servisin içine gömülüydü;
/// buraya taşınarak kullanıcı tarafından değiştirilebilir hale geldi.
@immutable
class ScanConfig {
  const ScanConfig({
    required this.scanType,
    required this.ranges,
    this.ports = defaultPorts,
    this.probeTimeout = const Duration(milliseconds: 500),
    this.portTimeout = const Duration(milliseconds: 800),
    this.concurrency = 256,
    this.resolveHostnames = true,
    this.maxStoredScans = 200,
    this.identifyDevices = true,
    this.discoverOnvif = true,
    this.discoverMdns = true,
    this.querySnmp = false,
    this.discoverLldp = false,
    this.snmpCommunity = 'public',
    this.gatewayIp,
    this.localIp,
  });

  final ScanType scanType;

  /// Taranacak IP aralıkları.
  final List<CidrRange> ranges;

  /// [ScanType.extreme] modunda taranacak portlar.
  final List<int> ports;

  /// Host keşfi için TCP bağlantı zaman aşımı.
  final Duration probeTimeout;

  /// Port taraması için TCP bağlantı zaman aşımı.
  ///
  /// Keşiften ayrı tutulur: keşif hızlı olmalı, port taraması ise
  /// yavaş cihazlara zaman tanımalıdır.
  final Duration portTimeout;

  /// Aynı anda açılacak maksimum soket sayısı.
  ///
  /// Çok yüksek değerler işletim sisteminin dosya tanıtıcı (fd) limitine
  /// takılır ve taramanın yanlış sonuç vermesine yol açar.
  final int concurrency;

  /// Ters DNS ile cihaz adı çözümlensin mi.
  final bool resolveHostnames;

  /// Veritabanında saklanacak maksimum tarama sayısı; fazlası budanır.
  final int maxStoredScans;

  /// Cihaz türü tespiti yapılsın mı (banner toplama + sınıflandırma).
  final bool identifyDevices;

  /// ONVIF WS-Discovery ile kamera aransın mı.
  final bool discoverOnvif;

  /// mDNS (Bonjour) ile yazıcı/medya cihazı aransın mı. ONVIF gibi pasif.
  final bool discoverMdns;

  /// SNMP sorgusu yapılsın mı.
  ///
  /// Varsayılan kapalıdır: `public` community ile sorgu göndermek
  /// kurumsal ağlarda güvenlik alarmı üretebilir.
  final bool querySnmp;

  /// LLDP/CDP ile L2 komşu (switch/router/AP) keşfi yapılsın mı.
  ///
  /// Varsayılan kapalıdır: pasif dinleme ~45 sn sürer ve ham paket yakalama
  /// (Npcap/libpcap) gerektirir.
  final bool discoverLldp;

  final String snmpCommunity;

  /// Ağ geçidi adresi; router sınıflandırmasında kullanılır.
  final String? gatewayIp;

  /// Yerel IPv4 adresi; LLDP yakalamada doğru arayüzü seçmek için.
  final String? localIp;

  /// Keşif sırasında denenen portlar.
  ///
  /// Tek bir porta bakmak yetmez: eski sürüm yalnızca port 7 (echo)
  /// deniyordu, ancak çoğu modern cihazda echo servisi kapalıdır.
  /// Bu liste yaygın olarak açık bırakılan servisleri kapsar.
  static const discoveryPorts = <int>[80, 443, 22, 445, 554, 8080, 7];

  /// [ScanType.extreme] için varsayılan port listesi.
  ///
  /// IP kamera portları (RTSP 554, ONVIF 8899) ve yazıcı portları
  /// (IPP 631, JetDirect 9100) dahildir — eski sürümde yazıcı portları
  /// [PortServiceMapper]'da tanımlıydı ama hiç taranmıyordu.
  static const defaultPorts = <int>[
    21, // FTP
    22, // SSH
    23, // Telnet
    53, // DNS
    80, // HTTP
    139, // NetBIOS
    443, // HTTPS
    445, // SMB
    554, // RTSP (IP kamera)
    631, // IPP (yazıcı)
    1883, // MQTT
    3389, // RDP
    5000, // UPnP
    8000, // HTTP-Alt
    8080, // HTTP-Alt
    8443, // HTTPS-Alt
    8899, // ONVIF (IP kamera)
    9100, // JetDirect (yazıcı)
    34567, // Xiongmai (kamera/DVR)
    37777, // Dahua (kamera/DVR)
  ];

  /// Bu yapılandırmayla taranacak toplam adres sayısı.
  int get totalHosts =>
      ranges.fold<int>(0, (sum, range) => sum + range.hostCount);

  /// Tam port taraması yapılacak mı.
  bool get scansPorts => scanType == ScanType.extreme;

  /// Bulunan her cihazda denenecek portlar.
  ///
  /// Basit ve Gelişmiş modda da tür tanıma için birkaç imza portuna bakılır.
  /// Aksi halde telefonda (MAC yok) ONVIF'i kapalı bir kamera hiçbir sinyal
  /// vermiyor ve "tanınmayan" kalıyordu.
  List<int> get effectivePorts {
    if (scansPorts) return ports;
    return identifyDevices ? signaturePorts : const [];
  }

  /// Cihaz türünü en çok ele veren portlar: web, RTSP, Hikvision ve Dahua
  /// yönetim portları, yazıcı, SSH ve Windows paylaşımı.
  static const signaturePorts = <int>[22, 80, 443, 445, 554, 8000, 9100, 37777];

  ScanConfig copyWith({
    ScanType? scanType,
    List<CidrRange>? ranges,
    List<int>? ports,
    Duration? probeTimeout,
    Duration? portTimeout,
    int? concurrency,
    bool? resolveHostnames,
    int? maxStoredScans,
    bool? identifyDevices,
    bool? discoverOnvif,
    bool? discoverMdns,
    bool? querySnmp,
    bool? discoverLldp,
    String? snmpCommunity,
    String? gatewayIp,
    String? localIp,
  }) {
    return ScanConfig(
      scanType: scanType ?? this.scanType,
      ranges: ranges ?? this.ranges,
      ports: ports ?? this.ports,
      probeTimeout: probeTimeout ?? this.probeTimeout,
      portTimeout: portTimeout ?? this.portTimeout,
      concurrency: concurrency ?? this.concurrency,
      resolveHostnames: resolveHostnames ?? this.resolveHostnames,
      maxStoredScans: maxStoredScans ?? this.maxStoredScans,
      identifyDevices: identifyDevices ?? this.identifyDevices,
      discoverOnvif: discoverOnvif ?? this.discoverOnvif,
      discoverMdns: discoverMdns ?? this.discoverMdns,
      querySnmp: querySnmp ?? this.querySnmp,
      discoverLldp: discoverLldp ?? this.discoverLldp,
      snmpCommunity: snmpCommunity ?? this.snmpCommunity,
      gatewayIp: gatewayIp ?? this.gatewayIp,
      localIp: localIp ?? this.localIp,
    );
  }

  /// [ScanType.advanced] ve [ScanType.extreme] modlarında yerel ağa ek olarak
  /// denenen yaygın ev/kurumsal subnet'ler.
  ///
  /// Yerel arayüz zaten bu listedeyse tekrar eklenmez.
  static const commonSubnets = <String>[
    '192.168.0.0/24',
    '192.168.1.0/24',
    '192.168.2.0/24',
    '192.168.10.0/24',
    '192.168.88.0/24',
    '192.168.100.0/24',
    '10.0.0.0/24',
    '10.0.1.0/24',
    '10.1.1.0/24',
    '10.10.1.0/24',
    '172.16.0.0/24',
    '172.20.10.0/24',
  ];
}
