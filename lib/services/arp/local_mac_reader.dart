import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';

/// Taramayı yapan bilgisayarın kendi MAC adresi.
///
/// ARP tablosunda yalnız başkaları yazar; kendi satırı boş kalıyordu.
/// Android kendi adresini de gizler, orada null döner.
class LocalMacReader {
  const LocalMacReader();

  Future<String?> read(String ip) async {
    try {
      if (Platform.isWindows) {
        final result = await Process.run('ipconfig', [
          '/all',
        ]).timeout(const Duration(seconds: 4));
        return parseBlocks('${result.stdout}', ip);
      }
      if (Platform.isMacOS) {
        final result = await Process.run(
          'ifconfig',
          const [],
        ).timeout(const Duration(seconds: 4));
        return parseBlocks('${result.stdout}', ip);
      }
      if (Platform.isLinux) {
        for (final interface in await NetworkInterface.list()) {
          if (!interface.addresses.any((a) => a.address == ip)) continue;
          final file = File('/sys/class/net/${interface.name}/address');
          return macFromText((await file.readAsString()).trim());
        }
      }
    } catch (e) {
      debugPrint('Kendi MAC adresi okunamadı: $e');
    }
    return null;
  }

  static final _mac = RegExp(
    r'(?<![0-9A-Fa-f:-])[0-9A-Fa-f]{2}(?:[:-][0-9A-Fa-f]{2}){5}(?![0-9A-Fa-f:-])',
  );
  static final _header = RegExp(r'^\S');

  /// `ipconfig /all` ve `ifconfig` çıktısında her kart, satır başından
  /// başlayan bir başlıkla açılır. [ip] hangi kartın altındaysa onun adresi
  /// okunur; satır adlarına bakılmaz, çünkü dile göre değişir.
  @visibleForTesting
  static String? parseBlocks(String output, String ip) {
    final own = RegExp('(?<![0-9.])${RegExp.escape(ip)}(?![0-9.])');
    String? mac;
    for (final line in output.split(RegExp(r'\r?\n'))) {
      if (_header.hasMatch(line)) mac = null;
      if (_mac.firstMatch(line)?.group(0) case final found?) {
        mac ??= macFromText(found);
      }
      if (own.hasMatch(line) && mac != null) return mac;
    }
    return null;
  }
}
