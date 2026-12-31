import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/scan_history_model.dart';
import 'package:nettara/services/scan_diff_service.dart';

void main() {
  const service = ScanDiffService();

  Device device(
    String ip, {
    String mac = '',
    List<int> ports = const [],
    String vendor = 'Test',
  }) {
    return Device(
      ip: ip,
      mac: mac.isEmpty
          ? 'a0:b1:c2:d3:e4:${ip.split('.').last.padLeft(2, "0")}'
          : mac,
      vendor: vendor,
      arpType: ArpEntryType.dynamic,
      openPorts: ports,
    );
  }

  test('değişiklik yoksa boş sonuç döner', () {
    final devices = [device('192.168.1.1'), device('192.168.1.2')];

    final diff = service.compare(previous: devices, current: devices);

    expect(diff.isEmpty, isTrue);
  });

  test('yeni cihazı tespit eder', () {
    final diff = service.compare(
      previous: [device('192.168.1.1')],
      current: [device('192.168.1.1'), device('192.168.1.55')],
    );

    expect(diff.appeared, hasLength(1));
    expect(diff.appeared.single.device.ip, '192.168.1.55');
    expect(diff.appeared.single.kind.isNoteworthy, isTrue);
  });

  test('kaybolan cihazı tespit eder', () {
    final diff = service.compare(
      previous: [device('192.168.1.1'), device('192.168.1.55')],
      current: [device('192.168.1.1')],
    );

    expect(diff.disappeared, hasLength(1));
    expect(diff.disappeared.single.device.ip, '192.168.1.55');
    expect(diff.disappeared.single.device.isOnline, isFalse);
  });

  test('aynı MAC farklı IP ise IP değişikliği raporlar', () {
    const mac = 'a0:b1:c2:d3:e4:f5';

    final diff = service.compare(
      previous: [device('192.168.1.20', mac: mac)],
      current: [device('192.168.1.30', mac: mac)],
    );

    expect(diff.ipChanges, hasLength(1));
    expect(diff.ipChanges.single.previousIp, '192.168.1.20');
    expect(diff.ipChanges.single.device.ip, '192.168.1.30');
    // IP değişimi yeni cihaz olarak sayılmamalı.
    expect(diff.appeared, isEmpty);
    expect(diff.disappeared, isEmpty);
  });

  test('açılan portu tespit eder', () {
    const mac = 'a0:b1:c2:d3:e4:f5';

    final diff = service.compare(
      previous: [
        device('192.168.1.64', mac: mac, ports: [80]),
      ],
      current: [
        device('192.168.1.64', mac: mac, ports: [80, 23]),
      ],
    );

    final opened = diff.changes
        .where((c) => c.kind == ChangeKind.portsOpened)
        .toList();

    expect(opened, hasLength(1));
    expect(opened.single.affectedPorts, [23]);
    expect(opened.single.kind.isNoteworthy, isTrue);
  });

  test('kapanan portu tespit eder', () {
    const mac = 'a0:b1:c2:d3:e4:f5';

    final diff = service.compare(
      previous: [
        device('192.168.1.64', mac: mac, ports: [80, 23]),
      ],
      current: [
        device('192.168.1.64', mac: mac, ports: [80]),
      ],
    );

    final closed = diff.changes
        .where((c) => c.kind == ChangeKind.portsClosed)
        .toList();

    expect(closed, hasLength(1));
    expect(closed.single.affectedPorts, [23]);
    // Port kapanması güvenlik açısından uyarı gerektirmez.
    expect(closed.single.kind.isNoteworthy, isFalse);
  });

  test('MAC adresi olmayan cihazları IP ile eşleştirir', () {
    final previous = [
      Device(
        ip: '192.168.1.5',
        mac: '',
        vendor: 'Bilinmiyor',
        arpType: ArpEntryType.unknown,
      ),
    ];

    final diff = service.compare(previous: previous, current: previous);

    expect(diff.isEmpty, isTrue);
  });

  test('MAC büyük/küçük harf ve ayraç farkını yok sayar', () {
    final previous = [
      Device(
        ip: '192.168.1.5',
        mac: 'A0-B1-C2-D3-E4-F5',
        vendor: 'Test',
        arpType: ArpEntryType.dynamic,
      ),
    ];
    final current = [
      Device(
        ip: '192.168.1.5',
        mac: 'a0:b1:c2:d3:e4:f5',
        vendor: 'Test',
        arpType: ArpEntryType.dynamic,
      ),
    ];

    final diff = service.compare(previous: previous, current: current);

    expect(diff.isEmpty, isTrue);
  });

  test('dikkat gerektiren değişiklikleri öne sıralar', () {
    final diff = service.compare(
      previous: [device('192.168.1.10'), device('192.168.1.20')],
      current: [device('192.168.1.10'), device('192.168.1.99')],
    );

    // .99 yeni cihaz (dikkat gerektirir), .20 kayboldu (bilgi).
    expect(diff.changes.first.kind, ChangeKind.appeared);
    expect(diff.changes.last.kind, ChangeKind.disappeared);
  });

  test('biri Ekstrem değilse port farkı bildirilmez', () {
    Device camera(List<int> ports) => Device(
      ip: '192.168.1.10',
      mac: 'aa:bb:cc:dd:ee:01',
      vendor: 'Test',
      arpType: ArpEntryType.dynamic,
      openPorts: ports,
    );
    ScanHistoryEntry entry(int id, ScanType type, List<int> ports) =>
        ScanHistoryEntry(
          id: id,
          scanDate: DateTime(2026, 8, id),
          devices: [camera(ports)],
          scanType: type,
        );
    const service = ScanDiffService();

    final mixed = service.compareScans(
      older: entry(1, ScanType.simple, [80]),
      newer: entry(2, ScanType.extreme, [22, 80, 554]),
    );
    expect(mixed.isEmpty, isTrue);

    final same = service.compareScans(
      older: entry(1, ScanType.extreme, [80]),
      newer: entry(2, ScanType.extreme, [80, 554]),
    );
    expect(same.portsOpened.single.affectedPorts, [554]);
  });
}
