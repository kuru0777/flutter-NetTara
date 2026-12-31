import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/banner_probe.dart';
import 'package:nettara/services/probes/onvif_discovery.dart';
import 'package:nettara/services/probes/snmp_probe.dart';

void main() {
  group('BannerProbe ayrıştırma', () {
    test('Server başlığını okur', () {
      const response =
          'HTTP/1.1 200 OK\r\n'
          'Server: Hikvision-Webs\r\n'
          'Content-Type: text/html\r\n\r\n';

      expect(BannerProbe.extractServer(response), 'Hikvision-Webs');
    });

    test('Server başlığı büyük/küçük harfe duyarsız', () {
      const response = 'HTTP/1.1 200 OK\r\nserver: lighttpd/1.4.35\r\n\r\n';

      expect(BannerProbe.extractServer(response), 'lighttpd/1.4.35');
    });

    test('Server başlığı yoksa null', () {
      expect(BannerProbe.extractServer('HTTP/1.1 200 OK\r\n\r\n'), isNull);
    });

    test('HTML title etiketini okur', () {
      const response =
          'HTTP/1.1 200 OK\r\n\r\n'
          '<html><head><title>DS-2CD2143G0-I</title></head></html>';

      expect(BannerProbe.extractTitle(response), 'DS-2CD2143G0-I');
    });

    test('title yoksa null', () {
      expect(BannerProbe.extractTitle('<html><body>x</body></html>'), isNull);
    });

    test('RTSP yanıtındaki Server başlığı okunabilir', () {
      const response =
          'RTSP/1.0 200 OK\r\n'
          'CSeq: 1\r\n'
          'Server: Dahua Rtsp Server\r\n'
          'Public: OPTIONS, DESCRIBE, SETUP, PLAY\r\n\r\n';

      expect(BannerProbe.extractServer(response), 'Dahua Rtsp Server');
    });
  });

  group('Web sayfasından ad', () {
    String page({String headers = '', String title = ''}) =>
        'HTTP/1.1 200 OK\r\n$headers\r\n<title>$title</title>';

    test('sayfa başlığı genel sunucu adından önce gelir', () {
      expect(
        BannerProbe.describe(
          page(headers: 'Server: nginx\r\n', title: 'Archer C6'),
        ),
        'Archer C6',
      );
    });

    test('genel başlıklar atlanır, parola penceresinin adı kullanılır', () {
      for (final title in ['Login', 'index', '401 Unauthorized', 'Home']) {
        expect(
          BannerProbe.describe(
            page(
              headers:
                  'Server: Boa/0.94\r\n'
                  'WWW-Authenticate: Basic realm="DVR-04"\r\n',
              title: title,
            ),
          ),
          'DVR-04',
          reason: title,
        );
      }
    });

    test('genel sunucu yazılımı model sayılmaz, özel ad sayılır', () {
      expect(
        BannerProbe.describe(page(headers: 'Server: lighttpd/1.4\r\n')),
        isNull,
      );
      expect(
        BannerProbe.describe(page(headers: 'Server: RouterOS v7\r\n')),
        'RouterOS v7',
      );
      expect(BannerProbe.describe(page(title: 'Login')), isNull);
    });

    test('süslü karşılama başlığından ad çıkmaz, model kalır', () {
      String? of(String title) => BannerProbe.describe(page(title: title));
      expect(of('.::Welcome to the Web-Based Configurator::.'), isNull);
      expect(of('.::GS1900-24::.'), 'GS1900-24');
      expect(of('Welcome to LiteBeam 5AC'), 'LiteBeam 5AC');
      expect(of('HP LaserJet - M404'), 'HP LaserJet - M404');
    });

    test('sayfanın kodundaki kelimeler türe karışmaz', () {
      // Gerçek ağda bir modem, betiğindeki `switch (` yüzünden switch,
      // menüsündeki "wireless" yüzünden erişim noktası görünmüştü.
      final text = BannerProbe.identityText(
        'HTTP/1.1 200 OK\r\nServer: lighttpd/1.4\r\n\r\n'
        '<title>Modem</title><script>switch (x) { case 1: }</script>'
        '<a>Wireless</a><!-- ap ios -->',
      );
      expect(text, 'Server: lighttpd/1.4\nModem');
    });

    test('yönlendirme yalnız aynı cihazda izlenir', () {
      String? path(String location) => BannerProbe.redirectPath(
        'HTTP/1.1 302 Found\r\nLocation: $location\r\n\r\n',
        ip: '192.168.50.7',
        port: 80,
        secure: false,
      );
      expect(path('/doc/page/login.asp?x=1'), '/doc/page/login.asp?x=1');
      expect(path('http://192.168.50.7/ui'), '/ui');
      expect(path('https://192.168.50.7/ui'), isNull);
      expect(path('http://192.168.50.8/ui'), isNull);
      expect(path('http://example.com/ui'), isNull);
      expect(path('/'), isNull);
      expect(
        BannerProbe.redirectPath(
          'HTTP/1.1 200 OK\r\nLocation: /x\r\n\r\n',
          ip: '192.168.50.7',
          port: 80,
          secure: false,
        ),
        isNull,
      );
    });
  });

  group('ONVIF ProbeMatch ayrıştırma', () {
    const probeMatch = '''
<?xml version="1.0" encoding="UTF-8"?>
<SOAP-ENV:Envelope xmlns:SOAP-ENV="http://www.w3.org/2003/05/soap-envelope"
  xmlns:d="http://schemas.xmlsoap.org/ws/2005/04/discovery">
<SOAP-ENV:Body><d:ProbeMatches><d:ProbeMatch>
<d:Types>dn:NetworkVideoTransmitter</d:Types>
<d:Scopes>onvif://www.onvif.org/type/video_encoder onvif://www.onvif.org/name/DS-2CD2143G0-I onvif://www.onvif.org/hardware/Hikvision onvif://www.onvif.org/location/Otopark</d:Scopes>
<d:XAddrs>http://192.168.1.64/onvif/device_service</d:XAddrs>
</d:ProbeMatch></d:ProbeMatches></SOAP-ENV:Body></SOAP-ENV:Envelope>
''';

    test('model ve üreticiyi kapsamlardan okur', () {
      final device = OnvifDiscovery.parseProbeMatch(probeMatch, '192.168.1.64');

      expect(device, isNotNull);
      expect(device!.model, 'DS-2CD2143G0-I');
      expect(device.manufacturer, 'Hikvision');
      expect(device.displayModel, 'Hikvision DS-2CD2143G0-I');
    });

    test('IP adresini XAddrs içinden alır', () {
      // Datagram kaynağı farklı olsa bile cihazın beyan ettiği adres
      // tercih edilir.
      final device = OnvifDiscovery.parseProbeMatch(probeMatch, '10.0.0.5');

      expect(device!.ip, '192.168.1.64');
    });

    test('XAddrs 0.0.0.0 ise datagram kaynağına düşer', () {
      // Bazı kameralar XAddrs alanını yanlış doldurur.
      const broken = '''
<d:ProbeMatches><d:ProbeMatch>
<d:Scopes>onvif://www.onvif.org/name/CamX</d:Scopes>
<d:XAddrs>http://0.0.0.0/onvif/device_service</d:XAddrs>
</d:ProbeMatch></d:ProbeMatches>
''';

      final device = OnvifDiscovery.parseProbeMatch(broken, '192.168.1.77');

      expect(device!.ip, '192.168.1.77');
    });

    test('URL kodlu kapsam değerlerini çözer', () {
      const encoded = '''
<d:ProbeMatches><d:ProbeMatch>
<d:Scopes>onvif://www.onvif.org/name/Giris%20Kamerasi</d:Scopes>
<d:XAddrs>http://192.168.1.10/onvif/device_service</d:XAddrs>
</d:ProbeMatch></d:ProbeMatches>
''';

      final device = OnvifDiscovery.parseProbeMatch(encoded, '192.168.1.10');

      expect(device!.model, 'Giris Kamerasi');
    });

    test('ProbeMatch olmayan yanıtı reddeder', () {
      expect(
        OnvifDiscovery.parseProbeMatch('<html>hata</html>', '192.168.1.1'),
        isNull,
      );
    });

    test('banner metni sınıflandırma için ONVIF anahtarını içerir', () {
      final device = OnvifDiscovery.parseProbeMatch(probeMatch, '192.168.1.64');

      expect(device!.bannerText.toLowerCase(), contains('onvif'));
      expect(device.bannerText, contains('Hikvision'));
    });
  });

  group('SNMP', () {
    test('sysDescr yanıtını ayrıştırır', () {
      // Gerçek bir SNMP GetResponse: community "public", sysDescr değeri.
      final response = <int>[
        0x30, 0x2c, // SEQUENCE
        0x02, 0x01, 0x01, // version = 1 (v2c)
        0x04, 0x06, ...'public'.codeUnits, // community
        0xa2, 0x1f, // GetResponse PDU
        0x02, 0x01, 0x01, // request-id
        0x02, 0x01, 0x00, // error-status
        0x02, 0x01, 0x00, // error-index
        0x30, 0x14, // varbind list
        0x30, 0x12, // varbind
        0x06, 0x08, 0x2b, 0x06, 0x01, 0x02, 0x01, 0x01, 0x01, 0x00, // OID
        0x04, 0x06, ...'C2960A'.codeUnits, // sysDescr
      ];

      expect(SnmpProbe.parseSysDescr(response), 'C2960A');
    });

    test('geçersiz yanıtı reddeder', () {
      expect(SnmpProbe.parseSysDescr([0x00, 0x01]), isNull);
      expect(SnmpProbe.parseSysDescr([]), isNull);
    });

    test('switch açıklamalarını tanır', () {
      const cisco = SnmpSystemInfo(
        ip: '192.168.1.2',
        sysDescr: 'Cisco IOS Software, C2960 Software, Version 15.0(2)SE11',
      );
      expect(cisco.looksLikeSwitch, isFalse);

      const withKeyword = SnmpSystemInfo(
        ip: '192.168.1.2',
        sysDescr: 'HP ProCurve Switch 2530-24G',
      );
      expect(withKeyword.looksLikeSwitch, isTrue);
    });

    test('uzun model adını kısaltır', () {
      final info = SnmpSystemInfo(
        ip: '192.168.1.2',
        sysDescr: '${'A' * 80}, ek bilgi',
      );

      expect(info.shortModel.length, lessThanOrEqualTo(60));
      expect(info.shortModel, endsWith('...'));
    });
  });
}
