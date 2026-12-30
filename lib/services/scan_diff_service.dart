import 'package:flutter/foundation.dart';

import '../models/device_model.dart';
import '../models/scan_history_model.dart';
import '../utils/ip_utils.dart';

/// İki tarama arasındaki bir değişiklik.
enum ChangeKind {
  /// Ağda daha önce görülmemiş cihaz.
  appeared,

  /// Önceki taramada olan, şimdi olmayan cihaz.
  disappeared,

  /// Aynı MAC, farklı IP.
  ipChanged,

  /// Yeni port açılmış.
  portsOpened,

  /// Daha önce açık olan port kapanmış.
  portsClosed,
}

extension ChangeKindMeta on ChangeKind {
  /// Kullanıcının dikkatini gerektirip gerektirmediği.
  ///
  /// Yeni bir cihazın ağa katılması ve yeni port açılması güvenlik
  /// açısından anlamlıdır; cihazın ayrılması genellikle sadece bilgidir.
  bool get isNoteworthy =>
      this == ChangeKind.appeared || this == ChangeKind.portsOpened;
}

@immutable
class DeviceChange {
  const DeviceChange({
    required this.kind,
    required this.device,
    this.previousIp,
    this.affectedPorts = const [],
  });

  final ChangeKind kind;

  /// Değişikliğe konu cihazın güncel (veya kaybolmuşsa son bilinen) hali.
  final Device device;

  /// [ChangeKind.ipChanged] için önceki IP.
  final String? previousIp;

  /// [ChangeKind.portsOpened] / [ChangeKind.portsClosed] için port listesi.
  final List<int> affectedPorts;
}

/// İki tarama karşılaştırmasının sonucu.
@immutable
class ScanDiff {
  const ScanDiff({
    required this.changes,
    required this.previousScanDate,
    required this.currentScanDate,
  });

  const ScanDiff.empty()
    : changes = const [],
      previousScanDate = null,
      currentScanDate = null;

  final List<DeviceChange> changes;
  final DateTime? previousScanDate;
  final DateTime? currentScanDate;

  bool get isEmpty => changes.isEmpty;

  List<DeviceChange> get appeared =>
      changes.where((c) => c.kind == ChangeKind.appeared).toList();

  List<DeviceChange> get disappeared =>
      changes.where((c) => c.kind == ChangeKind.disappeared).toList();

  List<DeviceChange> get ipChanges =>
      changes.where((c) => c.kind == ChangeKind.ipChanged).toList();

  List<DeviceChange> get portsOpened =>
      changes.where((c) => c.kind == ChangeKind.portsOpened).toList();

  List<DeviceChange> get portsClosed =>
      changes.where((c) => c.kind == ChangeKind.portsClosed).toList();

  /// Kullanıcıya bildirim olarak gösterilmesi gereken değişiklikler.
  List<DeviceChange> get noteworthy =>
      changes.where((c) => c.kind.isNoteworthy).toList();
}

/// İki taramayı karşılaştırıp ağdaki değişiklikleri çıkarır.
///
/// README bu özelliği ("Ağ Değişiklik Uyarıları: Ağa katılan yeni cihazları
/// tespit etme") mevcut gibi anlatıyordu, ancak kodda hiçbir karşılığı yoktu.
class ScanDiffService {
  const ScanDiffService();

  /// İki cihaz listesini karşılaştırır.
  ///
  /// Eşleştirme MAC adresine göre yapılır; MAC'i olmayan cihazlar
  /// (ARP kaydı alınamamış) IP'ye göre eşleştirilir.
  ///
  /// [comparePorts] yalnızca iki taramada da aynı portlara bakıldıysa true
  /// verilmelidir. Basit bir taramanın ardından Ekstrem tarama yapılınca
  /// bütün portlar "yeni açıldı" diye bildiriliyordu.
  ScanDiff compare({
    required List<Device> previous,
    required List<Device> current,
    DateTime? previousDate,
    DateTime? currentDate,
    bool comparePorts = true,
  }) {
    final previousByKey = {for (final d in previous) _keyOf(d): d};
    final currentByKey = {for (final d in current) _keyOf(d): d};

    final changes = <DeviceChange>[];

    for (final entry in currentByKey.entries) {
      final before = previousByKey[entry.key];
      final now = entry.value;

      if (before == null) {
        changes.add(DeviceChange(kind: ChangeKind.appeared, device: now));
        continue;
      }

      if (before.ip != now.ip) {
        changes.add(
          DeviceChange(
            kind: ChangeKind.ipChanged,
            device: now,
            previousIp: before.ip,
          ),
        );
      }

      if (!comparePorts) continue;

      final beforePorts = before.openPorts.toSet();
      final nowPorts = now.openPorts.toSet();

      final opened = nowPorts.difference(beforePorts).toList()..sort();
      if (opened.isNotEmpty) {
        changes.add(
          DeviceChange(
            kind: ChangeKind.portsOpened,
            device: now,
            affectedPorts: opened,
          ),
        );
      }

      final closed = beforePorts.difference(nowPorts).toList()..sort();
      if (closed.isNotEmpty) {
        changes.add(
          DeviceChange(
            kind: ChangeKind.portsClosed,
            device: now,
            affectedPorts: closed,
          ),
        );
      }
    }

    for (final entry in previousByKey.entries) {
      if (currentByKey.containsKey(entry.key)) continue;
      changes.add(
        DeviceChange(
          kind: ChangeKind.disappeared,
          device: entry.value.copyWith(isOnline: false),
        ),
      );
    }

    changes.sort((a, b) {
      // Önce dikkat gerektirenler, sonra IP sırasına göre.
      if (a.kind.isNoteworthy != b.kind.isNoteworthy) {
        return a.kind.isNoteworthy ? -1 : 1;
      }
      return IpUtils.compareIps(a.device.ip, b.device.ip);
    });

    return ScanDiff(
      changes: changes,
      previousScanDate: previousDate,
      currentScanDate: currentDate,
    );
  }

  /// Geçmişteki son iki taramayı karşılaştırır.
  ScanDiff compareEntries(List<ScanHistoryEntry> lastTwo) {
    if (lastTwo.length < 2) return const ScanDiff.empty();
    // getScanHistory en yeniden eskiye sıralar.
    return compareScans(older: lastTwo[1], newer: lastTwo[0]);
  }

  /// İki kayıtlı taramayı karşılaştırır.
  ScanDiff compareScans({
    required ScanHistoryEntry older,
    required ScanHistoryEntry newer,
  }) {
    return compare(
      previous: older.devices,
      current: newer.devices,
      previousDate: older.scanDate,
      currentDate: newer.scanDate,
      comparePorts: _checkedAllPorts(older) == _checkedAllPorts(newer),
    );
  }

  static bool _checkedAllPorts(ScanHistoryEntry entry) =>
      entry.scanType == ScanType.extreme;

  /// MAC varsa MAC, yoksa IP anahtarı.
  static String _keyOf(Device device) {
    final mac = device.normalizedMac;
    return mac.length == 12 ? 'mac:$mac' : 'ip:${device.ip}';
  }
}
