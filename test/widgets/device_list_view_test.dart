import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/scan_diff_service.dart';
import 'package:nettara/ui/widgets/device_detail_sheet.dart';
import 'package:nettara/ui/widgets/device_list_view.dart';

void main() {
  // İçeriği yüksek bir kart: uzun üretici adı, MAC satırı, "yanıt vermiyor"
  // çipi ve birden fazla satıra taşan çok sayıda port. Eski sabit yükseklikli
  // (mainAxisExtent: 148) grid hücresinde bu kart taşardı.
  Device tallDevice(int n) {
    return Device(
      ip: '192.168.1.$n',
      mac: 'aa:bb:cc:dd:ee:${n.toString().padLeft(2, '0')}',
      vendor: 'Zyxel Communications Corporation',
      arpType: ArpEntryType.dynamic,
      isOnline: false,
      openPorts: const [
        21,
        22,
        23,
        25,
        53,
        80,
        110,
        139,
        143,
        443,
        445,
        554,
        993,
        995,
        3389,
        5060,
        8000,
        8080,
        8443,
        9000,
      ],
    );
  }

  Widget wrap(List<Device> devices) {
    return ProviderScope(
      overrides: [
        scannedDevicesProvider.overrideWithValue(devices),
        scanHistoryProvider.overrideWith((ref) async => []),
        scanDiffProvider.overrideWith((ref) async => const ScanDiff.empty()),
      ],
      child: const MaterialApp(
        home: Scaffold(body: CustomScrollView(slivers: [DeviceListView()])),
      ),
    );
  }

  // Masaüstü kabuğunu taklit eder: sol panelde seçilebilir kompakt satır
  // listesi ([DeviceListView.masterDetailMode]), sağda kalıcı [DeviceDetailPane].
  Widget wrapMasterDetail(List<Device> devices) {
    return ProviderScope(
      overrides: [
        scannedDevicesProvider.overrideWithValue(devices),
        scanHistoryProvider.overrideWith((ref) async => []),
        scanDiffProvider.overrideWith((ref) async => const ScanDiff.empty()),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [DeviceListView(masterDetailMode: true)],
                ),
              ),
              Expanded(child: DeviceDetailPane()),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('orta genişlikte (masonry) kartlar taşmadan render edilir', (
    tester,
  ) async {
    // 950 mantıksal genişlik → 2 sütun masonry (master-detail eşiğinin altı).
    tester.view.physicalSize = const Size(950, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final devices = [for (var i = 1; i <= 6; i++) tallDevice(i)];
    await tester.pumpWidget(wrap(devices));
    await tester.pumpAndSettle();

    // Sabit yükseklikli hücre olsaydı RenderFlex overflow exception fırlardı.
    expect(tester.takeException(), isNull);
    // Masonry tümünü kurar; her kartın üretici satırı render edilir.
    expect(
      find.text('Zyxel Communications Corporation'),
      findsNWidgets(devices.length),
    );
  });

  testWidgets('masterDetailMode: kompakt satır listesi + boş detay paneli', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrapMasterDetail([for (var i = 1; i <= 6; i++) tallDevice(i)]),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Sol panelde mockup-B kompakt satırları; sağda henüz seçim yok → boş durum.
    expect(find.byType(DeviceRowTile), findsWidgets);
    expect(find.textContaining('bir cihaz seçin'), findsOneWidget);
  });

  testWidgets(
    'masterDetailMode: bir satıra tıklayınca detay panelinde açılır',
    (tester) async {
      tester.view.physicalSize = const Size(1600, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // MAC boş: detay panelindeki foto yükleme (path_provider) yolu atlanır.
      final device = Device(
        ip: '192.168.1.5',
        mac: '',
        vendor: 'Test Vendor',
        arpType: ArpEntryType.dynamic,
        openPorts: const [80, 443],
      );
      await tester.pumpWidget(wrapMasterDetail([device]));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DeviceRowTile).first);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // Sağ panelde detay görünümü ve bölüm başlığı.
      expect(find.byType(DeviceDetailView), findsOneWidget);
      expect(find.text('Cihaz Bilgileri'), findsOneWidget);
    },
  );

  testWidgets('dar (telefon) düzende tek sütun liste taşmadan render edilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap([tallDevice(1), tallDevice(2)]));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
