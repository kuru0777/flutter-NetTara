import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/labels.dart';
import '../models/address_plan.dart';
import '../models/device_class.dart';
import '../models/device_model.dart';
import '../ui/design/nt_colors.dart' show NtColors;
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

  static final _night = PdfColor.fromInt(NtColors.night.toARGB32());
  static final _snow = PdfColor.fromInt(NtColors.snow.toARGB32());
  static final _coral = PdfColor.fromInt(NtColors.coral.toARGB32());
  static const _haze = PdfColor.fromInt(0xFFB4C6E6);
  static const _ink = PdfColor.fromInt(0xFF0F2145);
  static const _soft = PdfColor.fromInt(0xFF4B5F85);
  static const _line = PdfColor.fromInt(0xFFCFDBEE);
  static const _danger = PdfColor.fromInt(0xFFC4262E);

  static final _date = DateFormat('dd.MM.yyyy HH:mm');

  late pw.Font _body;
  late pw.Font _bold;

  Future<Uint8List> build(List<Device> devices, ReportInfo info) async {
    _body = pw.Font.ttf(await rootBundle.load('assets/fonts/Sora-Regular.ttf'));
    _bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Sora-Bold.ttf'));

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
          ..._outside(devices, info),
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
    double size = 8.5,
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
        color: _night,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(16)),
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
                      size: 22,
                      font: _bold,
                      color: _snow,
                    ),
                    if (info.customer.isNotEmpty)
                      _text(t.reportHeading, size: 11, color: _haze),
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
                    _text(name, size: 8, color: _haze),
                    _text(value, size: 10, font: _bold, color: _snow),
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
              _text(
                t.scanHeadline(devices.length),
                size: 15,
                font: _bold,
                color: _snow,
              ),
              for (final deviceClass in classes)
                _text(
                  '${deviceClass.labelOf(t)}: ${counts[deviceClass]}',
                  size: 9,
                  color: _snow,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Uygulama işareti: dört cihazı bağlayan N (`NtLogo` ile aynı).
  pw.Widget _mark(double size) => pw.CustomPaint(
    size: PdfPoint(size, size),
    painter: (canvas, area) {
      // PDF'te y yukarı doğru artar.
      final low = size * 0.17;
      final high = size * 0.83;
      canvas
        ..setStrokeColor(_snow)
        ..setLineWidth(size * 0.12)
        ..setLineJoin(PdfLineJoin.round)
        ..moveTo(low, low)
        ..lineTo(low, high)
        ..lineTo(high, low)
        ..lineTo(high, high)
        ..strokePath();
      for (final (x, y, color) in [
        (low, low, const PdfColor.fromInt(0xFF63C7FF)),
        (low, high, _snow),
        (high, low, _snow),
        (high, high, _coral),
      ]) {
        canvas
          ..setFillColor(_night)
          ..drawEllipse(x, y, size * 0.2, size * 0.2)
          ..fillPath()
          ..setFillColor(color)
          ..drawEllipse(x, y, size * 0.16, size * 0.16)
          ..fillPath();
      }
    },
  );

  pw.Widget _heading(String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: _text(value, size: 13, font: _bold),
  );

  /// Cihaz bulunan blokların doluluk paneli. Çok aralıklı taramada rapor
  /// boş panellerle dolmasın diye en fazla üç blok çizilir.
  List<pw.Widget> _addressPanels(List<Device> devices, ReportInfo info) {
    final plan = AddressPlan.build(
      ranges: [for (final range in info.ranges) ?IpUtils.tryParseCidr(range)],
      devices: devices,
    );
    // Taranmayan bloğun panelinde yalnız birkaç kare olur, bir şey anlatmaz;
    // o cihazlar ayrıca listelenir.
    final blocks = plan.blocks
        .where((b) => b.takenCount > 0 && b.states.any(_isScanned))
        .take(3)
        .toList();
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

  static bool _isScanned(AddressState state) =>
      state == AddressState.silent || state == AddressState.network;

  /// Kendini duyuran ama başka bir ağın adresini kullanan cihazlar. Yanlış
  /// adreste kalmış kamera teslimden önce burada göze çarpar.
  List<pw.Widget> _outside(List<Device> devices, ReportInfo info) {
    final ranges = [for (final r in info.ranges) ?IpUtils.tryParseCidr(r)];
    if (ranges.isEmpty) return const [];
    final outside = [
      for (final d in devices)
        if (!ranges.any((r) => r.contains(d.ip))) d,
    ];
    if (outside.isEmpty) return const [];
    return [
      _heading(t.reportOutside),
      _text(t.reportOutsideNote),
      pw.SizedBox(height: 3),
      _text(
        outside.map((d) => '${d.ip} (${d.titleOf(t)})').join(', '),
        size: 7.8,
        color: _soft,
      ),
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
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: outside && device == null
          ? null
          : _text(
              '$octet',
              size: 6.5,
              font: device == null ? _body : _bold,
              color: device == null ? _soft : _ink,
            ),
    );
  }

  List<pw.Widget> _deviceTable(String title, List<Device> devices) {
    pw.Widget cell(String value, {pw.Font? font, double size = 8.2}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: _text(value, size: size, font: font),
        );
    // Telefonda MAC okunamaz; boş sütun yer kaplamasın.
    final hasMac = devices.any((d) => d.mac.isNotEmpty);

    return [
      _heading(title),
      pw.Table(
        columnWidths: {
          0: const pw.FixedColumnWidth(74),
          1: const pw.FlexColumnWidth(2.6),
          2: const pw.FlexColumnWidth(2.2),
          if (hasMac) 3: const pw.FixedColumnWidth(88),
          hasMac ? 4 : 3: const pw.FlexColumnWidth(1.8),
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
                if (hasMac) t.fieldMac,
                t.colPorts,
              ])
                cell(name, font: _bold, size: 7.8),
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
                      _text(device.titleOf(t), size: 8.2),
                      if (device.note?.isNotEmpty ?? false)
                        _text(device.note!, size: 8, color: _soft),
                    ],
                  ),
                ),
                cell(device.subtitleOf(t)),
                if (hasMac) cell(device.mac.toUpperCase(), size: 8),
                cell(device.openPorts.join(', '), size: 7.8),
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
                      size: 7.8,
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
