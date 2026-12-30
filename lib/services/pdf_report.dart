import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/labels.dart';
import '../models/address_plan.dart';
import '../models/device_class.dart';
import '../models/device_model.dart';
import '../ui/design/nt_colors.dart' show NtBrand;
import '../utils/ip_utils.dart';
import '../utils/port_service_mapper.dart';
import 'export_service.dart' show ReportInfo;

/// Müşteriye bırakılan teslim raporu (A4).
///
/// Sıra teknisyenin ve müşterinin baktığı sıradır: ne var, hangi adres dolu,
/// kameralar nerede, neye dikkat edilmeli.
class PdfReport {
  PdfReport(this.t);

  final AppLocalizations t;

  static final _brand = PdfColor.fromInt(NtBrand.current.color.toARGB32());
  static final _logoUnlit = PdfColor.fromInt(
    NtBrand.current.cellSilent.toARGB32(),
  );
  static const _ink = PdfColor.fromInt(0xFF16191B);
  static const _soft = PdfColor.fromInt(0xFF5A6469);
  static const _line = PdfColor.fromInt(0xFFD5DADD);
  static const _danger = PdfColor.fromInt(0xFFC4262E);

  static final _date = DateFormat('dd.MM.yyyy HH:mm');

  late pw.Font _body;
  late pw.Font _bold;
  late pw.Font _condensed;

  Future<Uint8List> build(List<Device> devices, ReportInfo info) async {
    _body = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Barlow-Medium.ttf'),
    );
    _bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Barlow-Bold.ttf'));
    _condensed = pw.Font.ttf(
      await rootBundle.load('assets/fonts/BarlowCondensed-Bold.ttf'),
    );

    final doc = pw.Document(
      title: '${t.reportHeading} ${info.customer}'.trim(),
      creator: 'NetTara',
    );

    final surveillance = [
      for (final d in devices)
        if (d.classification.shownClass.isSurveillanceRelated) d,
    ];
    final others = [
      for (final d in devices)
        if (!d.classification.shownClass.isSurveillanceRelated) d,
    ];

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(36, 32, 36, 32),
          theme: pw.ThemeData.withFont(base: _body, bold: _bold).copyWith(
            defaultTextStyle: pw.TextStyle(
              font: _body,
              fontSize: 9.5,
              color: _ink,
            ),
          ),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _text(t.reportFooter, size: 8, color: _soft),
              _text(
                t.reportPage(context.pageNumber, context.pagesCount),
                size: 8,
                color: _soft,
              ),
            ],
          ),
        ),
        build: (context) => [
          _header(devices, info),
          pw.SizedBox(height: 18),
          ..._addressPanels(devices, info),
          if (surveillance.isNotEmpty)
            ..._deviceTable(t.reportSurveillance, surveillance),
          if (others.isNotEmpty)
            ..._deviceTable(
              surveillance.isEmpty ? t.reportDevices : t.reportOther,
              others,
            ),
          ..._findings(devices),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _text(
    String value, {
    double size = 9.5,
    PdfColor color = _ink,
    pw.Font? font,
    pw.TextAlign? align,
  }) => pw.Text(
    value,
    textAlign: align,
    style: pw.TextStyle(font: font ?? _body, fontSize: size, color: color),
  );

  pw.Widget _header(List<Device> devices, ReportInfo info) {
    final facts = <(String, String)>[
      (t.reportDate, _date.format(info.scanDate ?? DateTime.now())),
      if (info.networkLabel?.isNotEmpty ?? false)
        (t.reportNetwork, info.networkLabel!),
      if (info.scanType != null) (t.reportMode, info.scanType!.labelOf(t)),
      if (info.technician.isNotEmpty) (t.reportTechnician, info.technician),
    ];
    final counts = <DeviceClass, int>{};
    for (final device in devices) {
      if (device.classification.isUnknown) continue;
      counts.update(
        device.classification.shownClass,
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }
    final classes = counts.keys.toList()
      ..sort((a, b) {
        if (a.isSurveillanceRelated != b.isSurveillanceRelated) {
          return a.isSurveillanceRelated ? -1 : 1;
        }
        return counts[b]!.compareTo(counts[a]!);
      });

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: pw.BoxDecoration(
        color: _brand,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _text(
                      info.customer.isEmpty ? t.reportHeading : info.customer,
                      size: 28,
                      font: _condensed,
                    ),
                    if (info.customer.isNotEmpty)
                      _text(t.reportHeading, size: 12, font: _bold),
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              _mark(34),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 26,
            runSpacing: 6,
            children: [
              for (final (name, value) in facts)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _text(name, size: 8),
                    _text(value, size: 11, font: _bold),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 16,
            runSpacing: 4,
            crossAxisAlignment: pw.WrapCrossAlignment.end,
            children: [
              _text(t.scanHeadline(devices.length), size: 17, font: _condensed),
              for (final deviceClass in classes)
                _text(
                  '${deviceClass.labelOf(t)}: ${counts[deviceClass]}',
                  size: 10,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Uygulama işareti: port karelerinden kurulu N.
  pw.Widget _mark(double size) {
    final gap = size * 0.06;
    final cell = (size - gap * 3) / 4;
    bool lit(int row, int col) => col == 0 || col == 3 || row == col;
    return pw.SizedBox(
      width: size,
      height: size,
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          for (var row = 0; row < 4; row++)
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                for (var col = 0; col < 4; col++)
                  pw.Container(
                    width: cell,
                    height: cell,
                    decoration: pw.BoxDecoration(
                      color: lit(row, col) ? _ink : _logoUnlit,
                      borderRadius: pw.BorderRadius.all(
                        pw.Radius.circular(cell * 0.2),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  pw.Widget _heading(String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: _text(value, size: 16, font: _condensed),
  );

  /// Cihaz bulunan blokların doluluk paneli. Çok aralıklı taramada rapor
  /// boş panellerle dolmasın diye en fazla üç blok çizilir.
  List<pw.Widget> _addressPanels(List<Device> devices, ReportInfo info) {
    final plan = AddressPlan.build(
      ranges: [for (final range in info.ranges) ?IpUtils.tryParseCidr(range)],
      devices: devices,
    );
    final blocks = plan.blocks.where((b) => b.takenCount > 0).take(3).toList();
    if (blocks.isEmpty || info.ranges.isEmpty) return const [];

    return [
      for (final block in blocks)
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _heading(t.reportAddressPanel(block.label)),
            _panel(block),
            pw.SizedBox(height: 14),
          ],
        ),
      _text(t.reportAddressPanelNote, size: 8, color: _soft),
      pw.SizedBox(height: 18),
    ];
  }

  pw.Widget _panel(AddressBlock block) {
    const columns = 32;
    const width = 595.28 - 72;
    const gap = 1.6;
    const cellWidth = (width - gap * (columns - 1)) / columns;
    return pw.Column(
      children: [
        for (var row = 0; row < 8; row++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: gap),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                for (var col = 0; col < columns; col++)
                  _panelCell(block, row * columns + col, cellWidth),
              ],
            ),
          ),
      ],
    );
  }

  pw.Widget _panelCell(AddressBlock block, int octet, double width) {
    final device = block.devices[octet];
    final state = block.states[octet];
    final outside =
        state == AddressState.outside ||
        state == AddressState.network ||
        state == AddressState.broadcast;
    return pw.Container(
      width: width,
      height: 13,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: device == null
            ? null
            : PdfColor.fromInt(device.classification.shownClass.argb),
        border: device == null && !outside
            ? pw.Border.all(color: _line, width: 0.6)
            : null,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(1.5)),
      ),
      child: outside && device == null
          ? null
          : _text(
              '$octet',
              size: 6.5,
              font: device == null ? _body : _bold,
              color: device == null ? _soft : PdfColors.white,
            ),
    );
  }

  List<pw.Widget> _deviceTable(String title, List<Device> devices) {
    pw.Widget cell(String value, {pw.Font? font, double size = 9}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: _text(value, size: size, font: font),
        );

    return [
      _heading(title),
      pw.Table(
        columnWidths: const {
          0: pw.FixedColumnWidth(74),
          1: pw.FlexColumnWidth(2.6),
          2: pw.FlexColumnWidth(2.2),
          3: pw.FixedColumnWidth(88),
          4: pw.FlexColumnWidth(1.8),
        },
        border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: _line, width: 0.6),
          bottom: pw.BorderSide(color: _line, width: 0.6),
        ),
        children: [
          pw.TableRow(
            repeat: true,
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _ink, width: 1.2)),
            ),
            children: [
              for (final name in [
                t.colAddress,
                t.colDevice,
                t.colType,
                t.fieldMac,
                t.colPorts,
              ])
                cell(name, font: _bold, size: 8.5),
            ],
          ),
          for (final device in devices)
            pw.TableRow(
              children: [
                cell(device.ip, font: _bold),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 4,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _text(device.titleOf(t), size: 9),
                      if (device.note?.isNotEmpty ?? false)
                        _text(device.note!, size: 8, color: _soft),
                    ],
                  ),
                ),
                cell(device.subtitleOf(t)),
                cell(device.mac.toUpperCase(), size: 8),
                cell(device.openPorts.join(', '), size: 8.5),
              ],
            ),
        ],
      ),
      pw.SizedBox(height: 18),
    ];
  }

  List<pw.Widget> _findings(List<Device> devices) {
    // Aynı bulgu 16 kamerada tekrarlanınca liste okunmaz oluyor; porta göre
    // toplanır, adresler yanına yazılır.
    final byPort = <int, List<Device>>{};
    for (final device in devices) {
      for (final finding in PortServiceMapper.findingsFor(device.openPorts)) {
        byPort.putIfAbsent(finding.port, () => []).add(device);
      }
    }
    final ports = byPort.keys.toList()
      ..sort((a, b) {
        final risk = PortServiceMapper.lookup(b)!.risk.index
            .compareTo(PortServiceMapper.lookup(a)!.risk.index);
        return risk != 0 ? risk : a.compareTo(b);
      });

    final checkedAnyPort = devices.any((d) => d.openPorts.isNotEmpty);
    return [
      _heading(t.reportFindings),
      if (ports.isEmpty)
        _text(checkedAnyPort ? t.reportNoFindings : t.reportPortsNotChecked),
      for (final port in ports)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 92,
                child: _text(
                  PortServiceMapper.lookup(port)!.label,
                  font: _bold,
                  color: PortServiceMapper.lookup(port)!.risk == PortRisk.high
                      ? _danger
                      : _ink,
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (portDescription(t, port) case final why?) _text(why),
                    _text(
                      byPort[port]!.map((d) => d.ip).join(', '),
                      size: 8.5,
                      color: _soft,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }
}
