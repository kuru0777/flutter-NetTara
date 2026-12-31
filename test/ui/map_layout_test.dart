import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/ui/widgets/map_layout.dart';

import '../support/demo.dart';

void main() {
  const phone = Size(360, 300);
  const desktop = Size(700, 760);

  List<Device> many(int count) => [
    for (var i = 1; i <= count; i++)
      demoDevice(
        i,
        type: switch (i % 10) {
          0 => DeviceClass.computer,
          1 => DeviceClass.unknown,
          _ => DeviceClass.ipCamera,
        },
      ),
  ];

  for (final (name, size) in [('telefon', phone), ('bilgisayar', desktop)]) {
    test('$name: hiçbir nokta taşmaz, demo ağında üst üste binmez', () {
      final layout = MapLayout.build(devices: demoDevices, size: size);
      for (final n in layout.nodes) {
        expect(n.center.dx - n.radius, greaterThanOrEqualTo(0), reason: n.id);
        expect(n.center.dx + n.radius, lessThanOrEqualTo(size.width));
        expect(n.center.dy - n.radius, greaterThanOrEqualTo(0), reason: n.id);
        expect(n.center.dy + n.radius, lessThanOrEqualTo(size.height));
      }
      for (final (i, a) in layout.nodes.indexed) {
        for (final b in layout.nodes.skip(i + 1)) {
          expect(
            (a.center - b.center).distance,
            greaterThanOrEqualTo(a.radius + b.radius - 1),
            reason: '${a.id} ile ${b.id}',
          );
        }
      }
    });
  }

  test('router ortadadır, yoksa ağ geçidi, o da yoksa boş merkez', () {
    MapNode root(List<Device> devices, {String? gateway}) => MapLayout.build(
      devices: devices,
      size: phone,
      gatewayIp: gateway,
    ).nodes.singleWhere((n) => n.isRoot);

    expect(root(demoDevices).device?.ip, '192.168.50.1');
    expect(
      root([demoDevice(9), demoDevice(7)], gateway: '192.168.50.7').device?.ip,
      '192.168.50.7',
    );
    expect(root([demoDevice(9)]).device, isNull);
    expect(root(const []).center, phone.center(Offset.zero));
  });

  test('üç ve daha çok aynı tür küme olur, azı doğrudan bağlanır', () {
    final layout = MapLayout.build(devices: demoDevices, size: phone);
    final groups = layout.nodes.where((n) => n.isGroup).toList();
    expect(groups.single.deviceClass, DeviceClass.ipCamera);
    expect(groups.single.count, 7);
    final computers = layout.nodes.where(
      (n) => n.device?.classification.shownClass == DeviceClass.computer,
    );
    expect(computers.every((n) => n.parentId == MapLayout.rootId), isTrue);
  });

  test('kalabalık ağda sığmayanlar "+N" olur, sayı eksilmez', () {
    final devices = many(200);
    final layout = MapLayout.build(devices: devices, size: phone);
    final drawn = layout.nodes.where((n) => n.device != null).length;
    final hidden = layout.nodes
        .where((n) => n.isRest)
        .fold(0, (sum, n) => sum + n.count);
    expect(hidden, greaterThan(0));
    expect(drawn + hidden, devices.length);
    expect(drawn, lessThan(60));
  });

  test('aynı ağ her zaman aynı yere çizilir', () {
    List<Offset> centers() => [
      for (final n in MapLayout.build(devices: demoDevices, size: phone).nodes)
        n.center,
    ];
    expect(centers(), centers());
  });

  test('dokunma en yakın noktayı bulur, boşlukta bir şey bulmaz', () {
    final layout = MapLayout.build(devices: demoDevices, size: phone);
    final camera = layout.nodes.firstWhere(
      (n) => n.device?.ip == '192.168.50.12',
    );
    expect(
      layout.nodeAt(camera.center + const Offset(4, 4))?.id,
      '192.168.50.12',
    );
    expect(
      MapLayout.build(devices: const [], size: phone).nodeAt(Offset.zero),
      isNull,
    );
  });
}
