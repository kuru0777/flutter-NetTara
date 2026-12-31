import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

import '../models/device_model.dart';
import '../models/ip_history_model.dart';
import '../models/l2_neighbor.dart';
import '../models/scan_history_model.dart';

/// Tarama sonuçlarını ve cihaz IP geçmişini saklar.
class HistoryService {
  HistoryService({DatabaseFactory? databaseFactory, String? databasePath})
    : _databaseFactory = databaseFactory ?? databaseFactoryIo,
      _databasePathOverride = databasePath;

  static const String _dbName = 'scan_history.db';
  static const String _storeName = 'scans';
  static const String _ipHistoryStoreName = 'ip_history';

  /// Varsayılan olarak saklanan maksimum tarama sayısı.
  ///
  /// Eski sürümde geçmiş sınırsız büyüyordu; her tarama tam cihaz listesiyle
  /// ekleniyor ve hiç budanmıyordu.
  static const int defaultMaxScans = 200;

  /// Bu süreden eski IP kayıtları budanır.
  static const Duration defaultIpRetention = Duration(days: 365);

  final DatabaseFactory _databaseFactory;
  final String? _databasePathOverride;

  Database? _db;
  final _store = intMapStoreFactory.store(_storeName);
  final _ipHistoryStore = stringMapStoreFactory.store(_ipHistoryStoreName);

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final path = _databasePathOverride ?? await _defaultDatabasePath();
    _db = await _databaseFactory.openDatabase(path);
    return _db!;
  }

  Future<String> _defaultDatabasePath() async {
    final appDir = await getApplicationDocumentsDirectory();
    return join(appDir.path, _dbName);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  /// Tarama sonucunu kaydeder ve cihazları geçmiş bilgisiyle zenginleştirip
  /// geri döndürür (firstSeen, kullanıcı etiketi vb.).
  Future<List<Device>> saveScan(
    List<Device> devices, {
    ScanType? scanType,
    Duration? duration,
    int maxScans = defaultMaxScans,
    List<String> ranges = const [],
    String? gatewayIp,
    String? localIp,
    List<L2Neighbor> neighbors = const [],
  }) async {
    final db = await _database;
    final now = DateTime.now();

    // Geçmişten gelen kullanıcı etiketi ve ilk görülme bilgisini uygula.
    final enriched = await _enrichFromHistory(db, devices);

    await db.transaction((txn) async {
      await _store.add(txn, {
        'scanDate': now.toIso8601String(),
        'scanType': scanType?.name,
        'durationMs': duration?.inMilliseconds,
        'ranges': ranges,
        'gatewayIp': gatewayIp,
        'localIp': localIp,
        'neighbors': [for (final n in neighbors) n.toMap()],
        'devices': enriched.map(SerializableDevice.toMap).toList(),
      });
      await _updateIpHistory(txn, enriched, now);
    });

    await _pruneScans(maxScans: maxScans);
    return enriched;
  }

  /// Adı okunamayan cihazlara önceki taramalardan bilinen adını verir.
  Future<List<Device>> withKnownNames(List<Device> devices) async {
    final db = await _database;
    final result = <Device>[];
    for (final device in devices) {
      final known = device.mac.isEmpty || device.hostname != null
          ? null
          : await _ipHistoryStore.record(device.mac).get(db);
      final name = known?['hostname'] as String?;
      result.add(name == null ? device : device.copyWith(hostname: name));
    }
    return result;
  }

  /// Kaydedilmiş etiket/not ve ilk görülme zamanını cihazlara yansıtır.
  Future<List<Device>> _enrichFromHistory(
    DatabaseClient db,
    List<Device> devices,
  ) async {
    final result = <Device>[];
    for (final device in devices) {
      if (device.mac.isEmpty) {
        result.add(device);
        continue;
      }

      final record = await _ipHistoryStore.record(device.mac).get(db);
      if (record == null) {
        result.add(device.copyWith(firstSeen: device.lastSeen));
        continue;
      }

      final history = IpHistory.fromMap(
        device.mac,
        Map<String, dynamic>.from(record),
      );

      result.add(
        device.copyWith(
          firstSeen: history.firstSeen ?? device.lastSeen,
          label: device.label ?? history.label,
          note: device.note ?? history.note,
          hostname: device.hostname ?? history.hostname,
        ),
      );
    }
    return result;
  }

  Future<void> _updateIpHistory(
    DatabaseClient db,
    List<Device> devices,
    DateTime now,
  ) async {
    for (final device in devices) {
      if (!_isTrackableMac(device.mac)) continue;

      final existing = await _ipHistoryStore.record(device.mac).get(db);

      if (existing == null) {
        await _ipHistoryStore.record(device.mac).put(db, {
          'vendor': device.vendor,
          'hostname': device.hostname,
          'label': device.label,
          'records': [
            IpInfo(ip: device.ip, lastSeen: now, firstSeen: now).toMap(),
          ],
        });
        continue;
      }

      final records = (existing['records'] as List? ?? const [])
          .map((r) => IpInfo.fromMap(Map<String, dynamic>.from(r as Map)))
          .toList();

      final index = records.indexWhere((r) => r.ip == device.ip);
      if (index >= 0) {
        final current = records[index];
        records[index] = current.copyWith(
          lastSeen: now,
          observationCount: current.observationCount + 1,
        );
      } else {
        records.add(IpInfo(ip: device.ip, lastSeen: now, firstSeen: now));
      }

      await _ipHistoryStore.record(device.mac).put(db, {
        'vendor': device.vendor,
        // Kullanıcı etiketi taramayla ezilmemeli.
        'label': existing['label'] ?? device.label,
        'note': existing['note'] ?? device.note,
        'hostname': device.hostname ?? existing['hostname'],
        'records': records.map((r) => r.toMap()).toList(),
      });
    }
  }

  /// Yayın/çok-noktaya-yayın MAC'leri gerçek cihaz değildir.
  static bool _isTrackableMac(String mac) {
    if (mac.isEmpty) return false;
    final normalized = mac.replaceAll(RegExp(r'[:-]'), '').toUpperCase();
    if (normalized.length != 12) return false;
    if (normalized == 'FFFFFFFFFFFF') return false;
    if (normalized == '000000000000') return false;
    return true;
  }

  Future<List<ScanHistoryEntry>> getScanHistory({int? limit}) async {
    final db = await _database;
    final finder = Finder(
      sortOrders: [SortOrder('scanDate', false)],
      limit: limit,
    );
    final records = await _store.find(db, finder: finder);

    return records.map((snapshot) {
      final value = snapshot.value;
      final devices = (value['devices'] as List? ?? const [])
          .map(
            (map) => SerializableDevice.fromMap(
              Map<String, dynamic>.from(map as Map),
            ),
          )
          .toList();

      final durationMs = value['durationMs'] as int?;

      return ScanHistoryEntry(
        id: snapshot.key,
        scanDate: DateTime.parse(value['scanDate'] as String),
        devices: devices,
        scanType: _parseScanType(value['scanType'] as String?),
        duration: durationMs == null
            ? null
            : Duration(milliseconds: durationMs),
        ranges: [...?(value['ranges'] as List?)?.whereType<String>()],
        gatewayIp: value['gatewayIp'] as String?,
        localIp: value['localIp'] as String?,
        neighbors: [
          for (final map in value['neighbors'] as List? ?? const [])
            L2Neighbor.fromMap(Map<String, dynamic>.from(map as Map)),
        ],
      );
    }).toList();
  }

  static ScanType? _parseScanType(String? raw) {
    if (raw == null) return null;
    for (final type in ScanType.values) {
      if (type.name == raw) return type;
    }
    return null;
  }

  /// En son iki taramayı döndürür (karşılaştırma için).
  Future<List<ScanHistoryEntry>> getLastTwoScans() => getScanHistory(limit: 2);

  Future<List<IpHistory>> getIpHistory() async {
    final db = await _database;
    final records = await _ipHistoryStore.find(db);
    return records
        .map(
          (snapshot) => IpHistory.fromMap(
            snapshot.key,
            Map<String, dynamic>.from(snapshot.value),
          ),
        )
        .toList();
  }

  /// Bir cihaza kullanıcı etiketi ve notu atar.
  Future<void> setDeviceLabel(String mac, {String? label, String? note}) async {
    if (!_isTrackableMac(mac)) return;
    final db = await _database;
    final existing = await _ipHistoryStore.record(mac).get(db);
    if (existing == null) return;

    await _ipHistoryStore.record(mac).put(db, {
      ...existing,
      if (label != null) 'label': label.trim().isEmpty ? null : label.trim(),
      if (note != null) 'note': note.trim().isEmpty ? null : note.trim(),
    });
  }

  /// Etiketi ve notu en son tarama kaydındaki cihaza da yazar.
  ///
  /// Geçmişten alınan rapor etiketi göstersin diye her cihazda yapılır.
  /// MAC'i okunamayan cihazda (telefon) etiketin durduğu tek yer burasıdır:
  /// IP tek başına kimlik sayılmaz, başka müşterinin ağında aynı IP başka
  /// bir cihazdır.
  Future<void> labelInLatestScan(
    Device device, {
    String? label,
    String? note,
  }) async {
    final db = await _database;
    final latest = await _store.findFirst(
      db,
      finder: Finder(sortOrders: [SortOrder('scanDate', false)]),
    );
    if (latest == null) return;

    var found = false;
    final devices = [
      for (final raw in latest.value['devices'] as List? ?? const [])
        if (raw case final Map map
            when map['ip'] == device.ip && map['mac'] == device.mac)
          () {
            found = true;
            return {
              ...Map<String, dynamic>.from(map),
              'label': _blankToNull(label),
              'note': _blankToNull(note),
            };
          }()
        else
          raw,
    ];
    if (!found) return;
    await _store.record(latest.key).update(db, {'devices': devices});
  }

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Tek bir tarama kaydını siler.
  Future<void> deleteScan(int id) async {
    final db = await _database;
    await _store.record(id).delete(db);
  }

  /// Belirtilen tarihten eski tarama kayıtlarını siler.
  Future<int> deleteScansBefore(DateTime cutoff) async {
    final db = await _database;
    return _store.delete(
      db,
      finder: Finder(
        filter: Filter.lessThan('scanDate', cutoff.toIso8601String()),
      ),
    );
  }

  /// Tek bir cihazın IP geçmişini siler.
  Future<void> deleteIpHistory(String mac) async {
    final db = await _database;
    await _ipHistoryStore.record(mac).delete(db);
  }

  /// En yeni [maxScans] kaydı bırakıp gerisini siler.
  Future<void> _pruneScans({required int maxScans}) async {
    if (maxScans <= 0) return;
    final db = await _database;

    final stale = await _store.find(
      db,
      finder: Finder(
        sortOrders: [SortOrder('scanDate', false)],
        offset: maxScans,
      ),
    );
    if (stale.isEmpty) return;

    await _store.records(stale.map((s) => s.key)).delete(db);
    debugPrint('${stale.length} eski tarama kaydı budandı.');
  }

  /// Belirtilen süreden eski IP gözlemlerini temizler.
  ///
  /// Bir MAC'in tüm kayıtları eskiyse kayıt tamamen silinir.
  Future<void> pruneIpHistory({Duration retention = defaultIpRetention}) async {
    final db = await _database;
    final cutoff = DateTime.now().subtract(retention);
    final snapshots = await _ipHistoryStore.find(db);

    for (final snapshot in snapshots) {
      final map = Map<String, dynamic>.from(snapshot.value);
      final records = (map['records'] as List? ?? const [])
          .map((r) => IpInfo.fromMap(Map<String, dynamic>.from(r as Map)))
          .where((r) => r.lastSeen.isAfter(cutoff))
          .toList();

      if (records.isEmpty) {
        await _ipHistoryStore.record(snapshot.key).delete(db);
        continue;
      }
      if (records.length == (map['records'] as List? ?? const []).length) {
        continue;
      }

      await _ipHistoryStore.record(snapshot.key).put(db, {
        ...map,
        'records': records.map((r) => r.toMap()).toList(),
      });
    }
  }

  /// Veritabanı istatistikleri (Ayarlar ekranında gösterilir).
  Future<HistoryStats> getStats() async {
    final db = await _database;
    final scanCount = await _store.count(db);
    final deviceCount = await _ipHistoryStore.count(db);
    final oldest = await _store.find(
      db,
      finder: Finder(sortOrders: [SortOrder('scanDate', true)], limit: 1),
    );

    return HistoryStats(
      scanCount: scanCount,
      trackedDeviceCount: deviceCount,
      oldestScan: oldest.isEmpty
          ? null
          : DateTime.tryParse(oldest.first.value['scanDate'] as String),
    );
  }

  Future<void> clearAllHistory() async {
    final db = await _database;
    await db.transaction((txn) async {
      await _store.delete(txn);
      await _ipHistoryStore.delete(txn);
    });
  }
}

@immutable
class HistoryStats {
  const HistoryStats({
    required this.scanCount,
    required this.trackedDeviceCount,
    this.oldestScan,
  });

  final int scanCount;
  final int trackedDeviceCount;
  final DateTime? oldestScan;
}
