import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';
import 'udp_query.dart';

/// NetBIOS yanıtındaki ad ve MAC adresi.
typedef NetbiosAnswer = ({String name, String? mac});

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
  Future<Map<String, NetbiosAnswer>> namesOf(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) => askEach(
    ips,
    port: port,
    query: buildQuery(),
    parse: parseAnswer,
    timeout: timeout,
    isCancelled: isCancelled,
  );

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

  /// Yanıttaki bilgisayar adı ve kartın MAC adresi; ad yoksa null.
  ///
  /// Adres, ad listesinden sonraki ilk 6 bayttır. Samba burayı sıfır yazar.
  @visibleForTesting
  static NetbiosAnswer? parseAnswer(Uint8List data) {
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

    final macAt = offset + count * 18;
    final mac = macAt + 6 > data.length
        ? null
        : macFromBytes(data.sublist(macAt, macAt + 6));
    for (var i = 0; i < count; i++, offset += 18) {
      if (offset + 18 > data.length) return null;
      final suffix = data[offset + 15];
      final isGroup = data[offset + 16] & 0x80 != 0;
      if (suffix != 0x00 || isGroup) continue;
      final name = latin1.decode(data.sublist(offset, offset + 15)).trim();
      if (name.isNotEmpty && !name.codeUnits.any((c) => c < 0x20)) {
        return (name: name, mac: mac);
      }
    }
    return null;
  }
}
