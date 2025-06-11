import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:process_run/process_run.dart';
import '../models/device_model.dart';
import 'mac_vendor_service.dart';
import 'history_service.dart';
import 'settings_service.dart';

/// Handles the actual network scanning, device discovery, and port scanning.
/// Depends on [MacVendorService] to enrich the discovered devices with
/// vendor information.
class NetworkScanService {
  final _shell = Shell();
  final MacVendorService _macVendorService;
  final HistoryService _historyService;
  final SettingsService _settingsService;

  NetworkScanService(
    this._macVendorService,
    this._historyService,
    this._settingsService,
  );

  Future<List<int>> _scanPorts(String ip) async {
    final openPorts = <int>[];
    // Yaygın portlar ve IP kameralar için özel portlar (RTSP, ONVIF vb.)
    final portsToScan = [
      21,
      22,
      23,
      80,
      443,
      554,
      3389,
      5000,
      8000,
      8080,
      8899,
    ];

    final futures = <Future>[];
    for (final port in portsToScan) {
      final future = Socket.connect(
            ip,
            port,
            timeout: Duration(milliseconds: _settingsService.getPingTimeout()),
          )
          .then((socket) {
            openPorts.add(port);
            socket.destroy();
          })
          .catchError((_) {});
      futures.add(future);
    }

    await Future.wait(futures);
    openPorts.sort();
    return openPorts;
  }

  Future<List<Device>> scanNetwork(ScanType scanType) async {
    String? localIp;
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      if (interfaces.isNotEmpty) {
        localIp = interfaces.first.addresses.first.address;
      }
    } catch (e) {
      debugPrint("Yerel IP adresi alınamadı: $e");
    }

    if (localIp == null) {
      throw Exception(
        "Aktif bir ağ bağlantısı bulunamadı. Lütfen bir ağa bağlı olduğunuzdan emin olun.",
      );
    }

    final localSubnet = localIp.substring(0, localIp.lastIndexOf('.'));

    List<String> subnetsToScan = [localSubnet];

    if (scanType == ScanType.advanced || scanType == ScanType.extreme) {
      final additionalSubnets = {
        // En yaygın ev ağları
        '192.168.0',
        '192.168.1',
        '192.168.2',
        '192.168.10',
        '192.168.88',
        '192.168.100',
        // Daha geniş veya kurumsal ağlar
        '10.0.0',
        '10.0.1',
        '10.1.1',
        '10.10.1',
        // ISP'ler veya mobil hotspot'lar
        '172.16.0',
        '172.20.10',
      };
      for (final subnet in additionalSubnets) {
        if (subnet != localSubnet) {
          subnetsToScan.add(subnet);
        }
      }
    }

    final List<Future> discoveryFutures = [];
    for (final subnet in subnetsToScan) {
      for (int i = 1; i < 255; i++) {
        final ip = '$subnet.$i';
        final future = Socket.connect(
          ip,
          7,
          timeout: Duration(milliseconds: _settingsService.getPingTimeout()),
        ).then((socket) => socket.destroy()).catchError((_) {});
        discoveryFutures.add(future);
      }
    }
    await Future.wait(discoveryFutures);

    final result = await _shell.run('arp -a');
    final arpOutput = result.outText;
    final initialDevices = await _parseArpOutput(arpOutput);

    if (scanType == ScanType.extreme) {
      final deviceWithPortsFutures =
          initialDevices.map((device) async {
            final openPorts = await _scanPorts(device.ip);
            return device.copyWith(openPorts: openPorts);
          }).toList();

      final devicesWithPorts = await Future.wait(deviceWithPortsFutures);
      await _historyService.saveScan(devicesWithPorts);
      return devicesWithPorts;
    }

    await _historyService.saveScan(initialDevices);
    return initialDevices;
  }

  // 'arp -a' komutunun çıktısını işleyen fonksiyon.
  Future<List<Device>> _parseArpOutput(String arpOutput) async {
    final devices = <Device>[];
    final lines = arpOutput.split('\n');
    // IP, MAC ve Türü yakalamak için daha sağlam bir Regex.
    // Örnek:   192.168.1.1           a0-b1-c2-d3-e4-f5     dynamic
    final lineRegex = RegExp(
      r"^\s*([0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3})\s+([0-9a-fA-F]{2}(?:[:-][0-9a-fA-F]{2}){5})\s+(dynamic|static)",
    );

    for (var line in lines) {
      final match = lineRegex.firstMatch(line);
      if (match != null) {
        final ip = match.group(1)!;
        final mac = match.group(2)!;
        final type = match.group(3)!;
        final vendor = await _macVendorService.getVendor(mac);
        devices.add(Device(ip: ip, mac: mac, vendor: vendor, type: type));
      }
    }
    final uniqueDevices = {for (var d in devices) d.mac: d}.values.toList();
    return uniqueDevices;
  }
}
