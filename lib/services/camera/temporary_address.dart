import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/ip_utils.dart';
import 'camera_http.dart';

/// Bilgisayara kısa süreliğine ikinci bir adres verir.
///
/// Yanlış ağdaki kameraya ancak onun aralığından bir adresle ulaşılır.
class TemporaryAddress {
  const TemporaryAddress();

  bool get isSupported => Platform.isWindows;

  /// [localIp] adresini taşıyan karta [address] ekler. Dönen işlev geri alır.
  ///
  /// Yetkili tek bir PowerShell süreci adresi ekler, bekler ve kendisi
  /// kaldırır: izin bir kez sorulur ve uygulama çökse, kapansa da adres
  /// bilgisayarda kalmaz (en geç dört dakika). Adres yalnız bellekte tutulur
  /// (`store=active`). `skipassource`, internete giden bağlantıların bu adresi
  /// kullanmasını önler.
  ///
  /// Adres `New-NetIPAddress` ile eklenmez: o komut karttaki DHCP'yi kapatıp
  /// bilgisayarı ağdan düşürüyor. `dhcpstaticipcoexistence` ikisini birlikte
  /// tutar (Windows 10 1703 ve sonrası); eski Windows'ta hiçbir şey eklenmez.
  Future<Future<void> Function()> acquire({
    required String localIp,
    required String address,
    required int prefixLength,
  }) async {
    final folder = await Directory.systemTemp.createTemp('nettara');
    final stop = File('${folder.path}\\bitti');
    Future<void> release() async {
      await stop.create();
      // Yetkili süreç işareti görüp adresi kaldırır; sonra klasör silinir.
      for (var i = 0; i < 40 && await _isPresent(address); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      try {
        await folder.delete(recursive: true);
      } on FileSystemException catch (e) {
        debugPrint('Geçici klasör silinemedi: $e');
      }
    }

    final shell =
        '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}'
        r'\System32\WindowsPowerShell\v1.0\powershell.exe';
    final encoded = encode(
      script(
        localIp: localIp,
        address: address,
        prefixLength: prefixLength,
        stopFile: stop.path,
        parentId: pid,
      ),
    );
    final process = await Process.start(shell, [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "try { Start-Process -FilePath '$shell' -Verb RunAs "
          '-WindowStyle Hidden -ErrorAction Stop -ArgumentList '
          "'-NoProfile','-NonInteractive','-EncodedCommand','$encoded' "
          '} catch { exit 5 }',
    ]);
    // Yetkili süreç çıktı borusunu açık tutabilir; yalnız çıkış kodu beklenir.
    unawaited(process.stdout.drain<void>());
    unawaited(process.stderr.drain<void>());
    if (await process.exitCode != 0) {
      await release();
      throw const CameraException(CameraErrorKind.permissionDeclined);
    }

    // Windows yeni adresin başkasında olmadığını sınar; bu bitmeden adrese
    // bağlanılamaz, çakışıyorsa hiç bağlanılamaz.
    for (var i = 0; i < 60; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (await _isUsable(address)) return release;
    }
    await release();
    throw const CameraException(CameraErrorKind.temporaryAddressFailed);
  }

  static Future<bool> _isPresent(String address) async {
    for (final interface in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      if (interface.addresses.any((a) => a.address == address)) return true;
    }
    return false;
  }

  static Future<bool> _isUsable(String address) async {
    try {
      final socket = await ServerSocket.bind(InternetAddress(address), 0);
      await socket.close();
      return true;
    } on SocketException {
      return false;
    }
  }

  /// Yetkiyle çalışacağı için içine yalnız ayrıştırılıp yeniden yazılmış
  /// adresler ve bizim ürettiğimiz dosya yolu girer.
  @visibleForTesting
  static String script({
    required String localIp,
    required String address,
    required int prefixLength,
    required String stopFile,
    required int parentId,
  }) {
    String ip(String text) => IpUtils.formatIpv4(
      IpUtils.tryParseIpv4(text) ?? (throw ArgumentError.value(text)),
    );
    if (prefixLength < 8 || prefixLength > 30) {
      throw ArgumentError.value(prefixLength, 'prefixLength');
    }
    final path = stopFile.replaceAll("'", "''");
    return '''
\$ErrorActionPreference = 'Stop'
\$address = '${ip(address)}'
try {
  \$card = (Get-NetIPAddress -IPAddress '${ip(localIp)}' -AddressFamily IPv4).InterfaceIndex
  \$dhcp = "\$((Get-NetIPInterface -InterfaceIndex \$card -AddressFamily IPv4).Dhcp)"
  if (\$dhcp -eq 'Enabled') {
    netsh interface ipv4 set interface \$card dhcpstaticipcoexistence=enabled store=active
    if (\$LASTEXITCODE -ne 0) { exit 3 }
  }
  netsh interface ipv4 add address name=\$card address=\$address mask=${IpUtils.prefixToMask(prefixLength)} store=active skipassource=true
  if (\$LASTEXITCODE -ne 0) { exit 4 }
  \$end = (Get-Date).AddMinutes(4)
  while ((Get-Date) -lt \$end -and -not (Test-Path -LiteralPath '$path') -and (Get-Process -Id $parentId -ErrorAction SilentlyContinue)) {
    Start-Sleep -Milliseconds 250
  }
  netsh interface ipv4 delete address name=\$card address=\$address store=active
  if (\$dhcp -eq 'Enabled' -and "\$((Get-NetIPInterface -InterfaceIndex \$card -AddressFamily IPv4).Dhcp)" -ne 'Enabled') {
    Set-NetIPInterface -InterfaceIndex \$card -Dhcp Enabled
    ipconfig /renew
  }
} catch { exit 2 }
''';
  }

  /// PowerShell'in `-EncodedCommand` biçimi: UTF-16LE, Base64.
  @visibleForTesting
  static String encode(String script) => base64Encode([
    for (final unit in script.codeUnits) ...[unit & 0xFF, unit >> 8],
  ]);
}
