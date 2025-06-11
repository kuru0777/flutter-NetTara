import 'package:flutter/foundation.dart';

@immutable
class IpHistory {
  final String macAddress;
  final String vendor;
  final List<IpInfo> ipRecords;
  final IpAddressType type;

  const IpHistory({
    required this.macAddress,
    required this.vendor,
    required this.ipRecords,
    required this.type,
  });

  factory IpHistory.fromMap(String mac, Map<String, dynamic> map) {
    final records =
        (map['records'] as List)
            .map((e) => IpInfo.fromMap(e as Map<String, dynamic>))
            .toList();

    // Sort by most recent first
    records.sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

    final ipSet = records.map((e) => e.ip).toSet();
    final type =
        ipSet.length > 1 ? IpAddressType.dynamic : IpAddressType.static;

    return IpHistory(
      macAddress: mac,
      vendor: map['vendor'] as String? ?? 'Bilinmiyor',
      ipRecords: records,
      type: type,
    );
  }
}

@immutable
class IpInfo {
  final String ip;
  final DateTime lastSeen;

  const IpInfo({required this.ip, required this.lastSeen});

  Map<String, dynamic> toMap() {
    return {'ip': ip, 'lastSeen': lastSeen.toIso8601String()};
  }

  factory IpInfo.fromMap(Map<String, dynamic> map) {
    return IpInfo(
      ip: map['ip'] as String,
      lastSeen: DateTime.parse(map['lastSeen'] as String),
    );
  }
}

enum IpAddressType { static, dynamic }
