import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/models/topology_graph.dart';

Device _device(String ip) => Device(
  ip: ip,
  mac: '',
  vendor: 'Test',
  arpType: ArpEntryType.dynamic,
  openPorts: const [],
);

const _switchNeighbor = L2Neighbor(
  protocol: L2DiscoveryProtocol.lldp,
  systemName: 'core-sw',
  portId: 'Gi0/1',
  capabilities: {L2Capability.bridge},
  managementIps: ['192.168.1.2'],
);

void main() {
  group('TopologyBuilder', () {
    test('cihaz yokken sentetik ağ geçidi kökü üretir', () {
      final g = TopologyBuilder.build(devices: const [], neighbors: const []);
      expect(g.nodes, isNotEmpty);
      final root = g.nodes.firstWhere((n) => n.id == g.rootId);
      expect(root.kind, TopoNodeKind.gateway);
    });

    test('gatewayIp eşleşen cihaz kök olur, uç cihazlar ona bağlanır', () {
      final g = TopologyBuilder.build(
        devices: [_device('192.168.1.1'), _device('192.168.1.50')],
        neighbors: const [],
        gatewayIp: '192.168.1.1',
        localIp: '192.168.1.50',
      );
      expect(g.rootId, '192.168.1.1');
      // Host düğümü işaretli.
      final host = g.nodes.firstWhere((n) => n.id == '192.168.1.50');
      expect(host.kind, TopoNodeKind.host);
      // Host → kök (tahminî, doğrulanmamış).
      final hostEdge = g.edges.firstWhere((e) => e.fromId == '192.168.1.50');
      expect(hostEdge.toId, '192.168.1.1');
      expect(hostEdge.confirmed, isFalse);
    });

    test('LLDP switch komşusu: host→switch KESİN (portlu) kenar', () {
      final g = TopologyBuilder.build(
        devices: [
          _device('192.168.1.1'),
          _device('192.168.1.2'), // switch (LLDP mgmt IP)
          _device('192.168.1.50'), // host
        ],
        neighbors: const [_switchNeighbor],
        gatewayIp: '192.168.1.1',
        localIp: '192.168.1.50',
      );

      // Switch düğümü LLDP ile yükseltildi.
      final sw = g.nodes.firstWhere((n) => n.id == '192.168.1.2');
      expect(sw.kind, TopoNodeKind.networkSwitch);

      // Host → switch, kesin + port etiketli.
      final hostEdge = g.edges.firstWhere((e) => e.fromId == '192.168.1.50');
      expect(hostEdge.toId, '192.168.1.2');
      expect(hostEdge.confirmed, isTrue);
      expect(hostEdge.label, 'Gi0/1');

      // Switch → ağ geçidi.
      expect(
        g.edges.any(
          (e) => e.fromId == '192.168.1.2' && e.toId == '192.168.1.1',
        ),
        isTrue,
      );
    });

    test('taranmayan yerel host için sentetik düğüm eklenir', () {
      final g = TopologyBuilder.build(
        devices: [_device('192.168.1.1')],
        neighbors: const [],
        gatewayIp: '192.168.1.1',
        localIp: '192.168.1.77',
      );
      final host = g.nodes.firstWhere((n) => n.id == '192.168.1.77');
      expect(host.kind, TopoNodeKind.host);
      expect(host.device, isNull);
      expect(host.label, isEmpty);
      final t = AppLocalizationsTr();
      expect(host.titleOf(t, isMobile: false), 'Bu bilgisayar');
      expect(host.titleOf(t, isMobile: true), 'Bu telefon');
    });

    test('taranmayan komşu için sentetik düğüm eklenir', () {
      final g = TopologyBuilder.build(
        devices: [_device('192.168.1.1')],
        neighbors: const [_switchNeighbor], // mgmt 192.168.1.2 taranmadı
        gatewayIp: '192.168.1.1',
      );
      final sw = g.nodes.firstWhere((n) => n.id == '192.168.1.2');
      expect(sw.kind, TopoNodeKind.networkSwitch);
      expect(sw.device, isNull);
    });
  });
}
