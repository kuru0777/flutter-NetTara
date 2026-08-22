import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/netmask_reader.dart';
import 'package:nettara/services/network_interface_service.dart';

/// Alt-işlem çalıştırmadan, verilen haritayı döndüren sahte okuyucu.
class _FakeNetmaskReader extends NetmaskReader {
  const _FakeNetmaskReader(this._map);

  final Map<String, int> _map;

  @override
  List<String> get command => const [];

  @override
  Map<String, int> parse(String output) => const {};

  @override
  Future<Map<String, int>> read() async => _map;
}

void main() {
  group('Linux ip addr ayrıştırma', () {
    test('inet <ip>/<prefix> satırlarını okur', () {
      const output = r'''
1: lo    inet 127.0.0.1/8 scope host lo\       valid_lft forever
2: eth0    inet 192.168.1.5/24 brd 192.168.1.255 scope global eth0
3: wlan0    inet 10.0.0.7/23 brd 10.0.1.255 scope global wlan0
''';
      final map = const LinuxNetmaskReader().parse(output);
      expect(map['192.168.1.5'], 24);
      expect(map['10.0.0.7'], 23);
      expect(map['127.0.0.1'], 8);
    });
  });

  group('BSD/macOS ifconfig ayrıştırma', () {
    test('onaltılık maskeden prefix hesaplar', () {
      const output = r'''
en0: flags=8863<UP,BROADCAST,RUNNING> mtu 1500
	ether a0:b1:c2:d3:e4:f5
	inet6 fe80::1%en0 prefixlen 64 scopeid 0x8
	inet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
	inet 10.0.0.7 netmask 0xfffffe00 broadcast 10.0.1.255
lo0: flags=8049<UP,LOOPBACK,RUNNING>
	inet 127.0.0.1 netmask 0xff000000
''';
      final map = const BsdNetmaskReader().parse(output);
      expect(map['192.168.1.5'], 24);
      expect(map['10.0.0.7'], 23);
      expect(map['127.0.0.1'], 8);
    });
  });

  group('Windows ipconfig ayrıştırma', () {
    test('IngilizceLisan maske satırını önceki IPv4 adresine eşler', () {
      const output = '''
Windows IP Configuration

Ethernet adapter Ethernet:

   Connection-specific DNS Suffix  . :
   IPv4 Address. . . . . . . . . . . : 192.168.1.5(Preferred)
   Subnet Mask . . . . . . . . . . . : 255.255.255.0
   Default Gateway . . . . . . . . . : 192.168.1.1

Wireless LAN adapter Wi-Fi:

   IPv4 Address. . . . . . . . . . . : 10.0.0.7(Preferred)
   Subnet Mask . . . . . . . . . . . : 255.255.254.0
   Default Gateway . . . . . . . . . : 10.0.0.1
''';
      final map = const WindowsNetmaskReader().parse(output);
      expect(map['192.168.1.5'], 24);
      expect(map['10.0.0.7'], 23);
      // Ağ geçidi IP'si maske olarak yorumlanmamalı.
      expect(map.containsKey('192.168.1.1'), isFalse);
    });

    test('Türkçe Windows (IPv4 Adresi / Alt Ağ Maskesi) tanınır', () {
      const output = '''
Ethernet bağdaştırıcısı Ethernet:

   IPv4 Adresi . . . . . . . . . . . : 192.168.2.10(Tercih Edilen)
   Alt Ağ Maskesi  . . . . . . . . . : 255.255.255.128
   Varsayılan Ağ Geçidi . . . . . . : 192.168.2.1
''';
      final map = const WindowsNetmaskReader().parse(output);
      expect(map['192.168.2.10'], 25);
    });

    test('adaptör sınırında bekleyen IP sıfırlanır (bayat eşleşme olmaz)', () {
      // LAN1'in kendi maske satırı yok; LAN2'nin maskesi LAN1'in IP'sine
      // bağlanmamalı — aksi halde yanlış /16 üretilirdi.
      const output = '''
Ethernet adapter LAN1:

   IPv4 Address. . . . . . . . . . . : 192.168.1.5(Preferred)
   Default Gateway . . . . . . . . . : 192.168.1.1

Ethernet adapter LAN2:

   Subnet Mask . . . . . . . . . . . : 255.255.0.0
''';
      final map = const WindowsNetmaskReader().parse(output);
      expect(map.containsKey('192.168.1.5'), isFalse);
      expect(map, isEmpty);
    });
  });

  group('maske → prefix', () {
    test('bitişik maskeleri doğru sayar', () {
      expect(NetmaskReader.prefixFromMask(0xffffff00), 24);
      expect(NetmaskReader.prefixFromMask(0xffffffff), 32);
      expect(NetmaskReader.prefixFromMask(0xfffffe00), 23);
      expect(NetmaskReader.prefixFromMask(0xffffff80), 25);
      expect(NetmaskReader.prefixFromMask(0xff000000), 8);
      expect(NetmaskReader.prefixFromMask(0), 0);
    });

    test('bitişik olmayan maskeyi reddeder (null)', () {
      expect(NetmaskReader.prefixFromMask(0xff00ff00), isNull);
      expect(NetmaskReader.prefixFromMask(0x0000ffff), isNull);
    });

    test('noktalı maskeyi tam sayıya çevirir', () {
      expect(NetmaskReader.maskToInt('255.255.255.0'), 0xffffff00);
      expect(NetmaskReader.maskToInt('255.255.254.0'), 0xfffffe00);
      expect(NetmaskReader.maskToInt('999.1.1.1'), isNull);
      expect(NetmaskReader.maskToInt('255.255.255'), isNull);
    });
  });

  group('güvenlik üst sınırı (safePrefixLength)', () {
    test('tespit yoksa /24 varsayar', () {
      expect(NetworkInterfaceService.safePrefixLength(null), 24);
    });

    test('makul aralıktaki (>= /22) prefix aynen kullanılır', () {
      expect(NetworkInterfaceService.safePrefixLength(24), 24);
      expect(NetworkInterfaceService.safePrefixLength(25), 25); // daha küçük ağ
      expect(NetworkInterfaceService.safePrefixLength(23), 23);
      expect(NetworkInterfaceService.safePrefixLength(22), 22);
      expect(NetworkInterfaceService.safePrefixLength(30), 30);
    });

    test('çok geniş ağ (< /22) kaçak taramayı önlemek için /24e düşer', () {
      expect(NetworkInterfaceService.safePrefixLength(21), 24);
      expect(NetworkInterfaceService.safePrefixLength(16), 24);
      expect(NetworkInterfaceService.safePrefixLength(8), 24);
    });

    test('geçersiz prefix /24e düşer', () {
      expect(NetworkInterfaceService.safePrefixLength(0), 24);
      expect(NetworkInterfaceService.safePrefixLength(33), 24);
      expect(NetworkInterfaceService.safePrefixLength(-1), 24);
    });
  });

  group('listInterfaces enjekte edilen maskeyi cap ile uygular', () {
    test('tespit edilen prefix cap üzerinden arayüzlere yansır', () async {
      // Önce bu makinedeki gerçek arayüz adreslerini bul (boş harita → /24).
      final baseline =
          await NetworkInterfaceService(
            netmaskReader: const _FakeNetmaskReader({}),
          ).listInterfaces();

      // Taranabilir arayüz yoksa (bazı CI/sandbox) doğrulamayı atla.
      if (baseline.isEmpty) return;
      for (final iface in baseline) {
        expect(iface.prefixLength, 24, reason: 'boş harita → /24 fallback');
      }

      final ips = {for (final i in baseline) i.address};

      // /23 tespiti (>= /22) aynen kullanılır.
      final detected23 =
          await NetworkInterfaceService(
            netmaskReader: _FakeNetmaskReader({for (final ip in ips) ip: 23}),
          ).listInterfaces();
      for (final iface in detected23) {
        expect(iface.prefixLength, 23);
      }

      // /16 tespiti çok geniş → güvenlik sınırıyla /24'e düşer.
      final detected16 =
          await NetworkInterfaceService(
            netmaskReader: _FakeNetmaskReader({for (final ip in ips) ip: 16}),
          ).listInterfaces();
      for (final iface in detected16) {
        expect(iface.prefixLength, 24, reason: '/16 çok geniş → cap /24');
      }
    });
  });
}
