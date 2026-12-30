import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/ui/screens/topology_screen.dart';

Device _device(String ip, String vendor) => Device(
  ip: ip,
  mac: '',
  vendor: vendor,
  arpType: ArpEntryType.dynamic,
  openPorts: const [],
);

void main() {
  testWidgets('cihazlarla topoloji ekranı çökmeden render edilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannedDevicesProvider.overrideWithValue([
            _device('192.168.1.1', 'Router'),
            _device('192.168.1.50', 'PC'),
          ]),
          l2NeighborsProvider.overrideWithValue(const []),
          activeInterfaceProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: TopologyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ağ Haritası'), findsOneWidget);
    // Düğüm alt etiketi olarak IP render edilir.
    expect(find.text('192.168.1.1'), findsWidgets);
  });

  testWidgets('cihaz yoksa boş durum gösterilir', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannedDevicesProvider.overrideWithValue(const []),
          l2NeighborsProvider.overrideWithValue(const []),
          activeInterfaceProvider.overrideWithValue(null),
        ],
        child: const MaterialApp(home: TopologyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('önce bir tarama'), findsOneWidget);
  });
}
