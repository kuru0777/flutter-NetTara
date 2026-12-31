import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/arp/local_mac_reader.dart';

void main() {
  const windows = '''
Windows IP Yapılandırması

   Ana Bilgisayar Adı  . . . . . . . : depo

Ethernet bağdaştırıcısı vEthernet (WSL):

   Fiziksel Adres. . . . . . . . . . : 00-00-5E-00-53-AA
   IPv4 Adresi . . . . . . . . . . . : 172.20.0.1(Tercih Edilen)

Kablosuz LAN bağdaştırıcısı Wi-Fi:

   Fiziksel Adres. . . . . . . . . . : 00-00-5E-00-53-01
   DHCPv6 IAID . . . . . . . . . . . : 100663390
   DHCPv6 İstemcisi DUID . . . . . . : 00-01-00-01-2A-2B-2C-2D-00-00-5E-00-53-99
   IPv4 Adresi . . . . . . . . . . . : 192.168.50.12(Tercih Edilen)
   Varsayılan Ağ Geçidi. . . . . . . : 192.168.50.1
''';

  test('adresin ait olduğu kartın MAC adresi okunur', () {
    String? of(String ip) =>
        LocalMacReader.parseBlocks(windows.replaceAll('\n', '\r\n'), ip);
    expect(of('192.168.50.12'), '00:00:5e:00:53:01');
    expect(of('172.20.0.1'), '00:00:5e:00:53:aa');
    // Başka adresin parçası eşleşmez.
    expect(of('192.168.50.121'), isNull);
    expect(of('92.168.50.12'), isNull);
  });

  test('macOS çıktısı', () {
    const mac =
        'lo0: flags=8049<UP> mtu 16384\n'
        '\tinet 127.0.0.1 netmask 0xff000000\n'
        'en0: flags=8863<UP> mtu 1500\n'
        '\tether 00:00:5e:00:53:02\n'
        '\tinet 192.168.50.13 netmask 0xffffff00 broadcast 192.168.50.255\n';
    expect(
      LocalMacReader.parseBlocks(mac, '192.168.50.13'),
      '00:00:5e:00:53:02',
    );
    expect(LocalMacReader.parseBlocks(mac, '127.0.0.1'), isNull);
  });

  test('bu bilgisayarın kendi adresi okunur', () async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    final macs = [
      for (final i in interfaces)
        await const LocalMacReader().read(i.addresses.first.address),
    ];
    expect(macs.whereType<String>(), isNotEmpty);
  }, skip: Platform.isWindows ? false : 'sanal makinede MAC uydurma olabilir');
}
