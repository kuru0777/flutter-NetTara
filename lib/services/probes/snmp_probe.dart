import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';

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
  /// Belirtilen adrese SNMP GET gönderir. Yanıt yoksa null döner.
  Future<SnmpSystemInfo?> probe(String ip) async {
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);

      final request = _buildGetRequest();
      socket.send(request, InternetAddress(ip), port);

      final completer = Completer<SnmpSystemInfo?>();
      final subscription = socket.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          final datagram = socket?.receive();
          if (datagram == null) return;

          final sysDescr = parseSysDescr(datagram.data);
          if (sysDescr != null && !completer.isCompleted) {
            completer.complete(SnmpSystemInfo(ip: ip, sysDescr: sysDescr));
          }
        },
        onError: (Object _) {
          // Port kapalı; Windows bunu sokete hata olarak yazar.
          if (!completer.isCompleted) completer.complete(null);
        },
      );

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

  /// Cihazın ARP tablosu: adres -> MAC. Desteklemiyorsa boş döner.
  ///
  /// Android ARP tablosunu göstermediği için telefonda bütün ağın MAC'ini
  /// görmenin tek yolu, tabloyu tutan modeme sormaktır.
  Future<Map<String, String>> arpTable(String ip, {int port = port}) async {
    final table = <String, String>{};
    final target = InternetAddress.tryParse(ip);
    if (target == null) return table;
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;
    try {
      final open = socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );
      Completer<Uint8List>? waiting;
      subscription = open.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = open.receive();
        if (datagram == null || datagram.address != target) return;
        if (!(waiting?.isCompleted ?? true)) waiting!.complete(datagram.data);
      }, onError: (Object _) {});

      var next = _arpMacOid;
      // 32 sayfa × 24 satır; döngüye giren cihaz taramayı uzatmasın.
      for (var page = 0; page < 32; page++) {
        waiting = Completer<Uint8List>();
        open.send(_buildBulkRequest(next), target, port);
        final data = await waiting.future.timeout(timeout);
        final rows = parseArpRows(data);
        table.addAll({for (final row in rows) ?row.ip: ?row.mac});
        if (rows.length < _rowsPerPage ||
            rows.last.oid.join('.') == next.join('.')) {
          break;
        }
        next = rows.last.oid;
      }
    } on TimeoutException {
      // Tablo yarıda kaldıysa okunanlar yine işe yarar.
    } catch (e) {
      debugPrint('SNMP ARP tablosu okunamadı ($ip): $e');
    } finally {
      await subscription?.cancel();
      socket?.close();
    }
    return table;
  }

  static const _rowsPerPage = 24;

  /// ipNetToMediaPhysAddress → 1.3.6.1.2.1.4.22.1.2.{arayüz}.{ip}
  static const _arpMacOid = [0x2b, 6, 1, 2, 1, 4, 22, 1, 2];

  List<int> _buildBulkRequest(List<int> oid) {
    final varbind = _tlv(0x30, [..._tlv(0x06, oid), ..._tlv(0x05, const [])]);
    final pdu = _tlv(0xa5, [
      ..._tlv(0x02, const [0x02]), // istek numarası
      ..._tlv(0x02, const [0x00]), // tekrarsız alan yok
      ..._tlv(0x02, const [_rowsPerPage]),
      ..._tlv(0x30, varbind),
    ]);
    return _tlv(0x30, [
      ..._tlv(0x02, const [0x01]),
      ..._tlv(0x04, utf8.encode(community)),
      ...pdu,
    ]);
  }

  /// Yanıttaki tablo satırları. Tablonun dışına taşan satırda durur.
  @visibleForTesting
  static List<({List<int> oid, String? ip, String? mac})> parseArpRows(
    List<int> data,
  ) {
    final rows = <({List<int> oid, String? ip, String? mac})>[];
    // Her satır SEQUENCE { OID, OCTET STRING(6) } biçimindedir.
    for (var i = 0; i + 1 < data.length; i++) {
      if (data[i] != 0x30) continue;
      final sequence = _readLength(data, i + 1);
      if (sequence == null || sequence.$2 >= data.length) continue;
      final oidAt = sequence.$2;
      if (data[oidAt] != 0x06) continue;
      final oidLength = _readLength(data, oidAt + 1);
      if (oidLength == null) continue;
      final oidEnd = oidLength.$2 + oidLength.$1;
      if (oidEnd + 2 > data.length) break;
      final oid = data.sublist(oidLength.$2, oidEnd);
      if (oid.length <= _arpMacOid.length ||
          !listEquals(oid.sublist(0, _arpMacOid.length), _arpMacOid)) {
        break;
      }
      final valueLength = _readLength(data, oidEnd + 1);
      if (valueLength == null) break;
      final valueEnd = valueLength.$2 + valueLength.$1;
      if (valueEnd > data.length) break;

      final parts = _subIds(oid.sublist(_arpMacOid.length));
      final address = parts.length < 5 ? null : parts.sublist(parts.length - 4);
      rows.add((
        oid: oid,
        ip: address == null || address.any((p) => p > 255)
            ? null
            : address.join('.'),
        mac: data[oidEnd] != 0x04
            ? null
            : macFromBytes(data.sublist(valueLength.$2, valueEnd)),
      ));
      i = valueEnd - 1;
    }
    return rows;
  }

  /// OID parçaları 7'şer bit yazılır; 127'den büyükler birkaç bayt tutar.
  static List<int> _subIds(List<int> bytes) {
    final parts = <int>[];
    var value = 0;
    for (final byte in bytes) {
      value = value << 7 | byte & 0x7F;
      if (byte & 0x80 != 0) continue;
      parts.add(value);
      value = 0;
    }
    return parts;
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
