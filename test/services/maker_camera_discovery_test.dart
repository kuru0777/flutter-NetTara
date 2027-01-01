import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/services/fingerprint/device_classifier.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog.dart';
import 'package:nettara/services/probes/maker_camera_discovery.dart';

import '../support/demo.dart';

Uint8List hik({
  String ip = '192.0.2.64',
  String mac = '00-00-5e-00-53-01',
  String model = 'DS-2CD2143G2-I',
}) => utf8.encode(
  '<?xml version="1.0" encoding="UTF-8" ?>\r\n<ProbeMatch>\r\n'
  '<Uuid>6E657474-6172-4100-8000-000000000001</Uuid>\r\n'
  '<Types>inquiry</Types>\r\n<DeviceType>1</DeviceType>\r\n'
  '<DeviceDescription>$model</DeviceDescription>\r\n'
  '<MAC>$mac</MAC>\r\n<IPv4Address>$ip</IPv4Address>\r\n'
  '<IPv4SubnetMask>255.255.255.0</IPv4SubnetMask>\r\n</ProbeMatch>\r\n',
);

Uint8List dahua({
  String ip = '192.0.2.108',
  String mac = '00:00:5e:00:53:09',
  String type = 'IPC-HDW2431T',
  String deviceClass = 'IPC',
  String tail = '\n\x00',
}) {
  final body = utf8.encode(
    '${jsonEncode({
      'mac': mac,
      'method': 'client.notifyDevInfo',
      'params': {
        'deviceInfo': {
          'DeviceClass': deviceClass,
          'DeviceType': type,
          'HttpPort': 80,
          'IPv4Address': {'DhcpEnable': false, 'IPAddress': ip, 'SubnetMask': '255.255.255.0'},
        },
      },
    })}$tail',
  );
  return Uint8List.fromList([
    ...MakerCameraDiscovery.dahuaQuery(unicast: true).take(32),
    ...body,
  ]);
}

void main() {
  const source = '192.0.2.9';

  group('Hikvision yanıtı', () {
    MakerCamera? parse(Uint8List data) =>
        MakerCameraDiscovery.parseHikvision(data, source);

    test('adres, MAC ve model okunur', () {
      final camera = parse(hik())!;
      expect(camera.ip, '192.0.2.64');
      expect(camera.mac, '00:00:5e:00:53:01');
      expect(camera.model, 'DS-2CD2143G2-I');
      expect(camera.kind, 'maker_camera');
    });

    test('adresi boş cihazda paketin geldiği adres kullanılır', () {
      expect(parse(hik(ip: '0.0.0.0'))!.ip, source);
      expect(parse(hik(ip: '239.1.1.1'))!.ip, source);
      expect(parse(hik(ip: 'bozuk'))!.ip, source);
    });

    test('kendi sorumuz yanıt sayılmaz', () {
      expect(parse(MakerCameraDiscovery.hikvisionQuery), isNull);
      expect(parse(Uint8List.fromList([0xFF, 0, 1])), isNull);
    });

    test('tür model adından çıkar', () {
      String of(String model) => MakerCameraDiscovery.hikvisionKind(model);
      expect(of('DS-2DE4425IW-DE'), 'maker_camera');
      expect(of('iDS-2CD7A46G0'), 'maker_camera');
      expect(of('IPC-B140H'), 'maker_camera');
      expect(of('DS-7616NI-K2'), 'maker_recorder');
      expect(of('iDS-7208HUHI-M1'), 'maker_recorder');
      expect(of('NVR-108MH-C'), 'maker_recorder');
      expect(of('DS-3E0310P-E'), 'maker_switch');
      expect(of('DS-K1T341'), 'maker_other');
    });
  });

  group('Dahua yanıtı', () {
    MakerCamera? parse(Uint8List data) =>
        MakerCameraDiscovery.parseDahua(data, source);

    test('başlık atlanır, adres, MAC ve model okunur', () {
      final camera = parse(dahua())!;
      expect(camera.ip, '192.0.2.108');
      expect(camera.mac, '00:00:5e:00:53:09');
      expect(camera.model, 'IPC-HDW2431T');
      expect(camera.kind, 'maker_camera');
      expect(parse(dahua(tail: '')), isNotNull);
    });

    test('kayıt cihazı ayrılır', () {
      expect(
        parse(dahua(deviceClass: 'NVR', type: 'DHI-NVR4108'))!.kind,
        'maker_recorder',
      );
      expect(MakerCameraDiscovery.dahuaKind('SD SD49225'), 'maker_camera');
      expect(MakerCameraDiscovery.dahuaKind('VTO VTO2202F'), 'maker_other');
    });

    test('kendi sorumuz ve bozuk paket yanıt sayılmaz', () {
      expect(parse(MakerCameraDiscovery.dahuaQuery(unicast: false)), isNull);
      final good = dahua();
      for (var length = 0; length < good.length - 3; length++) {
        expect(
          parse(Uint8List.sublistView(good, 0, length)),
          isNull,
          reason: '$length bayt',
        );
      }
      expect(parse(utf8.encode('{"params":{"deviceInfo":[1]}}')), isNull);
      expect(parse(utf8.encode('{"params":7}')), isNull);
    });

    test('soru başlığı gövdenin uzunluğunu taşır', () {
      final query = MakerCameraDiscovery.dahuaQuery(unicast: true);
      final length = query.length - 32;
      expect(query.sublist(0, 8), [0x20, 0, 0, 0, ...utf8.encode('DHIP')]);
      expect(ByteData.sublistView(query).getUint32(16, Endian.little), length);
      expect(ByteData.sublistView(query).getUint32(24, Endian.little), length);
      expect(jsonDecode(utf8.decode(query.sublist(32))), {
        'method': 'DHDiscover.search',
        'params': {'mac': '', 'uni': 1},
      });
    });
  });

  test('katalog üç türü de kesin sayar', () {
    final classifier = DeviceClassifier(
      FingerprintCatalog.parse(
        File('assets/fingerprints.json').readAsStringSync(),
      ),
    );
    DeviceClassification of(String kind, String model) => classifier.classify(
      demoDevice(9),
      signals: MakerCamera(
        maker: CameraMaker.hikvision,
        ip: '192.0.2.1',
        kind: kind,
        model: model,
      ).signals,
    );
    for (final (kind, model, type) in const [
      ('maker_camera', 'DS-2CD2143G2-I', DeviceClass.ipCamera),
      ('maker_recorder', 'DS-7616NI-K2', DeviceClass.nvr),
      ('maker_switch', 'DS-3E0310P-E', DeviceClass.managedSwitch),
    ]) {
      final result = of(kind, model);
      expect(result.shownClass, type);
      expect(result.score, 100);
      expect(result.model, model);
    }
  });

  group('arama (yalnız bu bilgisayarın içinde)', () {
    Future<int> freePort() async {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final port = socket.port;
      socket.close();
      return port;
    }

    MakerCameraDiscovery discovery(int hikPort, int dahuaPort) =>
        MakerCameraDiscovery(
          timeout: const Duration(milliseconds: 1200),
          hikvisionPort: hikPort,
          dahuaPort: dahuaPort,
          hikvisionGroup: '127.0.0.1',
          dahuaGroups: const ['127.0.0.1'],
        );

    test('üreticinin portuna yayınlanan yanıtlar duyulur, aynı adresteki '
        'iki kamera ayrı kalır', () async {
      final hikPort = await freePort();
      final dahuaPort = await freePort();
      final device = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(device.close);
      final repeat = Timer.periodic(const Duration(milliseconds: 100), (_) {
        for (final n in [1, 2]) {
          device.send(
            hik(mac: '00-00-5e-00-53-0$n'),
            InternetAddress.loopbackIPv4,
            hikPort,
          );
        }
        device.send(dahua(), InternetAddress.loopbackIPv4, dahuaPort);
      });
      addTearDown(repeat.cancel);

      final found = await discovery(hikPort, dahuaPort).discover();
      expect(found.map((c) => '${c.ip} ${c.mac}').toSet(), {
        '192.0.2.64 00:00:5e:00:53:01',
        '192.0.2.64 00:00:5e:00:53:02',
        '192.0.2.108 00:00:5e:00:53:09',
      });
    });

    test('port başka programdaysa boş porttan sorulur', () async {
      // macOS, yalnız 127.0.0.1'de duran portu dolu saymaz; hepsi tutulur.
      final busy = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: false,
      );
      addTearDown(busy.close);
      busy.listen((event) {
        final datagram = event == RawSocketEvent.read ? busy.receive() : null;
        if (datagram == null) return;
        expect(datagram.data, MakerCameraDiscovery.hikvisionQuery);
        busy.send(hik(), datagram.address, datagram.port);
      });
      final found = await discovery(busy.port, await freePort()).discover();
      expect(found.single.model, 'DS-2CD2143G2-I');
    }, skip: Platform.isWindows ? 'Windows dolu portu da paylaştırır' : false);

    test('durdurulunca beklemez', () async {
      final watch = Stopwatch()..start();
      await MakerCameraDiscovery(
        hikvisionPort: await freePort(),
        dahuaPort: await freePort(),
        hikvisionGroup: '127.0.0.1',
        dahuaGroups: const ['127.0.0.1'],
      ).discover(isCancelled: () => true);
      expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    });
  });
}
