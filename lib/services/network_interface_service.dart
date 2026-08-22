import 'dart:io';

import 'package:flutter/foundation.dart';

import '../utils/ip_utils.dart';
import 'netmask_reader.dart';

/// Taranabilir bir yerel ağ arayüzü.
@immutable
class LocalNetworkInterface {
  const LocalNetworkInterface({
    required this.name,
    required this.address,
    required this.prefixLength,
    required this.isVirtual,
  });

  final String name;
  final String address;
  final int prefixLength;

  /// Sanallaştırma yazılımlarının (VMware, VirtualBox, Hyper-V, WSL, Docker)
  /// oluşturduğu arayüz. Bunlar gerçek yerel ağa bağlı olmadığı için
  /// otomatik seçimde en sona düşürülür.
  final bool isVirtual;

  String get cidr => IpUtils.toCidrString(address, prefixLength);

  CidrRange? get range => IpUtils.tryParseCidr(cidr);

  /// Ağ geçidinin en olası adresi.
  ///
  /// Dart varsayılan ağ geçidini vermiyor. Ev ve küçük işletme ağlarının
  /// neredeyse tamamında router, subnet'in ilk kullanılabilir adresindedir
  /// (`192.168.1.0/24` için `192.168.1.1`). Bu bir tahmindir; router
  /// sınıflandırmasında tek başına değil, diğer sinyallerle birlikte
  /// puanlanır.
  String? get probableGateway {
    final hostRange = range;
    if (hostRange == null) return null;
    return IpUtils.formatIpv4(hostRange.firstHost);
  }

  String get displayLabel => '$name — $address/$prefixLength';

  @override
  bool operator ==(Object other) =>
      other is LocalNetworkInterface &&
      other.name == name &&
      other.address == address;

  @override
  int get hashCode => Object.hash(name, address);
}

/// Yerel ağ arayüzlerini listeler ve taranacak varsayılanı seçer.
///
/// Eski uygulama `NetworkInterface.list().first.addresses.first` kullanıyordu;
/// bu, VMware/VirtualBox/Hyper-V/WSL adaptörü olan makinelerde yanlış
/// subnet'in taranmasına yol açıyordu. Burada sanal adaptörler ayıklanır
/// ve gerçek ağ arayüzü önceliklendirilir.
class NetworkInterfaceService {
  NetworkInterfaceService({NetmaskReader? netmaskReader})
    : _netmaskReader = netmaskReader ?? NetmaskReader.forCurrentPlatform();

  /// Arayüzlerin gerçek ağ maskesini okuyan platform-özel okuyucu.
  final NetmaskReader _netmaskReader;

  /// İsminde bu ifadelerden biri geçen arayüzler sanal kabul edilir.
  static const _virtualNameHints = <String>[
    'vmware',
    'virtualbox',
    'vboxnet',
    'hyper-v',
    'vethernet',
    'wsl',
    'docker',
    'br-',
    'tailscale',
    'zerotier',
    'tap',
    'tun',
    'loopback',
    'utun',
    'bridge',
    'default switch',
  ];

  /// Sanal adaptörlerin sık kullandığı MAC OUI önekleri.
  static const _virtualMacPrefixes = <String>[
    '000569', // VMware
    '000C29', // VMware
    '001C14', // VMware
    '005056', // VMware
    '0A0027', // VirtualBox
    '080027', // VirtualBox
    '00155D', // Hyper-V
  ];

  /// Kullanılabilir tüm IPv4 arayüzlerini döndürür.
  ///
  /// Liste, taranmaya en uygun arayüz başta olacak şekilde sıralanır:
  /// önce fiziksel arayüzler, sonra sanal olanlar.
  Future<List<LocalNetworkInterface>> listInterfaces() async {
    final List<NetworkInterface> raw;
    try {
      raw = await NetworkInterface.list(
        includeLoopback: false,
        includeLinkLocal: false,
        type: InternetAddressType.IPv4,
      );
    } catch (e) {
      debugPrint('Ağ arayüzleri listelenemedi: $e');
      return const [];
    }

    // Dart arayüz maskesini vermediği için gerçek prefix uzunlukları işletim
    // sisteminden okunur. Okunamazsa (izin yok, komut yok) harita boştur ve
    // güvenli /24 varsayımına düşülür.
    final prefixByIp = await _netmaskReader.read();

    final interfaces = <LocalNetworkInterface>[];
    for (final iface in raw) {
      for (final addr in iface.addresses) {
        final ip = addr.address;
        // Link-local (169.254.x.x) adresler DHCP başarısız olduğunda atanır.
        if (IpUtils.isLinkLocal(ip)) continue;
        if (!IpUtils.isValidIpv4(ip)) continue;

        interfaces.add(
          LocalNetworkInterface(
            name: iface.name,
            address: ip,
            prefixLength: safePrefixLength(prefixByIp[ip]),
            isVirtual: _looksVirtual(iface.name),
          ),
        );
      }
    }

    interfaces.sort((a, b) {
      // Fiziksel arayüzler önce.
      if (a.isVirtual != b.isVirtual) return a.isVirtual ? 1 : -1;
      // Özel ağ adresleri önce (public IP'li arayüz taranmamalı).
      final aPrivate = IpUtils.isPrivate(a.address);
      final bPrivate = IpUtils.isPrivate(b.address);
      if (aPrivate != bPrivate) return aPrivate ? -1 : 1;
      return a.name.compareTo(b.name);
    });

    return interfaces;
  }

  /// Taranacak varsayılan arayüz. Hiç arayüz yoksa null.
  Future<LocalNetworkInterface?> defaultInterface() async {
    final interfaces = await listInterfaces();
    return interfaces.isEmpty ? null : interfaces.first;
  }

  /// Verilen MAC adresi bilinen bir sanallaştırma OUI'sine mi ait.
  ///
  /// Tarama sonuçlarında sanal makine adaptörlerini işaretlemek için kullanılır.
  static bool isVirtualMac(String mac) {
    final normalized = mac.replaceAll(RegExp(r'[:-]'), '').toUpperCase();
    if (normalized.length < 6) return false;
    final prefix = normalized.substring(0, 6);
    return _virtualMacPrefixes.contains(prefix);
  }

  static bool _looksVirtual(String name) {
    final lower = name.toLowerCase();
    return _virtualNameHints.any(lower.contains);
  }

  /// İşletim sisteminden bir maske okunamadığında kullanılan varsayılan.
  ///
  /// Ev ve küçük işletme ağlarının neredeyse tamamı /24 kullanır.
  static const int fallbackPrefix = 24;

  /// Otomatik taranacak en geniş ağ: /22 (1024 adres). Daha büyük ağlarda
  /// (daha küçük prefix) kaçak taramayı (ör. /16 = 65k adres) önlemek için
  /// varsayılana düşülür; kullanıcı Ayarlar'dan elle daha geniş CIDR girebilir.
  static const int minAutoPrefix = 22;

  /// Tespit edilen prefix uzunluğunu güvenli sınırlara oturtur.
  ///
  /// Tespit yoksa ya da geçersizse [fallbackPrefix] döner. Tespit edilen ağ
  /// [minAutoPrefix]'ten genişse (daha küçük prefix) otomatik olarak o kadar
  /// büyük bir aralık taranmaz; [fallbackPrefix]'e düşülür. Test edilebilirlik
  /// için public.
  @visibleForTesting
  static int safePrefixLength(int? detected) {
    if (detected == null || detected < 1 || detected > 32) {
      return fallbackPrefix;
    }
    if (detected < minAutoPrefix) return fallbackPrefix;
    return detected;
  }
}
