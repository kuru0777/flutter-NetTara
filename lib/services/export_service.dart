import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/device_model.dart';
import '../models/scan_history_model.dart';
import 'platform_capabilities.dart';
import '../utils/port_service_mapper.dart';

enum ExportFormat { csv, json, textReport }

extension ExportFormatMeta on ExportFormat {
  String get label {
    switch (this) {
      case ExportFormat.csv:
        return 'CSV (Excel)';
      case ExportFormat.json:
        return 'JSON';
      case ExportFormat.textReport:
        return 'Metin Raporu';
    }
  }

  String get extension {
    switch (this) {
      case ExportFormat.csv:
        return 'csv';
      case ExportFormat.json:
        return 'json';
      case ExportFormat.textReport:
        return 'txt';
    }
  }

  String get mimeType {
    switch (this) {
      case ExportFormat.csv:
        return 'text/csv';
      case ExportFormat.json:
        return 'application/json';
      case ExportFormat.textReport:
        return 'text/plain';
    }
  }
}

@immutable
class ExportResult {
  const ExportResult({required this.path, required this.format});

  final String path;
  final ExportFormat format;
}

/// Tarama sonuçlarını dosyaya aktarır.
///
/// README, kamera montajcıları için "müşteri teslimi ve bakım kayıtları için
/// kapsamlı ağ raporları" vaat ediyordu; bu servis o vaadi karşılar.
class ExportService {
  ExportService({PlatformCapabilities? capabilities})
    : _capabilities = capabilities ?? PlatformCapabilities.detect();

  /// Masaüstünde kaydetme diyaloğu, mobilde paylaşım sayfası açılır.
  final PlatformCapabilities _capabilities;

  static final _fileTimestamp = DateFormat('yyyy-MM-dd_HHmm');
  static final _readableTimestamp = DateFormat('dd.MM.yyyy HH:mm');

  /// Cihaz listesini istenen formatta serileştirir.
  String serialize(
    List<Device> devices, {
    required ExportFormat format,
    DateTime? scanDate,
    ScanType? scanType,
    String? networkLabel,
  }) {
    switch (format) {
      case ExportFormat.csv:
        return _toCsv(devices);
      case ExportFormat.json:
        return _toJson(
          devices,
          scanDate: scanDate,
          scanType: scanType,
          networkLabel: networkLabel,
        );
      case ExportFormat.textReport:
        return _toTextReport(
          devices,
          scanDate: scanDate,
          scanType: scanType,
          networkLabel: networkLabel,
        );
    }
  }

  /// Kullanıcıya kaydetme diyaloğu açar (masaüstü) veya paylaşım
  /// sayfasını gösterir (mobil).
  ///
  /// Kullanıcı iptal ederse null döner.
  Future<ExportResult?> export(
    List<Device> devices, {
    required ExportFormat format,
    DateTime? scanDate,
    ScanType? scanType,
    String? networkLabel,
  }) async {
    final content = serialize(
      devices,
      format: format,
      scanDate: scanDate,
      scanType: scanType,
      networkLabel: networkLabel,
    );

    final date = scanDate ?? DateTime.now();
    final fileName =
        'NetTara_${_fileTimestamp.format(date)}.${format.extension}';

    if (_capabilities.usesSaveDialog) {
      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: [
          XTypeGroup(
            label: format.label,
            extensions: [format.extension],
            mimeTypes: [format.mimeType],
          ),
        ],
      );
      if (location == null) return null;

      final file = File(location.path);
      await file.writeAsString(content, encoding: utf8);
      return ExportResult(path: location.path, format: format);
    }

    // Mobilde geçici dosyaya yazıp paylaşım sayfasını aç.
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, fileName);
    await File(path).writeAsString(content, encoding: utf8);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: format.mimeType)],
        subject: 'NetTara Ağ Raporu',
      ),
    );
    return ExportResult(path: path, format: format);
  }

  String _toCsv(List<Device> devices) {
    final rows = <List<dynamic>>[
      [
        'IP Adresi',
        'MAC Adresi',
        'Üretici',
        'Cihaz Adı',
        'Etiket',
        'ARP Tipi',
        'Durum',
        'Yanıt Süresi (ms)',
        'Açık Portlar',
        'Risk Seviyesi',
        'İlk Görülme',
        'Son Görülme',
        'Not',
      ],
    ];

    for (final device in devices) {
      rows.add([
        device.ip,
        device.mac,
        device.vendor,
        device.hostname ?? '',
        device.label ?? '',
        device.arpType.name,
        device.isOnline ? 'Çevrimiçi' : 'Yanıt vermiyor',
        device.responseTimeMs ?? '',
        PortServiceMapper.formatPorts(device.openPorts),
        PortServiceMapper.assessDevice(device.openPorts).label,
        device.firstSeen == null
            ? ''
            : _readableTimestamp.format(device.firstSeen!),
        device.lastSeen == null
            ? ''
            : _readableTimestamp.format(device.lastSeen!),
        device.note ?? '',
      ]);
    }

    // Excel'in Türkçe yerel ayarında CSV'yi doğru açması için noktalı virgül.
    const converter = ListToCsvConverter(fieldDelimiter: ';');
    // UTF-8 BOM: Excel'in Türkçe karakterleri doğru göstermesi için gerekli.
    return '﻿${converter.convert(rows)}';
  }

  String _toJson(
    List<Device> devices, {
    DateTime? scanDate,
    ScanType? scanType,
    String? networkLabel,
  }) {
    final payload = {
      'generator': 'NetTara',
      'exportedAt': DateTime.now().toIso8601String(),
      'scanDate': (scanDate ?? DateTime.now()).toIso8601String(),
      'scanType': scanType?.name,
      'network': networkLabel,
      'deviceCount': devices.length,
      'onlineCount': devices.where((d) => d.isOnline).length,
      'devices':
          devices.map((device) {
            return {
              ...SerializableDevice.toMap(device),
              'riskLevel':
                  PortServiceMapper.assessDevice(device.openPorts).name,
              'services':
                  device.openPorts
                      .map(
                        (port) => {
                          'port': port,
                          'service': PortServiceMapper.serviceName(port),
                        },
                      )
                      .toList(),
            };
          }).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String _toTextReport(
    List<Device> devices, {
    DateTime? scanDate,
    ScanType? scanType,
    String? networkLabel,
  }) {
    final buffer = StringBuffer();
    final date = scanDate ?? DateTime.now();

    buffer.writeln('NETTARA AĞ TARAMA RAPORU');
    buffer.writeln('=' * 60);
    buffer.writeln('Tarama Tarihi : ${_readableTimestamp.format(date)}');
    if (networkLabel != null) {
      buffer.writeln('Ağ            : $networkLabel');
    }
    if (scanType != null) {
      buffer.writeln('Tarama Modu   : ${scanType.name}');
    }
    buffer.writeln('Bulunan Cihaz : ${devices.length}');
    buffer.writeln(
      'Çevrimiçi     : ${devices.where((d) => d.isOnline).length}',
    );
    buffer.writeln();

    // Güvenlik özeti
    final risky =
        devices
            .where(
              (d) =>
                  PortServiceMapper.assessDevice(d.openPorts).index >=
                  RiskLevel.medium.index,
            )
            .toList();

    if (risky.isNotEmpty) {
      buffer.writeln('GÜVENLİK BULGULARI');
      buffer.writeln('-' * 60);
      for (final device in risky) {
        final findings = PortServiceMapper.findingsFor(device.openPorts);
        buffer.writeln('${device.ip}  ${device.displayName}');
        for (final finding in findings) {
          buffer.writeln('   [!] ${finding.label}');
          if (finding.description != null) {
            buffer.writeln('       ${finding.description}');
          }
        }
        buffer.writeln();
      }
    }

    buffer.writeln('CİHAZ LİSTESİ');
    buffer.writeln('-' * 60);

    for (final device in devices) {
      buffer.writeln('IP        : ${device.ip}');
      buffer.writeln('MAC       : ${device.mac.isEmpty ? "-" : device.mac}');
      buffer.writeln('Üretici   : ${device.vendor}');
      if (device.hostname != null) {
        buffer.writeln('Cihaz Adı : ${device.hostname}');
      }
      if (device.label != null) {
        buffer.writeln('Etiket    : ${device.label}');
      }
      buffer.writeln(
        'Durum     : ${device.isOnline ? "Çevrimiçi" : "Yanıt vermiyor"}',
      );
      if (device.openPorts.isNotEmpty) {
        buffer.writeln(
          'Portlar   : ${PortServiceMapper.formatPorts(device.openPorts)}',
        );
      }
      if (device.note != null) {
        buffer.writeln('Not       : ${device.note}');
      }
      buffer.writeln('-' * 60);
    }

    buffer.writeln();
    buffer.writeln('Bu rapor NetTara ile oluşturulmuştur.');
    return buffer.toString();
  }
}

/// Geçmişteki bir tarama kaydını dışa aktarmak için kısayol.
extension ScanHistoryExport on ScanHistoryEntry {
  String toCsv(ExportService service) =>
      service.serialize(devices, format: ExportFormat.csv, scanDate: scanDate);
}
