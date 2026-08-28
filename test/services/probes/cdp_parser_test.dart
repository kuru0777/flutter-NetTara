import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/services/probes/cdp_parser.dart';

/// Tek bir CDP TLV'si: tür(2) + uzunluk(2, 4 baytlık başlık dahil) + değer.
List<int> _tlv(int type, List<int> value) {
  final length = value.length + 4;
  return [type >> 8, type & 0xFF, length >> 8, length & 0xFF, ...value];
}

/// TLV gövdesini bir CDP (802.3 + LLC/SNAP) çerçevesine sarar.
Uint8List _frame(List<int> body, {bool vlanTagged = false}) {
  return Uint8List.fromList([
    0x01, 0x00, 0x0C, 0xCC, 0xCC, 0xCC, // hedef MAC (CDP multicast)
    0x00, 0x1A, 0x2B, 0x3C, 0x4D, 0x5E, // kaynak MAC
    if (vlanTagged) ...[0x81, 0x00, 0x00, 0x0A], // 802.1Q, VLAN 10
    0x01, 0x2C, // 802.3 uzunluk alanı (parser SNAP ile bulur)
    0xAA, 0xAA, 0x03, // LLC
    0x00, 0x00, 0x0C, 0x20, 0x00, // SNAP: OUI 00-00-0C + protokol 0x2000 (CDP)
    0x02, 0xB4, 0x00, 0x00, // CDP başlığı: sürüm, TTL=180, sağlama
    ...body,
  ]);
}

List<int> _switchBody() => [
  ..._tlv(0x0001, 'Switch-A.example.com'.codeUnits), // Device ID
  ..._tlv(0x0002, [
    0, 0, 0, 1, // adet = 1
    0x01, 0x01, 0xCC, // protokol tipi(NLPID) + uzunluk + 0xCC (IPv4)
    0x00, 0x04, 10, 0, 0, 1, // adres uzunluğu 4 + 10.0.0.1
  ]),
  ..._tlv(0x0003, 'GigabitEthernet0/1'.codeUnits), // Port ID
  ..._tlv(0x0004, [0x00, 0x00, 0x00, 0x08]), // Capabilities: Switch
  ..._tlv(0x0005, 'Cisco IOS 15.0'.codeUnits), // Software Version
  ..._tlv(0x0006, 'cisco WS-C2960-24TT-L'.codeUnits), // Platform
  ..._tlv(0x000A, [0x00, 0x01]), // Native VLAN = 1
];

void main() {
  group('CdpParser', () {
    test('zengin switch çerçevesinin tüm alanlarını çözer', () {
      final n = CdpParser.parse(_frame(_switchBody()));

      expect(n, isNotNull);
      expect(n!.protocol, L2DiscoveryProtocol.cdp);
      expect(n.systemName, 'Switch-A.example.com');
      expect(n.chassisId, 'Switch-A.example.com');
      expect(n.portId, 'GigabitEthernet0/1');
      expect(n.platform, 'cisco WS-C2960-24TT-L');
      expect(n.systemDescription, 'Cisco IOS 15.0');
      expect(n.managementIps, ['10.0.0.1']);
      expect(n.primaryIp, '10.0.0.1');
      expect(n.vlan, 1);
      expect(n.ttl, 180);
      expect(n.displayName, 'Switch-A.example.com');
    });

    test('Switch yeteneği bridge olarak eşlenir', () {
      final n = CdpParser.parse(_frame(_switchBody()))!;
      expect(n.capabilities, {L2Capability.bridge});
      expect(n.isSwitch, isTrue);
      expect(n.isRouter, isFalse);
    });

    test('Router+Switch birlikte gelirse ikisi de eşlenir', () {
      final body = [
        ..._tlv(0x0001, 'gw'.codeUnits),
        ..._tlv(0x0004, [0x00, 0x00, 0x00, 0x09]), // Router(0x01)+Switch(0x08)
      ];
      final n = CdpParser.parse(_frame(body))!;
      expect(n.capabilities, {L2Capability.router, L2Capability.bridge});
      expect(n.isRouter, isTrue);
      expect(n.isSwitch, isTrue);
    });

    test('802.1Q VLAN etiketli CDP çerçevesini de çözer', () {
      final n = CdpParser.parse(_frame(_switchBody(), vlanTagged: true));
      expect(n, isNotNull);
      expect(n!.systemName, 'Switch-A.example.com');
      expect(n.portId, 'GigabitEthernet0/1');
    });

    test('SNAP protokolü CDP değilse null döner', () {
      final frame = _frame(_switchBody());
      // SNAP protokol alanını (offset 20-21) bozarak 0x2000 olmaktan çıkar.
      frame[20] = 0x08;
      frame[21] = 0x00;
      expect(CdpParser.parse(frame), isNull);
    });

    test('çok kısa çerçeve null döner', () {
      expect(CdpParser.parse(Uint8List.fromList([0x01, 0x00, 0x0C])), isNull);
    });
  });
}
