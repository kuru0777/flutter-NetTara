import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/labels.dart';
import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../design/device_visuals.dart';
import '../design/nt_colors.dart';
import '../design/nt_icons.dart';
import '../design/nt_text.dart';
import 'map_layout.dart';

/// Canlı harita: ortada modem, çevresinde bulunan cihazlar.
///
/// Tarama sürerken mercan ışın, taranan adreslerin oranı kadar döner ve
/// bulunan her cihaz ortadan yerine kayar.
class NetworkMap extends StatefulWidget {
  const NetworkMap({
    super.key,
    required this.devices,
    this.gatewayIp,
    this.progress,
    this.selectedIp,
    this.highlight,
    this.focusSelected = false,
    this.showRoot = true,
    this.onOpenDevice,
    this.onOpenGroup,
  });

  final List<Device> devices;
  final String? gatewayIp;

  /// 0-1; tarama yoksa null.
  final double? progress;
  final String? selectedIp;

  /// Doluysa diğer türler soluklaşır.
  final DeviceClass? highlight;

  /// Seçili cihaz ortaya alınıp yakınlaştırılır (cihaz sayfasının başlığı).
  final bool focusSelected;

  /// Tarama öncesinde ortada nokta yerine tara düğmesi durur.
  final bool showRoot;
  final ValueChanged<Device>? onOpenDevice;
  final ValueChanged<DeviceClass>? onOpenGroup;

  @override
  State<NetworkMap> createState() => _NetworkMapState();
}

const _labelHeight = MapLayout.labelHeight;

class _NetworkMapState extends State<NetworkMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );

  MapLayout? _layout;
  Map<String, Offset> _from = const {};
  List<Device> _builtFor = const [];

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  MapLayout _layoutFor(Size size) {
    final old = _layout;
    if (old != null &&
        old.size == size &&
        identical(_builtFor, widget.devices)) {
      return old;
    }
    final next = MapLayout.build(
      devices: widget.devices,
      size: size,
      gatewayIp: widget.gatewayIp,
    );
    final still =
        old == null ||
        old.size != size ||
        MediaQuery.of(context).disableAnimations;
    if (old != null && _samePlaces(old, next)) {
      // Yerler aynı, yalnız içerik yenilendi: süren hareket bölünmesin.
    } else if (still) {
      _from = const {};
      _move.value = 1;
    } else {
      final center = size.center(Offset.zero);
      final before = {for (final n in old.nodes) n.id: _positionOf(n)};
      _from = {for (final n in next.nodes) n.id: before[n.id] ?? center};
      // Kurulum sırasında dinleyici uyandırmamak için bir sonraki karede.
      _move.value = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _move.forward(from: 0);
      });
    }
    _layout = next;
    _builtFor = widget.devices;
    return next;
  }

  static bool _samePlaces(MapLayout a, MapLayout b) {
    if (a.nodes.length != b.nodes.length) return false;
    for (final (i, node) in a.nodes.indexed) {
      final other = b.nodes[i];
      if (node.id != other.id || node.center != other.center) return false;
    }
    return true;
  }

  Offset _positionOf(MapNode node) {
    final from = _from[node.id];
    if (from == null || _move.isCompleted) return node.center;
    return Offset.lerp(
      from,
      node.center,
      Curves.easeOutCubic.transform(_move.value),
    )!;
  }

  void _tap(MapNode node) {
    if (node.device case final device?) {
      widget.onOpenDevice?.call(device);
    } else if (node.deviceClass case final type?) {
      widget.onOpenGroup?.call(type);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final c = NtColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // Başlıktaki yakın plan, haritanın kendi oranında kurulup büyütülür.
        final canvas = widget.focusSelected
            ? Size(size.width, math.max(size.height, 330))
            : size;
        final layout = _layoutFor(canvas);

        Widget map = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final node = layout.nodeAt(d.localPosition);
            if (node != null) _tap(node);
          },
          child: AnimatedBuilder(
            animation: _move,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: widget.progress ?? 0),
                      duration: MediaQuery.of(context).disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 400),
                      builder: (context, progress, _) => CustomPaint(
                        painter: _LinesPainter(
                          nodes: layout.nodes,
                          positionOf: _positionOf,
                          progress: widget.progress == null ? null : progress,
                          selectedIp: widget.selectedIp,
                          highlight: widget.highlight,
                          colors: c,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final node in layout.nodes)
                  if (widget.showRoot || !node.isRoot)
                    _placed(context, t, c, node),
              ],
            ),
          ),
        );

        if (widget.focusSelected) {
          MapNode? target;
          for (final node in layout.nodes) {
            if (node.device?.ip == widget.selectedIp) target = node;
          }
          final focus = target?.center ?? canvas.center(Offset.zero);
          const scale = 1.55;
          final shift = size.center(const Offset(0, -10)) - focus * scale;
          map = ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: canvas.width,
              maxWidth: canvas.width,
              minHeight: canvas.height,
              maxHeight: canvas.height,
              child: Transform(
                transform: Matrix4.identity()
                  ..translateByDouble(shift.dx, shift.dy, 0, 1)
                  ..scaleByDouble(scale, scale, 1, 1),
                child: map,
              ),
            ),
          );
        }
        return map;
      },
    );
  }

  Widget _placed(
    BuildContext context,
    AppLocalizations t,
    NtColors c,
    MapNode node,
  ) {
    final center = _positionOf(node);
    final width = math.max(node.radius * 2 + 16, 48.0);
    final device = node.device;
    final type = device?.classification.shownClass ?? node.deviceClass;
    final selected = device != null && device.ip == widget.selectedIp;
    final faded = widget.highlight != null && type != widget.highlight;
    final label = switch (node) {
      MapNode(:final device?) => '${device.titleOf(t)}, ${device.ip}',
      MapNode(:final deviceClass?, :final count) => deviceClass.countedOf(
        t,
        count,
      ),
      _ => t.mapRouterUnknown,
    };
    final tappable = device != null
        ? widget.onOpenDevice != null
        : node.deviceClass != null && widget.onOpenGroup != null;

    return Positioned(
      left: center.dx - width / 2,
      top: center.dy - node.radius - (node.labelAbove ? _labelHeight : 0),
      width: width,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          label: label,
          button: tappable,
          selected: selected,
          onTap: tappable ? () => _tap(node) : null,
          excludeSemantics: true,
          child: MouseRegion(
            cursor: tappable
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: Opacity(
              opacity: faded ? 0.28 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                verticalDirection: node.labelAbove
                    ? VerticalDirection.up
                    : VerticalDirection.down,
                children: [
                  _circle(c, node, type, selected),
                  if (device != null && !node.isRoot)
                    Text(
                      '.${splitAddress(device.ip).$2}',
                      textScaler: TextScaler.noScaling,
                      style: NtText.label.copyWith(
                        fontSize: 11,
                        height: _labelHeight / 11,
                        color: selected ? c.onField : c.onFieldSoft,
                        // Altından çizgi geçse de okunur.
                        shadows: [
                          for (var i = 0; i < 5; i++)
                            Shadow(color: c.field, blurRadius: 4),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circle(NtColors c, MapNode node, DeviceClass? type, bool selected) {
    final offline = node.device != null && !node.device!.isOnline;
    final fill = selected
        ? c.fieldAction
        : node.isRoot
        ? c.onField
        : type!.color;
    // Ortadaki cihaz ağ geçididir; türü henüz okunmamışken de modem çizilir.
    final icon = !node.isRoot
        ? type!.icon
        : node.device == null
        ? NtIcons.network
        : type == DeviceClass.unknown
        ? DeviceClass.router.icon
        : type!.icon;
    final Widget content = node.device != null || node.isRoot
        ? Icon(
            icon,
            size: node.radius * (node.isRoot ? 1.15 : 1.1),
            color: offline && !selected ? fill : NtColors.ink,
          )
        : Text(
            node.isRest ? '+${node.count}' : '${node.count}',
            textScaler: TextScaler.noScaling,
            style: NtText.number.copyWith(
              fontSize: node.radius * (node.isRest ? 0.78 : 1.05),
              color: node.isRest ? fill : NtColors.ink,
            ),
          );
    // Yanıt vermeyen cihaz ve "+N" dolu değil çerçevelidir: durum yalnız
    // renkle anlatılmaz.
    final outlined = (offline && !selected) || node.isRest;
    return Container(
      width: node.radius * 2,
      height: node.radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: outlined ? c.field : fill,
        border: outlined
            ? Border.all(color: fill, width: 2)
            : Border.all(
                color: c.field,
                width: 3,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
      ),
      child: content,
    );
  }
}

class _LinesPainter extends CustomPainter {
  const _LinesPainter({
    required this.nodes,
    required this.positionOf,
    required this.progress,
    required this.selectedIp,
    required this.highlight,
    required this.colors,
  });

  final List<MapNode> nodes;
  final Offset Function(MapNode node) positionOf;
  final double? progress;
  final String? selectedIp;
  final DeviceClass? highlight;
  final NtColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = colors.mapLine.withValues(alpha: 0.3);
    for (final fraction in const [0.38, 0.68, 0.98]) {
      // drawCircle, yarıçapı 256'yı aşınca bazı ekran kartlarında halkanın
      // dışını da boyuyor; iki yaydan kurulan yol boyamıyor.
      final box = Rect.fromCircle(center: center, radius: outer * fraction);
      canvas.drawPath(
        Path()
          ..arcTo(box, 0, math.pi, true)
          ..arcTo(box, math.pi, math.pi, false),
        ring,
      );
    }
    if (progress case final value?) _beam(canvas, center, outer * 0.98, value);

    final byId = {for (final n in nodes) n.id: n};
    final hot = <String>{};
    for (final node in nodes) {
      if (node.device?.ip != selectedIp || selectedIp == null) continue;
      for (MapNode? n = node; n != null; n = byId[n.parentId]) {
        hot.add(n.id);
      }
    }

    for (final node in nodes) {
      final parent = byId[node.parentId];
      if (parent == null) continue;
      final a = positionOf(parent);
      final b = positionOf(node);
      final middle = MapLayout.bendOf(a, b);
      final type = node.device?.classification.shownClass ?? node.deviceClass;
      final isHot = hot.contains(node.id);
      final faded = highlight != null && type != highlight;
      final color = isHot
          ? colors.fieldAction
          : Color.lerp(colors.mapLine, type?.color, 0.45)!;
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(middle.dx, middle.dy, b.dx, b.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHot ? 3.5 : 2
          ..color = color.withValues(alpha: faded ? 0.25 : 1),
      );
    }
  }

  /// Taranan adreslerin oranını gösteren ışın; tepeden saat yönünde döner.
  void _beam(Canvas canvas, Offset center, double radius, double value) {
    final angle = -math.pi / 2 + value * 2 * math.pi;
    final trail = math.min(value * 2 * math.pi, math.pi / 2.4);
    final box = Rect.fromCircle(center: center, radius: radius);
    if (trail > 0.02) {
      canvas.drawArc(
        box,
        // Geçişin tam başladığı kenar noktalı görünmesin.
        angle - trail + 0.01,
        trail - 0.01,
        true,
        Paint()
          ..shader = SweepGradient(
            transform: GradientRotation(angle - trail),
            endAngle: trail,
            colors: [
              colors.fieldAction.withValues(alpha: 0),
              colors.fieldAction.withValues(alpha: 0.5),
            ],
          ).createShader(box),
      );
    }
    canvas.drawLine(
      center,
      center + Offset(math.cos(angle), math.sin(angle)) * radius,
      Paint()
        ..color = colors.fieldAction
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LinesPainter old) => true;
}
