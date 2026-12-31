import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/history_service.dart';

import '../support/demo.dart';
import '../support/harness.dart';

void main() {
  late HistoryService history;
  setUp(() => history = memoryHistory());
  tearDown(() => history.close());

  test('etiket ve not sonraki taramada geri gelir', () async {
    await history.saveScan([demoDevice(11)]);
    final mac = demoDevice(11).mac;
    await history.setDeviceLabel(mac, label: 'Kamera 1', note: 'Kablo 7');

    // Cihaz başka IP'ye geçse de etiket MAC ile gelir.
    final moved = demoDevice(11).copyWith(ip: '192.168.50.90');
    final saved = await history.saveScan([moved]);
    expect(saved.single.label, 'Kamera 1');
    expect(saved.single.note, 'Kablo 7');
  });

  test('silinen etiket geri gelmez', () async {
    await history.saveScan([demoDevice(11)]);
    final mac = demoDevice(11).mac;
    await history.setDeviceLabel(mac, label: 'Kamera 1');
    await history.setDeviceLabel(mac, label: '');
    final saved = await history.saveScan([demoDevice(11)]);
    expect(saved.single.label, isNull);
  });

  test('MAC\'siz cihazın etiketi yalnız kendi taramasında kalır', () async {
    final phoneView = demoDevice(11, withMac: false);
    await history.saveScan([phoneView, demoDevice(12, withMac: false)]);
    await history.labelInLatestScan(phoneView, label: 'Giriş');

    final latest = (await history.getScanHistory()).first;
    expect(latest.devices.first.label, 'Giriş');
    expect(latest.devices.last.label, isNull);

    // Aynı IP başka müşteride başka cihazdır; etiket taşınmamalı.
    final next = await history.saveScan([phoneView]);
    expect(next.single.label, isNull);
  });

  test('aralık, mod ve süre kayda yazılır', () async {
    await history.saveScan(
      [demoDevice(1)],
      scanType: ScanType.extreme,
      duration: const Duration(seconds: 42),
      ranges: ['192.168.50.0/24'],
    );
    final entry = (await history.getScanHistory()).single;
    expect(entry.scanType, ScanType.extreme);
    expect(entry.duration, const Duration(seconds: 42));
    expect(entry.ranges, ['192.168.50.0/24']);
  });

  test('şimdi okunamayan ad önceki taramadan gelir', () async {
    await history.saveScan([demoDevice(11, hostname: 'DESKTOP-01')]);
    final names = await history.withKnownNames([
      demoDevice(11),
      demoDevice(12),
      demoDevice(11, hostname: 'yeni-ad'),
      demoDevice(11, withMac: false),
    ]);
    expect(
      [for (final d in names) d.hostname],
      ['DESKTOP-01', null, 'yeni-ad', null],
    );
  });

  test('haritayı kuran bilgiler kayıtla döner', () async {
    await history.saveScan(
      demoDevices,
      gatewayIp: '192.168.50.1',
      localIp: '192.168.50.101',
      neighbors: const [demoNeighbor],
    );
    final entry = (await history.getScanHistory()).single;
    expect(entry.gatewayIp, '192.168.50.1');
    expect(entry.localIp, '192.168.50.101');
    final neighbor = entry.neighbors.single;
    expect(neighbor.toMap(), demoNeighbor.toMap());
    expect(neighbor.isSwitch, demoNeighbor.isSwitch);
    // O günkü tür de saklanır; harita simgeleri buradan çizilir.
    expect(
      [for (final d in entry.devices) d.classification.shownClass],
      [for (final d in demoDevices) d.classification.shownClass],
    );
  });

  test('sınırı aşan en eski kayıtlar budanır', () async {
    for (var i = 1; i <= 5; i++) {
      await history.saveScan([demoDevice(i)], maxScans: 3);
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final left = await history.getScanHistory();
    expect(left.map((s) => s.devices.single.ip), [
      '192.168.50.5',
      '192.168.50.4',
      '192.168.50.3',
    ]);
  });
}
