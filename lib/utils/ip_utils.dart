import 'package:flutter/foundation.dart';

/// IPv4 adres ve CIDR aralığı hesaplamaları.
class IpUtils {
  const IpUtils._();

  static final _ipv4Regex = RegExp(
    r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$',
  );

  /// Geçerli bir IPv4 adresi mi.
  static bool isValidIpv4(String value) => tryParseIpv4(value) != null;

  /// `192.168.1.10` -> `3232235786`. Geçersizse null.
  static int? tryParseIpv4(String value) {
    final match = _ipv4Regex.firstMatch(value.trim());
    if (match == null) return null;

    var result = 0;
    for (var i = 1; i <= 4; i++) {
      final octet = int.parse(match.group(i)!);
      if (octet > 255) return null;
      result = (result << 8) | octet;
    }
    return result;
  }

  /// `3232235786` -> `192.168.1.10`.
  static String formatIpv4(int value) {
    return '${(value >> 24) & 0xFF}.${(value >> 16) & 0xFF}'
        '.${(value >> 8) & 0xFF}.${value & 0xFF}';
  }

  /// `24` -> `255.255.255.0`.
  static String prefixToMask(int prefixLength) => formatIpv4(
    prefixLength <= 0 ? 0 : (0xFFFFFFFF << (32 - prefixLength)) & 0xFFFFFFFF,
  );

  /// `255.255.255.0` -> `24`. Bitişik olmayan maskeler için null döner.
  static int? maskToPrefixLength(String mask) {
    final value = tryParseIpv4(mask);
    if (value == null) return null;

    var prefix = 0;
    var seenZero = false;
    for (var i = 31; i >= 0; i--) {
      final bit = (value >> i) & 1;
      if (bit == 1) {
        // 0'dan sonra tekrar 1 gelmesi geçersiz bir maskedir.
        if (seenZero) return null;
        prefix++;
      } else {
        seenZero = true;
      }
    }
    return prefix;
  }

  /// `192.168.1.0/24` gibi bir CIDR ifadesini taranabilir host listesine çevirir.
  ///
  /// Ağ adresi ve yayın adresi listeye dahil edilmez. /31 ve /32 için
  /// (noktadan noktaya bağlantılar) adreslerin tamamı döndürülür.
  ///
  /// [maxHosts] üzerindeki aralıklar reddedilir — /8 taraması 16 milyon
  /// adres demektir ve pratikte kullanılamaz.
  static CidrRange? tryParseCidr(String cidr, {int maxHosts = 65536}) {
    final parts = cidr.trim().split('/');
    if (parts.length != 2) return null;

    final base = tryParseIpv4(parts[0]);
    final prefix = int.tryParse(parts[1]);
    if (base == null || prefix == null) return null;
    if (prefix < 0 || prefix > 32) return null;

    final hostBits = 32 - prefix;
    // 1 << 32 Dart'ta 64-bit int'te güvenli; JS hedefinde değil, ama
    // bu uygulama yalnızca native platformlarda çalışıyor.
    final blockSize = 1 << hostBits;
    if (blockSize > maxHosts) return null;

    final mask = hostBits == 32 ? 0 : (0xFFFFFFFF << hostBits) & 0xFFFFFFFF;
    final network = base & mask;

    final int first;
    final int last;
    if (prefix >= 31) {
      first = network;
      last = network + blockSize - 1;
    } else {
      first = network + 1;
      last = network + blockSize - 2;
    }

    return CidrRange(
      network: network,
      prefixLength: prefix,
      firstHost: first,
      lastHost: last,
    );
  }

  /// `192.168.1.10` ve prefix 24 -> `192.168.1.0/24`.
  static String toCidrString(String ip, int prefixLength) {
    final value = tryParseIpv4(ip);
    if (value == null) return '$ip/$prefixLength';
    final hostBits = 32 - prefixLength;
    final mask = hostBits >= 32 ? 0 : (0xFFFFFFFF << hostBits) & 0xFFFFFFFF;
    return '${formatIpv4(value & mask)}/$prefixLength';
  }

  /// Adresin RFC1918 özel ağ aralığında olup olmadığı.
  static bool isPrivate(String ip) {
    final value = tryParseIpv4(ip);
    if (value == null) return false;
    final a = (value >> 24) & 0xFF;
    final b = (value >> 16) & 0xFF;
    if (a == 10) return true;
    if (a == 192 && b == 168) return true;
    if (a == 172 && b >= 16 && b <= 31) return true;
    return false;
  }

  /// Adresin link-local (169.254.x.x) olup olmadığı.
  ///
  /// Bu adresler DHCP'ye ulaşılamadığında atanır ve taranmaları anlamsızdır.
  static bool isLinkLocal(String ip) {
    final value = tryParseIpv4(ip);
    if (value == null) return false;
    return ((value >> 24) & 0xFF) == 169 && ((value >> 16) & 0xFF) == 254;
  }

  /// IP adreslerini sayısal sıraya göre karşılaştırır.
  ///
  /// Alfabetik sıralama `192.168.1.10`'u `192.168.1.9`'dan önce koyar;
  /// bu karşılaştırıcı doğru sırayı verir.
  static int compareIps(String a, String b) {
    final left = tryParseIpv4(a);
    final right = tryParseIpv4(b);
    if (left == null || right == null) return a.compareTo(b);
    return left.compareTo(right);
  }
}

/// Taranabilir bir IPv4 aralığı.
@immutable
class CidrRange {
  const CidrRange({
    required this.network,
    required this.prefixLength,
    required this.firstHost,
    required this.lastHost,
  });

  final int network;
  final int prefixLength;
  final int firstHost;
  final int lastHost;

  int get hostCount => lastHost - firstHost + 1;

  String get label => '${IpUtils.formatIpv4(network)}/$prefixLength';

  /// Aralıktaki tüm host adreslerini sırayla üretir.
  Iterable<String> hosts() sync* {
    for (var value = firstHost; value <= lastHost; value++) {
      yield IpUtils.formatIpv4(value);
    }
  }

  bool contains(String ip) {
    final value = IpUtils.tryParseIpv4(ip);
    if (value == null) return false;
    return value >= firstHost && value <= lastHost;
  }

  @override
  bool operator ==(Object other) =>
      other is CidrRange &&
      other.network == network &&
      other.prefixLength == prefixLength;

  @override
  int get hashCode => Object.hash(network, prefixLength);

  @override
  String toString() => label;
}
