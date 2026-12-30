import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/labels.dart';
import '../models/device_model.dart';
import '../utils/port_service_mapper.dart';
import 'pdf_report.dart';
import 'platform_capabilities.dart';

enum ExportFormat {
  pdf('pdf', 'application/pdf'),
  csv('csv', 'text/csv'),
  json('json', 'application/json'),
  textReport('txt', 'text/plain');

  const ExportFormat(this.extension, this.mimeType);

  final String extension;
  final String mimeType;
}

/// Raporun başlığındaki bilgiler.
@immutable
class ReportInfo {
  const ReportInfo({
    this.scanDate,
    this.scanType,
    this.networkLabel,
    this.ranges = const [],
    this.customer = '',
    this.technician = '',
  });

  final DateTime? scanDate;
  final ScanType? scanType;

  /// "192.168.1.0/24" gibi, taranan ağın okunur adı.
  final String? networkLabel;

  /// Taranan aralıklar (CIDR); adres panelini çizmek için.
  final List<String> ranges;

  final String customer;
  final String technician;
}

@immutable
class ExportResult {
  const ExportResult({
    required this.path,
    required this.format,
    required this.wasShared,
  });

  final String path;
  final ExportFormat format;

  /// True ise dosya paylaşım sayfasına verildi; [path] geçici bir yoldur ve
  /// kullanıcıya gösterilmesi anlamsızdır.
  final bool wasShared;
}

/// Tarama sonuçlarını dosyaya aktarır.
class ExportService {
  ExportService({PlatformCapabilities? capabilities})
    : _capabilities = capabilities ?? PlatformCapabilities.detect();

  /// Masaüstünde kaydetme diyaloğu, mobilde paylaşım sayfası açılır.
  final PlatformCapabilities _capabilities;

  static final _fileTimestamp = DateFormat('yyyy-MM-dd_HHmm');
  static final _readableTimestamp = DateFormat('dd.MM.yyyy HH:mm');

  /// Raporun dosya içeriği.
  Future<Uint8List> render(
    List<Device> devices, {
    required ExportFormat format,
    required AppLocalizations t,
    ReportInfo info = const ReportInfo(),
  }) async {
    if (format == ExportFormat.pdf) {
      return PdfReport(t).build(devices, info);
    }
    return utf8.encode(serialize(devices, format: format, t: t, info: info));
  }

  /// Cihaz listesini metin tabanlı bir biçime çevirir.
  String serialize(
    List<Device> devices, {
    required ExportFormat format,
    required AppLocalizations t,
    ReportInfo info = const ReportInfo(),
  }) {
    return switch (format) {
      ExportFormat.csv => _toCsv(devices, t),
      ExportFormat.json => _toJson(devices, info),
      ExportFormat.textReport => _toTextReport(devices, info, t),
      ExportFormat.pdf => throw ArgumentError('PDF metin değildir; render()'),
    };
  }

  /// Kaydetme diyaloğunu (masaüstü) veya paylaşım sayfasını (mobil) açar.
  ///
  /// Kullanıcı vazgeçerse null döner.
  Future<ExportResult?> export(
    List<Device> devices, {
    required ExportFormat format,
    required AppLocalizations t,
    ReportInfo info = const ReportInfo(),
  }) async {
    final bytes = await render(devices, format: format, t: t, info: info);
    final fileName = suggestedFileName(format, info);

    if (_capabilities.usesSaveDialog) {
      final location = await getSaveLocation(
        suggestedName: fileName,
        acceptedTypeGroups: [
          XTypeGroup(
            label: format.extension.toUpperCase(),
            extensions: [format.extension],
            mimeTypes: [format.mimeType],
          ),
        ],
      );
      if (location == null) return null;

      await File(location.path).writeAsBytes(bytes, flush: true);
      return ExportResult(
        path: location.path,
        format: format,
        wasShared: false,
      );
    }

    // Mobilde geçici dosyaya yazıp paylaşım sayfasını aç.
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, fileName);
    await File(path).writeAsBytes(bytes, flush: true);

    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: format.mimeType)],
        subject: t.reportSubject,
      ),
    );
    if (result.status == ShareResultStatus.dismissed) return null;
    return ExportResult(path: path, format: format, wasShared: true);
  }

  /// `NetTara_Otopark_2026-08-01_1030.pdf`
  @visibleForTesting
  static String suggestedFileName(ExportFormat format, ReportInfo info) {
    final date = info.scanDate ?? DateTime.now();
    // Windows'ta dosya adında yasak olan karakterler ve boşluk sadeleşir.
    final customer = info.customer
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '')
        .replaceAll(RegExp(r'\s+'), '-');
    return [
      'NetTara',
      if (customer.isNotEmpty) customer,
      '${_fileTimestamp.format(date)}.${format.extension}',
    ].join('_');
  }

  String _toCsv(List<Device> devices, AppLocalizations t) {
    String time(DateTime? value) =>
        value == null ? '' : _readableTimestamp.format(value);

    final rows = <List<dynamic>>[
      [
        t.fieldIp,
        t.fieldMac,
        t.fieldVendor,
        t.fieldHostname,
        t.colLabel,
        t.fieldType,
        t.fieldModel,
        t.colArp,
        t.colStatus,
        t.colResponseMs,
        t.sectionPorts,
        t.colRisk,
        t.fieldFirstSeen,
        t.fieldLastSeen,
        t.noteField,
      ],
      for (final device in devices)
        [
          device.ip,
          device.mac,
          device.hasKnownVendor ? device.vendor : '',
          device.hostname ?? '',
          device.label ?? '',
          device.classification.isUnknown
              ? ''
              : device.classification.deviceClass.labelOf(t),
          device.classification.model ?? '',
          device.arpType.labelOf(t),
          device.isOnline ? t.answering : t.notAnswering,
          device.responseTimeMs ?? '',
          PortServiceMapper.formatPorts(device.openPorts),
          PortServiceMapper.assessDevice(device.openPorts).labelOf(t),
          time(device.firstSeen),
          time(device.lastSeen),
          device.note ?? '',
        ].map(_csvSafe).toList(),
    ];

    // Excel'in Türkçe yerel ayarında CSV'yi doğru açması için ';' ayraç;
    // Türkçe karakterlerin bozulmaması için UTF-8 BOM (addBom).
    return Csv(fieldDelimiter: ';', addBom: true).encode(rows);
  }

  /// Ağdan gelen metin (cihaz adı, model) `=` ile başlarsa Excel onu formül
  /// olarak çalıştırır. Başına kesme işareti konarak metin kalması sağlanır.
  static dynamic _csvSafe(dynamic value) {
    if (value is String && value.startsWith(RegExp(r'[=+\-@\t\r]'))) {
      return "'$value";
    }
    return value;
  }

  String _toJson(List<Device> devices, ReportInfo info) {
    final payload = {
      'generator': 'NetTara',
      'exportedAt': DateTime.now().toIso8601String(),
      'scanDate': (info.scanDate ?? DateTime.now()).toIso8601String(),
      'scanType': info.scanType?.name,
      'network': info.networkLabel,
      'ranges': info.ranges,
      if (info.customer.isNotEmpty) 'customer': info.customer,
      if (info.technician.isNotEmpty) 'technician': info.technician,
      'deviceCount': devices.length,
      'onlineCount': devices.where((d) => d.isOnline).length,
      'devices': [
        for (final device in devices)
          {
            ...SerializableDevice.toMap(device),
            'riskLevel': PortServiceMapper.assessDevice(device.openPorts).name,
            'services': [
              for (final port in device.openPorts)
                {'port': port, 'service': PortServiceMapper.serviceName(port)},
            ],
          },
      ],
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String _toTextReport(
    List<Device> devices,
    ReportInfo info,
    AppLocalizations t,
  ) {
    final out = StringBuffer();
    final date = info.scanDate ?? DateTime.now();
    void field(String name, String? value) {
      if (value == null || value.isEmpty) return;
      out.writeln('$name: $value');
    }

    out.writeln(
      info.customer.isEmpty
          ? t.reportHeading
          : '${info.customer}, ${t.reportHeading.toLowerCase()}',
    );
    out.writeln('=' * 48);
    field(t.reportDate, _readableTimestamp.format(date));
    field(t.reportNetwork, info.networkLabel);
    field(t.reportMode, info.scanType?.labelOf(t));
    field(t.reportTechnician, info.technician);
    field(t.reportDevices, '${devices.length}');
    out.writeln();

    final risky = [
      for (final device in devices)
        if (PortServiceMapper.findingsFor(device.openPorts) case final f
            when f.isNotEmpty)
          (device, f),
    ];
    if (risky.isNotEmpty) {
      out.writeln(t.reportFindings);
      out.writeln('-' * 48);
      for (final (device, findings) in risky) {
        out.writeln('${device.ip}  ${device.titleOf(t)}');
        for (final finding in findings) {
          final why = portDescription(t, finding.port);
          out.writeln('  ${finding.label}${why == null ? '' : ': $why'}');
        }
      }
      out.writeln();
    }

    out.writeln(t.reportDevices);
    out.writeln('-' * 48);
    for (final device in devices) {
      out.writeln('${device.ip}  ${device.titleOf(t)}');
      field('  ${t.fieldType}', device.subtitleOf(t));
      field('  ${t.fieldMac}', device.mac);
      field(
        '  ${t.sectionPorts}',
        PortServiceMapper.formatPorts(device.openPorts),
      );
      if (!device.isOnline) out.writeln('  ${t.notAnswering}');
      field('  ${t.noteField}', device.note);
    }

    out.writeln();
    out.writeln(t.reportFooter);
    return out.toString();
  }
}
