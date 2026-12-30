import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/l2_neighbor.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/ui/widgets/device_detail_sheet.dart';

void main() {
  const neighbor = L2Neighbor(
    protocol: L2DiscoveryProtocol.lldp,
    systemName: 'core-sw-01',
    portId: 'Gi0/24',
    platform: 'cisco WS-C2960',
    chassisId: 'aa:bb:cc:dd:ee:ff',
    capabilities: {L2Capability.bridge},
    managementIps: ['192.168.1.2'],
    vlan: 10,
  );

  Device device(String ip) => Device(
    ip: ip,
    mac: '', // MAC boş → foto (path_provider) yolu atlanır
    vendor: 'Cisco',
    arpType: ArpEntryType.dynamic,
    openPorts: const [],
  );

  Widget wrap(Device d) {
    return ProviderScope(
      overrides: [
        l2NeighborsProvider.overrideWithValue(const [neighbor]),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: DeviceDetailView(device: d, onLabelChanged: (_, _) {}),
        ),
      ),
    );
  }

  testWidgets('cihaz IP\'si LLDP komşusuyla eşleşince L2 bölümü görünür', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(device('192.168.1.2')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('L2 Komşuluk'), findsOneWidget);
    expect(find.text('core-sw-01'), findsOneWidget);
    expect(find.text('Gi0/24'), findsOneWidget);
  });

  testWidgets('IP eşleşmezse L2 bölümü görünmez', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(device('192.168.1.99')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('L2 Komşuluk'), findsNothing);
  });
}
