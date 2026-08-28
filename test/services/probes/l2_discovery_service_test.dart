import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/services/fingerprint/device_classifier.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog.dart';
import 'package:nettara/services/probes/device_enrichment_service.dart';
import 'package:nettara/services/probes/l2_capture.dart';
import 'package:nettara/services/probes/l2_discovery_service.dart';

L2Neighbor _neighbor({
  required Set<L2Capability> caps,
  List<String> ips = const ['192.168.1.2'],
  String? name = 'core-sw',
  String? platform = 'cisco WS-C2960',
  String? sysDesc,
}) {
  return L2Neighbor(
    protocol: L2DiscoveryProtocol.lldp,
    chassisId: 'aa:bb:cc:dd:ee:ff',
    portId: 'Gi0/1',
    systemName: name,
    systemDescription: sysDesc,
    platform: platform,
    capabilities: caps,
    managementIps: ips,
  );
}

/// Sabit komşular döndüren sahte yakalayıcı (enrichment testleri için).
class _FakeCapture extends L2CaptureReader {
  _FakeCapture(this.neighbors);

  final List<L2Neighbor> neighbors;
  bool called = false;

  @override
  bool get isSupported => true;

  @override
  Future<L2CaptureOutcome> listen({
    String? localIp,
    Duration timeout = const Duration(seconds: 65),
    String? bpfFilter,
  }) async {
    called = true;
    return L2CaptureOutcome(status: L2CaptureStatus.ok, neighbors: neighbors);
  }
}

void main() {
  group('L2DiscoveryService.signalsByIp', () {
    test('switch komşusu l2_switch etiketi + model + banner üretir', () {
      final map = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.bridge}),
      ]);
      expect(map.keys, ['192.168.1.2']);
      final sig = map['192.168.1.2']!;
      expect(sig.confirmedProtocols, contains('l2_switch'));
      expect(sig.model, 'cisco WS-C2960');
      expect(sig.banners, contains('core-sw'));
    });

    test('router ve AP komşuları doğru etiketlenir', () {
      final router = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.router}, ips: ['10.0.0.1']),
      ]);
      expect(router['10.0.0.1']!.confirmedProtocols, contains('l2_router'));

      final ap = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.wlanAccessPoint}, ips: ['10.0.0.2']),
      ]);
      expect(ap['10.0.0.2']!.confirmedProtocols, contains('l2_ap'));
    });

    test('sınıflandırılamayan komşu (yalnız uç istasyon) atlanır', () {
      final map = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.stationOnly}),
      ]);
      expect(map, isEmpty);
    });

    test('yönetim IP\'si olmayan komşu atlanır', () {
      final map = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.bridge}, ips: const []),
      ]);
      expect(map, isEmpty);
    });

    test('aynı IP\'de switch+router yetenekleri birleşir', () {
      final map = L2DiscoveryService.signalsByIp([
        _neighbor(caps: {L2Capability.bridge, L2Capability.router}),
      ]);
      expect(
        map['192.168.1.2']!.confirmedProtocols,
        containsAll(['l2_switch', 'l2_router']),
      );
    });
  });

  group('L2 sinyalleri sınıflandırmaya döner', () {
    const catalogJson = '''
{
  "version": 1,
  "classes": [
    {"id": "managed_switch", "rules": [
      {"type": "protocol", "values": ["l2_switch"], "score": 100, "reason": "LLDP switch"}
    ]},
    {"id": "router", "rules": [
      {"type": "protocol", "values": ["l2_router"], "score": 100, "reason": "LLDP router"}
    ]},
    {"id": "access_point", "rules": [
      {"type": "protocol", "values": ["l2_ap"], "score": 100, "reason": "LLDP AP"}
    ]}
  ]
}
''';

    late DeviceClassifier classifier;

    setUp(() {
      classifier = DeviceClassifier(FingerprintCatalog.parse(catalogJson));
    });

    Device device(String ip) => Device(
      ip: ip,
      mac: 'aa:bb:cc:dd:ee:ff',
      vendor: 'Bilinmiyor',
      arpType: ArpEntryType.dynamic,
      openPorts: const [],
    );

    test('l2_switch → managed switch (kesin puan)', () {
      final c = classifier.classify(
        device('192.168.1.2'),
        signals: const DeviceSignals(confirmedProtocols: {'l2_switch'}),
      );
      expect(c.deviceClass, DeviceClass.managedSwitch);
      expect(c.score, 100);
    });

    test('l2_router → router, l2_ap → access point', () {
      expect(
        classifier
            .classify(
              device('10.0.0.1'),
              signals: const DeviceSignals(confirmedProtocols: {'l2_router'}),
            )
            .deviceClass,
        DeviceClass.router,
      );
      expect(
        classifier
            .classify(
              device('10.0.0.2'),
              signals: const DeviceSignals(confirmedProtocols: {'l2_ap'}),
            )
            .deviceClass,
        DeviceClass.accessPoint,
      );
    });
  });

  group('DeviceEnrichmentService LLDP entegrasyonu', () {
    Device device(String ip) => Device(
      ip: ip,
      mac: '',
      vendor: 'Test',
      arpType: ArpEntryType.dynamic,
      openPorts: const [],
    );

    test(
      'discoverLldp açıkken komşu sinyalleri toplanır ve dışa verilir',
      () async {
        final fake = _FakeCapture([
          _neighbor(caps: {L2Capability.bridge}),
        ]);
        final service = DeviceEnrichmentService(l2Capture: fake);

        List<L2Neighbor>? emitted;
        final signals = await service.collectSignals(
          [device('192.168.1.50')],
          options: const EnrichmentOptions(
            collectBanners: false,
            discoverOnvif: false,
            discoverMdns: false,
            discoverLldp: true,
          ),
          onL2Neighbors: (n) => emitted = n,
        );

        expect(fake.called, isTrue);
        expect(emitted, isNotNull);
        expect(emitted!.single.systemName, 'core-sw');
        // Sinyal komşunun yönetim IP'sine göre anahtarlanır.
        expect(
          signals['192.168.1.2']?.confirmedProtocols,
          contains('l2_switch'),
        );
      },
    );

    test('discoverLldp kapalıyken yakalama hiç çağrılmaz', () async {
      final fake = _FakeCapture([
        _neighbor(caps: {L2Capability.bridge}),
      ]);
      final service = DeviceEnrichmentService(l2Capture: fake);

      await service.collectSignals(
        [device('192.168.1.50')],
        options: const EnrichmentOptions(
          collectBanners: false,
          discoverOnvif: false,
          discoverMdns: false,
        ),
      );

      expect(fake.called, isFalse);
    });
  });
}
