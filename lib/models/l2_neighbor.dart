import 'package:flutter/foundation.dart';

/// Bir L2 komşuluk çerçevesinin hangi protokolle geldiği.
enum L2DiscoveryProtocol { lldp, cdp }

/// L2 keşif protokollerinin bildirdiği cihaz yetenekleri.
///
/// LLDP "System Capabilities" ve CDP "Capabilities" alanları farklı bit
/// düzenine sahip; ikisi de bu ortak kümeye eşlenir ki sınıflandırma tek
/// yerden okuyabilsin.
enum L2Capability {
  other,
  repeater,
  bridge, // MAC köprüsü = switch
  wlanAccessPoint,
  router,
  telephone,
  docsis,
  stationOnly,
  host,
}

/// Bir LLDP/CDP çerçevesinden çözülen komşu cihaz bilgisi.
///
/// Bu, taranan bir [Device]'ın "kanıta dayalı" L2 komşusudur: hangi switch'e,
/// hangi porta bağlı olduğunu ve o switch'in adını/platformunu söyler.
/// Topoloji kenarları ve switch/router/AP sınıflandırması bundan üretilir.
@immutable
class L2Neighbor {
  const L2Neighbor({
    required this.protocol,
    this.chassisId,
    this.portId,
    this.portDescription,
    this.systemName,
    this.systemDescription,
    this.platform,
    this.capabilities = const {},
    this.managementIps = const [],
    this.vlan,
    this.ttl,
  });

  /// Bu bilgiyi getiren protokol.
  final L2DiscoveryProtocol protocol;

  /// Komşunun şasi kimliği (genelde switch'in temel MAC'i ya da adı).
  final String? chassisId;

  /// Bizim bağlı olduğumuz komşu portun kimliği (ör. "Gi0/1", "1/1").
  final String? portId;

  /// Port açıklaması (varsa).
  final String? portDescription;

  /// Komşunun sistem adı (hostname).
  final String? systemName;

  /// Komşunun sistem açıklaması / yazılım sürümü.
  final String? systemDescription;

  /// CDP platform dizisi ya da modeli (ör. "cisco WS-C2960-24TT-L").
  final String? platform;

  /// Bildirilen yetenekler (switch/router/AP ...).
  final Set<L2Capability> capabilities;

  /// Komşunun yönetim IP adresleri (IPv4 öncelikli). Taranan bir cihaza
  /// bağlamak için kullanılır.
  final List<String> managementIps;

  /// Bağlantının VLAN'ı (LLDP Port VLAN ID / CDP Native VLAN).
  final int? vlan;

  /// Komşuluk kaydının geçerlilik süresi (saniye).
  final int? ttl;

  Map<String, dynamic> toMap() => {
    'protocol': protocol.name,
    'chassisId': chassisId,
    'portId': portId,
    'portDescription': portDescription,
    'systemName': systemName,
    'systemDescription': systemDescription,
    'platform': platform,
    'capabilities': [for (final c in capabilities) c.name],
    'managementIps': managementIps,
    'vlan': vlan,
    'ttl': ttl,
  };

  factory L2Neighbor.fromMap(Map<String, dynamic> map) => L2Neighbor(
    protocol:
        L2DiscoveryProtocol.values.asNameMap()[map['protocol']] ??
        L2DiscoveryProtocol.lldp,
    chassisId: map['chassisId'] as String?,
    portId: map['portId'] as String?,
    portDescription: map['portDescription'] as String?,
    systemName: map['systemName'] as String?,
    systemDescription: map['systemDescription'] as String?,
    platform: map['platform'] as String?,
    capabilities: {
      for (final name in map['capabilities'] as List? ?? const [])
        ?L2Capability.values.asNameMap()[name],
    },
    managementIps: [...?(map['managementIps'] as List?)?.whereType<String>()],
    vlan: map['vlan'] as int?,
    ttl: map['ttl'] as int?,
  );

  bool get isSwitch => capabilities.contains(L2Capability.bridge);
  bool get isRouter => capabilities.contains(L2Capability.router);
  bool get isAccessPoint => capabilities.contains(L2Capability.wlanAccessPoint);

  /// Komşuyu taranan bir cihazla eşlemek için en olası IP (ilk yönetim IP'si).
  String? get primaryIp => managementIps.isEmpty ? null : managementIps.first;

  /// Kısa ad: sistem adı > platform > şasi kimliği. Hiçbiri yoksa null.
  String? get displayName {
    for (final value in [systemName, platform, chassisId]) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  @override
  String toString() =>
      'L2Neighbor(${protocol.name}, name: $systemName, port: $portId, '
      'chassis: $chassisId, caps: $capabilities, ips: $managementIps)';
}
