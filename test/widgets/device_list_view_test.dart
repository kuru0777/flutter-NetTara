import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/scan_diff_service.dart';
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

  testWidgets(
    'geniş masaüstü düzeninde yüksek kartlar taşmadan render edilir',
    (tester) async {
      // 1600 mantıksal genişlik → üç sütun (bkz. _columnsFor).
      tester.view.physicalSize = const Size(1600, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final devices = [for (var i = 1; i <= 6; i++) tallDevice(i)];
      await tester.pumpWidget(wrap(devices));
      await tester.pumpAndSettle();

      // Sabit yükseklikli hücre olsaydı RenderFlex overflow exception fırlardı.
      expect(tester.takeException(), isNull);

      // Çok sütunlu düzende bile her kartın tüm içeriği (üretici satırı)
      // render edilmeli — kart kırpılmıyor.
      expect(
        find.text('Zyxel Communications Corporation'),
        findsNWidgets(devices.length),
      );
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
