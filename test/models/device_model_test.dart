import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/models/device_model.dart';

void main() {
  final t = AppLocalizationsTr();

  Device makeDevice({
    String ip = '192.168.1.10',
    String mac = 'a0:b1:c2:d3:e4:f5',
    String vendor = 'Hikvision',
    String? hostname,
    String? label,
  }) {
    return Device(
      ip: ip,
      mac: mac,
      vendor: vendor,
      arpType: ArpEntryType.dynamic,
      hostname: hostname,
      label: label,
    );
  }

  group('Ekranda görünen ad', () {
    test('etiket varsa etiketi kullanır', () {
      final device = makeDevice(hostname: 'cam-01', label: 'Giriş Kamerası');
      expect(device.titleOf(t), 'Giriş Kamerası');
    });

    test('etiket yoksa hostname kullanır', () {
      expect(makeDevice(hostname: 'cam-01').titleOf(t), 'cam-01');
    });

    test('ikisi de yoksa vendor kullanır', () {
      expect(makeDevice().titleOf(t), 'Hikvision');
    });

    test('boş etiketi yok sayar', () {
      final device = makeDevice(label: '   ', hostname: 'cam-01');
      expect(device.titleOf(t), 'cam-01');
    });
  });

  group('normalizedMac', () {
    test('ayraçları kaldırıp büyük harfe çevirir', () {
      expect(
        makeDevice(mac: 'a0:b1:c2:d3:e4:f5').normalizedMac,
        'A0B1C2D3E4F5',
      );
      expect(
        makeDevice(mac: 'A0-B1-C2-D3-E4-F5').normalizedMac,
        'A0B1C2D3E4F5',
      );
    });
  });

  group('Serileştirme', () {
    test('gidiş-dönüş tüm alanları korur', () {
      final original = Device(
        ip: '192.168.1.64',
        mac: 'a0:b1:c2:d3:e4:f5',
        vendor: 'Dahua',
        arpType: ArpEntryType.static,
        openPorts: const [80, 554],
        hostname: 'cam-01',
        label: 'Otopark',
        note: 'Kablo 12',
        firstSeen: DateTime(2026, 1, 1),
        lastSeen: DateTime(2026, 8, 7),
        isOnline: false,
        responseTimeMs: 42,
      );

      final restored = SerializableDevice.fromMap(
        SerializableDevice.toMap(original),
      );

      expect(restored.ip, original.ip);
      expect(restored.mac, original.mac);
      expect(restored.vendor, original.vendor);
      expect(restored.arpType, original.arpType);
      expect(restored.openPorts, original.openPorts);
      expect(restored.hostname, original.hostname);
      expect(restored.label, original.label);
      expect(restored.note, original.note);
      expect(restored.firstSeen, original.firstSeen);
      expect(restored.lastSeen, original.lastSeen);
      expect(restored.isOnline, original.isOnline);
      expect(restored.responseTimeMs, original.responseTimeMs);
    });

    test('v1.0 kayıtlarını okuyabilir', () {
      // Eski format: type bir String'di, yeni alanlar yoktu.
      final restored = SerializableDevice.fromMap({
        'ip': '192.168.1.1',
        'mac': 'a0:b1:c2:d3:e4:f5',
        'vendor': 'TP-Link',
        'type': 'dynamic',
        'openPorts': [80],
      });

      expect(restored.arpType, ArpEntryType.dynamic);
      expect(restored.hostname, isNull);
      expect(restored.isOnline, isTrue);
      expect(restored.openPorts, [80]);
    });

    test('tanınmayan ARP tipini unknown yapar', () {
      final restored = SerializableDevice.fromMap({
        'ip': '192.168.1.1',
        'mac': 'a0:b1:c2:d3:e4:f5',
        'vendor': 'Test',
        'type': 'garip-bir-deger',
      });

      expect(restored.arpType, ArpEntryType.unknown);
    });

    test('eksik alanlarda çökmez', () {
      final restored = SerializableDevice.fromMap({'ip': '192.168.1.1'});

      expect(restored.ip, '192.168.1.1');
      expect(restored.vendor, 'Bilinmiyor');
      expect(restored.openPorts, isEmpty);
    });
  });

  group('copyWith', () {
    test('yalnızca verilen alanları değiştirir', () {
      final original = makeDevice(label: 'Eski');
      final updated = original.copyWith(ip: '192.168.1.99');

      expect(updated.ip, '192.168.1.99');
      expect(updated.label, 'Eski');
      expect(updated.vendor, original.vendor);
    });
  });
}
