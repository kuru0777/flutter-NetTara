import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_en.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/export_service.dart';
import 'package:nettara/services/platform_capabilities.dart';

import '../support/demo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = ExportService(capabilities: PlatformCapabilities.desktop);
  final tr = AppLocalizationsTr();
  final en = AppLocalizationsEn();
  final info = ReportInfo(
    scanDate: demoDate,
    scanType: ScanType.extreme,
    networkLabel: '192.168.50.0/24',
    ranges: const ['192.168.50.0/24'],
    customer: 'Örnek Depo',
    technician: 'Ayşe Usta',
  );

  int pagesOf(List<int> pdf) =>
      RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(pdf)).length;

  test('PDF iki dilde üretilir', () async {
    for (final t in [tr, en]) {
      final pdf = await service.render(
        demoDevices,
        format: ExportFormat.pdf,
        t: t,
        info: info,
      );
      expect(latin1.decode(pdf.sublist(0, 5)), '%PDF-');
      expect(pagesOf(pdf), greaterThanOrEqualTo(1));
    }
  });

  test('kalabalık ve çok bloklu ağda PDF sayfalara taşar', () async {
    final many = [
      for (var block = 1; block <= 4; block++)
        for (var i = 1; i <= 60; i++)
          demoDevice(
            i,
            prefix: '10.0.$block.',
            type: i.isEven ? DeviceClass.ipCamera : DeviceClass.computer,
            label: 'Çok uzun bir etiket, satıra sığmayacak kadar uzun $i',
            ports: const [80, 443, 554, 8000, 8080, 8443, 8899],
          ),
    ];
    final pdf = await service.render(
      many,
      format: ExportFormat.pdf,
      t: tr,
      info: ReportInfo(ranges: [for (var b = 1; b <= 4; b++) '10.0.$b.0/24']),
    );
    expect(pagesOf(pdf), greaterThan(3));
  });

  test('başka ağdaki kamera ayrı yazılır, boş panel çizilmez', () async {
    final near = demoDevice(9, type: DeviceClass.computer, withMac: false);
    final far = demoDevice(
      111,
      prefix: '10.9.9.',
      type: DeviceClass.ipCamera,
      withMac: false,
    );
    Future<int> sizeOf(List<Device> devices) async => (await service.render(
      devices,
      format: ExportFormat.pdf,
      t: tr,
      info: info,
    )).length;
    // Not birkaç satır ekler; 256 karelik ikinci panel bundan çok büyüktür.
    final alone = await sizeOf([near]);
    final both = await sizeOf([near, far]);
    expect(both, greaterThan(alone));
    expect(both - alone, lessThan(4000));
  });

  test('cihazsız rapor da üretilir', () async {
    final pdf = await service.render(const [], format: ExportFormat.pdf, t: tr);
    expect(pagesOf(pdf), 1);
  });

  test('metin raporu müşteriyi, cihazı ve bulguyu içerir', () {
    final text = service.serialize(
      demoDevices,
      format: ExportFormat.textReport,
      t: tr,
      info: info,
    );
    expect(text, contains('Örnek Depo'));
    expect(text, contains('Kamera 3, otopark girişi'));
    expect(text, contains('Telnet'));
  });

  test('JSON makinede okunur', () {
    final json = jsonDecode(
      service.serialize(
        demoDevices,
        format: ExportFormat.json,
        t: en,
        info: info,
      ),
    ) as Map;
    expect((json['devices'] as List).length, demoDevices.length);
  });

  test('ağdan gelen ad Excel\'de formül olarak çalışmaz', () {
    final csv = service.serialize(
      [demoDevice(9, hostname: '=HYPERLINK("http://x";"tıkla")')],
      format: ExportFormat.csv,
      t: tr,
    );
    expect(csv, contains("'=HYPERLINK"));
  });

  test('dosya adı müşteriyi taşır, yasak karakter taşımaz', () {
    final name = ExportService.suggestedFileName(
      ExportFormat.pdf,
      ReportInfo(scanDate: demoDate, customer: r'A/B: "Depo" 2'),
    );
    expect(name, 'NetTara_AB-Depo-2_2026-08-14_1030.pdf');
  });
}
