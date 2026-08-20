import 'package:flutter/foundation.dart';

import '../../models/device_model.dart';

/// İşletim sisteminin ARP tablosundan okunan ham bir satır.
@immutable
class ArpEntry {
  const ArpEntry({required this.ip, required this.mac, required this.type});

  final String ip;

  /// Her zaman `aa:bb:cc:dd:ee:ff` formatına normalize edilmiş halde tutulur.
  final String mac;

  final ArpEntryType type;

  /// Yayın (broadcast) ve çok-noktaya-yayın (multicast) girdileri gerçek
  /// cihaz değildir; listeden çıkarılmaları gerekir.
  bool get isReal {
    final normalized = mac.replaceAll(RegExp(r'[:-]'), '').toUpperCase();
    if (normalized.length != 12) return false;
    if (normalized == 'FFFFFFFFFFFF') return false;
    if (normalized == '000000000000') return false;
    // IPv4 multicast MAC aralığı: 01:00:5E:xx:xx:xx
    if (normalized.startsWith('01005E')) return false;
    // IPv6 multicast üzerinden gelen girdiler: 33:33:xx:xx:xx:xx
    if (normalized.startsWith('3333')) return false;
    return true;
  }

  @override
  String toString() => 'ArpEntry($ip, $mac, ${type.name})';
}
