import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/utils/ip_utils.dart';

void main() {
  group('IPv4 ayrıştırma', () {
    test('geçerli adresleri sayıya çevirir', () {
      expect(IpUtils.tryParseIpv4('0.0.0.0'), 0);
      expect(IpUtils.tryParseIpv4('192.168.1.10'), 0xC0A8010A);
      expect(IpUtils.tryParseIpv4('255.255.255.255'), 0xFFFFFFFF);
    });

    test('geçersiz adresleri reddeder', () {
      expect(IpUtils.tryParseIpv4('256.1.1.1'), isNull);
      expect(IpUtils.tryParseIpv4('192.168.1'), isNull);
      expect(IpUtils.tryParseIpv4('192.168.1.1.1'), isNull);
      expect(IpUtils.tryParseIpv4('abc'), isNull);
      expect(IpUtils.tryParseIpv4(''), isNull);
    });

    test('formatIpv4 ayrıştırmanın tersidir', () {
      const addresses = [
        '0.0.0.0',
        '10.0.0.1',
        '192.168.1.10',
        '255.255.255.255',
      ];
      for (final address in addresses) {
        expect(IpUtils.formatIpv4(IpUtils.tryParseIpv4(address)!), address);
      }
    });
  });

  group('CIDR ayrıştırma', () {
    test('/24 ağını 254 host olarak açar', () {
      final range = IpUtils.tryParseCidr('192.168.1.0/24')!;

      expect(range.hostCount, 254);
      expect(IpUtils.formatIpv4(range.firstHost), '192.168.1.1');
      expect(IpUtils.formatIpv4(range.lastHost), '192.168.1.254');
    });

    test('ağ ve yayın adreslerini dışlar', () {
      final hosts = IpUtils.tryParseCidr('192.168.1.0/24')!.hosts().toList();

      expect(hosts, isNot(contains('192.168.1.0')));
      expect(hosts, isNot(contains('192.168.1.255')));
      expect(hosts, hasLength(254));
    });

    test('host biti olmayan adresi ağ adresine indirger', () {
      // 192.168.1.77/24 verilse bile taranacak ağ 192.168.1.0/24'tür.
      final range = IpUtils.tryParseCidr('192.168.1.77/24')!;

      expect(range.label, '192.168.1.0/24');
    });

    test('/31 ve /32 için tüm adresleri döndürür', () {
      expect(IpUtils.tryParseCidr('10.0.0.0/31')!.hostCount, 2);
      expect(IpUtils.tryParseCidr('10.0.0.5/32')!.hostCount, 1);
    });

    test('çok geniş aralıkları reddeder', () {
      // /8 = 16 milyon adres; taranması pratik değil.
      expect(IpUtils.tryParseCidr('10.0.0.0/8'), isNull);
      expect(IpUtils.tryParseCidr('172.16.0.0/12'), isNull);
    });

    test('bozuk girdileri reddeder', () {
      expect(IpUtils.tryParseCidr('192.168.1.0'), isNull);
      expect(IpUtils.tryParseCidr('192.168.1.0/33'), isNull);
      expect(IpUtils.tryParseCidr('192.168.1.0/abc'), isNull);
      expect(IpUtils.tryParseCidr('/24'), isNull);
    });

    test('contains aralık içindeki adresleri tanır', () {
      final range = IpUtils.tryParseCidr('192.168.1.0/24')!;

      expect(range.contains('192.168.1.50'), isTrue);
      expect(range.contains('192.168.2.50'), isFalse);
      // Ağ adresi host aralığında değildir.
      expect(range.contains('192.168.1.0'), isFalse);
    });
  });

  group('Ağ maskesi', () {
    test('maskeyi prefix uzunluğuna çevirir', () {
      expect(IpUtils.maskToPrefixLength('255.255.255.0'), 24);
      expect(IpUtils.maskToPrefixLength('255.255.0.0'), 16);
      expect(IpUtils.maskToPrefixLength('255.255.255.252'), 30);
      expect(IpUtils.maskToPrefixLength('0.0.0.0'), 0);
    });

    test('bitişik olmayan maskeleri reddeder', () {
      // 255.0.255.0 geçerli bir ağ maskesi değildir.
      expect(IpUtils.maskToPrefixLength('255.0.255.0'), isNull);
    });
  });

  group('Adres sınıflandırma', () {
    test('RFC1918 özel adreslerini tanır', () {
      expect(IpUtils.isPrivate('10.1.2.3'), isTrue);
      expect(IpUtils.isPrivate('192.168.1.1'), isTrue);
      expect(IpUtils.isPrivate('172.16.0.1'), isTrue);
      expect(IpUtils.isPrivate('172.31.255.255'), isTrue);

      expect(IpUtils.isPrivate('172.15.0.1'), isFalse);
      expect(IpUtils.isPrivate('172.32.0.1'), isFalse);
      expect(IpUtils.isPrivate('8.8.8.8'), isFalse);
    });

    test('link-local adresleri tanır', () {
      expect(IpUtils.isLinkLocal('169.254.1.1'), isTrue);
      expect(IpUtils.isLinkLocal('192.168.1.1'), isFalse);
    });
  });

  group('Sıralama', () {
    test('IP adreslerini sayısal olarak sıralar', () {
      final addresses = [
        '192.168.1.10',
        '192.168.1.9',
        '192.168.1.100',
        '192.168.1.2',
      ]..sort(IpUtils.compareIps);

      // Alfabetik sıralama .10'u .9'dan önce koyardı.
      expect(addresses, [
        '192.168.1.2',
        '192.168.1.9',
        '192.168.1.10',
        '192.168.1.100',
      ]);
    });
  });
}
