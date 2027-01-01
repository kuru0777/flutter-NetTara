import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/export_service.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/ui/design/nt_widgets.dart';
import 'package:nettara/ui/home_screen.dart';
import 'package:nettara/services/camera/camera_address_service.dart';
import 'package:nettara/ui/screens/camera_address_screen.dart';
import 'package:nettara/ui/screens/cameras_screen.dart';
import 'package:nettara/ui/screens/comparison_screen.dart';
import 'package:nettara/ui/screens/history_detail_screen.dart';
import 'package:nettara/ui/screens/poe_calculator_screen.dart';
import 'package:nettara/ui/widgets/device_detail.dart';
import 'package:nettara/ui/widgets/export_sheet.dart';
import 'package:nettara/ui/widgets/network_picker.dart';

import '../support/demo.dart';
import '../support/harness.dart';

/// Her ekran, her dilde, küçük telefondan geniş pencereye taşmadan çizilmeli.
///
/// Taşan bir satır testte istisna olur; gerçek yazı tipleri yüklü olduğu için
/// ölçülen genişlik telefondakiyle aynıdır.
void main() {
  setUpAll(loadAppFonts);

  const variants = [
    (name: '320 px', size: Size(320, 640), scale: 1.0, theme: ThemeMode.light),
    (
      name: '360 px, yazı %150',
      size: Size(360, 740),
      scale: 1.5,
      theme: ThemeMode.dark,
    ),
    (name: 'tablet', size: Size(820, 1100), scale: 1.0, theme: ThemeMode.light),
    (name: 'pencere', size: Size(1366, 768), scale: 1.0, theme: ThemeMode.dark),
  ];

  /// Ekranı baştan sona kaydırır; aşağıdaki satırlar da kurulup ölçülür.
  Future<void> scrollThrough(WidgetTester tester) async {
    final lists = find.byType(Scrollable).hitTestable();
    for (var i = 0; i < 12 && lists.evaluate().isNotEmpty; i++) {
      final vertical = lists
          .evaluate()
          .map((e) => e.widget as Scrollable)
          .where((s) => s.axisDirection == AxisDirection.down)
          .firstOrNull;
      if (vertical == null) return;
      await tester.drag(
        find.byWidget(vertical),
        const Offset(0, -500),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    }
  }

  for (final v in variants) {
    for (final language in ['tr', 'en']) {
      testWidgets('${v.name}, $language', (tester) async {
        tester.setScreen(v.size, textScale: v.scale);
        final app = await TestApp.create(
          progress: demoResult,
          history: FakeHistory(scans: demoScans, ips: demoIpHistory),
          capabilities: v.size.width < 1000
              ? PlatformCapabilities.mobile
              : PlatformCapabilities.desktop,
        );

        Future<void> check(String what, Widget screen) async {
          await tester.pumpWidget(
            app.wrap(screen, language: language, theme: v.theme),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: what);
          await scrollThrough(tester);
          expect(tester.takeException(), isNull, reason: '$what, aşağısı');
        }

        for (final progress in [
          const ScanProgress.idle(),
          demoRunning,
          const ScanProgress(
            phase: ScanPhase.failed,
            error: ScanError(ScanErrorKind.unexpected, 'SocketException: x'),
          ),
          const ScanProgress(
            phase: ScanPhase.completed,
            notices: [ScanNotice(ScanNoticeKind.captureDriverMissing)],
          ),
          demoResult,
        ]) {
          app.controller.emit(progress);
          await check('tarama ${progress.phase.name}', const HomeScreen());
        }

        for (var tab = NavTab.map; tab <= NavTab.settings; tab++) {
          app.container.read(navIndexProvider.notifier).set(tab);
          await check('bölüm $tab', const HomeScreen());
        }

        for (final device in [
          demoDevices[1],
          demoDevices[5],
          demoDevices[16],
        ]) {
          await check(
            'cihaz ${device.ip}',
            Scaffold(body: DeviceDetailView(device: device, showBack: true)),
          );
        }
        await check('karşılaştırma', const ComparisonScreen());
        await check('kayıt', HistoryDetailScreen(scan: demoScans.first));
        for (final view in const [
          ['Cihazlar', 'Devices'],
          ['Bağlantılar', 'Connections', 'Links'],
          ['Adresler', 'Addresses'],
        ]) {
          final chip = find.byWidgetPredicate(
            (w) => w is NtChip && view.contains(w.label),
          );
          await tester.ensureVisible(chip);
          await tester.tap(chip);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'kayıt ${view.first}');
        }
        await check('PoE', const PoeCalculatorScreen());
        await check('kameralar', const CamerasScreen());
        (app.history as FakeHistory).scans = demoCameraScans;
        app.container.invalidate(scanHistoryProvider);
        await check('kameralar, sorunlu', const CamerasScreen());
        for (final route in CameraRouteKind.values) {
          app.cameraAddress.route = route;
          await check(
            'adres değiştirme, ${route.name}',
            CameraAddressScreen(device: demoFreshCamera(201)),
          );
        }
        app.container.read(navIndexProvider.notifier).set(NavTab.scan);
        await check('kamera özeti', const HomeScreen());

        for (final open in <void Function(BuildContext)>[
          (context) => showExportSheet(
            context,
            devices: demoDevices,
            info: const ReportInfo(),
          ),
          showNetworkPicker,
        ]) {
          await check(
            'alt sayfa',
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => open(context),
                  child: const Text('aç'),
                ),
              ),
            ),
          );
          await tester.tap(find.text('aç'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'alt sayfa');
          // Kapat ki sonraki ekran temiz başlasın.
          Navigator.of(tester.element(find.text('aç'))).pop();
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
