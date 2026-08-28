import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/services/probes/l2_discovery_parser.dart';

// Basit LLDP çerçevesi (chassis MAC + sistem adı).
Uint8List _lldpFrame() {
  List<int> tlv(int type, List<int> v) {
    final h = (type << 9) | v.length;
    return [h >> 8, h & 0xFF, ...v];
  }

  return Uint8List.fromList([
    0x01,
    0x80,
    0xC2,
    0x00,
    0x00,
    0x0E,
    0x00,
    0x01,
    0x30,
    0xF9,
    0xAD,
    0xA0,
    0x88,
    0xCC,
    ...tlv(1, [0x04, 0x00, 0x01, 0x30, 0xF9, 0xAD, 0xA0]),
    ...tlv(5, 'sw-1'.codeUnits),
    ...tlv(3, [0x00, 0x78]),
    ...tlv(0, const []),
  ]);
}

// Basit CDP çerçevesi (device ID).
Uint8List _cdpFrame() {
  List<int> tlv(int type, List<int> v) {
    final len = v.length + 4;
    return [type >> 8, type & 0xFF, len >> 8, len & 0xFF, ...v];
  }

  return Uint8List.fromList([
    0x01,
    0x00,
    0x0C,
    0xCC,
    0xCC,
    0xCC,
    0x00,
    0x1A,
    0x2B,
    0x3C,
    0x4D,
    0x5E,
    0x01,
    0x2C,
    0xAA,
    0xAA,
    0x03,
    0x00,
    0x00,
    0x0C,
    0x20,
    0x00,
    0x02,
    0xB4,
    0x00,
    0x00,
    ...tlv(0x0001, 'rtr-1'.codeUnits),
    ...tlv(0x0006, 'cisco'.codeUnits),
  ]);
}

void main() {
  group('L2DiscoveryParser', () {
    test('LLDP çerçevesini LLDP olarak çözer', () {
      final n = L2DiscoveryParser.parse(_lldpFrame());
      expect(n?.protocol, L2DiscoveryProtocol.lldp);
      expect(n?.systemName, 'sw-1');
    });

    test('CDP çerçevesini CDP olarak çözer', () {
      final n = L2DiscoveryParser.parse(_cdpFrame());
      expect(n?.protocol, L2DiscoveryProtocol.cdp);
      expect(n?.systemName, 'rtr-1');
    });

    test('tanınmayan çerçeve null döner', () {
      final junk = Uint8List.fromList(List.filled(64, 0x00));
      expect(L2DiscoveryParser.parse(junk), isNull);
    });
  });
}
