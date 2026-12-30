import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/export_service.dart';

void main() {
  final t = AppLocalizationsTr();

  Device device(String ip, {List<int> ports = const []}) => Device(
    ip: ip,
    mac: 'aa:bb:cc:dd:ee:ff',
    vendor: 'Test Vendor',
    arpType: ArpEntryType.dynamic,
    openPorts: ports,
  );

  group('CSV dışa aktarma (csv 8.0)', () {
    test('UTF-8 BOM ile başlar ve noktalı virgül ayraç kullanır', () {
      final csv = ExportService().serialize(
        [
          device('192.168.1.10', ports: [80, 443]),
        ],
        format: ExportFormat.csv,
        t: t,
      );

      // Excel'in Türkçe yerel ayarında doğru açması bu ikisine bağlı.
      expect(csv.codeUnitAt(0), 0xFEFF, reason: 'UTF-8 BOM');
      expect(csv, contains('IP adresi;'), reason: 'noktalı virgül ayraç');
      expect(csv, contains('192.168.1.10'));
      expect(csv, contains('Test Vendor'));
    });

    test('başlık satırı ve cihaz satırı içerir', () {
      final csv = ExportService().serialize(
        [device('10.0.0.5')],
        format: ExportFormat.csv,
        t: t,
      );

      final lines = csv.split('\r\n');
      expect(lines.length, greaterThanOrEqualTo(2)); // başlık + en az 1 cihaz
      expect(lines.first, contains('MAC adresi'));
      expect(lines[1], contains('10.0.0.5'));
    });
  });
}
