import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';
import 'multicast_socket.dart';

/// mDNS (Bonjour/Zeroconf) yanıtından çıkarılan cihaz sinyali.
@immutable
class MdnsResponse {
  const MdnsResponse({
    required this.ip,
    required this.protocols,
    this.instanceNames = const [],
  });

  final String ip;

  /// Kataloğun tanıdığı protokol etiketleri (`mdns_printer`,
  /// `mdns_airplay`, `mdns_googlecast`).
  final Set<String> protocols;

  /// PTR kayıtlarından okunan servis örneği adları
  /// (ör. `Brother HL-L2350._ipp._tcp.local`). Sınıflandırıcıya banner
  /// olarak verilir ve kullanıcıya cihazın gerçek adını gösterir.
  final List<String> instanceNames;

  /// Sınıflandırıcıya verilecek banner metni.
  String get bannerText => ['mDNS', ...instanceNames].join(' ');

  /// Cihazın adı: `Salon TV._googlecast._tcp.local` -> `Salon TV`.
  ///
  /// `_raop` ve `_workstation` adın yanına adres yazar
  /// (`A1B2C3D4E5F6@Salon`, `kasa [00:11:…]`); o kısımlar atılır.
  String? get deviceName {
    for (final instance in instanceNames) {
      final end = instance.indexOf('._');
      var name = end <= 0 ? instance : instance.substring(0, end);
      name = name
          .replaceFirst(RegExp(r'^[0-9A-Fa-f]{12}@'), '')
          .replaceFirst(RegExp(r'\s*\[[0-9A-Fa-f:]+\]$'), '')
          .trim();
      // Bazı cihazlar ad yerine uzun bir kimlik yazar.
      if (name.isEmpty || RegExp(r'[0-9a-fA-F]{16,}').hasMatch(name)) continue;
      return name;
    }
    return null;
  }

  /// Adın yanına yazılan MAC adresi (`A1B2C3D4E5F6@Salon`,
  /// `kasa [00:11:…]`).
  String? get mac {
    for (final instance in instanceNames) {
      final match = _macInName.firstMatch(instance);
      final mac = macFromText(match?.group(1) ?? match?.group(2) ?? '');
      if (mac != null) return mac;
    }
    return null;
  }

  static final _macInName = RegExp(
    r'^([0-9A-Fa-f]{12})@|\[([0-9A-Fa-f]{2}(?::[0-9A-Fa-f]{2}){5})\]',
  );

  MdnsResponse merge(MdnsResponse other) {
    return MdnsResponse(
      ip: ip,
      protocols: {...protocols, ...other.protocols},
      instanceNames: [...instanceNames, ...other.instanceNames],
    );
  }
}

/// mDNS (çok noktaya yayın DNS, UDP 5353) ile yazıcı ve medya cihazlarını
/// keşfeder.
///
/// TCP port taraması bir cihazın yazıcı/medya cihazı *olabileceğini*
/// söyler; mDNS'te cihazın kendisi "`_ipp._tcp` servisi yayınlıyorum" diye
/// yanıt verir — bu, ONVIF'in kamera tarafında yaptığının aynısını yazıcı
/// ve AirPlay/Chromecast tarafında yapar.
///
/// Yöntem: bilinen servis tipleri için PTR sorgusu `224.0.0.251:5353`
/// çok noktaya yayın adresine gönderilir; gelen yanıtlardaki PTR kayıtları
/// protokol etiketine eşlenir.
class MdnsDiscovery {
  const MdnsDiscovery({
    this.timeout = const Duration(seconds: 4),
    this.retries = 2,
  });

  /// Yanıtların toplanacağı süre.
  final Duration timeout;

  /// Sorgunun kaç kez gönderileceği. UDP güvenilir değildir; kablosuz
  /// ağlarda tekrar göndermek bulunma oranını artırır.
  final int retries;

  static final _multicastAddress = InternetAddress('224.0.0.251');
  static const _mdnsPort = 5353;

  /// Sorgulanan servis tipi -> katalog protokol etiketi.
  ///
  /// Anahtarlar sorgu paketinde birebir soru olarak gönderilir; gelen
  /// PTR yanıtının adı bu anahtarlardan biriyle eşleşirse cihaz o
  /// protokolü yayınlıyor demektir.
  static const Map<String, String> serviceProtocols = {
    '_ipp._tcp.local': 'mdns_printer',
    '_ipps._tcp.local': 'mdns_printer',
    '_printer._tcp.local': 'mdns_printer',
    '_pdl-datastream._tcp.local': 'mdns_printer',
    '_airplay._tcp.local': 'mdns_airplay',
    '_raop._tcp.local': 'mdns_airplay',
    '_googlecast._tcp.local': 'mdns_googlecast',
    '_androidtvremote2._tcp.local': 'mdns_androidtv',
    '_apple-mobdev2._tcp.local': 'mdns_apple_mobile',
    '_hap._tcp.local': 'mdns_homekit',
    '_axis-video._tcp.local': 'mdns_axis',
    '_workstation._tcp.local': 'mdns_computer',
    '_smb._tcp.local': 'mdns_computer',
  };

  /// Ağdaki mDNS cihazlarını arar.
  ///
  /// Çok noktaya yayın engellenmişse veya soket açılamazsa boş liste
  /// döner — keşif tamamlayıcıdır, taramayı çökertmemelidir.
  ///
  /// [isCancelled] verilirse tarama iptal edildiğinde bekleme erken biter;
  /// aksi halde her çağrı tam [timeout] süresi kadar bloke eder.
  Future<List<MdnsResponse>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) async {
    RawDatagramSocket? socket;
    final found = <String, MdnsResponse>{};

    try {
      // Sabit 5353 yerine ephemeral (0) porta bind edilir — ONVIF ile aynı.
      // 5353'e bind etmek işletim sisteminin mDNS servisiyle
      // (mDNSResponder / avahi / Windows Dnscache) çakışır: kaynak port
      // 5353 olunca cihazın unicast yanıtı bize değil o servise teslim
      // edilir ve keşif sessizce boş döner. Ephemeral porttan sorunca
      // kaynak port 5353 olmadığı için cihaz "legacy unicast" yanıtını
      // doğrudan bize yollar (RFC 6762 §6.7); QCLASS'taki QU biti bunu ister.
      // RFC 6762: mDNS paketleri bağlantı-yerel; giden TTL 255 olmalıdır.
      socket = await bindMulticastSocket(localIp: bindAddress, hops: 255);

      final completer = Completer<void>();
      final subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;

        final response = parseResponse(
          Uint8List.fromList(datagram.data),
          datagram.address.address,
        );
        if (response == null) return;
        final existing = found[response.ip];
        found[response.ip] = existing == null
            ? response
            : existing.merge(response);
      }, onError: (Object _) {});

      final query = buildQuery(serviceProtocols.keys);
      for (var attempt = 0; attempt < retries; attempt++) {
        if (isCancelled?.call() ?? false) break;
        socket.send(query, _multicastAddress, _mdnsPort);
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }

      // Bekleme iki koşuldan biriyle biter: süre dolar ya da tarama iptal
      // edilir. İptal yoklaması olmadan çağrı tam timeout kadar bloke eder.
      final deadline = Timer(timeout, () {
        if (!completer.isCompleted) completer.complete();
      });
      Timer? cancelPoll;
      if (isCancelled != null) {
        cancelPoll = Timer.periodic(const Duration(milliseconds: 200), (_) {
          if (isCancelled() && !completer.isCompleted) completer.complete();
        });
      }

      await completer.future;
      deadline.cancel();
      cancelPoll?.cancel();
      await subscription.cancel();
    } on SocketException catch (e) {
      // Kurumsal ağlarda çok noktaya yayın engellenebilir.
      debugPrint('mDNS keşfi yapılamadı: $e');
    } catch (e) {
      debugPrint('mDNS keşfinde beklenmedik hata: $e');
    } finally {
      socket?.close();
    }

    return found.values.toList(growable: false);
  }

  /// Verilen servis tipleri için tek bir DNS PTR sorgu paketi üretir.
  ///
  /// Test edilebilirlik için public.
  @visibleForTesting
  static Uint8List buildQuery(Iterable<String> serviceTypes) {
    final types = serviceTypes.toList(growable: false);
    final builder = BytesBuilder();

    void u16(int value) => builder.add([(value >> 8) & 0xFF, value & 0xFF]);

    u16(0); // ID (mDNS'te önemsiz)
    u16(0); // Bayraklar: standart sorgu (QR=0)
    u16(types.length); // QDCOUNT
    u16(0); // ANCOUNT
    u16(0); // NSCOUNT
    u16(0); // ARCOUNT

    for (final name in types) {
      for (final label in name.split('.')) {
        if (label.isEmpty) continue;
        final bytes = utf8.encode(label);
        // Etiket en fazla 63 bayt; daha uzun servis tipi tanımlamıyoruz.
        builder.addByte(bytes.length & 0x3F);
        builder.add(bytes);
      }
      builder.addByte(0); // kök etiket
      u16(12); // QTYPE = PTR
      // QCLASS = IN(1) + QU biti (0x8000): yanıtı doğrudan bize yolla.
      u16(0x8001);
    }

    return builder.toBytes();
  }

  /// Bir DNS yanıt paketini ayrıştırıp bilinen servis PTR kayıtlarını çıkarır.
  ///
  /// Test edilebilirlik için public. [sourceAddress] datagramın geldiği
  /// adrestir — yanıtı veren cihazın gerçek IP'sidir.
  @visibleForTesting
  static MdnsResponse? parseResponse(Uint8List data, String sourceAddress) {
    if (data.length < 12) return null;

    int u16(int offset) => (data[offset] << 8) | data[offset + 1];

    final questionCount = u16(4);
    final answerCount = u16(6);
    final authorityCount = u16(8);
    final additionalCount = u16(10);

    var offset = 12;

    // Soru bölümünü atla: her soru = ad + QTYPE(2) + QCLASS(2).
    for (var i = 0; i < questionCount; i++) {
      final name = _readName(data, offset);
      offset = name.nextOffset + 4;
      if (offset > data.length) return null;
    }

    final protocols = <String>{};
    final instanceNames = <String>[];

    final recordCount = answerCount + authorityCount + additionalCount;
    for (var i = 0; i < recordCount; i++) {
      final name = _readName(data, offset);
      var cursor = name.nextOffset;
      // TYPE(2) + CLASS(2) + TTL(4) + RDLENGTH(2) = 10 bayt.
      if (cursor + 10 > data.length) break;

      final type = u16(cursor);
      final rdLength = u16(cursor + 8);
      final rdataStart = cursor + 10;
      final rdataEnd = rdataStart + rdLength;
      if (rdataEnd > data.length) break;

      // PTR (12): adı bilinen bir servis tipiyse cihaz o protokolü yayınlıyor.
      if (type == 12) {
        final protocol = serviceProtocols[name.value.toLowerCase()];
        if (protocol != null) {
          protocols.add(protocol);
          // RDATA, servis örneğinin adıdır (sıkıştırma kullanabilir).
          final instance = _readName(data, rdataStart);
          if (instance.value.isNotEmpty) instanceNames.add(instance.value);
        }
      }

      offset = rdataEnd;
    }

    if (protocols.isEmpty) return null;
    return MdnsResponse(
      ip: sourceAddress,
      protocols: protocols,
      instanceNames: instanceNames,
    );
  }

  /// DNS adını (isteğe bağlı sıkıştırma işaretçileriyle) okur.
  ///
  /// Döndürülen [_Name.nextOffset], adın hemen ardından gelen baytın
  /// konumudur (ilk işaretçiden sonraki konum; işaretçi hedefindeki değil).
  static _Name _readName(Uint8List data, int start) {
    final labels = <String>[];
    var offset = start;
    var nextOffset = -1;
    // Bozuk paketlerdeki işaretçi döngülerine karşı üst sınır.
    var guard = 0;

    while (guard++ < 128) {
      if (offset < 0 || offset >= data.length) break;
      final length = data[offset];

      if (length == 0) {
        offset += 1;
        if (nextOffset == -1) nextOffset = offset;
        break;
      }

      if ((length & 0xC0) == 0xC0) {
        // Sıkıştırma işaretçisi: sonraki baytla birlikte 14-bitlik ofset.
        if (offset + 1 >= data.length) break;
        final pointer = ((length & 0x3F) << 8) | data[offset + 1];
        if (nextOffset == -1) nextOffset = offset + 2;
        offset = pointer;
        continue;
      }

      final labelStart = offset + 1;
      final labelEnd = labelStart + length;
      if (labelEnd > data.length) break;
      labels.add(
        utf8.decode(data.sublist(labelStart, labelEnd), allowMalformed: true),
      );
      offset = labelEnd;
    }

    if (nextOffset == -1) nextOffset = offset;
    return _Name(labels.join('.'), nextOffset);
  }
}

/// [MdnsDiscovery._readName] sonucu: çözülmüş ad ve adın ardından okumaya
/// devam edilecek ofset.
@immutable
class _Name {
  const _Name(this.value, this.nextOffset);
  final String value;
  final int nextOffset;
}
