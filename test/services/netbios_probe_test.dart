import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/netbios_probe.dart';

/// Windows'un verdiği yanıtın aynısı: ad listesi ve ardından istatistik.
Uint8List answer(
  List<(String, int, bool)> names, {
  List<int> mac = const [0, 0, 0, 0, 0, 0],
}) => Uint8List.fromList([
  0x4E, 0x54, 0x84, 0x00, 0, 0, 0, 1, 0, 0, 0, 0, //
  0x20, ...ascii.encode('CK${'A' * 30}'), 0x00,
  0x00, 0x21, 0x00, 0x01, 0, 0, 0, 0, 0, 65, //
  names.length,
  for (final (name, suffix, group) in names) ...[
    ...latin1.encode(name.padRight(15)),
    suffix,
    if (group) 0x84 else 0x04,
    0x00,
  ],
  ...mac,
  ...List.filled(40, 0),
]);

void main() {
  test('bilgisayar adı okunur, çalışma grubu ve hizmetler atlanır', () {
    final data = answer([
      ('WORKGROUP', 0x00, true),
      ('KASA-1', 0x20, false),
      ('KASA-1', 0x00, false),
    ]);
    expect(NetbiosProbe.parseAnswer(data)!.name, 'KASA-1');
    expect(NetbiosProbe.parseAnswer(data)!.mac, isNull, reason: 'Samba sıfır');
    final windows = answer(
      [('KASA-1', 0x00, false)],
      mac: [0x00, 0x00, 0x5E, 0x00, 0x53, 0x01],
    );
    expect(NetbiosProbe.parseAnswer(windows)!.mac, '00:00:5e:00:53:01');
  });

  test('ad yoksa ya da paket bozuksa null', () {
    expect(NetbiosProbe.parseAnswer(answer([('GRUP', 0x00, true)])), isNull);
    final good = answer([('KASA-1', 0x00, false)]);
    for (var length = 0; length < 70; length++) {
      expect(
        NetbiosProbe.parseAnswer(Uint8List.sublistView(good, 0, length)),
        isNull,
        reason: '$length bayt',
      );
    }
    // Soru paketinin kendisi yanıt sayılmaz.
    expect(NetbiosProbe.parseAnswer(NetbiosProbe.buildQuery()), isNull);
  });

  test('sorulan adresin yanıtı ada bağlanır', () async {
    final server = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(server.close);
    server.listen((event) {
      final datagram = event == RawSocketEvent.read ? server.receive() : null;
      if (datagram == null) return;
      expect(datagram.data, NetbiosProbe.buildQuery());
      server.send(
        answer([('DEPO-PC', 0x00, false)]),
        datagram.address,
        datagram.port,
      );
    });

    final names = await NetbiosProbe(port: server.port).namesOf(['127.0.0.1']);
    expect(names['127.0.0.1']!.name, 'DEPO-PC');
  });
}
