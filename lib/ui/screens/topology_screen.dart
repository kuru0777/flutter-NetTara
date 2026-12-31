import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/scan_progress.dart';
import '../../models/topology_graph.dart';
import '../../providers/providers.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_widgets.dart';
import '../home_screen.dart';
import '../widgets/address_panel.dart';
import '../widgets/device_detail.dart';
import '../widgets/link_tree.dart';
import '../widgets/zoomable_map.dart';

/// Son taramadan kurulan bağlantı ağacı.
final topologyProvider = Provider<TopologyGraph?>((ref) {
  final devices = ref.watch(scannedDevicesProvider);
  if (devices.isEmpty) return null;
  final iface = ref.watch(activeInterfaceProvider);
  return TopologyBuilder.build(
    devices: devices,
    neighbors: ref.watch(l2NeighborsProvider),
    localIp: iface?.address,
    gatewayIp: iface?.probableGateway,
  );
});

/// Harita bölümünün görünümleri.
enum MapView { live, links, addresses }

final mapViewProvider = NotifierProvider<ValueController<MapView>, MapView>(
  () => ValueController(MapView.live),
);

/// Büyük canlı harita, bağlantı ağacı ve adres paneli.
///
/// Aynı görünümler kayıtlı taramada da kullanılır (`HistoryDetailScreen`).
class TopologyScreen extends ConsumerWidget {
  const TopologyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final graph = ref.watch(topologyProvider);

    if (graph == null) {
      return NtPage(
        header: NtHeader(title: t.mapTitle),
        children: [
          NtEmpty(
            icon: NtIcons.map,
            title: t.mapEmpty,
            body: t.mapEmptyHint,
            action: FilledButton(
              onPressed: () => ref.read(navIndexProvider.notifier).set(0),
              child: Text(t.scanStart),
            ),
          ),
        ],
      );
    }

    final view = ref.watch(mapViewProvider);
    final header = NtHeader(
      title: t.mapTitle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: NtSegments<MapView>(
          values: MapView.values,
          selected: view,
          labelOf: (v) => switch (v) {
            MapView.live => t.mapLive,
            MapView.links => t.mapLinks,
            MapView.addresses => t.mapAddresses,
          },
          onSelected: ref.read(mapViewProvider.notifier).set,
          onField: true,
        ),
      ),
    );
    if (view == MapView.live) {
      return ColoredBox(
        color: c.field,
        child: Column(
          children: [
            header,
            Expanded(
              child: ZoomableMap(
                devices: ref.watch(scannedDevicesProvider),
                gatewayIp: ref.watch(activeInterfaceProvider)?.probableGateway,
                progress: ref.watch(
                  scanControllerProvider.select(
                    (p) => p.phase.isRunning ? p.fraction : null,
                  ),
                ),
                onOpenDevice: (device) => openDevicePage(context, device),
                // Kümenin tamamı ana ekrandaki listede açılır.
                onOpenGroup: (type) {
                  ref.read(deviceClassFilterProvider.notifier).set(type);
                  ref.read(navIndexProvider.notifier).set(NavTab.scan);
                },
              ),
            ),
          ],
        ),
      );
    }
    return NtPage(
      header: header,
      children: switch (view) {
        MapView.live => const [],
        MapView.links => [
          LinkTree(
            graph: graph,
            onOpenDevice: (device) => openDevicePage(context, device),
          ),
        ],
        MapView.addresses => [
          AddressPanelCard(
            onOpenDevice: (device) => openDevicePage(context, device),
          ),
        ],
      },
    );
  }
}
