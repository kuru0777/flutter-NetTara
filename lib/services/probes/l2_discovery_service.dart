import '../../models/l2_neighbor.dart';
import '../fingerprint/device_classifier.dart';
import 'l2_capture.dart';

/// LLDP/CDP komşu keşfini yürüten ve sonucu sınıflandırma sinyallerine çeviren
/// servis.
///
/// [L2CaptureReader]'ı sarmalar (test/enjeksiyon için ayrılabilir) ve komşu
/// yeteneklerini ([L2Capability]) parmak izi kataloğunun anladığı protokol
/// etiketlerine (`l2_switch`/`l2_router`/`l2_ap`) eşler.
class L2DiscoveryService {
  const L2DiscoveryService([L2CaptureReader? reader]) : _reader = reader;

  final L2CaptureReader? _reader;

  L2CaptureReader get reader => _reader ?? L2CaptureReader.forCurrentPlatform();

  /// LLDP/CDP çerçevelerini [timeout] boyunca dinler.
  Future<L2CaptureOutcome> discover({
    String? localIp,
    Duration timeout = const Duration(seconds: 45),
  }) {
    return reader.listen(localIp: localIp, timeout: timeout);
  }

  /// Komşuları, yönetim IP'lerine göre sınıflandırma sinyallerine çevirir.
  ///
  /// Yalnızca sınıflandırılabilir bir yeteneği (switch/router/AP) ve en az bir
  /// yönetim IP'si olan komşular dahil edilir; salt uç istasyon komşuları atlanır.
  /// Aynı IP'ye birden çok komşu düşerse sinyaller birleştirilir.
  static Map<String, DeviceSignals> signalsByIp(List<L2Neighbor> neighbors) {
    final map = <String, DeviceSignals>{};
    for (final n in neighbors) {
      if (n.managementIps.isEmpty) continue;

      final tags = <String>{};
      if (n.isSwitch) tags.add('l2_switch');
      if (n.isRouter) tags.add('l2_router');
      if (n.isAccessPoint) tags.add('l2_ap');
      if (tags.isEmpty) continue;

      final banners = <String>[
        if (n.systemName != null) n.systemName!,
        if (n.systemDescription != null) n.systemDescription!,
        if (n.platform != null) n.platform!,
      ];
      final signal = DeviceSignals(
        confirmedProtocols: tags,
        model: n.platform ?? n.systemDescription,
        banners: banners,
      );

      for (final ip in n.managementIps) {
        final existing = map[ip];
        map[ip] = existing == null ? signal : existing.merge(signal);
      }
    }
    return map;
  }
}
