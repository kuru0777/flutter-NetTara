import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// SNMP sorgusundan dönen sistem bilgisi.
@immutable
class SnmpSystemInfo {
  const SnmpSystemInfo({required this.ip, required this.sysDescr});

  final String ip;

  /// `sysDescr.0` değeri: üretici, model ve firmware bilgisini içerir.
  ///
  /// Örnek: `Cisco IOS Software, C2960 Software ... Version 15.0(2)SE11`
  final String sysDescr;

  /// Açıklamanın bir switch'e ait olup olmadığı.
  bool get looksLikeSwitch {
    final text = sysDescr.toLowerCase();
    return text.contains('switch') ||
        text.contains('procurve') ||
        text.contains('catalyst') ||
        text.contains('edgeswitch') ||
        text.contains('powerconnect') ||
        text.contains('swos');
  }

  /// Kısaltılmış model adı (ilk virgüle kadar).
  String get shortModel {
    final firstSegment = sysDescr.split(',').first.trim();
    return firstSegment.length > 60
        ? '${firstSegment.substring(0, 57)}...'
        : firstSegment;
  }
}

/// SNMP v2c ile cihazın `sysDescr` değerini sorgular.
///
/// **Bu probe varsayılan olarak kapalıdır.** Sebebi: `public` community
/// string'iyle sorgu göndermek kurumsal ağlarda saldırı denemesi olarak
/// yorumlanabilir ve IDS/IPS alarmı üretebilir. Kullanıcı Ayarlar'dan
/// bilinçli olarak açmalıdır.
///
/// Yönetilebilir switch'lerin marka/model bilgisini almanın en güvenilir
/// yolu budur; yönetilemeyen switch'lerin IP'si olmadığı için hiçbir
/// SNMP sorgusu onları bulamaz.
class SnmpProbe {
  const SnmpProbe({
    this.community = 'public',
    this.timeout = const Duration(milliseconds: 1500),
  });

  /// SNMP community string'i. Varsayılan `public` çoğu cihazda açıktır.
  final String community;

  final Duration timeout;

  static const int port = 161;

  /// sysDescr.0 → OID 1.3.6.1.2.1.1.1.0
  static const List<int> _sysDescrOid = [
    0x2b, // 1.3 (43 = 1*40+3)
    0x06, // 6
    0x01, // 1
    0x02, // 2
    0x01, // 1
    0x01, // 1
    0x01, // 1
    0x00, // 0
  ];

  /// Kullanıcıya gösterilecek uyarı metni.
  static const String warningMessage =
      'SNMP sorgusu, cihazlara "public" community string\'i ile istek '
      'gönderir. Bu, kurumsal ağlarda güvenlik yazılımları tarafından '
      'yetkisiz erişim denemesi olarak kaydedilebilir. Yalnızca tarama '
      'yetkiniz olan ağlarda açın.';

  /// Belirtilen adrese SNMP GET gönderir. Yanıt yoksa null döner.
  Future<SnmpSystemInfo?> probe(String ip) async {
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);

      final request = _buildGetRequest();
      socket.send(request, InternetAddress(ip), port);

      final completer = Completer<SnmpSystemInfo?>();
      final subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;

        final sysDescr = parseSysDescr(datagram.data);
        if (sysDescr != null && !completer.isCompleted) {
          completer.complete(SnmpSystemInfo(ip: ip, sysDescr: sysDescr));
        }
      });

      final result = await completer.future.timeout(
        timeout,
        onTimeout: () => null,
      );
      await subscription.cancel();
      return result;
    } catch (e) {
      debugPrint('SNMP probe başarısız ($ip): $e');
      return null;
    } finally {
      socket?.close();
    }
  }

  /// SNMPv2c GetRequest paketini BER kodlamasıyla oluşturur.
  List<int> _buildGetRequest() {
    // Varbind: OID + NULL değer
    final oid = _tlv(0x06, _sysDescrOid);
    final nullValue = _tlv(0x05, const []);
    final varbind = _tlv(0x30, [...oid, ...nullValue]);
    final varbindList = _tlv(0x30, varbind);

    // PDU: request-id, error-status, error-index, varbindList
    final requestId = _tlv(0x02, const [0x00, 0x00, 0x00, 0x01]);
    final errorStatus = _tlv(0x02, const [0x00]);
    final errorIndex = _tlv(0x02, const [0x00]);
    final pdu = _tlv(0xa0, [
      ...requestId,
      ...errorStatus,
      ...errorIndex,
      ...varbindList,
    ]);

    // Mesaj: version (1 = v2c), community, PDU
    final version = _tlv(0x02, const [0x01]);
    final communityField = _tlv(0x04, utf8.encode(community));

    return _tlv(0x30, [...version, ...communityField, ...pdu]);
  }

  /// BER Tag-Length-Value kodlaması.
  static List<int> _tlv(int tag, List<int> value) {
    final length = value.length;
    final lengthBytes = <int>[];

    if (length < 0x80) {
      lengthBytes.add(length);
    } else if (length < 0x100) {
      lengthBytes.addAll([0x81, length]);
    } else {
      lengthBytes.addAll([0x82, (length >> 8) & 0xFF, length & 0xFF]);
    }

    return [tag, ...lengthBytes, ...value];
  }

  /// SNMP yanıtından sysDescr string'ini çıkarır.
  ///
  /// Tam bir BER ayrıştırıcısı yerine, yanıttaki son OCTET STRING alanı
  /// aranır — sysDescr sorgusunda dönen tek metin alanı odur.
  @visibleForTesting
  static String? parseSysDescr(List<int> response) {
    // En dıştaki SEQUENCE olmalı.
    if (response.length < 2 || response[0] != 0x30) return null;

    String? candidate;
    var index = 0;

    while (index < response.length - 1) {
      final tag = response[index];

      // OCTET STRING (0x04) alanları: community ve sysDescr.
      if (tag == 0x04) {
        final parsed = _readLength(response, index + 1);
        if (parsed == null) break;

        final (length, valueStart) = parsed;
        if (valueStart + length > response.length) break;

        final value = utf8.decode(
          response.sublist(valueStart, valueStart + length),
          allowMalformed: true,
        );
        // İlk OCTET STRING community'dir; sonraki(ler) veri taşır.
        if (candidate == null) {
          candidate = '';
        } else if (value.trim().isNotEmpty) {
          return value.trim();
        }
        index = valueStart + length;
        continue;
      }

      index++;
    }

    return null;
  }

  /// BER uzunluk alanını okur; (uzunluk, değerin başladığı indeks) döner.
  static (int, int)? _readLength(List<int> data, int index) {
    if (index >= data.length) return null;

    final first = data[index];
    if (first < 0x80) return (first, index + 1);

    final byteCount = first & 0x7F;
    if (byteCount == 0 || byteCount > 4) return null;
    if (index + byteCount >= data.length) return null;

    var length = 0;
    for (var i = 1; i <= byteCount; i++) {
      length = (length << 8) | data[index + i];
    }
    return (length, index + byteCount + 1);
  }
}
