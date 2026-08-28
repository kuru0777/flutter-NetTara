import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/device_model.dart';
import '../../models/topology_graph.dart';
import '../../providers/providers.dart';
import '../common/app_colors.dart';
import '../widgets/device_card.dart' show DeviceClassChip;
import '../widgets/device_detail_sheet.dart';
import '../widgets/device_icon_resolver.dart';

/// Ağ topolojisi (backlog 1.4).
///
/// LLDP/CDP ile *ölçülen* bağlantılar düz çizgi, geri kalan *tahminî* kenarlar
/// kesiklidir. Kök = ağ geçidi; varsa LLDP uplink switch araya girer.
class TopologyScreen extends ConsumerWidget {
  const TopologyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final devices = ref.watch(scannedDevicesProvider);
    final neighbors = ref.watch(l2NeighborsProvider);
    final iface = ref.watch(activeInterfaceProvider);

    final graph = TopologyBuilder.build(
      devices: devices,
      neighbors: neighbors,
      localIp: iface?.address,
      gatewayIp: iface?.probableGateway,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ağ Haritası'),
        actions: [
          IconButton(
            tooltip: 'Yakınlaştırmayı sıfırla',
            icon: const Icon(Icons.center_focus_strong_rounded),
            onPressed: () => _resetKey.currentState?.reset(),
          ),
        ],
      ),
      body:
          devices.isEmpty
              ? _EmptyState(isDark: isDark)
              : Column(
                children: [
                  _Legend(isDark: isDark, hasLldp: neighbors.isNotEmpty),
                  Expanded(
                    child: _TopologyCanvas(
                      key: _resetKey,
                      graph: graph,
                      isDark: isDark,
                      onTapDevice:
                          (device) => _openDetail(context, ref, device),
                    ),
                  ),
                ],
              ),
    );
  }

  static final GlobalKey<_TopologyCanvasState> _resetKey = GlobalKey();

  void _openDetail(BuildContext context, WidgetRef ref, Device device) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (_) => DeviceDetailSheet(
            device: device,
            onLabelChanged: (label, note) async {
              if (device.mac.isEmpty) return;
              await ref
                  .read(historyServiceProvider)
                  .setDeviceLabel(device.mac, label: label, note: note);
              ref.invalidate(ipHistoryProvider);
            },
          ),
    );
  }
}

/// Kesin/tahminî ayrımını anlatan üst şerit.
class _Legend extends StatelessWidget {
  const _Legend({required this.isDark, required this.hasLldp});

  final bool isDark;
  final bool hasLldp;

  @override
  Widget build(BuildContext context) {
    final sub = isDark ? AppColors.slate400 : AppColors.slate600;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      color: (isDark ? AppColors.slate900 : Colors.white).withValues(
        alpha: 0.6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _swatch(AppColors.emerald, dashed: false),
              const SizedBox(width: 6),
              Text(
                'Kesin (LLDP/CDP)',
                style: TextStyle(fontSize: 12, color: sub),
              ),
              const SizedBox(width: 16),
              _swatch(AppColors.slate400, dashed: true),
              const SizedBox(width: 6),
              Text('Tahminî', style: TextStyle(fontSize: 12, color: sub)),
            ],
          ),
          if (!hasLldp) ...[
            const SizedBox(height: 4),
            Text(
              'LLDP/CDP keşfi kapalı ya da komşu bulunamadı; tüm bağlantılar '
              'tahminî. Ayarlar\'dan açıp yönetilebilir switch\'e kabloyla '
              'bağlanınca kesin bağlantılar çizilir.',
              style: TextStyle(fontSize: 11, color: sub),
            ),
          ],
        ],
      ),
    );
  }

  Widget _swatch(Color color, {required bool dashed}) {
    return SizedBox(
      width: 24,
      height: 3,
      child: CustomPaint(painter: _SwatchPainter(color: color, dashed: dashed)),
    );
  }
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    } else {
      var x = 0.0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(min(x + 4, size.width), y), paint);
        x += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SwatchPainter old) =>
      old.color != color || old.dashed != dashed;
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_tree_rounded,
            size: 56,
            color: isDark ? Colors.white24 : AppColors.slate400,
          ),
          const SizedBox(height: 12),
          Text(
            'Haritayı görmek için önce bir tarama yapın',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Radyal yerleşim + kenar çizimi + pan/zoom.
class _TopologyCanvas extends StatefulWidget {
  const _TopologyCanvas({
    super.key,
    required this.graph,
    required this.isDark,
    required this.onTapDevice,
  });

  final TopologyGraph graph;
  final bool isDark;
  final void Function(Device device) onTapDevice;

  @override
  State<_TopologyCanvas> createState() => _TopologyCanvasState();
}

class _TopologyCanvasState extends State<_TopologyCanvas> {
  final TransformationController _controller = TransformationController();
  bool _initialized = false;

  void reset() {
    setState(() => _initialized = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layout(widget.graph);
    final positions = layout.positions;
    final canvas = layout.size;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_initialized &&
            constraints.maxWidth.isFinite &&
            constraints.maxHeight.isFinite) {
          // Grafiği görünüme sığdır + ortala (build sonrası bir kez).
          final scale = min(
            1.0,
            min(
              constraints.maxWidth / canvas.width,
              constraints.maxHeight / canvas.height,
            ),
          ).clamp(0.2, 1.0);
          final tx = (constraints.maxWidth - canvas.width * scale) / 2;
          final ty = (constraints.maxHeight - canvas.height * scale) / 2;
          _controller.value =
              Matrix4.identity()
                ..translateByDouble(tx, ty, 0, 1)
                ..scaleByDouble(scale, scale, 1, 1);
          _initialized = true;
        }

        return InteractiveViewer(
          transformationController: _controller,
          constrained: false,
          boundaryMargin: const EdgeInsets.all(600),
          minScale: 0.2,
          maxScale: 3,
          child: SizedBox(
            width: canvas.width,
            height: canvas.height,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _EdgePainter(
                      positions: positions,
                      edges: widget.graph.edges,
                      isDark: widget.isDark,
                    ),
                  ),
                ),
                for (final node in widget.graph.nodes)
                  if (positions[node.id] != null)
                    Positioned(
                      left: positions[node.id]!.dx - _nodeWidth / 2,
                      top: positions[node.id]!.dy - _nodeHeight / 2,
                      width: _nodeWidth,
                      child: _NodeChip(
                        node: node,
                        isRoot: node.id == widget.graph.rootId,
                        isDark: widget.isDark,
                        onTap:
                            node.device != null
                                ? () => widget.onTapDevice(node.device!)
                                : null,
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  static const double _nodeWidth = 136;
  static const double _nodeHeight = 62;

  ({Map<String, Offset> positions, Size size}) _layout(TopologyGraph g) {
    final positions = <String, Offset>{};
    final infra =
        g.nodes.where((n) => n.isInfrastructure && n.id != g.rootId).toList();
    final leaves =
        g.nodes.where((n) => !n.isInfrastructure).toList()..sort((a, b) {
          final k = a.kind.index.compareTo(b.kind.index);
          return k != 0 ? k : a.id.compareTo(b.id);
        });

    final r2 = (leaves.length * 12.0).clamp(210.0, 900.0);
    final r1 = infra.isEmpty ? 0.0 : (r2 * 0.46).clamp(130.0, 260.0);
    final side = 2 * (r2 + 120);
    final center = Offset(side / 2, side / 2);

    positions[g.rootId] = center;
    for (var i = 0; i < infra.length; i++) {
      final a = (2 * pi * i / infra.length) - pi / 2;
      positions[infra[i].id] = center + Offset(cos(a) * r1, sin(a) * r1);
    }
    for (var j = 0; j < leaves.length; j++) {
      final a = (2 * pi * j / max(1, leaves.length)) - pi / 2;
      positions[leaves[j].id] = center + Offset(cos(a) * r2, sin(a) * r2);
    }
    return (positions: positions, size: Size(side, side));
  }
}

class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.positions,
    required this.edges,
    required this.isDark,
  });

  final Map<String, Offset> positions;
  final List<TopoEdge> edges;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final inferred =
        Paint()
          ..color = AppColors.slate400.withValues(alpha: isDark ? 0.5 : 0.6)
          ..strokeWidth = 1.3
          ..style = PaintingStyle.stroke;
    final confirmed =
        Paint()
          ..color = AppColors.emerald
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;

    for (final edge in edges) {
      final p1 = positions[edge.fromId];
      final p2 = positions[edge.toId];
      if (p1 == null || p2 == null) continue;

      if (edge.confirmed) {
        canvas.drawLine(p1, p2, confirmed);
        if (edge.label != null) {
          _drawLabel(canvas, edge.label!, Offset.lerp(p1, p2, 0.5)!);
        }
      } else {
        _drawDashed(canvas, p1, p2, inferred);
      }
    }
  }

  void _drawDashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 6.0;
    const gap = 5.0;
    final total = (b - a).distance;
    if (total == 0) return;
    final dir = (b - a) / total;
    var d = 0.0;
    while (d < total) {
      final start = a + dir * d;
      final end = a + dir * min(d + dash, total);
      canvas.drawLine(start, end, paint);
      d += dash + gap;
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset at) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.emerald,
          fontWeight: FontWeight.w700,
          backgroundColor: Color(0xCCFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _EdgePainter old) =>
      old.positions != positions || old.edges != edges || old.isDark != isDark;
}

class _NodeChip extends StatelessWidget {
  const _NodeChip({
    required this.node,
    required this.isRoot,
    required this.isDark,
    this.onTap,
  });

  final TopoNode node;
  final bool isRoot;
  final bool isDark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final visual = _visualFor(node);
    final bg = isDark ? AppColors.slate900 : Colors.white;
    final highlight = node.kind == TopoNodeKind.host || isRoot;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color:
                  highlight
                      ? visual.color
                      : visual.color.withValues(alpha: 0.4),
              width: highlight ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      visual.color,
                      visual.color.withValues(alpha: 0.75),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(visual.icon, size: 17, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      node.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                    if (node.sublabel != null)
                      Text(
                        node.sublabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          color: AppColors.slate400,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ({IconData icon, Color color}) _visualFor(TopoNode node) {
    switch (node.kind) {
      case TopoNodeKind.gateway:
        return (icon: Icons.router_rounded, color: AppColors.primaryDark);
      case TopoNodeKind.networkSwitch:
        return (icon: Icons.hub_rounded, color: AppColors.purple);
      case TopoNodeKind.accessPoint:
        return (icon: Icons.wifi_tethering_rounded, color: AppColors.cyan);
      case TopoNodeKind.host:
        return (icon: Icons.desktop_windows_rounded, color: AppColors.emerald);
      case TopoNodeKind.device:
        final device = node.device;
        if (device != null) {
          return (
            icon: DeviceIconResolver.getIconForDevice(device),
            color: DeviceClassChip.colorFor(device.classification.deviceClass),
          );
        }
        return (icon: Icons.device_unknown_rounded, color: AppColors.slate400);
    }
  }
}
