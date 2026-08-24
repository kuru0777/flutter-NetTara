import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/scan_diff_service.dart';

void main() {
  Device device(DeviceClass deviceClass) {
    return Device(
      ip: '192.168.1.${deviceClass.index}',
      mac: 'a0:b1:c2:d3:e4:${deviceClass.index.toString().padLeft(2, "0")}',
      vendor: 'Test',
      arpType: ArpEntryType.dynamic,
      classification: DeviceClassification(
        deviceClass: deviceClass,
        score: 60,
        evidence: const [],
      ),
    );
  }

  NetworkStats statsFor(List<Device> devices) {
    // scannedDevicesProvider doğrudan override edildiği için
    // scanControllerProvider transitif olarak okunmaz.
    final container = ProviderContainer(
      overrides: [
        scannedDevicesProvider.overrideWithValue(devices),
        scanHistoryProvider.overrideWith((ref) async => []),
        scanDiffProvider.overrideWith((ref) async => const ScanDiff.empty()),
      ],
    );
    addTearDown(container.dispose);
    return container.read(networkStatsProvider);
  }

  group('Sınıf dağılımı', () {
    test('cihaz sınıflarını sayar', () {
      final stats = statsFor([
        device(DeviceClass.ipCamera),
        device(DeviceClass.ipCamera),
        device(DeviceClass.managedSwitch),
      ]);

      expect(stats.countOf(DeviceClass.ipCamera), 2);
      expect(stats.countOf(DeviceClass.managedSwitch), 1);
    });

    test('tanınmayan cihazları saymaz', () {
      // Sınıf dağılımı yalnızca tanımlanabilmiş cihazları gösterir;
      // "unknown" sayaç kirletmemeli.
      final stats = statsFor([
        device(DeviceClass.ipCamera),
        device(DeviceClass.unknown),
      ]);

      expect(stats.classCounts.length, 1);
      expect(stats.countOf(DeviceClass.unknown), 0);
      expect(stats.totalDevices, 2);
    });

    test('gözetim cihazlarını (kamera, NVR, switch) toplar', () {
      final stats = statsFor([
        device(DeviceClass.ipCamera),
        device(DeviceClass.nvr),
        device(DeviceClass.managedSwitch),
        device(DeviceClass.printer),
        device(DeviceClass.computer),
      ]);

      // Yalnızca kamera + NVR + switch = 3; yazıcı ve bilgisayar hariç.
      expect(stats.surveillanceDeviceCount, 3);
    });

    test('gözetim cihazı yoksa sıfır döner', () {
      final stats = statsFor([
        device(DeviceClass.printer),
        device(DeviceClass.computer),
      ]);

      expect(stats.surveillanceDeviceCount, 0);
    });

    test('hiç tanımlı cihaz yoksa dağılım boş', () {
      final stats = statsFor([device(DeviceClass.unknown)]);

      expect(stats.classCounts, isEmpty);
    });
  });

  group('Sınıf filtresi', () {
    List<Device> filtered(List<Device> devices, DeviceClass? filter) {
      final container = ProviderContainer(
        overrides: [
          scannedDevicesProvider.overrideWithValue(devices),
          scanHistoryProvider.overrideWith((ref) async => []),
          scanDiffProvider.overrideWith((ref) async => const ScanDiff.empty()),
          deviceClassFilterProvider.overrideWith(() => ValueController(filter)),
        ],
      );
      addTearDown(container.dispose);
      return container.read(filteredDevicesProvider);
    }

    final sample = [
      device(DeviceClass.ipCamera),
      device(DeviceClass.ipCamera),
      device(DeviceClass.printer),
    ];

    test('filtre yokken tüm cihazlar görünür', () {
      expect(filtered(sample, null), hasLength(3));
    });

    test('seçili sınıfa göre daraltır', () {
      final result = filtered(sample, DeviceClass.ipCamera);

      expect(result, hasLength(2));
      expect(
        result.every(
          (d) => d.classification.deviceClass == DeviceClass.ipCamera,
        ),
        isTrue,
      );
    });

    test('eşleşen cihaz yoksa boş liste', () {
      expect(filtered(sample, DeviceClass.managedSwitch), isEmpty);
    });

    test('mevcut sınıflar gözetim önceliğiyle sıralanır', () {
      final container = ProviderContainer(
        overrides: [
          scannedDevicesProvider.overrideWithValue([
            device(DeviceClass.printer),
            device(DeviceClass.ipCamera),
            device(DeviceClass.computer),
          ]),
          scanHistoryProvider.overrideWith((ref) async => []),
          scanDiffProvider.overrideWith((ref) async => const ScanDiff.empty()),
        ],
      );
      addTearDown(container.dispose);

      final classes = container.read(availableDeviceClassesProvider);

      // Kamera gözetim cihazı olduğu için önce gelir.
      expect(classes.first, DeviceClass.ipCamera);
    });
  });
}
