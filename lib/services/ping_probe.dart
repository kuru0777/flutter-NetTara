import 'dart:io';

import 'package:flutter/foundation.dart';

/// TCP'ye yanıt vermeyen cihazın açık olup olmadığını sistemin `ping`
/// komutuyla sorar.
///
/// Windows, kapalı porta gelen reddi birkaç denemeden sonra (~2 sn) bildirir;
/// port taramasının süresi buna yetmez ve hiçbir portu açık olmayan cihaz
/// kapalı sanılırdı.
class PingProbe {
  const PingProbe({this.concurrency = 16});

  final int concurrency;

  /// Yanıt verenler ve süreleri (ms).
  Future<Map<String, int>> ping(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) async {
    final answers = <String, int>{};
    final queue = [
      for (final ip in ips)
        if (InternetAddress.tryParse(ip)?.type == InternetAddressType.IPv4) ip,
    ];

    Future<void> worker() async {
      while (queue.isNotEmpty && !(isCancelled?.call() ?? false)) {
        final ip = queue.removeLast();
        try {
          final result = await Process.run(
            'ping',
            arguments(ip),
          ).timeout(const Duration(seconds: 4));
          final ms = parse('${result.stdout}');
          if (ms != null) answers[ip] = ms;
        } catch (e) {
          debugPrint('ping çalıştırılamadı ($ip): $e');
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
    return answers;
  }

  @visibleForTesting
  static List<String> arguments(String ip) => [
    if (Platform.isWindows) ...['-n', '1', '-w', '1000'],
    if (Platform.isMacOS) ...['-c', '1', '-t', '1'],
    if (!Platform.isWindows && !Platform.isMacOS) ...['-c', '1', '-W', '1'],
    ip,
  ];

  static final _reply = RegExp(
    r'[=<]\s*(\d+(?:[.,]\d+)?)\s*ms',
    caseSensitive: false,
  );

  /// Yanıt süresi; yanıt gelmediyse null.
  ///
  /// Windows "hedefe ulaşılamıyor" derken de 0 koduyla çıkar; gerçek yanıtta
  /// her dilde `TTL=` yazar.
  @visibleForTesting
  static int? parse(String output) {
    for (final line in output.split('\n')) {
      if (!line.toLowerCase().contains('ttl=')) continue;
      final text = _reply.firstMatch(line)?.group(1)?.replaceAll(',', '.');
      final ms = text == null ? null : double.tryParse(text);
      return ms == null ? 1 : ms.ceil();
    }
    return null;
  }
}
