import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/poe_calculator.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/camera/camera_address_service.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/ui/design/nt_widgets.dart';
import 'package:nettara/ui/home_screen.dart';
import 'package:nettara/ui/screens/camera_address_screen.dart';
import 'package:nettara/ui/screens/cameras_screen.dart';
import 'package:nettara/ui/screens/history_detail_screen.dart';
import 'package:nettara/ui/screens/poe_calculator_screen.dart';
import 'package:nettara/ui/screens/topology_screen.dart';
import 'package:nettara/ui/widgets/device_detail.dart';

import '../support/demo.dart';
import '../support/harness.dart';

/// README görüntülerini üretir: `flutter test test/tools/render_screens.dart`.
///
/// Ağ taranmaz, uydurma veri çizilir. Çıktı `assets/screenshots/` altına ya
/// da `NT_SHOTS` ortam değişkeninin gösterdiği klasöre yazılır.
void main() {
  final out = Directory(
    Platform.environment['NT_SHOTS'] ?? 'assets/screenshots',
  )..createSync(recursive: true);

  setUpAll(loadAppFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    TestApp app,
    Widget home, {
    Size size = const Size(392, 850),
    double ratio = 2,
    String language = 'tr',
    ThemeMode theme = ThemeMode.dark,
    Future<void> Function()? before,
  }) async {
    tester.setScreen(size, pixelRatio: ratio);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: app.wrap(home, language: language, theme: theme),
      ),
    );
    await tester.pumpAndSettle();
    if (before != null) {
      await before();
      await tester.pumpAndSettle();
    }
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${out.path}/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<TestApp> demoApp({
    ScanProgress? progress,
    bool mobile = true,
    Map<String, Object> settings = const {},
  }) async {
    final app = await TestApp.create(
      progress:
          progress ??
          // LLDP yalnız bilgisayarda çalışır; telefonda komşu görünmez.
          (mobile ? demoResult.copyWith(l2Neighbors: const []) : demoResult),
      scanType: ScanType.extreme,
      history: FakeHistory(scans: demoScans, ips: demoIpHistory),
      settings: settings,
      capabilities: mobile
          ? PlatformCapabilities.mobile
          : PlatformCapabilities.desktop,
    );
    app.container.read(showPlatformNoticeProvider.notifier).set(false);
    return app;
  }

  testWidgets('telefon', (tester) async {
    await shoot(
      tester,
      'phone-ready',
      await demoApp(progress: const ScanProgress.idle()),
      const HomeScreen(),
    );
    await shoot(
      tester,
      'phone-scanning',
      await demoApp(progress: demoRunning),
      const HomeScreen(),
    );
    final app = await demoApp();
    await shoot(tester, 'phone-result', app, const HomeScreen());
    await shoot(
      tester,
      'phone-result-light',
      app,
      const HomeScreen(),
      theme: ThemeMode.light,
    );
    await shoot(
      tester,
      'phone-device',
      app,
      Scaffold(body: DeviceDetailView(device: demoDevices[5], showBack: true)),
    );
    for (final (name, tab) in [
      ('map', NavTab.map),
      ('history', NavTab.history),
      ('guide', NavTab.guide),
      ('settings', NavTab.settings),
    ]) {
      app.container.read(navIndexProvider.notifier).set(tab);
      await shoot(tester, 'phone-$name', app, const HomeScreen());
    }
  });

  testWidgets('PoE', (tester) async {
    await shoot(
      tester,
      'phone-poe',
      await demoApp(),
      const PoeCalculatorScreen(),
      before: () async {
        final add = find.byTooltip('Artır');
        for (var i = 0; i < 4; i++) {
          await tester.tap(add.at(PoeCamera.infrared.index));
          await tester.pump();
        }
        await tester.tap(add.at(PoeCamera.fixed.index));
      },
    );
  });

  testWidgets('masaüstü', (tester) async {
    final app = await demoApp(mobile: false);
    app.container
        .read(selectedDeviceKeyProvider.notifier)
        .set(deviceSelectionKey(demoDevices[5]));
    await shoot(
      tester,
      'desktop-result',
      app,
      const HomeScreen(),
      size: const Size(1360, 860),
      ratio: 1.5,
    );
    app.container.read(navIndexProvider.notifier).set(NavTab.map);
    await shoot(
      tester,
      'desktop-map',
      app,
      const HomeScreen(),
      size: const Size(1360, 860),
      ratio: 1.5,
    );
    app.container.read(navIndexProvider.notifier).set(NavTab.scan);
    await shoot(
      tester,
      'desktop-result-en-light',
      app,
      const HomeScreen(),
      size: const Size(1360, 860),
      ratio: 1.5,
      language: 'en',
      theme: ThemeMode.light,
    );
  });

  testWidgets('masaüstü, tarama öncesi', (tester) async {
    final app = await demoApp(
      mobile: false,
      progress: const ScanProgress.idle(),
    );
    await shoot(
      tester,
      'desktop-ready',
      app,
      const HomeScreen(),
      size: const Size(1280, 720),
      ratio: 1.5,
    );
  });

  testWidgets('adres paneli', (tester) async {
    final app = await demoApp();
    app.container.read(navIndexProvider.notifier).set(NavTab.map);
    app.container.read(mapViewProvider.notifier).set(MapView.addresses);
    await shoot(tester, 'phone-addresses', app, const HomeScreen());
    app.container.read(mapViewProvider.notifier).set(MapView.links);
    await shoot(tester, 'phone-links', app, const HomeScreen());
  });

  testWidgets('kameralar', (tester) async {
    final app = await TestApp.create(
      progress: demoResult.copyWith(
        l2Neighbors: const [],
        devices: demoCameraScans.first.devices,
      ),
      history: FakeHistory(scans: demoCameraScans),
      capabilities: PlatformCapabilities.mobile,
    );
    app.container.read(showPlatformNoticeProvider.notifier).set(false);
    await shoot(tester, 'phone-cameras', app, const CamerasScreen());
    await shoot(
      tester,
      'phone-camera-address',
      app,
      CameraAddressScreen(device: demoDevices[5]),
    );
    if (Platform.environment.containsKey('NT_SHOTS')) {
      const tall = Size(392, 2600);
      await shoot(tester, 'x-tall', app, const CamerasScreen(), size: tall);
      await shoot(
        tester,
        'x-tall-light',
        app,
        const CamerasScreen(),
        size: tall,
        language: 'en',
        theme: ThemeMode.light,
      );
      for (final route in [CameraRouteKind.borrow, CameraRouteKind.none]) {
        app.cameraAddress.route = route;
        await shoot(
          tester,
          'x-address-${route.name}',
          app,
          CameraAddressScreen(device: demoFreshCamera(203)),
          theme: route == CameraRouteKind.none
              ? ThemeMode.light
              : ThemeMode.dark,
        );
      }
      await shoot(tester, 'x-home', app, const HomeScreen());
    }
  });

  testWidgets('kayıtlı tarama', (tester) async {
    final app = await demoApp();
    final screen = HistoryDetailScreen(scan: demoScans.first);
    await shoot(tester, 'phone-history-map', app, screen);
    for (final (name, label) in const [
      ('devices', 'Cihazlar'),
      ('links', 'Bağlantılar'),
      ('addresses', 'Adresler'),
    ]) {
      await shoot(
        tester,
        'phone-history-$name',
        app,
        screen,
        before: () async {
          final chip = find.byWidgetPredicate(
            (w) => w is NtChip && w.label == label,
          );
          await tester.ensureVisible(chip);
          await tester.tap(chip);
        },
      );
    }
  });
}
