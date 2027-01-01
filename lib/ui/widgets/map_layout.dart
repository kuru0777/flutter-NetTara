import 'dart:math' as math;
import 'dart:ui';

import '../../models/device_class.dart';
import '../../models/device_model.dart';
import '../../utils/ip_utils.dart';

/// Haritadaki bir nokta: cihaz, tür kümesi ya da "+12" artığı.
class MapNode {
  MapNode({
    required this.id,
    required this.center,
    required this.radius,
    this.parentId,
    this.device,
    this.deviceClass,
    this.count = 0,
    this.labelAbove = false,
  });

  final String id;
  final Offset center;
  final double radius;

  /// Çizginin gittiği nokta; ortadakinde null.
  final String? parentId;
  final Device? device;
  final DeviceClass? deviceClass;

  /// Kümede kaç cihaz var; "+N" noktasında çizilmeyen cihaz sayısı.
  final int count;

  /// Adres noktanın üstüne mi yazılır; çizgi alttan geliyorsa evet.
  final bool labelAbove;

  bool get isRoot => parentId == null;
  bool get isGroup => device == null && deviceClass != null && !isRest;
  bool get isRest => id.startsWith(_restPrefix);

  static const _restPrefix = 'rest:';
}

/// Cihazları modemin çevresine dizer.
///
/// Kimin hangi kabloya bağlı olduğu çoğu zaman bilinmez; bu yüzden harita
/// bağlantı iddia etmez, cihazları türüne göre kümeler. Aynı girdi her zaman
/// aynı yerleşimi verir, yani harita taramadan taramaya karışmaz.
class MapLayout {
  const MapLayout._(this.nodes, this.size);

  final List<MapNode> nodes;
  final Size size;

  static const rootId = 'root';

  /// Noktanın altına ya da üstüne yazılan adresin yüksekliği.
  static const labelHeight = 14.0;

  /// Bu sayıdan az cihazı olan tür küme açmaz, doğrudan ortaya bağlanır.
  static const _groupFrom = 3;

  /// Ağda tek tür varsa bu sayıya kadar cihaz küme açmadan modemin
  /// çevresine dizilir; tek küme haritanın yarısını boş bırakıyordu.
  static const _ringUpTo = 14;

  MapNode? nodeAt(Offset point, {double reach = 14}) {
    MapNode? best;
    var bestDistance = double.infinity;
    for (final node in nodes) {
      final distance = (node.center - point).distance - node.radius;
      if (distance < reach && distance < bestDistance) {
        best = node;
        bestDistance = distance;
      }
    }
    return best;
  }

  static MapLayout build({
    required List<Device> devices,
    required Size size,
    String? gatewayIp,
  }) {
    final center = size.center(Offset.zero);
    final shortest = size.shortestSide;
    final root = _rootOf(devices, gatewayIp);
    final rest = [
      for (final d in devices)
        if (!identical(d, root)) d,
    ];

    // Noktalar alanın en fazla altıda birini kaplar; sığmayan cihazlar
    // kümesinin yanında "+N" olarak yazılır.
    final area = size.width * size.height;
    final maxRadius = shortest < 420 ? 19.0 : 25.0;
    const minRadius = 12.0;
    final room = (area * 0.13 / (math.pi * minRadius * minRadius)).floor();
    final radius = math
        .sqrt(area * 0.13 / (math.pi * math.max(1, rest.length)))
        .clamp(minRadius, maxRadius);

    final groups = _group(rest);
    final hubRadius = radius * 1.2;
    final bodies = <_Body>[
      _Body(
        id: rootId,
        center: center,
        radius: math.min(maxRadius * 1.5, shortest * 0.1),
        device: root,
        fixed: true,
      ),
    ];

    // Kümenin yaprakları çevresine tek halkada sığacak kadar açılır.
    const fan = math.pi * 1.4;
    final slot = radius * 2 + 11;
    double ringOf(int leaves) =>
        math.max(hubRadius + radius + 14, math.min(leaves, 9) * slot / fan);

    // Her kümeye haritada kapladığı kadar açı verilir, kalanı tek cihazlar
    // paylaşır.
    final weights = [
      for (final g in groups)
        g.isHub
            ? 2 *
                  math.atan(
                    (ringOf(g.devices.length) + radius) / (shortest * 0.31),
                  )
            : 0.42,
    ];
    final total = weights.fold(0.0, (a, b) => a + b);
    // Aynı adresi kullanan iki kamera haritada da iki düğümdür.
    final used = <String>{};
    String idOf(Device d) => used.add(d.ip) ? d.ip : '${d.ip}|${d.mac}';

    // İlk küme (kameralar) solda, biraz yukarıda dursun.
    var angle =
        -math.pi * 0.93 - (total == 0 ? 0 : weights.first / total) * math.pi;

    for (final (i, group) in groups.indexed) {
      final sweep = weights[i] / total * 2 * math.pi;
      final middle = angle + sweep / 2;
      angle += sweep;
      Offset at(double a, double fraction) => Offset(
        center.dx + math.cos(a) * size.width / 2 * fraction,
        center.dy + math.sin(a) * size.height / 2 * fraction,
      );

      if (!group.isHub) {
        final device = group.devices.single;
        bodies.add(
          _Body(
            id: idOf(device),
            center: at(middle, 0.76),
            radius: radius,
            parentId: rootId,
            device: device,
          ),
        );
        continue;
      }

      final hubId = 'group:${group.deviceClass.id}';
      final reach = ringOf(group.devices.length) + radius + 4;
      final wanted = at(middle, 0.6);
      final hub = Offset(
        _clamp(wanted.dx, reach, size.width - reach),
        _clamp(wanted.dy, reach, size.height - reach - 14),
      );
      bodies.add(
        _Body(
          id: hubId,
          center: hub,
          radius: hubRadius,
          parentId: rootId,
          deviceClass: group.deviceClass,
          count: group.devices.length,
        ),
      );

      final share = rest.length <= room
          ? group.devices.length
          : math.max(3, (room * group.devices.length / rest.length).floor());
      final shown = group.devices.take(share).toList();
      final hidden = group.devices.length - shown.length;
      final slots = shown.length + (hidden > 0 ? 1 : 0);
      final outward = math.atan2(hub.dy - center.dy, hub.dx - center.dx);

      var placed = 0;
      for (var ring = 0; placed < slots; ring++) {
        final distance =
            ringOf(group.devices.length) + ring * (radius * 2 + 16);
        final capacity = math.max(1, (fan * distance / slot).round());
        final here = math.min(capacity, slots - placed);
        for (var k = 0; k < here; k++, placed++) {
          final spread = here == 1 ? 0.0 : fan * (k / (here - 1) - 0.5);
          final a = outward + spread;
          final position = hub + Offset(math.cos(a), math.sin(a)) * distance;
          if (placed < shown.length) {
            bodies.add(
              _Body(
                id: idOf(shown[placed]),
                center: position,
                radius: radius,
                parentId: hubId,
                device: shown[placed],
              ),
            );
          } else {
            bodies.add(
              _Body(
                id: '${MapNode._restPrefix}${group.deviceClass.id}',
                center: position,
                radius: radius,
                parentId: hubId,
                deviceClass: group.deviceClass,
                count: hidden,
              ),
            );
          }
        }
      }
    }

    _relax(bodies, size);
    _placeLabels(bodies);
    return MapLayout._([for (final b in bodies) b.toNode()], size);
  }

  static Device? _rootOf(List<Device> devices, String? gatewayIp) {
    Device? router;
    for (final d in devices) {
      if (d.ip == gatewayIp) return d;
      if (router == null && d.classification.shownClass == DeviceClass.router) {
        router = d;
      }
    }
    return router;
  }

  static List<_Group> _group(List<Device> devices) {
    final byClass = <DeviceClass, List<Device>>{};
    for (final d in devices) {
      byClass.putIfAbsent(d.classification.shownClass, () => []).add(d);
    }
    if (byClass.length == 1 && devices.length <= _ringUpTo) {
      return [
        for (final d
            in byClass.values.single
              ..sort((a, b) => IpUtils.compareIps(a.ip, b.ip)))
          _Group(byClass.keys.single, [d], isHub: false),
      ];
    }
    final classes = byClass.keys.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return [
      for (final type in classes)
        if (byClass[type]!.length >= _groupFrom)
          _Group(
            type,
            byClass[type]!..sort((a, b) => IpUtils.compareIps(a.ip, b.ip)),
            isHub: true,
          )
        else
          for (final d in byClass[type]!) _Group(type, [d], isHub: false),
    ];
  }

  /// Bağlantı çizgisinin kıvrım noktası; çizim ve yazı yerleşimi aynı
  /// eğriyi kullanır.
  static Offset bendOf(Offset from, Offset to) =>
      (from + to) / 2 + Offset(to.dy - from.dy, from.dx - to.dx) * 0.1;

  /// Her adresi, çizgilere ve komşulara en az değen yana yazar: önce alta
  /// bakar, orası kapalıysa üste alır.
  static void _placeLabels(List<_Body> bodies) {
    final byId = {for (final b in bodies) b.id: b};
    final labelled = [
      for (final b in bodies)
        if (b.device != null && b.parentId != null) b,
    ];
    final lines = {
      for (final b in bodies)
        if (byId[b.parentId] case final parent?)
          b.id: _curve(parent.center, b.center),
    };

    double cost(_Body body, bool above) {
      final label = labelRect(body.center, body.radius, above: above);
      if (label.top < 0) return double.infinity;
      var total = 0.0;
      for (final other in bodies) {
        if (identical(other, body)) continue;
        final circle = Rect.fromCircle(
          center: other.center,
          radius: other.radius - 2,
        );
        if (circle.overlaps(label)) total += 4;
      }
      for (final other in labelled) {
        if (identical(other, body)) continue;
        final taken = labelRect(
          other.center,
          other.radius,
          above: other.labelAbove,
        );
        if (taken.overlaps(label)) total += 4;
      }
      lines.forEach((id, points) {
        if (points.any(label.contains)) total += id == body.id ? 2 : 1;
      });
      return total;
    }

    // İkinci geçiş, ilk geçişte yer değiştiren komşuları hesaba katar.
    for (var pass = 0; pass < 2; pass++) {
      for (final body in labelled) {
        body.labelAbove = cost(body, true) < cost(body, false);
      }
    }
  }

  /// Adres yazısının kapladığı alan.
  static Rect labelRect(Offset center, double radius, {required bool above}) =>
      Rect.fromCenter(
        center: center.translate(
          0,
          (radius + labelHeight / 2) * (above ? -1 : 1),
        ),
        width: 28,
        height: labelHeight,
      );

  static List<Offset> _curve(Offset a, Offset b) {
    final bend = bendOf(a, b);
    return [
      for (var i = 1; i < 40; i++)
        Offset.lerp(
          Offset.lerp(a, bend, i / 40),
          Offset.lerp(bend, b, i / 40),
          i / 40,
        )!,
    ];
  }

  /// Üst üste binen noktaları birbirinden iter, alanın içinde tutar.
  static void _relax(List<_Body> bodies, Size size) {
    const label = labelHeight / 2;
    const margin = 4.0;
    for (var step = 0; step < 160; step++) {
      var moved = false;
      for (var i = 0; i < bodies.length; i++) {
        for (var j = i + 1; j < bodies.length; j++) {
          final a = bodies[i];
          final b = bodies[j];
          final gap = a.radius + b.radius + label * 2 - 2;
          var delta = b.center - a.center;
          // Yazı noktanın altındadır: düşeyde biraz daha yer ister.
          final distance = Offset(delta.dx, delta.dy * 0.88).distance;
          if (distance >= gap) continue;
          if (distance < 0.01) delta = Offset(1, (j % 3) - 1.0);
          final push = delta / delta.distance * ((gap - distance) / 2 + 0.05);
          if (!a.fixed) a.center -= b.fixed ? push * 2 : push;
          if (!b.fixed) b.center += a.fixed ? push * 2 : push;
          moved = true;
        }
      }
      for (final body in bodies) {
        if (body.fixed) continue;
        final r = body.radius + margin;
        body.center = Offset(
          _clamp(body.center.dx, r, size.width - r),
          _clamp(
            body.center.dy,
            r + labelHeight,
            size.height - r - labelHeight,
          ),
        );
      }
      if (!moved) break;
    }
  }

  static double _clamp(double v, double lo, double hi) =>
      hi < lo ? (lo + hi) / 2 : v.clamp(lo, hi);
}

class _Group {
  _Group(this.deviceClass, this.devices, {required this.isHub});

  final DeviceClass deviceClass;
  final List<Device> devices;
  final bool isHub;
}

class _Body {
  _Body({
    required this.id,
    required this.center,
    required this.radius,
    this.parentId,
    this.device,
    this.deviceClass,
    this.count = 0,
    this.fixed = false,
  });

  final String id;
  Offset center;
  final double radius;
  final String? parentId;
  final Device? device;
  final DeviceClass? deviceClass;
  final int count;
  final bool fixed;
  bool labelAbove = false;

  MapNode toNode() => MapNode(
    id: id,
    center: center,
    radius: radius,
    parentId: parentId,
    device: device,
    deviceClass: deviceClass,
    count: count,
    labelAbove: labelAbove,
  );
}
