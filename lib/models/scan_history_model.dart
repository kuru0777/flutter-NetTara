import 'package:ip_scanner_app/models/device_model.dart';

/// Represents a single scan session stored in the database.
class ScanHistoryEntry {
  final int id;
  final DateTime scanDate;
  final List<Device> devices;

  ScanHistoryEntry({
    required this.id,
    required this.scanDate,
    required this.devices,
  });
}

class SerializableDevice {
  static Map<String, dynamic> toMap(Device device) {
    return {
      'ip': device.ip,
      'mac': device.mac,
      'vendor': device.vendor,
      'type': device.type,
      'openPorts': device.openPorts,
    };
  }

  static Device fromMap(Map<String, dynamic> map) {
    return Device(
      ip: map['ip'] as String,
      mac: map['mac'] as String,
      vendor: map['vendor'] as String,
      type: map['type'] as String,
      openPorts: (map['openPorts'] as List).cast<int>(),
    );
  }
}
