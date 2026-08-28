import 'dart:convert';
import 'dart:typed_data';

import '../../models/l2_neighbor.dart';

/// Ham bir Ethernet çerçevesinden CDP (Cisco Discovery Protocol) bilgisini
/// çözer.
///
/// CDP, 802.3 + LLC/SNAP (OUI 00-00-0C, protokol 0x2000) içinde taşınır.
/// Girdi tam Ethernet çerçevesidir; CDP değilse `null` döner. Pure-Dart ve
/// yakalama katmanından bağımsız test edilebilir.
class CdpParser {
  const CdpParser._();

  static const int _ethertypeVlan = 0x8100;
  static const int _snapProtocolCdp = 0x2000;

  // CDP TLV türleri.
  static const int _tlvDeviceId = 0x0001;
  static const int _tlvAddresses = 0x0002;
  static const int _tlvPortId = 0x0003;
  static const int _tlvCapabilities = 0x0004;
  static const int _tlvSoftwareVersion = 0x0005;
  static const int _tlvPlatform = 0x0006;
  static const int _tlvNativeVlan = 0x000A;

  /// [frame] CDP ise komşuyu, değilse `null` döner.
  static L2Neighbor? parse(Uint8List frame) {
    if (frame.length < 26) return null;

    // 802.1Q VLAN etiketi LLC/SNAP'i 4 bayt kaydırır.
    var llcStart = 14;
    final maybeVlan = (frame[12] << 8) | frame[13];
    if (maybeVlan == _ethertypeVlan) llcStart = 18;

    // LLC (AA AA 03) + SNAP (OUI 00 00 0C + protokol 0x2000) doğrulaması.
    if (llcStart + 8 > frame.length) return null;
    final isLlcSnap =
        frame[llcStart] == 0xAA &&
        frame[llcStart + 1] == 0xAA &&
        frame[llcStart + 2] == 0x03;
    final isCiscoOui =
        frame[llcStart + 3] == 0x00 &&
        frame[llcStart + 4] == 0x00 &&
        frame[llcStart + 5] == 0x0C;
    final snapProtocol = (frame[llcStart + 6] << 8) | frame[llcStart + 7];
    if (!isLlcSnap || !isCiscoOui || snapProtocol != _snapProtocolCdp) {
      return null;
    }

    // CDP başlığı: sürüm(1) + TTL(1) + sağlama(2); ardından TLV'ler.
    final headerStart = llcStart + 8;
    if (headerStart + 4 > frame.length) return null;
    final ttl = frame[headerStart + 1];
    var pos = headerStart + 4;

    String? deviceId;
    String? portId;
    String? platform;
    String? softwareVersion;
    var capabilities = <L2Capability>{};
    final managementIps = <String>[];
    int? vlan;

    while (pos + 4 <= frame.length) {
      final type = (frame[pos] << 8) | frame[pos + 1];
      final length = (frame[pos + 2] << 8) | frame[pos + 3];
      // Uzunluk 4 baytlık başlığı da içerir; tutarsızsa dur.
      if (length < 4 || pos + length > frame.length) break;
      final value = Uint8List.sublistView(frame, pos + 4, pos + length);
      pos += length;

      switch (type) {
        case _tlvDeviceId:
          deviceId = _decodeString(value);
          break;
        case _tlvPortId:
          portId = _decodeString(value);
          break;
        case _tlvPlatform:
          platform = _decodeString(value);
          break;
        case _tlvSoftwareVersion:
          softwareVersion = _decodeString(value);
          break;
        case _tlvCapabilities:
          capabilities = _parseCapabilities(value);
          break;
        case _tlvNativeVlan:
          if (value.length >= 2) vlan = (value[0] << 8) | value[1];
          break;
        case _tlvAddresses:
          managementIps.addAll(_parseAddresses(value));
          break;
      }
    }

    if (deviceId == null && platform == null && portId == null) return null;

    return L2Neighbor(
      protocol: L2DiscoveryProtocol.cdp,
      chassisId: deviceId,
      portId: portId,
      systemName: deviceId,
      systemDescription: softwareVersion,
      platform: platform,
      capabilities: capabilities,
      managementIps: managementIps,
      vlan: vlan,
      ttl: ttl,
    );
  }

  /// CDP Capabilities (4 bayt) → ortak yetenek kümesi.
  static Set<L2Capability> _parseCapabilities(Uint8List value) {
    if (value.length < 4) return const {};
    final bits =
        (value[0] << 24) | (value[1] << 16) | (value[2] << 8) | value[3];
    final caps = <L2Capability>{};
    if (bits & 0x01 != 0) caps.add(L2Capability.router);
    // Transparan köprü / source-route köprü / switch → hepsi "bridge".
    if (bits & 0x02 != 0) caps.add(L2Capability.bridge);
    if (bits & 0x04 != 0) caps.add(L2Capability.bridge);
    if (bits & 0x08 != 0) caps.add(L2Capability.bridge);
    if (bits & 0x10 != 0) caps.add(L2Capability.host);
    if (bits & 0x40 != 0) caps.add(L2Capability.repeater);
    return caps;
  }

  /// CDP Addresses TLV → IPv4/IPv6 dizeleri.
  ///
  /// Yapı: adet(4) + her adres için { protokol tipi(1), protokol uzunluğu(1),
  /// protokol(n), adres uzunluğu(2), adres(m) }.
  static List<String> _parseAddresses(Uint8List value) {
    final ips = <String>[];
    if (value.length < 4) return ips;
    final count =
        (value[0] << 24) | (value[1] << 16) | (value[2] << 8) | value[3];
    var pos = 4;
    for (var i = 0; i < count; i++) {
      if (pos + 2 > value.length) break;
      pos += 1; // protokol tipi
      final protoLen = value[pos];
      pos += 1;
      pos += protoLen; // protokol (ör. IPv4 için 0xCC)
      if (pos + 2 > value.length) break;
      final addrLen = (value[pos] << 8) | value[pos + 1];
      pos += 2;
      if (pos + addrLen > value.length) break;
      final addr = Uint8List.sublistView(value, pos, pos + addrLen);
      pos += addrLen;
      if (addrLen == 4) {
        ips.add(addr.join('.'));
      } else if (addrLen == 16) {
        ips.add(_formatIpv6(addr));
      }
    }
    return ips;
  }

  static String _formatIpv6(Uint8List bytes) {
    final groups = <String>[];
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      groups.add(((bytes[i] << 8) | bytes[i + 1]).toRadixString(16));
    }
    return groups.join(':');
  }

  static String? _decodeString(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    final text = utf8.decode(bytes, allowMalformed: true);
    final cleaned = text.replaceAll(RegExp(r'\x00+$'), '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}
