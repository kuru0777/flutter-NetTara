import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/arp/arp_table_reader.dart';

void main() {
  group('WindowsArpTableReader', () {
    const reader = WindowsArpTableReader();

    test('İngilizce çıktıyı ayrıştırır', () {
      const output = '''
Interface: 192.168.1.34 --- 0x5
  Internet Address      Physical Address      Type
  192.168.1.1           a0-b1-c2-d3-e4-f5     dynamic
  192.168.1.64          00-1e-c9-11-22-33     static
  192.168.1.255         ff-ff-ff-ff-ff-ff     static
''';

      final entries = reader.parse(output).where((e) => e.isReal).toList();

      expect(entries, hasLength(2));
      expect(entries[0].ip, '192.168.1.1');
      expect(entries[0].mac, 'a0:b1:c2:d3:e4:f5');
      expect(entries[0].type, ArpEntryType.dynamic);
      expect(entries[1].type, ArpEntryType.static);
    });

    test('Türkçe Windows çıktısını ayrıştırır', () {
      const output = '''
Arabirim: 192.168.1.34 --- 0x5
  Internet Adresi       Fiziksel Adres        Tür
  192.168.1.1           a0-b1-c2-d3-e4-f5     dinamik
  192.168.1.5           00-1e-c9-11-22-33     statik
''';

      final entries = reader.parse(output);

      expect(entries, hasLength(2));
      expect(entries[0].type, ArpEntryType.dynamic);
      expect(entries[1].type, ArpEntryType.static);
    });

    test('yayın ve çok-noktaya-yayın girdilerini eler', () {
      const output = '''
  192.168.1.255         ff-ff-ff-ff-ff-ff     static
  224.0.0.22            01-00-5e-00-00-16     static
  239.255.255.250       01-00-5e-7f-ff-fa     static
''';

      final real = reader.parse(output).where((e) => e.isReal);

      expect(real, isEmpty);
    });

    test('CRLF satır sonlarını işler', () {
      const output =
          '  192.168.1.1           a0-b1-c2-d3-e4-f5     dynamic\r\n'
          '  192.168.1.2           a0-b1-c2-d3-e4-f6     dynamic\r\n';

      expect(reader.parse(output), hasLength(2));
    });
  });

  group('BsdArpTableReader', () {
    const reader = BsdArpTableReader();

    test('macOS çıktısını ayrıştırır', () {
      const output = '''
? (192.168.1.1) at a0:b1:c2:d3:e4:f5 on en0 ifscope [ethernet]
? (192.168.1.64) at 0:1e:c9:1:2:3 on en0 permanent [ethernet]
''';

      final entries = reader.parse(output);

      expect(entries, hasLength(2));
      expect(entries[0].ip, '192.168.1.1');
      expect(entries[0].type, ArpEntryType.dynamic);
      expect(entries[1].type, ArpEntryType.static);
    });

    test('kısaltılmış sekizlileri sıfırla doldurur', () {
      const output = '? (192.168.1.64) at 0:1e:c9:1:2:3 on en0 [ethernet]';

      final entries = reader.parse(output);

      // BSD baştaki sıfırları atar; normalize edilmiş hali beklenir.
      expect(entries.single.mac, '00:1e:c9:01:02:03');
    });
  });

  group('LinuxArpTableReader', () {
    const reader = LinuxArpTableReader();

    test('ip neigh çıktısını ayrıştırır', () {
      const output = '''
192.168.1.1 dev eth0 lladdr a0:b1:c2:d3:e4:f5 REACHABLE
192.168.1.64 dev eth0 lladdr 00:1e:c9:11:22:33 PERMANENT
192.168.1.99 dev eth0  FAILED
''';

      final entries = reader.parse(output);

      expect(entries, hasLength(2));
      expect(entries[0].type, ArpEntryType.dynamic);
      expect(entries[1].type, ArpEntryType.static);
    });

    test('FAILED ve INCOMPLETE girdilerini atlar', () {
      const output = '''
192.168.1.98 dev eth0 lladdr 00:00:00:00:00:00 INCOMPLETE
192.168.1.99 dev eth0 lladdr a0:b1:c2:d3:e4:f5 FAILED
''';

      expect(reader.parse(output), isEmpty);
    });

    test('arp -an yedek biçimini ayrıştırır', () {
      const output = '? (192.168.1.1) at a0:b1:c2:d3:e4:f5 [ether] on eth0';

      final entries = reader.parse(output);

      expect(entries.single.ip, '192.168.1.1');
      expect(entries.single.mac, 'a0:b1:c2:d3:e4:f5');
    });
  });

  group('UnsupportedArpTableReader', () {
    test('desteklenmediğini bildirir ve boş liste döner', () async {
      const reader = UnsupportedArpTableReader();

      expect(reader.isSupported, isFalse);
      expect(reader.unsupportedReason, isNotNull);
      expect(await reader.read(), isEmpty);
    });
  });
}
