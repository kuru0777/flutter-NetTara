import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/probes/ssdp_discovery.dart';

void main() {
  String response({required String st, String? location, String? server}) => [
    'HTTP/1.1 200 OK',
    'CACHE-CONTROL: max-age=1800',
    'ST: $st',
    'USN: uuid:1::$st',
    if (server != null) 'SERVER: $server',
    if (location != null) 'LOCATION: $location',
    '',
    '',
  ].join('\r\n');

  SsdpDevice? parse(String text) =>
      SsdpDiscovery.parseResponse(text, '192.168.50.1');

  group('yanıt', () {
    test('modem, medya oynatıcı ve yazıcı türünden tanınır', () {
      Set<String> of(String st) => parse(response(st: st))!.protocols;
      expect(of('urn:schemas-upnp-org:device:InternetGatewayDevice:1'), {
        'ssdp_router',
      });
      expect(of('urn:schemas-upnp-org:device:MediaRenderer:1'), {'ssdp_media'});
      expect(of('roku:ecp'), {'ssdp_media'});
      expect(of('urn:schemas-upnp-org:device:Printer:1'), {'ssdp_printer'});
      expect(of('upnp:rootdevice'), isEmpty);
    });

    test('sunucu yazılımı okunur', () {
      final device = parse(
        response(st: 'upnp:rootdevice', server: 'Linux UPnP/1.0 IpBridge/1.5'),
      );
      expect(device!.bannerText, contains('IpBridge'));
    });

    test('cihaz kimliğindeki MAC okunur', () {
      final device = SsdpDiscovery.parseResponse(
        'HTTP/1.1 200 OK\r\nST: upnp:rootdevice\r\n'
            'USN: uuid:12345678-1234-1234-1234-00005e005301::upnp:rootdevice'
            '\r\n\r\n',
        '192.168.50.1',
      );
      expect(device!.possibleMac, '00:00:5e:00:53:01');
    });

    test('tanıtım adresi yalnız cihazın kendisindeyse izlenir', () {
      Uri? location(String url) =>
          parse(response(st: 'upnp:rootdevice', location: url))!.location;
      expect(location('http://192.168.50.1:5000/desc.xml'), isNotNull);
      expect(location('http://192.168.50.9/desc.xml'), isNull);
      expect(location('http://example.com/desc.xml'), isNull);
      expect(location('file:///etc/passwd'), isNull);
    });

    test('UPnP olmayan metin yok sayılır', () {
      expect(parse(''), isNull);
      expect(parse('NOTIFY * HTTP/1.1\r\n\r\n'), isNull);
      expect(parse('HTTP/1.1 200 OK\r\nServer: x\r\n\r\n'), isNull);
    });
  });

  group('tanıtım', () {
    Future<SsdpDevice> describe(void Function(HttpRequest) answer) async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen(answer);
      return const SsdpDiscovery().describe(
        SsdpDevice(
          ip: '127.0.0.1',
          location: Uri.parse('http://127.0.0.1:${server.port}/desc.xml'),
        ),
      );
    }

    test('ad, üretici ve model okunur', () async {
      final device = await describe((request) {
        request.response
          ..write(
            '<root><device><deviceType>'
            'urn:schemas-upnp-org:device:MediaRenderer:1</deviceType>'
            '<friendlyName>Salon &amp; Mutfak</friendlyName>'
            '<manufacturer>Örnek AŞ</manufacturer>'
            '<modelName>TV-55</modelName></device></root>',
          )
          ..close();
      });
      expect(device.name, 'Salon & Mutfak');
      expect(device.manufacturer, 'Örnek AŞ');
      expect(device.model, 'TV-55');
      expect(device.protocols, {'ssdp_media'});
    });

    test('hata ya da yönlendirme cihazı kaybettirmez', () async {
      for (final code in [HttpStatus.notFound, HttpStatus.found]) {
        final device = await describe((request) {
          request.response
            ..statusCode = code
            ..headers.set('location', 'http://example.com/')
            ..close();
        });
        expect(device.ip, '127.0.0.1');
        expect(device.name, isNull);
      }
    });
  });
}
