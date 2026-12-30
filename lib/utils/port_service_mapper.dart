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
  });

  final int port;
  final String service;
  final PortRisk risk;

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
    21: PortInfo(port: 21, service: 'FTP', risk: PortRisk.high),
    22: PortInfo(port: 22, service: 'SSH', risk: PortRisk.low),
    23: PortInfo(port: 23, service: 'Telnet', risk: PortRisk.high),
    53: PortInfo(port: 53, service: 'DNS', risk: PortRisk.informational),
    80: PortInfo(port: 80, service: 'HTTP', risk: PortRisk.medium),
    139: PortInfo(port: 139, service: 'NetBIOS', risk: PortRisk.medium),
    443: PortInfo(port: 443, service: 'HTTPS', risk: PortRisk.informational),
    445: PortInfo(port: 445, service: 'SMB', risk: PortRisk.high),
    554: PortInfo(port: 554, service: 'RTSP', risk: PortRisk.medium),
    631: PortInfo(port: 631, service: 'IPP', risk: PortRisk.informational),
    1883: PortInfo(port: 1883, service: 'MQTT', risk: PortRisk.medium),
    3389: PortInfo(port: 3389, service: 'RDP', risk: PortRisk.high),
    5000: PortInfo(port: 5000, service: 'UPnP', risk: PortRisk.low),
    8000: PortInfo(port: 8000, service: 'HTTP-Alt', risk: PortRisk.medium),
    8080: PortInfo(port: 8080, service: 'HTTP-Alt', risk: PortRisk.medium),
    8443: PortInfo(
      port: 8443,
      service: 'HTTPS-Alt',
      risk: PortRisk.informational,
    ),
    8899: PortInfo(port: 8899, service: 'ONVIF', risk: PortRisk.medium),
    9100: PortInfo(port: 9100, service: 'JetDirect', risk: PortRisk.low),
    34567: PortInfo(port: 34567, service: 'Xiongmai', risk: PortRisk.low),
    37777: PortInfo(port: 37777, service: 'Dahua', risk: PortRisk.low),
  };

  static PortInfo? lookup(int port) => _portMap[port];

  /// Servis adı; port tanınmıyorsa null.
  static String? serviceName(int port) => _portMap[port]?.service;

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
    final findings = openPorts
        .map((port) => _portMap[port])
        .whereType<PortInfo>()
        .where((info) => info.risk.index >= PortRisk.medium.index)
        .toList();
    findings.sort((a, b) => b.risk.index.compareTo(a.risk.index));
    return findings;
  }
}
