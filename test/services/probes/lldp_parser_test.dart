import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/services/probes/lldp_parser.dart';

/// Tek bir LLDP TLV'si kurar: üst 7 bit tür, alt 9 bit uzunluk.
List<int> _tlv(int type, List<int> value) {
  final header = (type << 9) | value.length;
  return [header >> 8, header & 0xFF, ...value];
}

/// Verilen TLV gövdesini bir LLDP Ethernet çerçevesine sarar (varsayılan
/// LLDP çok noktaya yayın hedefi + rastgele kaynak + EtherType 0x88CC).
Uint8List _frame(List<int> body, {bool vlanTagged = false}) {
  final header = <int>[
    0x01, 0x80, 0xC2, 0x00, 0x00, 0x0E, // hedef MAC (LLDP multicast)
    0x00, 0x01, 0x30, 0xF9, 0xAD, 0xA0, // kaynak MAC
    if (vlanTagged) ...[0x81, 0x00, 0x00, 0x0A], // 802.1Q etiketi, VLAN 10
    0x88, 0xCC, // EtherType = LLDP
  ];
  return Uint8List.fromList([...header, ...body, ..._tlv(0, const [])]);
}

/// Zengin ama gerçekçi bir switch komşusunun TLV gövdesi.
List<int> _switchBody() => [
  ..._tlv(1, [0x04, 0x00, 0x01, 0x30, 0xF9, 0xAD, 0xA0]), // Chassis: MAC
  ..._tlv(2, [0x05, ...'Gi0/1'.codeUnits]), // Port: arayüz adı
  ..._tlv(3, [0x00, 0x78]), // TTL = 120
  ..._tlv(4, 'Uplink to core'.codeUnits), // Port açıklaması
  ..._tlv(5, 'core-sw-01'.codeUnits), // Sistem adı
  ..._tlv(6, 'ExampleOS 1.2'.codeUnits), // Sistem açıklaması
  ..._tlv(7, [0x00, 0x14, 0x00, 0x04]), // Yetenek: destekli Bridge+Router,
  //                                        etkin yalnız Bridge
  ..._tlv(8, [
    0x05, 0x01, 192, 168, 1, 2, // addrStrLen=5, IPv4, 192.168.1.2
    0x02, 0, 0, 0, 1, 0x00, // arayüz alt tipi + numarası + OID (parser atlar)
  ]),
  ..._tlv(127, [0x00, 0x80, 0xC2, 0x01, 0x00, 0x0A]), // 802.1 Port VLAN = 10
];

void main() {
  group('LldpParser', () {
    test('zengin switch çerçevesinin tüm alanlarını çözer', () {
      final n = LldpParser.parse(_frame(_switchBody()));

      expect(n, isNotNull);
      expect(n!.protocol, L2DiscoveryProtocol.lldp);
      expect(n.chassisId, '00:01:30:f9:ad:a0');
      expect(n.portId, 'Gi0/1');
      expect(n.ttl, 120);
      expect(n.portDescription, 'Uplink to core');
      expect(n.systemName, 'core-sw-01');
      expect(n.systemDescription, 'ExampleOS 1.2');
      expect(n.managementIps, ['192.168.1.2']);
      expect(n.primaryIp, '192.168.1.2');
      expect(n.vlan, 10);
      expect(n.displayName, 'core-sw-01');
    });

    test('etkin yetenekler destekliyi geçersiz kılar (yalnız Bridge)', () {
      final n = LldpParser.parse(_frame(_switchBody()))!;
      // Destekli Bridge+Router olsa da etkin alan yalnız Bridge idi.
      expect(n.capabilities, {L2Capability.bridge});
      expect(n.isSwitch, isTrue);
      expect(n.isRouter, isFalse);
      expect(n.isAccessPoint, isFalse);
    });

    test('etkin alan sıfırsa destekli yeteneklere düşer', () {
      final body = [
        ..._tlv(1, [0x04, 0x00, 0x01, 0x30, 0xF9, 0xAD, 0xA0]),
        ..._tlv(2, [0x05, ...'Gi0/1'.codeUnits]),
        ..._tlv(3, [0x00, 0x78]),
        // Destekli Router+Bridge, etkin = 0 → destekliye düş.
        ..._tlv(7, [0x00, 0x14, 0x00, 0x00]),
      ];
      final n = LldpParser.parse(_frame(body))!;
      expect(n.capabilities, {L2Capability.bridge, L2Capability.router});
    });

    test('802.1Q VLAN etiketli çerçeveyi de çözer', () {
      final n = LldpParser.parse(_frame(_switchBody(), vlanTagged: true));
      expect(n, isNotNull);
      expect(n!.systemName, 'core-sw-01');
      expect(n.chassisId, '00:01:30:f9:ad:a0');
    });

    test('LLDP olmayan çerçeve null döner', () {
      // EtherType 0x0800 (IPv4).
      final frame = Uint8List.fromList([
        0x01, 0x80, 0xC2, 0x00, 0x00, 0x0E,
        0x00, 0x01, 0x30, 0xF9, 0xAD, 0xA0,
        0x08, 0x00, // IPv4
        0xDE, 0xAD, 0xBE, 0xEF,
      ]);
      expect(LldpParser.parse(frame), isNull);
    });

    test('çok kısa çerçeve null döner', () {
      expect(LldpParser.parse(Uint8List.fromList([0x01, 0x02, 0x03])), isNull);
    });

    test('kimlik taşımayan LLDP çerçevesi null döner', () {
      // Yalnız TTL; chassis/port/sysname yok.
      final n = LldpParser.parse(_frame(_tlv(3, [0x00, 0x78])));
      expect(n, isNull);
    });
  });
}
