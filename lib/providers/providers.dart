import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/device_model.dart';
import '../models/ip_history_model.dart';
import '../models/scan_config.dart';
import '../models/scan_history_model.dart';
import '../models/scan_progress.dart';
import '../models/device_class.dart';
import '../models/guide.dart';
import '../services/export_service.dart';
import '../services/guide_service.dart';
import '../services/history_service.dart';
import '../services/mac_vendor_service.dart';
import '../services/network_interface_service.dart';
import '../services/network_scan_service.dart';
import '../services/platform_capabilities.dart';
import '../services/scan_diff_service.dart';
import '../services/settings_service.dart';
import '../utils/ip_utils.dart';
import '../utils/port_service_mapper.dart';

// --- Servisler -------------------------------------------------------------

/// Uygulamanın çalıştığı platformun yetenekleri.
///
/// Açılışta bir kez tespit edilir; tarama varsayılanları, dışa aktarma
/// biçimi ve UI'da gösterilen uyarılar buradan beslenir. Testlerde
/// `overrideWithValue` ile başka bir platform taklit edilebilir.
final platformCapabilitiesProvider = Provider<PlatformCapabilities>(
  (ref) => PlatformCapabilities.detect(),
);

final settingsServiceProvider = FutureProvider<SettingsService>((ref) async {
  final service = SettingsService(
    capabilities: ref.watch(platformCapabilitiesProvider),
  );
  await service.init();
  return service;
});

final macVendorServiceProvider = Provider<MacVendorService>((ref) {
  final service = MacVendorService();
  ref.onDispose(service.dispose);
  return service;
});

final historyServiceProvider = Provider<HistoryService>((ref) {
  final service = HistoryService();
  ref.onDispose(service.close);
  return service;
});

final networkInterfaceServiceProvider = Provider(
  (ref) => NetworkInterfaceService(),
);

final scanDiffServiceProvider = Provider((ref) => const ScanDiffService());

final guideServiceProvider = Provider<GuideService>((ref) => GuideService());

/// Yüklenmiş teknisyen kılavuzları.
final guidesProvider = FutureProvider<List<Guide>>(
  (ref) => ref.watch(guideServiceProvider).loadAll(),
);

/// Kullanıcının tamamladığını işaretlediği kılavuz adımları.
///
/// Ayarlar servisi üzerinden kalıcı saklanır; bir kurulum birden çok
/// ziyarete yayılabilir.
class CompletedStepsController extends StateNotifier<Set<String>> {
  CompletedStepsController(this._ref) : super(const {}) {
    _load();
  }

  final Ref _ref;

  void _load() {
    final settings = _ref.read(settingsServiceProvider).valueOrNull;
    if (settings != null) state = settings.getCompletedSteps();
  }

  Future<void> toggle(String stepId) async {
    final settings = await _ref.read(settingsServiceProvider.future);
    final completed = !state.contains(stepId);
    await settings.setStepCompleted(stepId, completed);

    final next = state.toSet();
    if (completed) {
      next.add(stepId);
    } else {
      next.remove(stepId);
    }
    state = next;
  }

  bool isCompleted(String stepId) => state.contains(stepId);

  /// Bir kılavuzun adımlarını topluca sıfırlar.
  Future<void> reset(Iterable<String> stepIds) async {
    final settings = await _ref.read(settingsServiceProvider.future);
    await settings.clearCompletedSteps(stepIds);
    state = state.where((id) => !stepIds.contains(id)).toSet();
  }
}

final completedStepsProvider =
    StateNotifierProvider<CompletedStepsController, Set<String>>(
      (ref) => CompletedStepsController(ref),
    );

final exportServiceProvider = Provider(
  (ref) => ExportService(capabilities: ref.watch(platformCapabilitiesProvider)),
);

final networkScanServiceProvider = Provider<NetworkScanService>((ref) {
  final service = NetworkScanService(
    macVendorService: ref.watch(macVendorServiceProvider),
    historyService: ref.watch(historyServiceProvider),
  );
  ref.onDispose(service.cancel);
  return service;
});

// --- Tema ------------------------------------------------------------------

/// Tema tercihini yükler ve değiştirir.
///
/// Not: Bu, projedeki tek üretilen provider'dı. Tek bir sağlayıcı için
/// `build_runner` + `riverpod_generator` zinciri taşımak derleme süresine
/// ve CI'a gereksiz yük bindirdiği için elle yazıldı.
final themeModeControllerProvider =
    AsyncNotifierProvider<ThemeModeController, ThemeMode>(
      ThemeModeController.new,
    );

class ThemeModeController extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final settingsService = await ref.watch(settingsServiceProvider.future);
    return settingsService.getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final settingsService = await ref.read(settingsServiceProvider.future);
      await settingsService.setThemeMode(themeMode);
      return themeMode;
    });
  }
}

// --- Ağ arayüzleri ---------------------------------------------------------

final networkInterfacesProvider = FutureProvider<List<LocalNetworkInterface>>((
  ref,
) async {
  return ref.watch(networkInterfaceServiceProvider).listInterfaces();
});

/// Kullanıcının bu oturumda elle seçtiği arayüz.
///
/// Null ise [activeInterfaceProvider] kayıtlı tercihe, o da yoksa
/// otomatik tespite düşer.
final selectedInterfaceProvider = StateProvider<LocalNetworkInterface?>(
  (ref) => null,
);

/// Taramada fiilen kullanılacak arayüz.
final activeInterfaceProvider = Provider<LocalNetworkInterface?>((ref) {
  final selected = ref.watch(selectedInterfaceProvider);
  if (selected != null) return selected;

  final interfaces = ref.watch(networkInterfacesProvider).valueOrNull;
  if (interfaces == null || interfaces.isEmpty) return null;

  // Kullanıcı daha önce bir arayüz sabitlediyse onu geri yükle. Arayüz
  // artık mevcut değilse (kablo çıkarılmış, Wi-Fi kapatılmış) otomatik
  // seçime düşülür.
  final savedName =
      ref.watch(settingsServiceProvider).valueOrNull?.getSelectedInterface();
  if (savedName != null) {
    for (final iface in interfaces) {
      if (iface.name == savedName) return iface;
    }
  }

  return interfaces.first;
});

// --- Tarama yapılandırması -------------------------------------------------

final scanTypeProvider = StateProvider<ScanType>((ref) => ScanType.simple);

final isAdvancedTabProvider = StateProvider<bool>((ref) => false);

/// Ayarlardan ve seçili arayüzden tarama yapılandırmasını üretir.
final scanConfigProvider = Provider<ScanConfig?>((ref) {
  final settings = ref.watch(settingsServiceProvider).valueOrNull;
  if (settings == null) return null;

  final scanType = ref.watch(scanTypeProvider);
  final iface = ref.watch(activeInterfaceProvider);

  final ranges = <CidrRange>[];
  final seen = <String>{};

  void addRange(String cidr) {
    final range = IpUtils.tryParseCidr(cidr);
    if (range == null) return;
    if (!seen.add(range.label)) return;
    ranges.add(range);
  }

  // 1. Kullanıcının elle tanımladığı aralıklar her zaman önceliklidir.
  final custom = settings.getCustomRanges();
  for (final cidr in custom) {
    addRange(cidr);
  }

  // 2. Özel aralık yoksa aktif arayüzün ağı taranır.
  if (custom.isEmpty && iface != null) {
    addRange(iface.cidr);
  }

  // 3. Gelişmiş/ekstrem modda yaygın subnet'ler de eklenir.
  //
  // Mobilde bu varsayılan olarak kapalıdır: 12 ek subnet 3000'den fazla
  // adres demektir ve telefonun pilini hızla tüketir. Kullanıcı isterse
  // Ayarlar'dan açabilir.
  if (scanType != ScanType.simple && settings.getScanCommonSubnets()) {
    for (final cidr in ScanConfig.commonSubnets) {
      addRange(cidr);
    }
  }

  if (ranges.isEmpty) return null;

  final customPorts = settings.getCustomPorts();

  return ScanConfig(
    scanType: scanType,
    ranges: ranges,
    ports: customPorts.isEmpty ? ScanConfig.defaultPorts : customPorts,
    probeTimeout: Duration(milliseconds: settings.getProbeTimeout()),
    portTimeout: Duration(milliseconds: settings.getPortTimeout()),
    concurrency: settings.getConcurrency(),
    resolveHostnames: settings.getResolveHostnames(),
    maxStoredScans: settings.getMaxScans(),
    identifyDevices: settings.getIdentifyDevices(),
    discoverOnvif: settings.getDiscoverOnvif(),
    discoverMdns: settings.getDiscoverMdns(),
    querySnmp: settings.getQuerySnmp(),
    snmpCommunity: settings.getSnmpCommunity(),
    gatewayIp: iface?.probableGateway,
  );
});

// --- Tarama denetleyicisi --------------------------------------------------

/// Taramayı başlatır, durdurur ve ilerlemeyi yayınlar.
///
/// Eski sürümde tarama bir `FutureProvider` idi: iptal edilemiyor ve
/// ilerleme gösterilemiyordu.
class ScanController extends StateNotifier<ScanProgress> {
  ScanController(this._ref, this._scanService)
    : super(const ScanProgress.idle());

  final Ref _ref;

  /// Tarama servisi kurulumda çözülüp saklanır.
  ///
  /// [dispose] içinde `ref.read` çağrılamaz: kapanış sırasında
  /// ProviderContainer çoktan yok edilmiş olur ve okuma hata fırlatır.
  final NetworkScanService _scanService;

  StreamSubscription<ScanProgress>? _subscription;

  bool get isScanning => state.phase.isRunning;

  Future<void> start() async {
    if (isScanning) return;

    final config = _ref.read(scanConfigProvider);
    if (config == null) {
      state = const ScanProgress(
        phase: ScanPhase.failed,
        error:
            'Taranacak ağ bulunamadı. Bir ağa bağlı olduğunuzdan emin olun '
            'veya Ayarlar\'dan özel bir IP aralığı tanımlayın.',
      );
      return;
    }

    await _subscription?.cancel();
    state = const ScanProgress(phase: ScanPhase.preparing);

    _subscription = _scanService
        .scan(config)
        .listen(
          (progress) {
            state = progress;
            if (progress.phase == ScanPhase.completed) {
              // Tarama bittiğinde geçmişe dayalı sağlayıcıları tazele.
              _ref.invalidate(scanHistoryProvider);
              _ref.invalidate(ipHistoryProvider);
            }
          },
          onError: (Object error) {
            state = state.copyWith(
              phase: ScanPhase.failed,
              error: error.toString(),
            );
          },
          onDone: () => _subscription = null,
        );
  }

  void cancel() => _scanService.cancel();

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    state = const ScanProgress.idle();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _scanService.cancel();
    super.dispose();
  }
}

final scanControllerProvider =
    StateNotifierProvider<ScanController, ScanProgress>(
      (ref) => ScanController(ref, ref.watch(networkScanServiceProvider)),
    );

/// O anki tarama sonucundaki cihazlar.
final scannedDevicesProvider = Provider<List<Device>>((ref) {
  return ref.watch(scanControllerProvider).devices;
});

// --- Filtreleme ve sıralama ------------------------------------------------

enum DeviceSortMode {
  ipAscending,
  vendorAscending,
  riskDescending,
  responseTime,
}

extension DeviceSortModeLabel on DeviceSortMode {
  String get label {
    switch (this) {
      case DeviceSortMode.ipAscending:
        return 'IP adresine göre';
      case DeviceSortMode.vendorAscending:
        return 'Üreticiye göre';
      case DeviceSortMode.riskDescending:
        return 'Risk seviyesine göre';
      case DeviceSortMode.responseTime:
        return 'Yanıt süresine göre';
    }
  }
}

final deviceSearchQueryProvider = StateProvider<String>((ref) => '');

final deviceSortModeProvider = StateProvider<DeviceSortMode>(
  (ref) => DeviceSortMode.ipAscending,
);

/// Yalnızca açık portu olan cihazları göster.
final showOnlyWithPortsProvider = StateProvider<bool>((ref) => false);

/// Yalnızca çevrimiçi cihazları göster.
final showOnlyOnlineProvider = StateProvider<bool>((ref) => false);

/// Yalnızca bu cihaz sınıfını göster. Null ise sınıf filtresi uygulanmaz.
final deviceClassFilterProvider = StateProvider<DeviceClass?>((ref) => null);

/// O anki tarama sonucunda bulunan cihaz sınıfları (adet sıralı).
///
/// Filtre çubuğu yalnızca gerçekten bulunmuş sınıfları göstermeli;
/// boş bir "Yazıcı" filtresi sunmak anlamsız.
final availableDeviceClassesProvider = Provider<List<DeviceClass>>((ref) {
  final counts = ref.watch(networkStatsProvider).classCounts;
  final classes =
      counts.keys.toList()..sort((a, b) {
        if (a.isSurveillanceRelated != b.isSurveillanceRelated) {
          return a.isSurveillanceRelated ? -1 : 1;
        }
        return (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      });
  return classes;
});

/// Arama, filtre ve sıralama uygulanmış cihaz listesi.
final filteredDevicesProvider = Provider<List<Device>>((ref) {
  final devices = ref.watch(scannedDevicesProvider);
  final query = ref.watch(deviceSearchQueryProvider).trim().toLowerCase();
  final sortMode = ref.watch(deviceSortModeProvider);
  final onlyWithPorts = ref.watch(showOnlyWithPortsProvider);
  final onlyOnline = ref.watch(showOnlyOnlineProvider);
  final classFilter = ref.watch(deviceClassFilterProvider);

  var result =
      devices.where((device) {
        if (onlyWithPorts && device.openPorts.isEmpty) return false;
        if (onlyOnline && !device.isOnline) return false;
        if (classFilter != null &&
            device.classification.deviceClass != classFilter) {
          return false;
        }
        if (query.isEmpty) return true;

        return device.ip.toLowerCase().contains(query) ||
            device.mac.toLowerCase().contains(query) ||
            device.vendor.toLowerCase().contains(query) ||
            (device.hostname?.toLowerCase().contains(query) ?? false) ||
            (device.label?.toLowerCase().contains(query) ?? false) ||
            device.openPorts.any((p) => p.toString().contains(query));
      }).toList();

  switch (sortMode) {
    case DeviceSortMode.ipAscending:
      result.sort((a, b) => IpUtils.compareIps(a.ip, b.ip));
    case DeviceSortMode.vendorAscending:
      result.sort((a, b) {
        final byVendor = a.vendor.compareTo(b.vendor);
        return byVendor != 0 ? byVendor : IpUtils.compareIps(a.ip, b.ip);
      });
    case DeviceSortMode.riskDescending:
      result.sort((a, b) {
        final riskA = PortServiceMapper.assessDevice(a.openPorts).index;
        final riskB = PortServiceMapper.assessDevice(b.openPorts).index;
        if (riskA != riskB) return riskB.compareTo(riskA);
        return IpUtils.compareIps(a.ip, b.ip);
      });
    case DeviceSortMode.responseTime:
      result.sort((a, b) {
        final timeA = a.responseTimeMs ?? 1 << 30;
        final timeB = b.responseTimeMs ?? 1 << 30;
        if (timeA != timeB) return timeA.compareTo(timeB);
        return IpUtils.compareIps(a.ip, b.ip);
      });
  }

  return result;
});

// --- Geçmiş ----------------------------------------------------------------

final scanHistoryProvider = FutureProvider<List<ScanHistoryEntry>>((ref) async {
  return ref.watch(historyServiceProvider).getScanHistory();
});

final ipHistoryProvider = FutureProvider<List<IpHistory>>((ref) async {
  final history = await ref.watch(historyServiceProvider).getIpHistory();
  history.sort((a, b) {
    final byVendor = a.vendor.compareTo(b.vendor);
    if (byVendor != 0) return byVendor;
    return a.macAddress.compareTo(b.macAddress);
  });
  return history;
});

final historyStatsProvider = FutureProvider<HistoryStats>((ref) async {
  // Tarama geçmişi değiştiğinde istatistikler de tazelensin.
  ref.watch(scanHistoryProvider);
  return ref.watch(historyServiceProvider).getStats();
});

/// Son iki tarama arasındaki değişiklikler.
final scanDiffProvider = FutureProvider<ScanDiff>((ref) async {
  final history = await ref.watch(scanHistoryProvider.future);
  return ref.watch(scanDiffServiceProvider).compareEntries(history);
});

// --- Özet istatistikler ----------------------------------------------------

/// Ağ istatistikleri kartının verisi.
///
/// Eski sürümde "Toplam" ve "Aktif" sayaçları aynı değeri gösteriyordu;
/// burada gerçek çevrimiçi sayısı, risk sayısı ve yeni cihaz sayısı hesaplanır.
@immutable
class NetworkStats {
  const NetworkStats({
    required this.totalDevices,
    required this.onlineDevices,
    required this.riskyDevices,
    required this.newDevices,
    this.lastScan,
    this.classCounts = const {},
  });

  final int totalDevices;
  final int onlineDevices;
  final int riskyDevices;
  final int newDevices;
  final DateTime? lastScan;

  /// Cihaz sınıfı başına adet. Yalnızca tanımlanabilmiş cihazlar sayılır.
  final Map<DeviceClass, int> classCounts;

  int countOf(DeviceClass deviceClass) => classCounts[deviceClass] ?? 0;

  /// Kamera montajcısının işiyle doğrudan ilgili cihaz sayısı.
  int get surveillanceDeviceCount => classCounts.entries
      .where((e) => e.key.isSurveillanceRelated)
      .fold<int>(0, (sum, e) => sum + e.value);
}

final networkStatsProvider = Provider<NetworkStats>((ref) {
  final devices = ref.watch(scannedDevicesProvider);
  final history = ref.watch(scanHistoryProvider).valueOrNull;
  final diff = ref.watch(scanDiffProvider).valueOrNull;

  final classCounts = <DeviceClass, int>{};
  for (final device in devices) {
    final deviceClass = device.classification.deviceClass;
    if (deviceClass == DeviceClass.unknown) continue;
    classCounts[deviceClass] = (classCounts[deviceClass] ?? 0) + 1;
  }

  return NetworkStats(
    classCounts: classCounts,
    totalDevices: devices.length,
    onlineDevices: devices.where((d) => d.isOnline).length,
    riskyDevices:
        devices
            .where(
              (d) =>
                  PortServiceMapper.assessDevice(d.openPorts).index >=
                  RiskLevel.medium.index,
            )
            .length,
    newDevices: diff?.appeared.length ?? 0,
    lastScan: history?.isNotEmpty == true ? history!.first.scanDate : null,
  );
});
