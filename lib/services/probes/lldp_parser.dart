import 'dart:convert';
import 'dart:typed_data';

import '../../models/l2_neighbor.dart';

/// Ham bir Ethernet çerçevesinden LLDP (IEEE 802.1AB) bilgisini çözer.
///
/// Girdi, yakalama katmanının (pcap) verdiği **tam Ethernet çerçevesidir**
/// (hedef/kaynak MAC + EtherType + LLDPDU). Çerçeve LLDP değilse `null` döner.
/// Tümüyle pure-Dart ve saf fonksiyonel; yakalama katmanından bağımsız test
/// edilebilir.
class LldpParser {
  const LldpParser._();

  static const int _ethertypeLldp = 0x88CC;
  static const int _ethertypeVlan = 0x8100;

  // LLDP TLV türleri (IEEE 802.1AB-2016 §8.5).
  static const int _tlvEnd = 0;
  static const int _tlvChassisId = 1;
  static const int _tlvPortId = 2;
  static const int _tlvTtl = 3;
  static const int _tlvPortDescription = 4;
  static const int _tlvSystemName = 5;
  static const int _tlvSystemDescription = 6;
  static const int _tlvSystemCapabilities = 7;
  static const int _tlvManagementAddress = 8;
  static const int _tlvOrgSpecific = 127;

  /// [frame] LLDP ise komşuyu, değilse `null` döner.
  static L2Neighbor? parse(Uint8List frame) {
    if (frame.length < 14) return null;

    // EtherType offset 12; 802.1Q VLAN etiketi varsa 4 bayt kayar.
    var etherType = (frame[12] << 8) | frame[13];
    var payloadStart = 14;
    if (etherType == _ethertypeVlan && frame.length >= 18) {
      etherType = (frame[16] << 8) | frame[17];
      payloadStart = 18;
    }
    if (etherType != _ethertypeLldp) return null;

    String? chassisId;
    String? portId;
    String? portDescription;
    String? systemName;
    String? systemDescription;
    var capabilities = <L2Capability>{};
    final managementIps = <String>[];
    int? vlan;
    int? ttl;

    var pos = payloadStart;
    while (pos + 2 <= frame.length) {
      final header = (frame[pos] << 8) | frame[pos + 1];
      final type = header >> 9; // üst 7 bit
      final length = header & 0x1FF; // alt 9 bit
      pos += 2;
      if (type == _tlvEnd) break;
      if (pos + length > frame.length) break; // bozuk/eksik çerçeve
      final value = Uint8List.sublistView(frame, pos, pos + length);
      pos += length;

      switch (type) {
        case _tlvChassisId:
          chassisId = _formatId(value, isChassis: true);
          break;
        case _tlvPortId:
          portId = _formatId(value, isChassis: false);
          break;
        case _tlvTtl:
          if (value.length >= 2) ttl = (value[0] << 8) | value[1];
          break;
        case _tlvPortDescription:
          portDescription = _decodeString(value);
          break;
        case _tlvSystemName:
          systemName = _decodeString(value);
          break;
        case _tlvSystemDescription:
          systemDescription = _decodeString(value);
          break;
        case _tlvSystemCapabilities:
          capabilities = _parseCapabilities(value);
          break;
        case _tlvManagementAddress:
          final ip = _parseManagementAddress(value);
          if (ip != null && !managementIps.contains(ip)) {
            managementIps.add(ip);
          }
          break;
        case _tlvOrgSpecific:
          vlan ??= _parsePortVlan(value);
          break;
      }
    }

    // En azından bir kimlik yakalayamadıysak bu işe yaramaz bir çerçevedir.
    if (chassisId == null && systemName == null && portId == null) return null;

    return L2Neighbor(
      protocol: L2DiscoveryProtocol.lldp,
      chassisId: chassisId,
      portId: portId,
      portDescription: portDescription,
      systemName: systemName,
      systemDescription: systemDescription,
      capabilities: capabilities,
      managementIps: managementIps,
      vlan: vlan,
      ttl: ttl,
    );
  }

  /// Chassis/Port ID değerini alt tipe göre biçimler (MAC / IP / metin).
  static String? _formatId(Uint8List value, {required bool isChassis}) {
    if (value.isEmpty) return null;
    final subtype = value[0];
    final data = Uint8List.sublistView(value, 1);
    // Chassis subtype 4 ve Port subtype 3 = MAC adresi.
    final isMac = isChassis ? subtype == 4 : subtype == 3;
    // Chassis subtype 5 ve Port subtype 4 = ağ adresi.
    final isNetworkAddress = isChassis ? subtype == 5 : subtype == 4;

    if (isMac && data.length == 6) return _formatMac(data);
    if (isNetworkAddress && data.isNotEmpty) {
      final ip = _formatNetworkAddress(data);
      if (ip != null) return ip;
    }
    return _decodeString(data);
  }

  /// LLDP System Capabilities TLV → yetenek kümesi. "Enabled" alanı sıfır
  /// değilse etkin rol, değilse desteklenen roller kullanılır.
  static Set<L2Capability> _parseCapabilities(Uint8List value) {
    if (value.length < 4) return const {};
    final supported = (value[0] << 8) | value[1];
    final enabled = (value[2] << 8) | value[3];
    final bits = enabled != 0 ? enabled : supported;

    final caps = <L2Capability>{};
    if (bits & 0x01 != 0) caps.add(L2Capability.other);
    if (bits & 0x02 != 0) caps.add(L2Capability.repeater);
    if (bits & 0x04 != 0) caps.add(L2Capability.bridge);
    if (bits & 0x08 != 0) caps.add(L2Capability.wlanAccessPoint);
    if (bits & 0x10 != 0) caps.add(L2Capability.router);
    if (bits & 0x20 != 0) caps.add(L2Capability.telephone);
    if (bits & 0x40 != 0) caps.add(L2Capability.docsis);
    if (bits & 0x80 != 0) caps.add(L2Capability.stationOnly);
    return caps;
  }

  /// Management Address TLV → IPv4/IPv6 dizesi (yalnız adres kısmı).
  static String? _parseManagementAddress(Uint8List value) {
    if (value.length < 2) return null;
    final addrStrLen = value[0]; // (adres alt tipi + adres) uzunluğu
    if (addrStrLen < 1 || 1 + addrStrLen > value.length) return null;
    final addrSubtype = value[1];
    final addrLen = addrStrLen - 1;
    if (2 + addrLen > value.length) return null;
    final addr = Uint8List.sublistView(value, 2, 2 + addrLen);
    if (addrSubtype == 1 && addrLen == 4) return _formatIpv4(addr);
    if (addrSubtype == 2 && addrLen == 16) return _formatIpv6(addr);
    return null;
  }

  /// Organizasyona özel TLV içinden IEEE 802.1 Port VLAN ID (subtype 1).
  static int? _parsePortVlan(Uint8List value) {
    if (value.length < 6) return null;
    final isIeee8021 = value[0] == 0x00 && value[1] == 0x80 && value[2] == 0xC2;
    final subtype = value[3];
    if (isIeee8021 && subtype == 1) return (value[4] << 8) | value[5];
    return null;
  }

  /// Alt tip = ağ adresi ise ilk bayt adres ailesini verir (1=IPv4, 2=IPv6).
  static String? _formatNetworkAddress(Uint8List data) {
    final family = data[0];
    final addr = Uint8List.sublistView(data, 1);
    if (family == 1 && addr.length == 4) return _formatIpv4(addr);
    if (family == 2 && addr.length == 16) return _formatIpv6(addr);
    return null;
  }

  static String _formatMac(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(':');

  static String _formatIpv4(Uint8List bytes) => bytes.join('.');

  static String _formatIpv6(Uint8List bytes) {
    final groups = <String>[];
    for (var i = 0; i + 1 < bytes.length; i += 2) {
      groups.add(((bytes[i] << 8) | bytes[i + 1]).toRadixString(16));
    }
    return groups.join(':');
  }

  /// UTF-8/ASCII metni çözer, sondaki null ve boşlukları temizler.
  static String? _decodeString(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    final cleaned = text.replaceAll(RegExp(r'\x00+$'), '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }
}
