import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the MAC address to vendor mapping.
///
/// This service handles downloading, caching, and loading the vendor list,
/// either from a remote URL or from the bundled assets as a fallback.
class MacVendorService {
  Map<String, String> _vendorMap = {};
  bool _isVendorListLoaded = false;

  final _vendorListUrl = Uri.parse(
    'https://raw.githubusercontent.com/kuru0777/flutter-NetTara/main/assets/mac-vendors-export.json',
  );
  static const _localVendorFileName = 'updated-mac-vendors.json';
  static const _lastUpdatedKey = 'mac_vendors_last_updated';
  static const _updateInterval = Duration(days: 60);

  Future<void> initialize() async {
    await _updateMacVendorsDatabaseIfNeeded();
    await _loadVendors();
  }

  Future<String> getVendor(String mac) async {
    if (!_isVendorListLoaded) {
      await _loadVendors();
    }

    // Haritadaki anahtar formatı: "00000C"
    // Gelen MAC adresi "00-A0-C9-XX-XX-XX" veya "00:A0:C9:XX:XX:XX" formatında olabilir.
    // Ayraçları kaldırıp ilk 6 karakteri alıyoruz.
    if (mac.length >= 8) {
      final cleanMac = mac.replaceAll(RegExp(r'[:-]'), '').toUpperCase();
      if (cleanMac.length >= 6) {
        final prefix = cleanMac.substring(0, 6);
        return _vendorMap[prefix] ?? 'Bilinmiyor';
      }
    }
    return 'Bilinmiyor';
  }

  Future<String> _getlocalVendorDbPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$_localVendorFileName';
  }

  Future<void> _updateMacVendorsDatabaseIfNeeded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdatedMillis = prefs.getInt(_lastUpdatedKey) ?? 0;
      final lastUpdated = DateTime.fromMillisecondsSinceEpoch(
        lastUpdatedMillis,
      );

      if (DateTime.now().difference(lastUpdated) < _updateInterval) {
        debugPrint("MAC vendor list is up to date. No need to download.");
        return;
      }

      debugPrint("Downloading latest MAC vendor list...");
      final response = await http.get(_vendorListUrl);

      if (response.statusCode == 200) {
        final localPath = await _getlocalVendorDbPath();
        final file = File(localPath);
        await file.writeAsString(response.body);
        await prefs.setInt(
          _lastUpdatedKey,
          DateTime.now().millisecondsSinceEpoch,
        );
        debugPrint("MAC vendor list updated successfully.");
        // Force reload of vendors map with new data
        _isVendorListLoaded = false;
      } else {
        debugPrint(
          "Failed to download MAC vendor list: ${response.statusCode}",
        );
      }
    } catch (e) {
      debugPrint("Error updating MAC vendor list: $e");
    }
  }

  Future<void> _loadVendors() async {
    if (_isVendorListLoaded) return;

    String? jsonString;
    final newVendorMap = <String, String>{};

    try {
      final localPath = await _getlocalVendorDbPath();
      final localFile = File(localPath);

      if (await localFile.exists()) {
        debugPrint("Loading vendors from updated local file.");
        jsonString = await localFile.readAsString();
      } else {
        debugPrint("Loading vendors from bundled assets.");
        jsonString = await rootBundle.loadString(
          'assets/mac-vendors-export.json',
        );
      }

      final List<dynamic> decodedJson = jsonDecode(jsonString);

      for (final item in decodedJson) {
        if (item is Map<String, dynamic> &&
            item.containsKey('macPrefix') &&
            item.containsKey('vendorName')) {
          final prefixWithColons = item['macPrefix'] as String;
          final prefix = prefixWithColons.replaceAll(
            ':',
            '',
          ); // İki noktaları kaldır
          final vendor = item['vendorName'] as String;
          newVendorMap[prefix] = vendor;
        }
      }
      _vendorMap = newVendorMap;
      _isVendorListLoaded = true;
      debugPrint("Vendor list loaded with ${_vendorMap.length} entries.");
    } catch (e) {
      debugPrint("Vendor JSON listesi yüklenemedi: $e");
    }
  }
}
