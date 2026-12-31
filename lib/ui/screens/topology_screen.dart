import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../models/scan_progress.dart';
import '../../models/topology_graph.dart';
import '../../providers/providers.dart';
import '../../utils/ip_utils.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import '../design/nt_widgets.dart';
import '../home_screen.dart';
import '../widgets/address_panel.dart';
import '../widgets/device_detail.dart';
import '../widgets/network_map.dart';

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
/// Ağaç router'dan aşağı, neyin nereye bağlı olduğu.
///
/// Switch'in LLDP/CDP ile bildirdiği bağlantı düz çizgi, gerisi kesiktir;
/// tahmin ölçüm gibi gösterilmez.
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
            const Expanded(child: _ZoomableMap()),
          ],
        ),
      );
    }
    return NtPage(
      header: header,
      children: switch (view) {
        MapView.live => const [],
        MapView.links => _links(t, c, _Tree(graph)),
        MapView.addresses => [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
            decoration: BoxDecoration(
              color: c.field,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: c.cellPending, width: 1.5),
            ),
            child: AddressPanel(
              onOpenDevice: (device) => openDevicePage(context, device),
              maxCellHeight: 26,
            ),
          ),
        ],
      },
    );
  }

  static List<Widget> _links(AppLocalizations t, NtColors c, _Tree tree) => [
    NtBand(
      children: [
        Wrap(
          spacing: 22,
          runSpacing: 8,
          children: [
            _Legend(label: t.mapMeasured, confirmed: true),
            _Legend(label: t.mapGuessed, confirmed: false),
          ],
        ),
        const SizedBox(height: 12),
        _NodeView(tree: tree, node: tree.root, edge: null),
      ],
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
      child: Text(
        t.mapGuessHint,
        style: NtText.small.copyWith(color: c.textSoft),
      ),
    ),
  ];
}

/// Ekranı dolduran canlı harita: iki parmakla ya da tekerlekle büyür.
class _ZoomableMap extends ConsumerStatefulWidget {
  const _ZoomableMap();

  @override
  ConsumerState<_ZoomableMap> createState() => _ZoomableMapState();
}

class _ZoomableMapState extends ConsumerState<_ZoomableMap> {
  final _transform = TransformationController();

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final phase = ref.watch(scanControllerProvider.select((p) => p.phase));
    final fraction = ref.watch(
      scanControllerProvider.select((p) => p.fraction),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        InteractiveViewer(
          transformationController: _transform,
          minScale: 1,
          maxScale: 5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: NetworkMap(
              devices: ref.watch(scannedDevicesProvider),
              gatewayIp: ref.watch(activeInterfaceProvider)?.probableGateway,
              progress: phase.isRunning ? fraction : null,
              onOpenDevice: (device) => openDevicePage(context, device),
              // Kümenin tamamı ana ekrandaki listede açılır.
              onOpenGroup: (type) {
                ref.read(deviceClassFilterProvider.notifier).set(type);
                ref.read(navIndexProvider.notifier).set(NavTab.scan);
              },
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: ListenableBuilder(
            listenable: _transform,
            builder: (context, _) => _transform.value.getMaxScaleOnAxis() > 1.01
                ? FilledButton(
                    onPressed: () => _transform.value = Matrix4.identity(),
                    child: Text(t.mapShowAll),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// Grafiğin ağaç hali: her düğümün çocukları ve üst bağlantısı.
class _Tree {
  _Tree(TopologyGraph graph)
    : _nodes = {for (final n in graph.nodes) n.id: n},
      root = graph.nodes.firstWhere((n) => n.id == graph.rootId) {
    for (final edge in graph.edges) {
      if (edge.fromId == graph.rootId) continue;
      _children.putIfAbsent(edge.toId, () => []).add(edge);
    }
  }

  final TopoNode root;
  final Map<String, TopoNode> _nodes;
  final Map<String, List<TopoEdge>> _children = {};

  /// Altında başka cihaz taşıyan ya da kendisi altyapı olan çocuklar; her
  /// biri kendi satırını alır.
  List<(TopoNode, TopoEdge)> branchesOf(TopoNode node) => [
    for (final edge in _children[node.id] ?? const <TopoEdge>[])
      if (_nodes[edge.fromId] case final child?)
        if (_hasOwnRow(child)) (child, edge),
  ]..sort((a, b) => _rank(a.$1).compareTo(_rank(b.$1)));

  /// Uç cihazlar, türüne göre toplanmış.
  Map<DeviceClass, List<Device>> leavesOf(TopoNode node) {
    final groups = <DeviceClass, List<Device>>{};
    for (final edge in _children[node.id] ?? const <TopoEdge>[]) {
      final child = _nodes[edge.fromId];
      final device = child?.device;
      if (child == null || device == null || _hasOwnRow(child)) continue;
      final key = device.classification.shownClass;
      groups.putIfAbsent(key, () => []).add(device);
    }
    for (final list in groups.values) {
      list.sort((a, b) => IpUtils.compareIps(a.ip, b.ip));
    }
    final keys = groups.keys.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return {for (final key in keys) key: groups[key]!};
  }

  bool _hasOwnRow(TopoNode node) =>
      node.isInfrastructure ||
      node.kind == TopoNodeKind.host ||
      node.device == null ||
      _children.containsKey(node.id);

  static int _rank(TopoNode node) => switch (node.kind) {
    TopoNodeKind.host => 0,
    TopoNodeKind.networkSwitch => 1,
    TopoNodeKind.accessPoint => 2,
    TopoNodeKind.gateway => 3,
    TopoNodeKind.device => 4,
  };
}

const double _kIndent = 34;

class _NodeView extends ConsumerWidget {
  const _NodeView({required this.tree, required this.node, required this.edge});

  final _Tree tree;
  final TopoNode node;

  /// Bu düğümü üstüne bağlayan çizgi; kökte null.
  final TopoEdge? edge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = tree.branchesOf(node);
    final leaves = tree.leavesOf(node);
    final count = branches.length + leaves.length;
    var index = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _NodeRow(node: node, edge: edge),
        for (final (child, childEdge) in branches)
          _Branch(
            isLast: ++index == count,
            confirmed: childEdge.confirmed,
            child: _NodeView(tree: tree, node: child, edge: childEdge),
          ),
        for (final MapEntry(key: deviceClass, value: devices) in leaves.entries)
          _Branch(
            isLast: ++index == count,
            confirmed: false,
            joinAt: 20,
            child: _LeafGroup(deviceClass: deviceClass, devices: devices),
          ),
      ],
    );
  }
}

class _NodeRow extends ConsumerWidget {
  const _NodeRow({required this.node, required this.edge});

  final TopoNode node;
  final TopoEdge? edge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    final isMobile = ref.watch(platformCapabilitiesProvider).isMobile;
    final device = node.device;
    final isHost = node.kind == TopoNodeKind.host;
    final title = isHost
        ? (isMobile ? t.thisPhone : t.thisComputer)
        : node.titleOf(t, isMobile: isMobile);
    final port = edge?.label;
    final detail = [
      ?node.sublabel,
      if (port != null && port.isNotEmpty) '${t.fieldPort} $port',
    ].join(', ');

    return InkWell(
      onTap: device == null ? null : () => openDevicePage(context, device),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            if (device != null && !isHost)
              DeviceTag(device: device)
            else
              Container(
                width: 74,
                height: 38,
                decoration: ShapeDecoration(
                  shape: StadiumBorder(
                    side: BorderSide(color: c.text, width: 2),
                  ),
                ),
                child: Icon(
                  isHost
                      ? (isMobile ? NtIcons.mobile : NtIcons.deviceDesktop)
                      : NtIcons.router,
                  color: c.text,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NtText.strong.copyWith(color: c.text),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NtText.small.copyWith(color: c.textSoft),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeafGroup extends StatelessWidget {
  const _LeafGroup({required this.deviceClass, required this.devices});

  final DeviceClass deviceClass;
  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            deviceClass.countedOf(t, devices.length),
            style: NtText.label.copyWith(fontSize: 15, color: c.text),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final device in devices)
                Tooltip(
                  message: '${device.titleOf(t)}, ${device.ip}',
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => openDevicePage(context, device),
                    child: DeviceTag(device: device),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Üst düğümden inen dal: solda dik çizgi, içeri dönen kol.
class _Branch extends StatelessWidget {
  const _Branch({
    required this.isLast,
    required this.confirmed,
    required this.child,
    this.joinAt = 28,
  });

  final bool isLast;
  final bool confirmed;

  /// Kolun dik çizgiden ayrıldığı yükseklik.
  final double joinAt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return CustomPaint(
      painter: _BranchPainter(
        isLast: isLast,
        confirmed: confirmed,
        joinAt: joinAt,
        solid: c.text,
        dashed: c.textSoft,
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: _kIndent),
        child: child,
      ),
    );
  }
}

class _BranchPainter extends CustomPainter {
  const _BranchPainter({
    required this.isLast,
    required this.confirmed,
    required this.joinAt,
    required this.solid,
    required this.dashed,
  });

  final bool isLast;
  final bool confirmed;
  final double joinAt;
  final Color solid;
  final Color dashed;

  @override
  void paint(Canvas canvas, Size size) {
    const x = 14.0;
    final corner = Offset(x, joinAt);
    final end = Offset(_kIndent - 6, joinAt);
    if (confirmed) {
      final paint = _paint(solid, 3);
      canvas
        ..drawLine(const Offset(x, 0), corner, paint)
        ..drawLine(corner, end, paint);
    } else {
      final paint = _paint(dashed, 2);
      drawDashed(canvas, const Offset(x, 0), corner, paint);
      drawDashed(canvas, corner, end, paint);
    }
    if (!isLast) {
      drawDashed(canvas, corner, Offset(x, size.height), _paint(dashed, 2));
    }
  }

  static Paint _paint(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.butt;

  static void drawDashed(Canvas canvas, Offset from, Offset to, Paint paint) {
    const dash = 5.0;
    const gap = 4.0;
    final length = (to - from).distance;
    if (length == 0) return;
    final step = (to - from) / length;
    for (var at = 0.0; at < length; at += dash + gap) {
      final stop = at + dash < length ? at + dash : length;
      canvas.drawLine(from + step * at, from + step * stop, paint);
    }
  }

  @override
  bool shouldRepaint(_BranchPainter old) =>
      old.isLast != isLast ||
      old.confirmed != confirmed ||
      old.solid != solid ||
      old.dashed != dashed;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.label, required this.confirmed});

  final String label;
  final bool confirmed;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(34, 12),
          painter: _LegendPainter(
            confirmed: confirmed,
            color: confirmed ? c.text : c.textSoft,
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: NtText.small.copyWith(color: c.text)),
      ],
    );
  }
}

class _LegendPainter extends CustomPainter {
  const _LegendPainter({required this.confirmed, required this.color});

  final bool confirmed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final from = Offset(0, size.height / 2);
    final to = Offset(size.width, size.height / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = confirmed ? 3 : 2;
    if (confirmed) {
      canvas.drawLine(from, to, paint);
    } else {
      _BranchPainter.drawDashed(canvas, from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_LegendPainter old) =>
      old.color != color || old.confirmed != confirmed;
}
