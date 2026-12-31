import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Windows bilgisayarların adını sorar (NetBIOS ad servisi, UDP 137).
///
/// Ters DNS mağaza ağlarında çoğu zaman boş döner; Windows ise adını bu
/// soruya doğrudan söyler. Yalnız ad okunur, oturum açılmaz.
class NetbiosProbe {
  const NetbiosProbe({
    this.timeout = const Duration(milliseconds: 1500),
    this.port = 137,
  });

  final Duration timeout;
  final int port;

  /// Yanıt veren adresler ve bilgisayar adları.
  Future<Map<String, String>> namesOf(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) async {
    final names = <String, String>{};
    final targets = [for (final ip in ips) ?InternetAddress.tryParse(ip)];
    if (targets.isEmpty) return names;
    final asked = {for (final t in targets) t.address};

    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    try {
      final open = socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );
      subscription = open.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = open.receive();
        if (datagram == null || !asked.contains(datagram.address.address)) {
          return;
        }
        final name = parseName(datagram.data);
        if (name != null) names[datagram.address.address] = name;
      }, onError: (Object _) {});

      final query = buildQuery();
      for (final target in targets) {
        try {
          open.send(query, target, port);
        } on SocketException {
          // Bu adrese yol yok; diğerleri sorulmaya devam eder.
        }
      }
      final watch = Stopwatch()..start();
      while (watch.elapsed < timeout && names.length < targets.length) {
        if (isCancelled?.call() ?? false) break;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    } catch (e) {
      debugPrint('NetBIOS adları sorulamadı: $e');
    } finally {
      await subscription?.cancel();
      socket?.close();
    }
    return names;
  }

  /// NBSTAT sorusu: "bütün adlarını söyle" (`*`).
  @visibleForTesting
  static Uint8List buildQuery() => Uint8List.fromList([
    0x4E, 0x54, // işlem numarası
    0x00, 0x00, // bayraklar: soru
    0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, // bir soru
    0x20, ...ascii.encode('CK${'A' * 30}'), 0x00,
    0x00, 0x21, // NBSTAT
    0x00, 0x01, // IN
  ]);

  /// Yanıttaki bilgisayar adı; bozuksa ya da ad yoksa null.
  @visibleForTesting
  static String? parseName(Uint8List data) {
    // Başlık (12) + ad + tür, sınıf, süre, uzunluk (10) + ad sayısı (1).
    if (data.length < 12 || data[2] & 0x80 == 0) return null;
    var offset = 12;
    while (offset < data.length && data[offset] != 0) {
      if (data[offset] & 0xC0 == 0xC0) {
        offset += 1;
        break;
      }
      offset += data[offset] + 1;
    }
    offset += 1;
    if (offset + 11 > data.length) return null;
    if (data[offset] != 0x00 || data[offset + 1] != 0x21) return null;
    final count = data[offset + 10];
    offset += 11;

    for (var i = 0; i < count; i++, offset += 18) {
      if (offset + 18 > data.length) return null;
      final suffix = data[offset + 15];
      final isGroup = data[offset + 16] & 0x80 != 0;
      if (suffix != 0x00 || isGroup) continue;
      final name = latin1.decode(data.sublist(offset, offset + 15)).trim();
      if (name.isNotEmpty && !name.codeUnits.any((c) => c < 0x20)) return name;
    }
    return null;
  }
}
