import 'dart:async';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast.dart';
import 'package:sembast/sembast_io.dart';

import '../models/device_model.dart';
import '../models/ip_history_model.dart';
import '../models/scan_history_model.dart';

class HistoryService {
  static const String _dbName = 'scan_history.db';
  static const String _storeName = 'scans';
  static const String _ipHistoryStoreName = 'ip_history';

  Database? _db;
  final _store = intMapStoreFactory.store(_storeName);
  final _ipHistoryStore = stringMapStoreFactory.store(_ipHistoryStoreName);

  Future<Database> get _database async {
    if (_db == null) {
      final appDir = await getApplicationDocumentsDirectory();
      final dbPath = join(appDir.path, _dbName);
      _db = await databaseFactoryIo.openDatabase(dbPath);
    }
    return _db!;
  }

  Future<void> saveScan(List<Device> devices) async {
    final db = await _database;
    final deviceListForDb =
        devices.map((d) => SerializableDevice.toMap(d)).toList();
    await _store.add(db, {
      'scanDate': DateTime.now().toIso8601String(),
      'devices': deviceListForDb,
    });

    await _updateIpHistory(db, devices);
  }

  Future<void> _updateIpHistory(Database db, List<Device> devices) async {
    final now = DateTime.now();
    for (final device in devices) {
      // MAC adresi 'ff-ff-ff-ff-ff-ff' veya boş ise atla
      if (device.mac.toLowerCase() == 'ff-ff-ff-ff-ff-ff' ||
          device.mac.isEmpty) {
        continue;
      }

      final record = await _ipHistoryStore.record(device.mac).get(db);
      if (record == null) {
        // Create new entry
        await _ipHistoryStore.record(device.mac).put(db, {
          'vendor': device.vendor,
          'records': [
            {'ip': device.ip, 'lastSeen': now.toIso8601String()},
          ],
        });
      } else {
        // Update existing entry
        final ipRecords =
            (record['records'] as List)
                .map((r) => IpInfo.fromMap(r as Map<String, dynamic>))
                .toList();

        // Check if IP already exists
        final existingIp =
            ipRecords.where((r) => r.ip == device.ip).firstOrNull;

        if (existingIp != null) {
          // IP exists, just update timestamp
          final index = ipRecords.indexOf(existingIp);
          ipRecords[index] = IpInfo(ip: existingIp.ip, lastSeen: now);
        } else {
          // New IP for this MAC, add it
          ipRecords.add(IpInfo(ip: device.ip, lastSeen: now));
        }

        await _ipHistoryStore.record(device.mac).update(db, {
          'vendor': device.vendor,
          'records': ipRecords.map((r) => r.toMap()).toList(),
        });
      }
    }
  }

  Future<List<ScanHistoryEntry>> getScanHistory() async {
    final db = await _database;
    final finder = Finder(sortOrders: [SortOrder('scanDate', false)]);
    final records = await _store.find(db, finder: finder);

    return records.map((snapshot) {
      final deviceListFromDb =
          (snapshot.value['devices'] as List)
              .map(
                (map) =>
                    SerializableDevice.fromMap(map as Map<String, dynamic>),
              )
              .toList();

      return ScanHistoryEntry(
        id: snapshot.key,
        scanDate: DateTime.parse(snapshot.value['scanDate'] as String),
        devices: deviceListFromDb,
      );
    }).toList();
  }

  Future<List<IpHistory>> getIpHistory() async {
    final db = await _database;
    final records = await _ipHistoryStore.find(db);
    return records.map((snapshot) {
      return IpHistory.fromMap(
        snapshot.key,
        snapshot.value as Map<String, dynamic>,
      );
    }).toList();
  }

  Future<void> clearAllHistory() async {
    final db = await _database;
    await _store.delete(db);
    await _ipHistoryStore.delete(db);
  }
}
