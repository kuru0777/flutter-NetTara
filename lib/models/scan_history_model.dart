import 'device_model.dart';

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

  const ScanHistoryEntry({
    required this.id,
    required this.scanDate,
    required this.devices,
    this.scanType,
    this.duration,
    this.ranges = const [],
  });

  int get deviceCount => devices.length;

  int get onlineCount => devices.where((d) => d.isOnline).length;
}
