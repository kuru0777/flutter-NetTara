import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/camera/camera_address_service.dart';
import 'package:nettara/services/camera/camera_dialects.dart';
import 'package:nettara/services/camera/camera_http.dart';
import 'package:nettara/services/camera/temporary_address.dart';
import 'package:nettara/services/network_interface_service.dart';
import 'package:nettara/services/ping_probe.dart';

import '../support/demo.dart';
import '../support/fake_camera.dart';

class _NoPing extends PingProbe {
  const _NoPing();

  @override
  Future<Map<String, int>> ping(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) async => const {};
}

/// Windows'un yerine geçer; verilen adres zaten bu bilgisayardadır.
class _FakeTemporary extends TemporaryAddress {
  _FakeTemporary({this.supported = true});

  final bool supported;
  final events = <String>[];

  @override
  bool get isSupported => supported;

  @override
  Future<Future<void> Function()> acquire({
    required String localIp,
    required String address,
    required int prefixLength,
  }) async {
    events.add('$localIp kartına $address/$prefixLength');
    return () async => events.add('geri alındı');
  }
}

const _hikAddress =
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<IPAddress version="2.0" xmlns="http://www.hikvision.com/ver20/XMLSchema">\n'
    '<ipVersion>dual</ipVersion>\n<addressingType>dynamic</addressingType>\n'
    '<ipAddress>192.168.1.64</ipAddress>\n'
    '<subnetMask>255.255.0.0</subnetMask>\n'
    '<ipv6Address>::</ipv6Address>\n<bitMask>0</bitMask>\n'
    '<DefaultGateway>\n<ipAddress>192.168.1.1</ipAddress>\n'
    '<ipv6Address>::</ipv6Address>\n</DefaultGateway>\n'
    '<PrimaryDNS>\n<ipAddress>8.8.8.8</ipAddress>\n</PrimaryDNS>\n'
    '</IPAddress>\n';

void main() {
  setUp(() => HttpOverrides.global = null);

  const target = NewAddress(
    ip: '127.0.0.2',
    prefixLength: 24,
    gateway: '127.0.0.1',
  );
  final noSecondAddress = Platform.isMacOS
      ? "macOS'ta yalnız 127.0.0.1 var"
      : false;

  Device device(
    String vendor, {
    String mac = '00:00:5E:00:53:01',
    bool answered = true,
  }) => Device(
    ip: '127.0.0.1',
    mac: mac,
    vendor: vendor,
    arpType: ArpEntryType.unknown,
    responseTimeMs: answered ? 3 : null,
  );

  AddressChangeRequest request(
    Device device, {
    String password = FakeCamera.password,
  }) => AddressChangeRequest(
    device: device,
    address: target,
    user: FakeCamera.user,
    password: password,
  );

  CameraAddressService service(
    FakeCamera camera, {
    TemporaryAddress? temporary,
    Duration findTimeout = const Duration(seconds: 6),
  }) => CameraAddressService(
    interfaces: () async => const [demoInterface],
    temporary: temporary ?? _FakeTemporary(supported: false),
    ping: const _NoPing(),
    ports: [camera.port],
    // Testi çalıştıran bilgisayarda bu portlar açık olabilir.
    occupancyPorts: const [],
    findTimeout: findTimeout,
  );

  Future<FakeCamera> start(
    Future<void> Function(FakeCamera, HttpRequest, String) handler,
  ) async {
    final camera = await FakeCamera.start(handler);
    addTearDown(camera.close);
    return camera;
  }

  Matcher fails(CameraErrorKind kind) =>
      throwsA(isA<CameraException>().having((e) => e.kind, 'kind', kind));

  Future<FakeCamera> hikvision({
    String mac = '00:00:5e:00:53:01',
    String status = '1',
    bool moves = true,
    int writeCode = 200,
    void Function(String body)? onWrite,
  }) => start((camera, request, body) async {
    if (!camera.allows(request)) return;
    final response = request.response;
    switch ((request.method, request.uri.path)) {
      case ('GET', '/ISAPI/System/deviceInfo'):
        response.write(
          '<DeviceInfo version="2.0"><deviceName>Giriş</deviceName>'
          '<macAddress>$mac</macAddress></DeviceInfo>',
        );
      case ('GET', '/ISAPI/System/Network/interfaces/1/ipAddress'):
        response.write(_hikAddress);
      case ('PUT', '/ISAPI/System/Network/interfaces/1/ipAddress'):
        onWrite?.call(body);
        response.statusCode = writeCode;
        response.write(
          '<ResponseStatus><statusCode>$status</statusCode>'
          '<subStatusCode>badParameters</subStatusCode></ResponseStatus>',
        );
        if (moves && status == '1') await camera.moveTo(target.ip);
      case ('PUT', '/ISAPI/System/reboot'):
        if (moves) await camera.moveTo(target.ip);
      default:
        response.statusCode = 404;
    }
  });

  group('HTTP Digest', () {
    String answer(String algorithm) => digestAnswer(
      'Digest realm="http-auth@example.org", qop="auth, auth-int", '
      'algorithm=$algorithm, '
      'nonce="7ypf/xlj9XXwfDPEoM4URrv/xwf94BcCAzFZH4GiTo0v", '
      'opaque="FQhe/qaU925kfnzjCev0ciny7QMkPqMAFRtzCUYo5tdS"',
      method: 'GET',
      uri: '/dir/index.html',
      user: 'Mufasa',
      password: 'Circle of Life',
      clientNonce: 'f2/wE4q74E6zIJEtWaHKaf5wv/H5QzzpXusqGemxURZJ',
    );

    test('RFC 7616 örnekleri tutar', () {
      expect(
        answer('MD5'),
        contains('response="8ca523f5e9506fed4657c9700eebdbec"'),
      );
      expect(
        answer('SHA-256'),
        contains(
          'response="753927fa0e85d155564e2e272a28d1802ca10daf4496794697cf'
          '8db5856cb6c1"',
        ),
      );
    });
  });

  group('Hikvision', () {
    test('yalnız adres alanları değişir, DNS ve IPv6 kalır', () {
      final edited = HikvisionDialect.editAddress(
        _hikAddress,
        const NewAddress(
          ip: '192.168.50.138',
          prefixLength: 24,
          gateway: '192.168.50.1',
        ),
      )!;
      expect(
        edited,
        _hikAddress
            .replaceFirst('192.168.1.64', '192.168.50.138')
            .replaceFirst('255.255.0.0', '255.255.255.0')
            .replaceFirst('192.168.1.1<', '192.168.50.1<')
            .replaceFirst('dynamic', 'static'),
      );
      expect(HikvisionDialect.editAddress('<html/>', target), isNull);
    });

    test('adres yazılır, kamera yeni adresinde bulunur', () async {
      String? written;
      final camera = await hikvision(onWrite: (body) => written = body);
      final steps = <AddressChangeStep>[];
      final found = await service(camera)
          .change(request(device('Hangzhou Hikvision')), onStep: steps.add);
      expect(found, isTrue);
      expect(written, contains('<ipAddress>127.0.0.2</ipAddress>'));
      expect(camera.failedLogins, 0);
      expect(steps, [
        AddressChangeStep.checking,
        AddressChangeStep.signingIn,
        AddressChangeStep.writing,
        AddressChangeStep.finding,
      ]);
    }, skip: noSecondAddress);

    test('istiyorsa yeniden başlatılır', () async {
      final camera = await hikvision(status: '7');
      expect(
        await service(camera).change(request(device('Hikvision'))),
        isTrue,
      );
      expect(camera.log, contains('PUT /ISAPI/System/reboot'));
    }, skip: noSecondAddress);

    test('yanlış şifre yalnız bir kez denenir, hiçbir şey yazılmaz', () async {
      final camera = await hikvision();
      await expectLater(
        service(camera)
            .change(request(device('Hikvision'), password: FakeCamera.user)),
        fails(CameraErrorKind.wrongPassword),
      );
      expect(camera.failedLogins, 1);
      expect(camera.log.where((l) => l.startsWith('PUT')), isEmpty);
    });

    test('aynı adresteki başka kameranın ayarı yazılmaz', () async {
      final camera = await hikvision(mac: '00:00:5e:00:53:99');
      await expectLater(
        service(camera).change(request(device('Hikvision'))),
        fails(CameraErrorKind.otherDevice),
      );
      expect(camera.log.where((l) => l.startsWith('PUT')), isEmpty);
    });

    test('kamera kabul etmezse söylediği neden taşınır', () async {
      final camera = await hikvision(status: '6', writeCode: 400);
      await expectLater(
        service(camera).change(request(device('Hikvision'))),
        throwsA(
          isA<CameraException>()
              .having((e) => e.kind, 'kind', CameraErrorKind.rejected)
              .having((e) => e.detail, 'detail', 'badParameters'),
        ),
      );
    });

    test('yazıldı ama yeni adreste çıkmadıysa bulunamadı denir', () async {
      final camera = await hikvision(moves: false);
      expect(
        await service(
          camera,
          findTimeout: const Duration(seconds: 1),
        ).change(request(device('Hikvision'))),
        isFalse,
      );
    });
  });

  group('Dahua', () {
    Future<FakeCamera> dahua({String answer = 'OK\r\n'}) =>
        start((camera, request, _) async {
          if (!camera.allows(request)) return;
          final query = request.uri.queryParameters;
          if (query['action'] == 'getConfig') {
            request.response.write(
              'table.Network.DefaultInterface=eth2\r\n'
              'table.Network.eth2.DhcpEnable=true\r\n'
              'table.Network.eth2.IPAddress=127.0.0.1\r\n'
              'table.Network.eth2.PhysicalAddress=00:00:5e:00:53:01\r\n',
            );
            return;
          }
          request.response.write(answer);
          if (answer.startsWith('OK')) await camera.moveTo(target.ip);
        });

    test('varsayılan kartın adresi yazılır', () async {
      final camera = await dahua();
      expect(
        await service(camera).change(request(device('Zhejiang Dahua'))),
        isTrue,
      );
      expect(
        camera.log,
        contains(
          'GET /cgi-bin/configManager.cgi?action=setConfig'
          '&Network.eth2.DhcpEnable=false&Network.eth2.IPAddress=127.0.0.2'
          '&Network.eth2.SubnetMask=255.255.255.0'
          '&Network.eth2.DefaultGateway=127.0.0.1',
        ),
      );
    }, skip: noSecondAddress);

    test('reddedilirse hata verir', () async {
      final camera = await dahua(answer: 'Error\r\nBad Request!');
      await expectLater(
        service(camera).change(request(device('Dahua'))),
        fails(CameraErrorKind.rejected),
      );
    });
  });

  group('ONVIF', () {
    test('şifre özeti belgedeki örnekle aynı', () {
      // ONVIF Application Programmer's Guide'daki örnek.
      expect(
        OnvifDialect.passwordDigest(
          // Base64: LKqI6G/AikKCQrN0zqZFlg==
          const [
            0x2C, 0xAA, 0x88, 0xE8, 0x6F, 0xC0, 0x8A, 0x42, //
            0x82, 0x42, 0xB3, 0x74, 0xCE, 0xA6, 0x45, 0x96,
          ],
          '2010-09-16T07:50:45Z',
          'userpassword',
        ),
        'tuOSpGlFlIXsozq4HFNeeGeFLEI=',
      );
    });

    test(
      'kameranın saatiyle girer, yazar, geçidi yeni adreste verir',
      () async {
        final bodies = <String>[];
        final camera = await start((camera, request, body) async {
          bodies.add(body);
          final response = request.response;
          if (body.contains('GetSystemDateAndTime')) {
            response.write(
              '<e><tt:UTCDateTime><tt:Time><tt:Hour>3</tt:Hour>'
              '<tt:Minute>4</tt:Minute><tt:Second>5</tt:Second></tt:Time>'
              '<tt:Date><tt:Year>2009</tt:Year><tt:Month>1</tt:Month>'
              '<tt:Day>2</tt:Day></tt:Date></tt:UTCDateTime></e>',
            );
          } else if (body.contains('<tds:GetNetworkInterfaces/>')) {
            response.write(
              '<e><tds:NetworkInterfaces token="lan0"><tt:Info>'
              '<tt:HwAddress>00:00:5E:00:53:01</tt:HwAddress></tt:Info>'
              '</tds:NetworkInterfaces></e>',
            );
          } else if (body.contains('SetNetworkInterfaces')) {
            response.write('<e><tds:RebootNeeded>true</tds:RebootNeeded></e>');
          } else if (body.contains('SystemReboot')) {
            await camera.moveTo(target.ip);
          }
        });
        expect(
          await service(camera).change(request(device('Bilinmeyen Kamera'))),
          isTrue,
        );
        final write = bodies.firstWhere(
          (b) => b.contains('<tds:SetNetworkInter'),
        );
        expect(write, contains('<tds:InterfaceToken>lan0<'));
        expect(write, contains('<tt:Address>127.0.0.2<'));
        expect(write, contains('<wsu:Created>2009-01-02T03:04:'));
        expect(bodies.last, contains('<tds:IPv4Address>127.0.0.1<'));
      },
      skip: noSecondAddress,
    );

    test('girişi reddederse yanlış şifre denir', () async {
      final camera = await start((_, request, body) async {
        if (body.contains('GetSystemDateAndTime')) return;
        request.response
          ..statusCode = 400
          ..write('<e><s:Value>ter:NotAuthorized</s:Value></e>');
      });
      await expectLater(
        service(camera).change(request(device('Bilinmeyen'))),
        fails(CameraErrorKind.wrongPassword),
      );
    });
  });

  group('kameraya giden yol', () {
    final faraway = Device(
      ip: '192.168.1.108',
      mac: '',
      vendor: 'Dahua',
      arpType: ArpEntryType.unknown,
    );
    CameraAddressService routes({required bool windows}) =>
        CameraAddressService(
          interfaces: () async => const [demoInterface],
          temporary: _FakeTemporary(supported: windows),
        );

    test('kendi ağındaysa doğrudan, o karttan', () async {
      final route = await routes(windows: true).routeTo(demoDevices[5]);
      expect(route.kind, CameraRouteKind.direct);
      expect(route.source?.address, demoInterface.address);
    });

    test('yanlış ağdaysa Windows geçici adres alır, telefon yapamaz', () async {
      final windows = await routes(windows: true).routeTo(faraway);
      expect(windows.kind, CameraRouteKind.borrow);
      expect(windows.localIp, demoInterface.address);
      expect(
        (await routes(windows: false).routeTo(faraway)).kind,
        CameraRouteKind.none,
      );
    });

    test('elle o aralıktan adres verilmişse telefon da ulaşır', () async {
      const second = LocalNetworkInterface(
        name: 'wlan0',
        address: '192.168.1.250',
        prefixLength: 24,
        isVirtual: false,
      );
      final route = await CameraAddressService(
        interfaces: () async => const [demoInterface, second],
        temporary: _FakeTemporary(supported: false),
      ).routeTo(faraway);
      expect(route.source?.address, second.address);
    });
  });

  test(
    'geçici adres yazmadan önce alınır, hata olsa da geri verilir',
    () async {
      for (final password in [FakeCamera.password, FakeCamera.user]) {
        final camera = await hikvision(moves: false);
        final temporary = _FakeTemporary();
        try {
          await service(
            camera,
            temporary: temporary,
            findTimeout: Duration.zero,
          ).change(
            request(device('Hikvision', answered: false), password: password),
            helperAddress: '127.0.0.1',
          );
        } on CameraException catch (e) {
          expect(e.kind, CameraErrorKind.wrongPassword);
        }
        expect(temporary.events, [
          '${demoInterface.address} kartına 127.0.0.1/24',
          'geri alındı',
        ]);
        expect(camera.log, isNotEmpty);
      }
    },
  );

  test('yeni adres doluysa kameraya dokunulmaz', () async {
    final camera = await hikvision();
    final taken = CameraAddressService(
      interfaces: () async => const [demoInterface],
      ping: const _EveryonePings(),
      ports: [camera.port],
    );
    await expectLater(
      taken.change(request(device('Hikvision'))),
      fails(CameraErrorKind.addressTaken),
    );
    expect(camera.log, isEmpty);
  });

  test('kamera kapalıysa ulaşılamadı denir', () async {
    final camera = await hikvision();
    await camera.close();
    await expectLater(
      service(camera).change(request(device('Hikvision'))),
      fails(CameraErrorKind.unreachable),
    );
  });

  test('girilen adres denetlenir', () {
    NewAddressProblem? of(
      String ip, {
      String gateway = '192.168.50.1',
      int prefix = 24,
    }) => CameraAddressService.problemOf(
      NewAddress(ip: ip, prefixLength: prefix, gateway: gateway),
      device: demoDevices[5],
      others: demoDevices,
    );
    expect(of('192.168.50.138'), isNull);
    expect(of('192.168.50.300'), NewAddressProblem.invalid);
    expect(of('192.168.50.255'), NewAddressProblem.invalid);
    expect(of('8.8.8.8'), NewAddressProblem.invalid);
    expect(
      of('192.168.50.138', gateway: '192.168.1.1'),
      NewAddressProblem.gateway,
    );
    expect(of(demoDevices[5].ip), NewAddressProblem.same);
    expect(of('192.168.50.11'), NewAddressProblem.taken);
  });

  test('dil üreticiden ve modelden seçilir', () {
    Device of(String vendor, [String? model]) => device(vendor).copyWith(
      classification: DeviceClassification(
        deviceClass: DeviceClass.ipCamera,
        score: 100,
        evidence: const [],
        model: model,
      ),
    );
    expect(
      CameraLanguage.of(of('Hangzhou Hikvision Digital')).first,
      CameraLanguage.hikvision,
    );
    expect(
      CameraLanguage.of(of(kUnknownVendor, 'IPC-HFW2831E')).first,
      CameraLanguage.dahua,
    );
    expect(CameraLanguage.of(of('Axis')), [CameraLanguage.onvif]);
  });
}

class _EveryonePings extends PingProbe {
  const _EveryonePings();

  @override
  Future<Map<String, int>> ping(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) async => {for (final ip in ips) ip: 1};
}
