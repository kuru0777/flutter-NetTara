import 'package:flutter/material.dart';

@immutable
class Device {
  const Device({
    required this.ip,
    required this.mac,
    required this.vendor,
    required this.type,
    this.openPorts = const [],
  });
  final String ip;
  final String mac;
  final String vendor;
  final String type;
  final List<int> openPorts;

  Device copyWith({List<int>? openPorts}) {
    return Device(
      ip: ip,
      mac: mac,
      vendor: vendor,
      type: type,
      openPorts: openPorts ?? this.openPorts,
    );
  }
}

enum ScanType { simple, advanced, extreme }
