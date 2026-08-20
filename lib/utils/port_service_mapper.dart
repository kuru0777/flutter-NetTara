import 'package:flutter/foundation.dart';

import '../models/device_model.dart';

/// Bir portun taşıdığı güvenlik riski.
enum PortRisk {
  /// Normal, beklenen servis.
  informational,

  /// Yönetim arayüzü — internete açıksa risklidir.
  low,

  /// Şifrelenmemiş veya sık kötüye kullanılan servis.
  medium,

  /// Şifresiz kimlik doğrulama taşıyan, bilinen saldırı hedefi servis.
  high,
}

/// Bilinen bir port hakkındaki bilgi.
@immutable
class PortInfo {
  const PortInfo({
    required this.port,
    required this.service,
    required this.risk,
    this.description,
  });

  final int port;
  final String service;
  final PortRisk risk;

  /// Riskin neden böyle değerlendirildiğine dair kısa açıklama.
  final String? description;

  String get label => '$port ($service)';
}

/// Port numaralarını servis adlarına eşler ve güvenlik değerlendirmesi yapar.
///
/// Eski sürümde bu sınıf yalnızca isim eşliyordu; README'nin vaat ettiği
/// "potansiyel olarak güvenlik açığı bulunan servisleri tanımlama" özelliği
/// hiçbir yerde uygulanmamıştı.
class PortServiceMapper {
  const PortServiceMapper._();

  static const Map<int, PortInfo> _portMap = {
    21: PortInfo(
      port: 21,
      service: 'FTP',
      risk: PortRisk.high,
      description:
          'Kimlik bilgileri şifresiz iletilir. Mümkünse SFTP kullanın.',
    ),
    22: PortInfo(
      port: 22,
      service: 'SSH',
      risk: PortRisk.low,
      description: 'Şifreli yönetim erişimi. Parola yerine anahtar kullanın.',
    ),
    23: PortInfo(
      port: 23,
      service: 'Telnet',
      risk: PortRisk.high,
      description:
          'Tüm trafik şifresizdir. Kapatılıp yerine SSH kullanılmalıdır.',
    ),
    53: PortInfo(port: 53, service: 'DNS', risk: PortRisk.informational),
    80: PortInfo(
      port: 80,
      service: 'HTTP',
      risk: PortRisk.medium,
      description:
          'Şifrelenmemiş web arayüzü. Kamera parolaları düz metin gidebilir.',
    ),
    139: PortInfo(
      port: 139,
      service: 'NetBIOS',
      risk: PortRisk.medium,
      description: 'Eski dosya paylaşım protokolü; genellikle gereksizdir.',
    ),
    443: PortInfo(port: 443, service: 'HTTPS', risk: PortRisk.informational),
    445: PortInfo(
      port: 445,
      service: 'SMB',
      risk: PortRisk.high,
      description:
          'Fidye yazılımlarının en sık kullandığı port. Dışarı kapatılmalı.',
    ),
    554: PortInfo(
      port: 554,
      service: 'RTSP',
      risk: PortRisk.medium,
      description:
          'IP kamera video akışı. Kimlik doğrulaması kapalıysa görüntü '
          'herkese açıktır.',
    ),
    631: PortInfo(port: 631, service: 'IPP', risk: PortRisk.informational),
    1883: PortInfo(
      port: 1883,
      service: 'MQTT',
      risk: PortRisk.medium,
      description: 'Şifrelenmemiş IoT mesajlaşması.',
    ),
    3389: PortInfo(
      port: 3389,
      service: 'RDP',
      risk: PortRisk.high,
      description:
          'Uzak masaüstü. Kaba kuvvet saldırılarının başlıca hedefidir.',
    ),
    5000: PortInfo(port: 5000, service: 'UPnP', risk: PortRisk.low),
    8000: PortInfo(port: 8000, service: 'HTTP-Alt', risk: PortRisk.medium),
    8080: PortInfo(port: 8080, service: 'HTTP-Alt', risk: PortRisk.medium),
    8443: PortInfo(
      port: 8443,
      service: 'HTTPS-Alt',
      risk: PortRisk.informational,
    ),
    8899: PortInfo(
      port: 8899,
      service: 'ONVIF',
      risk: PortRisk.medium,
      description:
          'IP kamera yönetim protokolü. Varsayılan parolalar sık bırakılır.',
    ),
    9100: PortInfo(
      port: 9100,
      service: 'JetDirect',
      risk: PortRisk.low,
      description: 'Yazıcıya doğrudan yazdırma; kimlik doğrulaması yoktur.',
    ),
  };

  static PortInfo? lookup(int port) => _portMap[port];

  static String serviceName(int port) =>
      _portMap[port]?.service ?? 'Bilinmiyor';

  /// Açık port listesini okunabilir metne çevirir.
  ///
  /// Örnek: `[80, 554]` -> `"80 (HTTP), 554 (RTSP)"`
  static String formatPorts(List<int> ports) {
    if (ports.isEmpty) return '';
    return ports
        .map((port) {
          final info = _portMap[port];
          return info != null ? info.label : port.toString();
        })
        .join(', ');
  }

  /// Bir cihazın açık portlarına göre genel risk seviyesini hesaplar.
  static RiskLevel assessDevice(List<int> openPorts) {
    if (openPorts.isEmpty) return RiskLevel.none;

    var worst = PortRisk.informational;
    for (final port in openPorts) {
      final risk = _portMap[port]?.risk ?? PortRisk.informational;
      if (risk.index > worst.index) worst = risk;
    }

    switch (worst) {
      case PortRisk.informational:
        return RiskLevel.none;
      case PortRisk.low:
        return RiskLevel.low;
      case PortRisk.medium:
        return RiskLevel.medium;
      case PortRisk.high:
        return RiskLevel.high;
    }
  }

  /// Cihaz için insan tarafından okunabilir güvenlik bulguları.
  static List<PortInfo> findingsFor(List<int> openPorts) {
    final findings =
        openPorts
            .map((port) => _portMap[port])
            .whereType<PortInfo>()
            .where((info) => info.risk.index >= PortRisk.medium.index)
            .toList();
    findings.sort((a, b) => b.risk.index.compareTo(a.risk.index));
    return findings;
  }
}

extension RiskLevelLabel on RiskLevel {
  String get label {
    switch (this) {
      case RiskLevel.none:
        return 'Risk yok';
      case RiskLevel.low:
        return 'Düşük risk';
      case RiskLevel.medium:
        return 'Orta risk';
      case RiskLevel.high:
        return 'Yüksek risk';
    }
  }
}
