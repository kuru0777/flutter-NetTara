import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/ubiquiti_probe.dart';

Uint8List answer(Map<int, List<int>> fields) {
  final body = [
    for (final MapEntry(key: type, value: value) in fields.entries) ...[
      type,
      value.length >> 8,
      value.length & 0xFF,
      ...value,
    ],
  ];
  return Uint8List.fromList([
    1, 0, body.length >> 8, body.length & 0xFF, ...body, //
  ]);
}

void main() {
  test('ad ve model okunur, uzun model adı kısa koda yeğlenir', () {
    final device = UbiquitiProbe.parse(
      answer({
        0x01: [0, 0, 0x5E, 0, 0x53, 1],
        0x0B: utf8.encode('Depo köprüsü'),
        0x0C: utf8.encode('LBE-5AC'),
        0x14: utf8.encode('LiteBeam 5AC'),
      }),
    )!;
    expect(device.name, 'Depo köprüsü');
    expect(device.model, 'LiteBeam 5AC');
    expect(device.protocol, 'ubnt_radio');
    expect(device.mac, '00:00:5e:00:53:01');
  });

  test('ürün ailesi modelden anlaşılır', () {
    String of(String model) => UbiquitiDevice(model: model).protocol;
    expect(of('US-8-60W'), 'ubnt_switch');
    expect(of('EdgeSwitch 24'), 'ubnt_switch');
    expect(of('ER-X'), 'ubnt_router');
    expect(of('USG-3P'), 'ubnt_router');
    expect(of('UVC-G3'), 'ubnt_camera');
    expect(of('U6-Lite'), 'ubnt_radio');
    expect(of('NanoStation M5'), 'ubnt_radio');
  });

  test('bozuk paket çökertmez', () {
    final good = answer({0x0B: utf8.encode('ap')});
    for (var length = 0; length < good.length; length++) {
      expect(
        UbiquitiProbe.parse(Uint8List.sublistView(good, 0, length)),
        isNull,
        reason: '$length bayt',
      );
    }
    expect(UbiquitiProbe.parse(UbiquitiProbe.query), isNull);
    expect(UbiquitiProbe.parse(Uint8List.fromList(List.filled(40, 9))), isNull);
  });

  test('sorulan cihazın yanıtı adresine bağlanır', () async {
    final server = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(server.close);
    server.listen((event) {
      final datagram = event == RawSocketEvent.read ? server.receive() : null;
      if (datagram == null) return;
      expect(datagram.data, UbiquitiProbe.query);
      server.send(
        answer({0x0C: utf8.encode('LBE-5AC')}),
        datagram.address,
        datagram.port,
      );
    });
    final found = await UbiquitiProbe(port: server.port)
        .devicesOf(['127.0.0.1']);
    expect(found['127.0.0.1']!.model, 'LBE-5AC');
  });
}
