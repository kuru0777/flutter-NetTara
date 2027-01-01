import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/camera_report.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/scan_config.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/services/arp/arp_table_reader.dart';
import 'package:nettara/services/fingerprint/device_classifier.dart';
import 'package:nettara/services/history_service.dart';
import 'package:nettara/services/mac_vendor_service.dart';
import 'package:nettara/services/network_scan_service.dart';
import 'package:nettara/services/probes/device_enrichment_service.dart';
import 'package:nettara/services/probes/maker_camera_discovery.dart';
import 'package:nettara/services/probes/onvif_discovery.dart';
import 'package:nettara/utils/ip_utils.dart';

import '../support/demo.dart';
import '../support/harness.dart';

class _NoOnvif extends OnvifDiscovery {
  const _NoOnvif();

  @override
  Future<List<OnvifDevice>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) async => const [];
}

class _TwoFreshCameras extends MakerCameraDiscovery {
  const _TwoFreshCameras();

  @override
  Future<List<MakerCamera>> discover({
    String? bindAddress,
    bool Function()? isCancelled,
  }) async => [
    for (final n in [1, 2])
      MakerCamera(
        maker: CameraMaker.dahua,
        ip: '192.0.2.108',
        mac: '00:00:5e:00:53:0$n',
        model: 'IPC-HFW2831E',
        kind: 'maker_camera',
      ),
  ];
}

class _NoVendors extends MacVendorService {
  @override
  Future<void> initialize() async {}
}

/// Tarama motorunu gerçek soketlerle, yalnız bu bilgisayarın kendi
/// (127.0.0.x) adreslerinde sınar; ağa paket çıkmaz.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HistoryService history;
  late NetworkScanService service;

  setUp(() {
    // Test bağlayıcısının sahte HttpClient'ı gerçek soketleri etkilemez.
    HttpOverrides.global = null;
    history = memoryHistory();
    service = NetworkScanService(
      macVendorService: _NoVendors(),
      historyService: history,
      arpTableReader: const UnsupportedArpTableReader(),
    );
  });
  tearDown(() => history.close());

  ScanConfig config({
    ScanType type = ScanType.simple,
    List<int> ports = const [],
    String range = '127.0.0.0/29',
  }) => ScanConfig(
    scanType: type,
    ranges: [IpUtils.tryParseCidr(range)!],
    ports: ports,
    probeTimeout: const Duration(milliseconds: 300),
    portTimeout: const Duration(milliseconds: 300),
    resolveHostnames: false,
    identifyDevices: false,
  );

  test('cihazları bulur, sonuç geçmişe yazılır', () async {
    final events = await service.scan(config()).toList();

    expect(events.last.phase, ScanPhase.completed);
    expect(events.last.devices.map((d) => d.ip), contains('127.0.0.1'));
    // Keşif sürerken de bulunanlar yayınlanır.
    expect(
      events
          .where((e) => e.phase == ScanPhase.discovering)
          .any((e) => e.devices.isNotEmpty),
      isTrue,
    );
    final saved = (await history.getScanHistory()).single;
    expect(saved.ranges, ['127.0.0.0/29']);
  }, skip: Platform.isLinux ? false : 'yalnız Linux tüm 127/8\'i yanıtlar');

  test('Ekstrem tarama açık portu bulur, kapalıyı yazmaz', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((s) => s.destroy());
    addTearDown(server.close);

    final events = await service
        .scan(
          config(
            type: ScanType.extreme,
            ports: [server.port, 1],
            range: '127.0.0.1/32',
          ),
        )
        .toList();

    expect(events.last.phase, ScanPhase.completed);
    expect(events.last.devices.single.openPorts, [server.port]);
  });

  test('aralığın dışındaki, aynı adresteki iki kamera bulunur ve '
      'geçmişe yazılır', () async {
    final service = NetworkScanService(
      macVendorService: _NoVendors(),
      historyService: history,
      arpTableReader: const UnsupportedArpTableReader(),
      enrichmentService: const DeviceEnrichmentService(
        onvifDiscovery: _NoOnvif(),
        makerDiscovery: _TwoFreshCameras(),
      ),
    );
    final events = await service
        .scan(
          ScanConfig(
            scanType: ScanType.simple,
            ranges: [IpUtils.tryParseCidr('127.0.0.1/32')!],
            probeTimeout: const Duration(milliseconds: 200),
            resolveHostnames: false,
            discoverMdns: false,
          ),
        )
        .toList();

    final cameras = events.last.devices.where((d) => d.ip == '192.0.2.108');
    expect(cameras, hasLength(2));
    for (final camera in cameras) {
      expect(camera.classification.shownClass, DeviceClass.ipCamera);
      expect(camera.classification.model, 'IPC-HFW2831E');
      expect(camera.vendor, 'Dahua');
    }
    final report = CameraReport.build(await history.getScanHistory())!;
    expect(report.of(CameraState.wrongNetwork), hasLength(2));
    expect(report.cameras.first.sharedWith, hasLength(1));
  });

  test('durdurulunca iptal ile biter ve geçmişe yazılmaz', () async {
    final phases = <ScanPhase>[];
    await for (final event in service.scan(config(range: '127.0.0.0/24'))) {
      phases.add(event.phase);
      if (event.phase == ScanPhase.discovering) service.cancel();
    }
    expect(phases.last, ScanPhase.cancelled);
    expect(await history.getScanHistory(), isEmpty);
  });

  group('cihazın söylediği MAC', () {
    const said = '00:00:5e:00:53:01';
    String vendorOf(String mac) => mac == said ? 'Örnek AŞ' : kUnknownVendor;
    final bare = demoDevice(9, withMac: false);
    Device apply(Device device, DeviceSignals? signals) =>
        NetworkScanService.withSaidMac(device, signals, vendorOf);

    test('boşsa doldurur, üreticiyi bulur', () {
      final device = apply(bare, const DeviceSignals(mac: said));
      expect(device.mac, said);
      expect(device.vendor, 'Örnek AŞ');
      expect(apply(bare, null).mac, isEmpty);
    });

    test("ARP'tan okunan adresi değiştirmez", () {
      final known = demoDevice(9);
      expect(apply(known, const DeviceSignals(mac: said)).mac, known.mac);
    });

    test('kimlikten çıkan adres ancak üreticisi biliniyorsa sayılır', () {
      expect(apply(bare, const DeviceSignals(possibleMac: said)).mac, said);
      expect(
        apply(bare, const DeviceSignals(possibleMac: '00:00:5e:00:53:02')).mac,
        isEmpty,
      );
    });
  });

  group('üretici aramasında çıkan kameralar', () {
    final now = DateTime(2026, 8, 14);
    MakerCamera said(String ip, int n) => MakerCamera(
      maker: CameraMaker.dahua,
      ip: ip,
      mac: '00:00:5e:00:53:${n.toRadixString(16).padLeft(2, '0')}',
      model: 'IPC-$n',
      kind: 'maker_camera',
    );
    List<Device> merge(List<Device> devices, List<MakerCamera> cameras) =>
        NetworkScanService.withMakerCameras(
          devices,
          cameras,
          (_) => kUnknownVendor,
          now,
        );

    test('listede olan kamera ikinci kez eklenmez', () {
      final known = demoDevice(14);
      final bare = demoDevice(15, withMac: false);
      final result = merge(
        [known, bare],
        [said('192.168.50.14', 14), said('192.168.50.15', 15)],
      );
      expect(result, hasLength(2));
      expect(result.first.mac, known.mac);
      expect(result.last.mac, '00:00:5e:00:53:0f');
      expect(result.last.vendor, 'Dahua');
    });

    test('ağın dışındaki ve aynı adresteki kameralar ayrı ayrı eklenir', () {
      final result = merge(
        [demoDevice(64, type: DeviceClass.computer)],
        [
          said('192.168.1.108', 1),
          said('192.168.1.108', 2),
          said('192.168.50.64', 3),
        ],
      );
      expect(result.map((d) => d.ip), [
        '192.168.50.64',
        '192.168.1.108',
        '192.168.1.108',
        '192.168.50.64',
      ]);
      expect(result.map((d) => d.mac).toSet(), hasLength(4));
    });

    test('çakışan adreste herkes yalnız kendi sinyalini alır', () {
      final pc = demoDevice(64);
      final cameras = [said('192.168.50.64', 3)];
      final all = merge([pc], cameras);
      const byIp = DeviceSignals(confirmedProtocols: {'netbios'});
      DeviceSignals? of(Device d) =>
          NetworkScanService.signalsFor(d, all, byIp, cameras);
      expect(of(all.first)!.confirmedProtocols, {'netbios'});
      expect(of(all.last)!.confirmedProtocols, {'maker_camera'});
      expect(of(all.last)!.model, 'IPC-3');

      final alone = merge(const [], cameras).single;
      expect(
        NetworkScanService.signalsFor(
          alone,
          [alone],
          byIp,
          cameras,
        )!.confirmedProtocols,
        {'maker_camera', 'netbios'},
      );
    });
  });

  test('aralık yoksa hata türü bildirilir', () async {
    final events = await service
        .scan(const ScanConfig(scanType: ScanType.simple, ranges: []))
        .toList();
    expect(events.single.error?.kind, ScanErrorKind.noNetwork);
  });

  test('test boyunca varlıklar yüklenebiliyor', () async {
    // Katalog bulunamazsa tür tanıma sessizce kapanırdı.
    expect(await rootBundle.loadString('assets/fingerprints.json'), isNotEmpty);
  });
}
