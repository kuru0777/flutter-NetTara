import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:process_run/process_run.dart';

/// İşletim sisteminden ağ arayüzlerinin **gerçek** ağ maskesini (prefix
/// uzunluğu) okuyan soyutlama.
///
/// Dart'ın `NetworkInterface` API'si maskeyi vermez; bu yüzden eskiden tüm
/// ağlar /24 varsayılıyordu ve /16, /23, /25 gibi ağlar yanlış aralıkta
/// taranıyordu. Her platformun komut çıktısı farklı olduğundan ayrıştırma
/// platforma özel alt sınıflara devredilir; [NetmaskReader.forCurrentPlatform]
/// doğru implementasyonu seçer.
///
/// Komut çalışmazsa (izin yok, komut bulunamadı) boş harita döner ve çağıran
/// güvenli /24 varsayımına geri döner — bu bilgi tamamlayıcıdır, taramayı
/// çökertmemelidir.
abstract class NetmaskReader {
  const NetmaskReader();

  /// Çalışılan platform için uygun okuyucuyu döndürür.
  factory NetmaskReader.forCurrentPlatform() {
    if (Platform.isWindows) return const WindowsNetmaskReader();
    if (Platform.isMacOS || Platform.isIOS) return const BsdNetmaskReader();
    if (Platform.isLinux || Platform.isAndroid) {
      return const LinuxNetmaskReader();
    }
    return const UnsupportedNetmaskReader();
  }

  bool get isSupported => true;

  /// Çalıştırılacak komut ve argümanları.
  @protected
  List<String> get command;

  /// Komut çıktısını `IP -> prefix uzunluğu` haritasına çevirir.
  /// Test edilebilirlik için public.
  @visibleForTesting
  Map<String, int> parse(String output);

  /// Arayüz adreslerinin prefix uzunluklarını okur. Komut çalışmazsa boş
  /// harita döner.
  Future<Map<String, int>> read() async {
    if (!isSupported) return const {};
    try {
      final shell = Shell(verbose: false, throwOnError: false);
      // Zaman aşımı şart: bu okuma açılıştaki arayüz keşfini kilitler
      // (ARP okumasının aksine tarama-içi opsiyonel değil). Wedged bir ağ
      // adaptöründe komut hiç dönmezse zaman aşımı devreye girip boş harita
      // döndürür ve güvenli /24 varsayımına düşülür — arayüz seçici asılmaz.
      final results = await shell
          .run(command.join(' '))
          .timeout(const Duration(seconds: 4));
      final output = results.map((r) => r.outText).join('\n');
      return parse(output);
    } catch (e) {
      debugPrint('Ağ maskesi okunamadı (${Platform.operatingSystem}): $e');
      return const {};
    }
  }

  /// Noktalı (255.255.255.0) ya da 32-bit tam sayı maskeden prefix uzunluğu.
  ///
  /// Yalnızca **bitişik** (soldan sağa dolu) maskeleri geçerli sayar; bozuk
  /// bir maske (ör. 255.0.255.0) null döner. Test edilebilirlik için public.
  @visibleForTesting
  static int? prefixFromMask(int mask) {
    if (mask < 0 || mask > 0xFFFFFFFF) return null;
    // Bitişiklik kontrolü: maskenin tersi +1, 2'nin kuvveti olmalı.
    // (Bitişik bir maskenin ardından yalnızca sıfırlar gelir.)
    final inverted = (~mask) & 0xFFFFFFFF;
    if ((inverted & (inverted + 1)) != 0) return null;
    var count = 0;
    var m = mask & 0xFFFFFFFF;
    while (m != 0) {
      count += m & 1;
      m >>= 1;
    }
    return count;
  }

  /// `255.255.255.0` gibi noktalı maskeyi 32-bit tam sayıya çevirir.
  @visibleForTesting
  static int? maskToInt(String dotted) {
    final parts = dotted.split('.');
    if (parts.length != 4) return null;
    var value = 0;
    for (final part in parts) {
      final octet = int.tryParse(part);
      if (octet == null || octet < 0 || octet > 255) return null;
      value = (value << 8) | octet;
    }
    return value;
  }

  static final _ipRegex = RegExp(r'(\d{1,3}(?:\.\d{1,3}){3})');
}

/// Linux / Android — `ip -o -4 addr show`:
/// ```
/// 2: eth0    inet 192.168.1.5/24 brd 192.168.1.255 scope global eth0
/// ```
/// Prefix doğrudan `inet <ip>/<prefix>` içinde gelir.
class LinuxNetmaskReader extends NetmaskReader {
  const LinuxNetmaskReader();

  @override
  List<String> get command => ['ip', '-o', '-4', 'addr', 'show'];

  static final _regex = RegExp(r'inet\s+(\d{1,3}(?:\.\d{1,3}){3})/(\d{1,2})');

  @override
  Map<String, int> parse(String output) {
    final result = <String, int>{};
    for (final line in _splitLines(output)) {
      final match = _regex.firstMatch(line);
      if (match == null) continue;
      final ip = match.group(1)!;
      final prefix = int.tryParse(match.group(2)!);
      if (prefix == null || prefix < 1 || prefix > 32) continue;
      result[ip] = prefix;
    }
    return result;
  }
}

/// macOS / iOS / BSD — `ifconfig`:
/// ```
/// 	inet 192.168.1.5 netmask 0xffffff00 broadcast 192.168.1.255
/// ```
/// Maske onaltılık gelir; bit sayısı prefix uzunluğunu verir.
class BsdNetmaskReader extends NetmaskReader {
  const BsdNetmaskReader();

  @override
  List<String> get command => ['ifconfig'];

  static final _regex = RegExp(
    r'inet\s+(\d{1,3}(?:\.\d{1,3}){3})\s+netmask\s+0x([0-9a-fA-F]{1,8})',
  );

  @override
  Map<String, int> parse(String output) {
    final result = <String, int>{};
    for (final line in _splitLines(output)) {
      final match = _regex.firstMatch(line);
      if (match == null) continue;
      final ip = match.group(1)!;
      final mask = int.tryParse(match.group(2)!, radix: 16);
      if (mask == null) continue;
      final prefix = NetmaskReader.prefixFromMask(mask);
      if (prefix == null || prefix < 1 || prefix > 32) continue;
      result[ip] = prefix;
    }
    return result;
  }
}

/// Windows — `ipconfig`:
/// ```
///    IPv4 Address. . . . . . . . . . . : 192.168.1.5(Preferred)
///    Subnet Mask . . . . . . . . . . . : 255.255.255.0
/// ```
/// Türkçe Windows'ta "IPv4 Adresi" ve "Alt Ağ Maskesi" yazar; ikisi de
/// sırasıyla "IPv4" ve "Mask" alt dizesini içerdiği için her iki dil tanınır.
/// Maske satırı, kendisinden önce gelen IPv4 adresine eşlenir.
class WindowsNetmaskReader extends NetmaskReader {
  const WindowsNetmaskReader();

  @override
  List<String> get command => ['ipconfig'];

  @override
  Map<String, int> parse(String output) {
    final result = <String, int>{};
    String? pendingIp;

    for (final line in _splitLines(output)) {
      // Adaptör blokları boş satırla ayrılır. Bir bloktaki IPv4 adresinin
      // kendi maskesi olmadan sonraki bloğun maskesine bağlanmasını önlemek
      // için blok sınırında bekleyen IP sıfırlanır. (Geçerli çıktıda IPv4
      // satırını hemen maske satırı izler; araya boş satır girmez.)
      if (line.trim().isEmpty) {
        pendingIp = null;
        continue;
      }

      final isIpv4Line = line.contains('IPv4');
      // "Subnet Mask" (EN) / "Alt Ağ Maskesi" (TR) — ikisi de "Mask" içerir.
      final isMaskLine = !isIpv4Line && line.contains('Mask');

      if (isIpv4Line) {
        pendingIp = NetmaskReader._ipRegex.firstMatch(line)?.group(1);
        continue;
      }

      if (isMaskLine && pendingIp != null) {
        final dotted = NetmaskReader._ipRegex.firstMatch(line)?.group(1);
        final mask = dotted == null ? null : NetmaskReader.maskToInt(dotted);
        final prefix = mask == null ? null : NetmaskReader.prefixFromMask(mask);
        if (prefix != null && prefix >= 1 && prefix <= 32) {
          result[pendingIp] = prefix;
        }
        pendingIp = null;
      }
    }
    return result;
  }
}

/// Ağ maskesine erişilemeyen platformlar (ör. web) için boş implementasyon.
class UnsupportedNetmaskReader extends NetmaskReader {
  const UnsupportedNetmaskReader();

  @override
  bool get isSupported => false;

  @override
  List<String> get command => const [];

  @override
  Map<String, int> parse(String output) => const {};
}

/// Satır sonu karakteri platforma göre `\r\n` veya `\n` olabilir.
List<String> _splitLines(String input) => input.split(RegExp(r'\r?\n'));
