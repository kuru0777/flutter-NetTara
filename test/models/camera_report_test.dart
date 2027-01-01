import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/camera_report.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/scan_history_model.dart';

import '../support/demo.dart';

void main() {
  final router = demoDevice(1, type: DeviceClass.router);
  Device camera(
    int n, {
    bool withMac = true,
    bool online = true,
    String prefix = '192.168.50.',
  }) => demoDevice(
    n,
    type: DeviceClass.ipCamera,
    withMac: withMac,
    online: online,
    prefix: prefix,
  );

  /// Ağa yayın yaparak bulunan, hiçbir soruya doğrudan yanıt vermeyen cihaz.
  Device announced(String ip, int n) => Device(
    ip: ip,
    mac: '00:00:5E:00:53:${n.toRadixString(16).padLeft(2, '0')}',
    vendor: 'Dahua',
    arpType: ArpEntryType.unknown,
    classification: const DeviceClassification(
      deviceClass: DeviceClass.ipCamera,
      score: 100,
      evidence: [],
    ),
  );

  ScanHistoryEntry scan(
    int day,
    List<Device> devices, {
    List<String> ranges = const ['192.168.50.0/24'],
    String? gatewayIp = '192.168.50.1',
  }) => ScanHistoryEntry(
    id: day,
    scanDate: DateTime(2026, 8, day, 10),
    devices: devices,
    ranges: ranges,
    gatewayIp: gatewayIp,
    localIp: '192.168.50.20',
  );

  CameraReport build(
    List<ScanHistoryEntry> scans, {
    Map<String, DateTime> dismissed = const {},
  }) => CameraReport.build(scans, dismissed: dismissed)!;

  test('kayıt yoksa rapor da yok', () {
    expect(CameraReport.build(const []), isNull);
  });

  test('ilk taramada kayıp aranmaz', () {
    final report = build([
      scan(3, [router, camera(11)]),
    ]);
    expect(report.hasEarlierScan, isFalse);
    expect(report.cameras.single.state, CameraState.ok);
  });

  test('kayıp kamera en son görüldüğü tarih ve adresle yazar', () {
    final report = build([
      scan(9, [router, camera(11)]),
      scan(8, [router, camera(11)]),
      scan(5, [router, camera(11), camera(12)]),
      scan(2, [router, camera(12)]),
    ]);
    final lost = report.of(CameraState.missing).single;
    expect(lost.device.ip, '192.168.50.12');
    expect(lost.lastSeen, DateTime(2026, 8, 5, 10));
    expect(lost.device.isOnline, isFalse);
    expect(report.cameras.first, same(lost));
  });

  test('başka müşterinin aynı aralıktaki kamerası kayıp sayılmaz', () {
    final otherRouter = demoDevice(
      1,
      type: DeviceClass.router,
    ).copyWith(mac: '00:00:5E:00:53:F1');
    final report = build([
      scan(9, [router, camera(11)]),
      scan(8, [otherRouter, camera(12)]),
    ]);
    expect(report.hasEarlierScan, isFalse);
    expect(report.of(CameraState.missing), isEmpty);
  });

  test('taramayı yapan bilgisayar iki yeri aynı ağ yapmaz', () {
    final laptop = demoDevice(20, type: DeviceClass.computer);
    expect(
      CameraReport.isSameNetwork(scan(9, [laptop]), scan(8, [laptop])),
      isFalse,
    );
  });

  test('modem değişse de sabit bir cihaz ağı tanıtır', () {
    final report = build([
      scan(9, [camera(11)]),
      scan(8, [router, camera(11), camera(12)]),
    ]);
    expect(report.of(CameraState.missing), hasLength(1));
  });

  test('türü bu kez okunamayan kamera kayıp değildir', () {
    final report = build([
      scan(9, [router, demoDevice(12)]),
      scan(8, [router, camera(12)]),
    ]);
    expect(report.of(CameraState.missing), isEmpty);
  });

  test("MAC'i taramaların birinde okunamayan kamera adresinden tanınır", () {
    for (final (now, before) in [(true, false), (false, true)]) {
      final report = build([
        scan(9, [router, camera(12, withMac: now)]),
        scan(8, [router, camera(12, withMac: before)]),
      ]);
      expect(report.cameras.single.state, CameraState.ok);
    }
  });

  test('yalnız ARP izi kalmış kamera görülmüş sayılmaz', () {
    final report = build([
      scan(9, [router, camera(11, online: false)]),
      scan(8, [router, camera(12, online: false)]),
      scan(5, [router, camera(12)]),
    ]);
    expect(report.of(CameraState.silent).single.device.ip, '192.168.50.11');
    expect(
      report.of(CameraState.missing).single.lastSeen,
      DateTime(2026, 8, 5, 10),
    );
  });

  test('"artık yok" denen kamera çıkmaz, geri gelip kaybolursa çıkar', () {
    final dismissed = {cameraKey(camera(12)): DateTime(2026, 8, 5, 10)};
    final gone = scan(5, [router, camera(12)]);
    expect(
      build([
        scan(9, [router]),
        gone,
        scan(2, [router, camera(12)]),
      ], dismissed: dismissed).of(CameraState.missing),
      isEmpty,
    );
    expect(
      build([
        scan(9, [router]),
        scan(7, [router, camera(12)]),
        gone,
      ], dismissed: dismissed).of(CameraState.missing),
      hasLength(1),
    );
  });

  test('adresi değişen kamera önceki adresini taşır', () {
    final moved = camera(12).copyWith(ip: '192.168.50.40');
    final report = build([
      scan(9, [router, moved]),
      scan(8, [router, camera(12)]),
    ]);
    expect(report.cameras.single.state, CameraState.moved);
    expect(report.cameras.single.previousIp, '192.168.50.12');
  });

  group('yanlış ağ', () {
    test('kimsenin kullanmadığı bir yardımcı adres önerilir', () {
      final report = build([
        scan(9, [
          router,
          announced('192.168.1.250', 7),
          announced('192.168.1.108', 8),
        ]),
      ]);
      final wrong = report.of(CameraState.wrongNetwork);
      expect(wrong, hasLength(2));
      expect(wrong.first.helperAddress, '192.168.1.249');
    });

    test('aynı fabrika adresindeki iki kamera birbirini gösterir', () {
      final wrong = build([
        scan(9, [
          router,
          announced('192.168.1.108', 7),
          announced('192.168.1.108', 8),
        ]),
      ]).of(CameraState.wrongNetwork);
      expect(wrong, hasLength(2));
      expect(wrong.first.sharedWith.single.mac, wrong.last.device.mac);
    });

    test('Gelişmiş tarama o aralığı da denediyse yine yanlış ağdır', () {
      final wide = scan(
        9,
        [announced('192.168.1.108', 7)],
        ranges: const ['192.168.50.0/24', '192.168.1.0/24'],
      );
      expect(build([wide]).cameras.single.state, CameraState.wrongNetwork);
    });

    test('yönlendirilen VLAN\'da yanıt veren kamera yerindedir', () {
      final wide = scan(
        9,
        [camera(9, prefix: '192.168.1.')],
        ranges: const ['192.168.50.0/24', '192.168.1.0/24'],
      );
      expect(build([wide]).cameras.single.state, CameraState.ok);
    });
  });

  test('bilgisayarla çakışan kamera söylenir', () {
    final pc = demoDevice(64, type: DeviceClass.computer);
    final report = build([
      scan(9, [router, pc, announced('192.168.50.64', 7)]),
    ]);
    final shared = report.cameras.single;
    expect(shared.state, CameraState.sharedAddress);
    expect(shared.sharedWith, [pc]);
  });
}
