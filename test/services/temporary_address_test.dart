import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/camera/temporary_address.dart';
import 'package:nettara/services/network_interface_service.dart';

void main() {
  String script({
    String localIp = '192.168.50.20',
    String address = '192.168.1.250',
    int prefixLength = 24,
  }) => TemporaryAddress.script(
    localIp: localIp,
    address: address,
    prefixLength: prefixLength,
    stopFile: r"C:\Users\O'Neil\nettara\bitti",
    parentId: 42,
  );

  test('yetkili betiğe yalnız ayrıştırılmış değerler girer', () {
    expect(script(), contains("-IPAddress '192.168.50.20'"));
    expect(script(), contains(r"'C:\Users\O''Neil\nettara\bitti'"));
    expect(script(), contains('mask=255.255.255.0 store=active'));
    for (final bad in ["192.168.1.1'; calc", '1.2.3', '192.168.1.256']) {
      expect(() => script(address: bad), throwsArgumentError);
      expect(() => script(localIp: bad), throwsArgumentError);
    }
    expect(() => script(prefixLength: 0), throwsArgumentError);
  });

  test('betik UTF-16LE Base64 ile kodlanır', () {
    expect(base64Decode(TemporaryAddress.encode('aİ')), [
      0x61, 0x00, 0x30, 0x01, //
    ]);
  });

  // GitHub'ın her denemede sıfırdan kurulan Windows makinesinde gerçek kartta
  // çalışır. Geliştiricinin bilgisayarında ağ ayarına dokunmaz.
  final onRunner =
      Platform.isWindows && Platform.environment['GITHUB_ACTIONS'] == 'true';
  test('Windows: adres eklenir, kullanılır, geri alınır; DHCP açık kalır', () async {
    final card = (await NetworkInterfaceService().listInterfaces()).first;
    Future<String> dhcp() async {
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        "\$i = (Get-NetIPAddress -IPAddress '${card.address}').InterfaceIndex; "
            '(Get-NetIPInterface -InterfaceIndex \$i -AddressFamily IPv4).Dhcp; '
            '(Get-NetIPAddress -InterfaceIndex \$i -AddressFamily IPv4).IPAddress',
      ]);
      return '${result.stdout}'.trim();
    }

    final before = await dhcp();
    // Belgeler için ayrılmış aralık (RFC 5737); gerçek bir ağda bulunmaz.
    const address = '198.51.100.250';
    final release = await const TemporaryAddress().acquire(
      localIp: card.address,
      address: address,
      prefixLength: 24,
    );
    final during = await dhcp();
    printOnFailure('önce:\n$before\nsırada:\n$during');
    expect(during, contains(address));
    expect(during.split('\n').first, before.split('\n').first);

    final server = await ServerSocket.bind(InternetAddress(address), 0);
    server.listen((s) => s.destroy());
    final socket = await Socket.connect(
      address,
      server.port,
      sourceAddress: InternetAddress(address),
    );
    socket.destroy();
    await server.close();

    await release();
    expect(await dhcp(), before);
  }, skip: onRunner ? false : "yalnız GitHub'ın Windows makinesinde");
}
