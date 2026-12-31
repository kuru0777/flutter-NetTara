import 'device_model.dart';
import 'l2_neighbor.dart';

/// Veritabanında saklanan tek bir tarama oturumu.
class ScanHistoryEntry {
  final int id;
  final DateTime scanDate;
  final List<Device> devices;

  /// Taramanın hangi modda yapıldığı. Eski kayıtlarda bulunmayabilir.
  final ScanType? scanType;

  /// Taramanın sürdüğü süre. Eski kayıtlarda bulunmayabilir.
  final Duration? duration;

  /// Taranan aralıklar (CIDR). Eski kayıtlarda boştur.
  final List<String> ranges;

  /// Haritanın ortasındaki ağ geçidi. Eski kayıtlarda bulunmaz; o zaman
  /// türü router olan cihaz ortaya alınır.
  final String? gatewayIp;

  /// Taramayı yapan cihazın adresi.
  final String? localIp;

  /// Switch'lerin LLDP/CDP ile bildirdiği bağlantılar.
  final List<L2Neighbor> neighbors;

  const ScanHistoryEntry({
    required this.id,
    required this.scanDate,
    required this.devices,
    this.scanType,
    this.duration,
    this.ranges = const [],
    this.gatewayIp,
    this.localIp,
    this.neighbors = const [],
  });

  int get deviceCount => devices.length;

  int get onlineCount => devices.where((d) => d.isOnline).length;
}
