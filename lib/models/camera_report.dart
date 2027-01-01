import 'package:flutter/foundation.dart';

import '../utils/ip_utils.dart';
import 'device_class.dart';
import 'device_model.dart';
import 'scan_history_model.dart';

/// Bir kameranın ya da kayıt cihazının durumu; acil olan önce.
enum CameraState {
  /// Bu ağda daha önce görüldü, son taramada yok.
  missing,

  /// Kabloda duruyor ama adresi bu ağa ait değil.
  wrongNetwork,

  /// Adresini başka bir cihaz da kullanıyor.
  sharedAddress,

  /// Ağda izi var ama hiçbir soruya yanıt vermiyor.
  silent,

  /// Önceki taramadan beri adresi değişti.
  moved,

  ok;

  bool get needsAttention => this != ok && this != moved;
}

@immutable
class CameraStatus {
  const CameraStatus({
    required this.device,
    required this.state,
    required this.lastSeen,
    this.previousIp,
    this.sharedWith = const [],
    this.helperAddress,
  });

  /// Son görüldüğü hali.
  final Device device;
  final CameraState state;
  final DateTime lastSeen;

  /// [CameraState.moved] için önceki adres.
  final String? previousIp;

  /// Aynı adresi kullanan diğer cihazlar.
  final List<Device> sharedWith;

  /// [CameraState.wrongNetwork] için: bilgisayara geçici olarak verilirse
  /// kameranın web arayüzünü açtıracak, bilinen kimsenin kullanmadığı adres.
  final String? helperAddress;

  String get key => cameraKey(device);
}

/// Kamerayı taramalar arasında tanıtan kimlik: MAC, okunamadıysa adres.
String cameraKey(Device device) =>
    device.mac.isEmpty ? device.ip : device.normalizedMac;

bool isCameraGear(Device device) => switch (device.classification.shownClass) {
  DeviceClass.ipCamera || DeviceClass.nvr => true,
  _ => false,
};

/// Son taramadaki kameralar ve aynı ağda eskiden görülüp şimdi bulunamayanlar.
@immutable
class CameraReport {
  const CameraReport({
    required this.cameras,
    required this.scanDate,
    required this.hasEarlierScan,
  });

  /// Acil olan önce, sonra adres sırasıyla.
  final List<CameraStatus> cameras;
  final DateTime scanDate;

  /// Aynı ağın eski bir kaydı var mı; yoksa kayıp kamera bilinemez.
  final bool hasEarlierScan;

  List<CameraStatus> of(CameraState state) => [
    for (final c in cameras)
      if (c.state == state) c,
  ];

  /// [scans] en yeniden eskiye sıralıdır; ilki değerlendirilen taramadır.
  ///
  /// [dismissed]: kullanıcının "artık yok" dediği kameralar ve o anki son
  /// görülme zamanları. Kamera sonra yeniden görülürse kayıt geçersizleşir.
  static CameraReport? build(
    List<ScanHistoryEntry> scans, {
    Map<String, DateTime> dismissed = const {},
  }) {
    if (scans.isEmpty) return null;
    final current = scans.first;
    final earlier = [
      for (final scan in scans.skip(1))
        if (isSameNetwork(current, scan)) scan,
    ];

    final result = <CameraStatus>[
      for (final device in current.devices)
        if (isCameraGear(device)) _present(device, current, earlier),
    ];

    final macs = {
      for (final d in current.devices)
        if (d.mac.isNotEmpty) d.normalizedMac,
    };
    final done = {for (final c in result) c.key};
    for (final scan in earlier) {
      for (final device in scan.devices) {
        if (!isCameraGear(device) || !device.isOnline) continue;
        final key = cameraKey(device);
        if (macs.contains(key) || _isHere(device, current.devices)) continue;
        if (!done.add(key)) continue;
        final removed = dismissed[key];
        if (removed != null && !scan.scanDate.isAfter(removed)) continue;
        result.add(
          CameraStatus(
            device: device.copyWith(isOnline: false),
            state: CameraState.missing,
            lastSeen: scan.scanDate,
          ),
        );
      }
    }

    result.sort((a, b) {
      final byState = a.state.index.compareTo(b.state.index);
      return byState != 0
          ? byState
          : IpUtils.compareIps(a.device.ip, b.device.ip);
    });
    return CameraReport(
      cameras: List.unmodifiable(result),
      scanDate: current.scanDate,
      hasEarlierScan: earlier.isNotEmpty,
    );
  }

  /// MAC'i o gün ya da bugün okunamamış kamera aynı adreste duruyor mu.
  static bool _isHere(Device old, List<Device> now) => now.any(
    (d) =>
        d.ip == old.ip &&
        (old.mac.isEmpty || (d.mac.isEmpty && isCameraGear(d))),
  );

  static CameraStatus _present(
    Device device,
    ScanHistoryEntry scan,
    List<ScanHistoryEntry> earlier,
  ) {
    final sharedWith = [
      for (final d in scan.devices)
        if (d.ip == device.ip && !identical(d, device)) d,
    ];
    String? previousIp;
    if (device.mac.isNotEmpty) {
      for (final old in earlier) {
        final before = old.devices
            .where((d) => d.normalizedMac == device.normalizedMac)
            .firstOrNull;
        if (before == null) continue;
        if (before.ip != device.ip) previousIp = before.ip;
        break;
      }
    }

    final outside = isOutside(device, scan);
    return CameraStatus(
      device: device,
      state: outside
          ? CameraState.wrongNetwork
          : sharedWith.isNotEmpty
          ? CameraState.sharedAddress
          : !device.isOnline
          ? CameraState.silent
          : previousIp != null
          ? CameraState.moved
          : CameraState.ok,
      lastSeen: scan.scanDate,
      previousIp: previousIp,
      sharedWith: sharedWith,
      helperAddress: outside ? helperAddress(device.ip, scan.devices) : null,
    );
  }

  /// Cihazın adresi bu ağın dışında mı.
  ///
  /// Gelişmiş taramada başka aralıklar da denenir; adresi orada olup yanıt
  /// vermeyen kamera yine ulaşılamaz. Yönlendirilen bir VLAN'daki kamera ise
  /// yanıt verir ve yerindedir.
  static bool isOutside(Device device, ScanHistoryEntry scan) {
    final ranges = [
      for (final label in scan.ranges) ?IpUtils.tryParseCidr(label),
    ];
    if (ranges.isEmpty) return false;
    if (device.responseTimeMs != null || device.openPorts.isNotEmpty) {
      return false;
    }
    final localIp = scan.localIp;
    final own = localIp == null
        ? const <CidrRange>[]
        : ranges.where((r) => r.contains(localIp));
    return !(own.isEmpty ? ranges : own).any((r) => r.contains(device.ip));
  }

  /// [ip] ile aynı aralıkta, bilinen kimsenin kullanmadığı adres.
  static String? helperAddress(String ip, List<Device> devices) {
    final value = IpUtils.tryParseIpv4(ip);
    if (value == null) return null;
    final used = {for (final d in devices) d.ip};
    for (var last = 250; last > 1; last--) {
      final candidate = IpUtils.formatIpv4((value & ~0xFF) | last);
      if (!used.contains(candidate)) return candidate;
    }
    return null;
  }

  /// İki kayıt aynı yerin ağı mı.
  ///
  /// Aynı telefonla bir sürü müşterinin ağı taranır ve çoğu 192.168.1.x'tir;
  /// adres aralığı kimlik sayılsa bir müşterinin kamerası ötekinde "kayıp"
  /// çıkardı. Yerinden oynamayan bir cihazın ya da modemin MAC'i iki kayıtta
  /// da varsa ağ aynıdır. Taramayı yapan bilgisayar her yere gider, sayılmaz.
  static bool isSameNetwork(ScanHistoryEntry a, ScanHistoryEntry b) =>
      _anchors(a).intersection(_anchors(b)).isNotEmpty;

  static Set<String> _anchors(ScanHistoryEntry scan) => {
    for (final d in scan.devices)
      if (d.mac.isNotEmpty &&
          d.ip != scan.localIp &&
          (d.ip == scan.gatewayIp || _isFixed(d.classification.shownClass)))
        d.normalizedMac,
  };

  static bool _isFixed(DeviceClass type) => switch (type) {
    DeviceClass.ipCamera ||
    DeviceClass.nvr ||
    DeviceClass.managedSwitch ||
    DeviceClass.router ||
    DeviceClass.accessPoint ||
    DeviceClass.printer ||
    DeviceClass.nas ||
    DeviceClass.voipPhone ||
    DeviceClass.ups ||
    DeviceClass.industrial => true,
    _ => false,
  };
}
