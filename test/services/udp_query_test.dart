import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/udp_query.dart';

void main() {
  Future<RawDatagramSocket> server({int ignoreFirst = 0}) async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    addTearDown(socket.close);
    var seen = 0;
    socket.listen((event) {
      final datagram = event == RawSocketEvent.read ? socket.receive() : null;
      if (datagram == null || seen++ < ignoreFirst) return;
      socket.send(utf8.encode('tamam'), datagram.address, datagram.port);
    });
    return socket;
  }

  Future<Map<String, String>> ask(List<String> ips, int port) => askEach(
    ips,
    port: port,
    query: Uint8List.fromList([1]),
    parse: utf8.decode,
    timeout: const Duration(milliseconds: 900),
  );

  test('kapalı adresten gelen ret diğer yanıtları kesmez', () async {
    // Windows, kapalı porta giden paketin reddini sokete hata diye yazar.
    final socket = await server();
    final answers = await ask([
      '127.0.0.2',
      '127.0.0.3',
      '127.0.0.1',
    ], socket.port);
    expect(answers, {'127.0.0.1': 'tamam'});
  }, skip: Platform.isMacOS ? "macOS'ta yalnız 127.0.0.1 var" : false);

  test('ilk paket kaybolursa yeniden sorulur', () async {
    final socket = await server(ignoreFirst: 1);
    expect(await ask(['127.0.0.1'], socket.port), {'127.0.0.1': 'tamam'});
  });
}
