import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/mdns_discovery.dart';

void main() {
  // --- Yardımcılar: elle DNS yanıt paketi kurar ---------------------------

  List<int> encodeName(String name) {
    final out = <int>[];
    for (final label in name.split('.')) {
      if (label.isEmpty) continue;
      final bytes = utf8.encode(label);
      out.add(bytes.length);
      out.addAll(bytes);
    }
    out.add(0); // kök etiket
    return out;
  }

  List<int> u16(int v) => [(v >> 8) & 0xFF, v & 0xFF];

  /// PTR yanıtlarından sıkıştırmasız bir DNS paketi kurar.
  Uint8List buildResponse(List<({String service, String instance})> answers) {
    final bytes = <int>[
      ...u16(0), // ID
      ...u16(0x8400), // bayraklar: yanıt
      ...u16(0), // QDCOUNT
      ...u16(answers.length), // ANCOUNT
      ...u16(0), // NSCOUNT
      ...u16(0), // ARCOUNT
    ];
    for (final a in answers) {
      bytes.addAll(encodeName(a.service));
      bytes.addAll(u16(12)); // TYPE = PTR
      bytes.addAll(u16(0x0001)); // CLASS = IN
      bytes.addAll([0, 0, 0, 120]); // TTL
      final rdata = encodeName(a.instance);
      bytes.addAll(u16(rdata.length)); // RDLENGTH
      bytes.addAll(rdata);
    }
    return Uint8List.fromList(bytes);
  }

  test('cihaz adı servis eklerinden ve adreslerden ayıklanır', () {
    String? name(String service, String instance) =>
        MdnsDiscovery.parseResponse(
          buildResponse([(service: service, instance: instance)]),
          '192.168.50.8',
        )!.deviceName;
    expect(
      name('_googlecast._tcp.local', 'Salon TV._googlecast._tcp.local'),
      'Salon TV',
    );
    expect(
      name('_raop._tcp.local', 'A1B2C3D4E5F6@Mutfak._raop._tcp.local'),
      'Mutfak',
    );
    expect(
      name(
        '_workstation._tcp.local',
        'depo [00:00:5e:00:53:01]._workstation._tcp.local',
      ),
      'depo',
    );
    expect(
      name(
        '_googlecast._tcp.local',
        'Chromecast-0123456789abcdef0123456789abcdef._googlecast._tcp.local',
      ),
      isNull,
    );
  });

  test('addaki MAC okunur', () {
    String? mac(String service, String instance) => MdnsDiscovery.parseResponse(
      buildResponse([(service: service, instance: instance)]),
      '192.168.50.8',
    )!.mac;
    expect(
      mac('_raop._tcp.local', '00005E005301@Salon._raop._tcp.local'),
      '00:00:5e:00:53:01',
    );
    expect(
      mac(
        '_workstation._tcp.local',
        'depo [00:00:5e:00:53:02]._workstation._tcp.local',
      ),
      '00:00:5e:00:53:02',
    );
    expect(mac('_ipp._tcp.local', 'Brother HL-L2350._ipp._tcp.local'), isNull);
  });

  group('mDNS DNS ayrıştırma', () {
    test('IPP yanıtını yazıcı protokolüne eşler', () {
      final packet = buildResponse([
        (
          service: '_ipp._tcp.local',
          instance: 'Brother HL-L2350._ipp._tcp.local',
        ),
      ]);

      final r = MdnsDiscovery.parseResponse(packet, '192.168.1.50');

      expect(r, isNotNull);
      expect(r!.protocols, contains('mdns_printer'));
      expect(r.ip, '192.168.1.50');
      expect(r.instanceNames.first, contains('Brother'));
      expect(r.bannerText.toLowerCase(), contains('mdns'));
    });

    test('AirPlay ve RAOP airplay protokolüne eşlenir', () {
      final airplay = MdnsDiscovery.parseResponse(
        buildResponse([
          (
            service: '_airplay._tcp.local',
            instance: 'Salon._airplay._tcp.local',
          ),
        ]),
        '192.168.1.60',
      );
      expect(airplay!.protocols, contains('mdns_airplay'));

      final raop = MdnsDiscovery.parseResponse(
        buildResponse([
          (service: '_raop._tcp.local', instance: 'x._raop._tcp.local'),
        ]),
        '192.168.1.61',
      );
      expect(raop!.protocols, contains('mdns_airplay'));
    });

    test('Chromecast googlecast protokolüne eşlenir', () {
      final r = MdnsDiscovery.parseResponse(
        buildResponse([
          (
            service: '_googlecast._tcp.local',
            instance: 'Salon TV._googlecast._tcp.local',
          ),
        ]),
        '192.168.1.70',
      );
      expect(r!.protocols, contains('mdns_googlecast'));
    });

    test('birden çok yazıcı servisi tek protokolde birleşir', () {
      final r = MdnsDiscovery.parseResponse(
        buildResponse([
          (service: '_ipp._tcp.local', instance: 'P._ipp._tcp.local'),
          (service: '_printer._tcp.local', instance: 'P._printer._tcp.local'),
        ]),
        '192.168.1.50',
      );

      expect(r!.protocols, {'mdns_printer'});
      expect(r.instanceNames.length, 2);
    });

    test('bilinmeyen servisi yok sayar (null döner)', () {
      final r = MdnsDiscovery.parseResponse(
        buildResponse([
          (service: '_http._tcp.local', instance: 'x._http._tcp.local'),
        ]),
        '192.168.1.80',
      );
      expect(r, isNull);
    });

    test('sıkıştırma işaretçisini çözer', () {
      // Header (12 bayt) + servis adı offset 12'de; RDATA "Printer" + offset
      // 12'ye işaretçi (0xC00C) ile biter → "Printer._ipp._tcp.local".
      final header = [0, 0, 0x84, 0x00, 0, 0, 0, 1, 0, 0, 0, 0];
      final service = encodeName('_ipp._tcp.local'); // offset 12
      final rdata = <int>[7, ...utf8.encode('Printer'), 0xC0, 0x0C];
      final answer = <int>[
        ...service,
        ...u16(12), // PTR
        ...u16(1), // IN
        0, 0, 0, 120, // TTL
        ...u16(rdata.length), // RDLENGTH
        ...rdata,
      ];
      final packet = Uint8List.fromList([...header, ...answer]);

      final r = MdnsDiscovery.parseResponse(packet, '192.168.1.50');

      expect(r!.protocols, contains('mdns_printer'));
      expect(r.instanceNames.first, 'Printer._ipp._tcp.local');
    });

    test('bozuk/eksik paketlerde çökmez, null döner', () {
      // 12 bayttan kısa.
      expect(
        MdnsDiscovery.parseResponse(Uint8List.fromList([0, 1, 2]), '1.2.3.4'),
        isNull,
      );

      // RDLENGTH veri sonunu aşıyor.
      final truncated = Uint8List.fromList([
        0, 0, 0x84, 0x00, 0, 0, 0, 1, 0, 0, 0, 0,
        ...encodeName('_ipp._tcp.local'),
        ...u16(12), ...u16(1), 0, 0, 0, 120,
        ...u16(50), // 50 baytlık RDATA vaat ediliyor ama yok
      ]);
      expect(MdnsDiscovery.parseResponse(truncated, '1.2.3.4'), isNull);
    });

    test('kendine dönen sıkıştırma işaretçisi sonsuz döngüye girmez', () {
      // NAME offset 12'de = kendini gösteren işaretçi. guard devreye girmeli.
      final packet = Uint8List.fromList([
        0, 0, 0x84, 0x00, 0, 0, 0, 1, 0, 0, 0, 0,
        0xC0, 0x0C, // offset 12'deki NAME → offset 12 (kendisi)
        ...u16(12), ...u16(1), 0, 0, 0, 120, ...u16(0),
      ]);

      expect(MdnsDiscovery.parseResponse(packet, '1.2.3.4'), isNull);
    });
  });

  group('mDNS sorgu paketi', () {
    test('QDCOUNT servis sayısına eşit ve PTR tipi sorar', () {
      final services = MdnsDiscovery.serviceProtocols.keys;
      final query = MdnsDiscovery.buildQuery(services);

      final qdCount = (query[4] << 8) | query[5];
      expect(qdCount, services.length);

      // Soru bölümünde en az bir PTR (0x000C) tipi bulunmalı.
      var containsPtr = false;
      for (var i = 12; i + 1 < query.length; i++) {
        if (query[i] == 0x00 && query[i + 1] == 0x0C) {
          containsPtr = true;
          break;
        }
      }
      expect(containsPtr, isTrue);
    });
  });
}
