import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/address_plan.dart';
import '../models/camera_report.dart';
import '../models/device_model.dart';
import '../models/ip_history_model.dart';
import '../models/l2_neighbor.dart';
import '../models/scan_config.dart';
import '../models/scan_history_model.dart';
import '../models/scan_progress.dart';
import '../models/device_class.dart';
import '../models/guide.dart';
import '../services/camera/camera_address_service.dart';
import '../services/device_photo_service.dart';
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

/// Cihazlara iliştirilen montaj fotoğraflarını yerel dosyada saklar.
final devicePhotoServiceProvider = Provider<DevicePhotoService>(
  (ref) => DevicePhotoService(),
);

final networkInterfaceServiceProvider = Provider(
  (ref) => NetworkInterfaceService(),
);

final scanDiffServiceProvider = Provider((ref) => const ScanDiffService());

final guideServiceProvider = Provider<GuideService>((ref) => GuideService());

/// Verilen dildeki teknisyen kılavuzları.
final guidesProvider = FutureProvider.family<List<Guide>, String>(
  (ref, language) => ref.watch(guideServiceProvider).loadAll(language),
);

/// Kullanıcının tamamladığını işaretlediği kılavuz adımları.
///
/// Ayarlar servisi üzerinden kalıcı saklanır; bir kurulum birden çok
/// ziyarete yayılabilir.
class CompletedStepsController extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    // İlk durum: ayarlar hazırsa kalıcı adımları yükle, değilse boş küme.
    final settings = ref.read(settingsServiceProvider).value;
    return settings?.getCompletedSteps() ?? const {};
  }

  Future<void> toggle(String stepId) async {
    final settings = await ref.read(settingsServiceProvider.future);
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
    final settings = await ref.read(settingsServiceProvider.future);
    await settings.clearCompletedSteps(stepIds);
    state = state.where((id) => !stepIds.contains(id)).toSet();
  }
}

final completedStepsProvider =
    NotifierProvider<CompletedStepsController, Set<String>>(
      CompletedStepsController.new,
    );

final exportServiceProvider = Provider(
  (ref) => ExportService(capabilities: ref.watch(platformCapabilitiesProvider)),
);

final cameraAddressServiceProvider = Provider<CameraAddressService>(
  (ref) => const CameraAddressService(),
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

// --- Dil -------------------------------------------------------------------

/// Kullanıcının seçtiği dil. Null ise sistem dili kullanılır.
class LocaleController extends AsyncNotifier<Locale?> {
  @override
  Future<Locale?> build() async {
    final settings = await ref.watch(settingsServiceProvider.future);
    final code = settings.getLanguage();
    return code == null ? null : Locale(code);
  }

  Future<void> set(Locale? locale) async {
    final settings = await ref.read(settingsServiceProvider.future);
    await settings.setLanguage(locale?.languageCode);
    state = AsyncData(locale);
  }
}

final localeProvider = AsyncNotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);

// --- Ağ arayüzleri ---------------------------------------------------------

final networkInterfacesProvider = FutureProvider<List<LocalNetworkInterface>>((
  ref,
) async {
  return ref.watch(networkInterfaceServiceProvider).listInterfaces();
});

/// Basit değer tutan, UI'dan doğrudan set edilebilen denetleyici.
///
/// Riverpod 3.x'te `StateProvider` legacy'e taşındığı için, ona ihtiyaç
/// duyan basit sağlayıcılar bu generic [Notifier] ile `NotifierProvider`
/// olarak tanımlanır. UI, değeri `ref.read(provider)` ile okur ve
/// `ref.read(provider.notifier).set(...)` ile günceller.
class ValueController<T> extends Notifier<T> {
  ValueController(this._initial);

  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;
}

/// Kullanıcının bu oturumda elle seçtiği arayüz.
///
/// Null ise [activeInterfaceProvider] kayıtlı tercihe, o da yoksa
/// otomatik tespite düşer.
final selectedInterfaceProvider =
    NotifierProvider<
      ValueController<LocalNetworkInterface?>,
      LocalNetworkInterface?
    >(() => ValueController(null));

/// Taramada fiilen kullanılacak arayüz.
final activeInterfaceProvider = Provider<LocalNetworkInterface?>((ref) {
  final selected = ref.watch(selectedInterfaceProvider);
  if (selected != null) return selected;

  final interfaces = ref.watch(networkInterfacesProvider).value;
  if (interfaces == null || interfaces.isEmpty) return null;

  // Kullanıcı daha önce bir arayüz sabitlediyse onu geri yükle. Arayüz
  // artık mevcut değilse (kablo çıkarılmış, Wi-Fi kapatılmış) otomatik
  // seçime düşülür.
  final savedName = ref
      .watch(settingsServiceProvider)
      .value
      ?.getSelectedInterface();
  if (savedName != null) {
    for (final iface in interfaces) {
      if (iface.name == savedName) return iface;
    }
  }

  return interfaces.first;
});

// --- Tarama yapılandırması -------------------------------------------------

final scanTypeProvider = NotifierProvider<ValueController<ScanType>, ScanType>(
  () => ValueController(ScanType.simple),
);

/// Ayarlardan ve seçili arayüzden tarama yapılandırmasını üretir.
final scanConfigProvider = Provider<ScanConfig?>((ref) {
  final settings = ref.watch(settingsServiceProvider).value;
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
    discoverLldp: settings.getDiscoverLldp(),
    localIp: iface?.address,
  );
});

// --- Tarama denetleyicisi --------------------------------------------------

/// Taramayı başlatır, durdurur ve ilerlemeyi yayınlar.
///
/// Eski sürümde tarama bir `FutureProvider` idi: iptal edilemiyor ve
/// ilerleme gösterilemiyordu.
class ScanController extends Notifier<ScanProgress> {
  /// Tarama servisi build sırasında çözülüp saklanır.
  ///
  /// Kapanışta (`onDispose`) `ref.read` güvenli değildir: ProviderContainer
  /// çoktan yok edilmiş olabilir. Bu yüzden servis referansı build'de
  /// alanda tutulur. `final` değil: build birden çok kez çalışırsa (ör.
  /// ileride bir bağımlılık invalidate edilirse) yeniden atanabilsin,
  /// `late final`'ın ikinci atamada fırlatması yerine.
  late NetworkScanService _scanService;

  StreamSubscription<ScanProgress>? _subscription;

  @override
  ScanProgress build() {
    _scanService = ref.read(networkScanServiceProvider);
    ref.onDispose(() {
      _subscription?.cancel();
      _scanService.cancel();
    });
    return const ScanProgress.idle();
  }

  bool get isScanning => state.phase.isRunning;

  Future<void> start() async {
    if (isScanning) return;

    final config = ref.read(scanConfigProvider);
    if (config == null) {
      state = const ScanProgress(
        phase: ScanPhase.failed,
        error: ScanError.noNetwork(),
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
              ref.invalidate(scanHistoryProvider);
              ref.invalidate(ipHistoryProvider);
            }
          },
          onError: (Object error) {
            state = state.copyWith(
              phase: ScanPhase.failed,
              error: ScanError(ScanErrorKind.unexpected, error.toString()),
            );
          },
          onDone: () => _subscription = null,
        );
  }

  void cancel() => _scanService.cancel();

  /// Etiketi/notu kaydeder ve ekrandaki listeye hemen yansıtır.
  ///
  /// Önceden yalnızca veritabanına yazılıyordu; yeni ad bir sonraki
  /// taramaya kadar listede ve raporda görünmüyordu.
  Future<void> labelDevice(Device device, {String? label, String? note}) async {
    final history = ref.read(historyServiceProvider);
    await history.setDeviceLabel(device.mac, label: label, note: note);
    await history.labelInLatestScan(device, label: label, note: note);

    state = state.copyWith(
      devices: [
        for (final d in state.devices)
          if (d.ip == device.ip && d.mac == device.mac)
            d.withLabel(label: label, note: note)
          else
            d,
      ],
    );
    ref.invalidate(ipHistoryProvider);
    ref.invalidate(scanHistoryProvider);
  }

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    state = const ScanProgress.idle();
  }
}

final scanControllerProvider = NotifierProvider<ScanController, ScanProgress>(
  ScanController.new,
);

/// Son taramada LLDP/CDP ile bulunan L2 komşuları (switch/router/AP).
final l2NeighborsProvider = Provider<List<L2Neighbor>>((ref) {
  return ref.watch(scanControllerProvider).l2Neighbors;
});

/// Yönetim IP'sine göre L2 komşusu — detay panelinin hızlı araması için.
/// Aynı IP'ye birden çok komşu düşerse ilki tutulur.
final l2NeighborsByIpProvider = Provider<Map<String, L2Neighbor>>((ref) {
  final map = <String, L2Neighbor>{};
  for (final neighbor in ref.watch(l2NeighborsProvider)) {
    for (final ip in neighbor.managementIps) {
      map.putIfAbsent(ip, () => neighbor);
    }
  }
  return map;
});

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

final deviceSearchQueryProvider =
    NotifierProvider<ValueController<String>, String>(
      () => ValueController(''),
    );

final deviceSortModeProvider =
    NotifierProvider<ValueController<DeviceSortMode>, DeviceSortMode>(
      () => ValueController(DeviceSortMode.ipAscending),
    );

/// Yalnızca açık portu olan cihazları göster.
final showOnlyWithPortsProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);

/// Yalnızca orta ve yüksek riskli cihazları göster.
final showOnlyRiskyProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);

/// Yalnızca çevrimiçi cihazları göster.
final showOnlyOnlineProvider = NotifierProvider<ValueController<bool>, bool>(
  () => ValueController(false),
);

/// Yalnızca bu cihaz sınıfını göster. Null ise sınıf filtresi uygulanmaz.
final deviceClassFilterProvider =
    NotifierProvider<ValueController<DeviceClass?>, DeviceClass?>(
      () => ValueController(null),
    );

/// Platform kısıtı bildirimi görünsün mü; kapatılınca oturum boyunca gizlenir.
final showPlatformNoticeProvider =
    NotifierProvider<ValueController<bool>, bool>(() => ValueController(true));

/// Alt/yan menüde açık olan bölüm.
final navIndexProvider = NotifierProvider<ValueController<int>, int>(
  () => ValueController(0),
);

/// Masaüstü master-detail düzeninde seçili cihazın kimliği: "MAC|IP".
/// Yalnızca IP tutmak, DHCP aynı IP'yi başka bir MAC'e taşırsa sağ panelde
/// sessizce yanlış cihazı açardı; bu yüzden MAC de kimliğe dahildir. Null ise
/// sağ panel boş durum gösterir. (Telefonda kullanılmaz; orada detay alttan
/// açılır.)
final selectedDeviceKeyProvider =
    NotifierProvider<ValueController<String?>, String?>(
      () => ValueController(null),
    );

/// Bir cihazın master-detail seçim kimliği: "MAC|IP". MAC okunamayan
/// platformlarda MAC boş kalır, kimlik IP'ye indirgenir.
String deviceSelectionKey(Device device) => '${device.mac}|${device.ip}';

/// Seçili cihaz — güncel filtrelenmiş listeden MAC+IP ile çözülür. Liste
/// yenilendiğinde (yeni tarama, filtre) otomatik tazelenir; seçili cihaz artık
/// listede yoksa (kaldırıldı ya da DHCP IP'yi başka bir MAC'e taşıdı) null
/// döner ve panel boş duruma iner.
final selectedDeviceProvider = Provider<Device?>((ref) {
  final key = ref.watch(selectedDeviceKeyProvider);
  if (key == null) return null;
  for (final device in ref.watch(filteredDevicesProvider)) {
    if (deviceSelectionKey(device) == key) return device;
  }
  return null;
});

/// O anki tarama sonucunda bulunan cihaz sınıfları (adet sıralı).
///
/// Filtre çubuğu yalnızca gerçekten bulunmuş sınıfları göstermeli;
/// boş bir "Yazıcı" filtresi sunmak anlamsız.
final availableDeviceClassesProvider = Provider<List<DeviceClass>>((ref) {
  final counts = ref.watch(networkStatsProvider).classCounts;
  final classes = counts.keys.toList()
    ..sort((a, b) {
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
  final onlyRisky = ref.watch(showOnlyRiskyProvider);
  final classFilter = ref.watch(deviceClassFilterProvider);

  var result = devices.where((device) {
    if (onlyWithPorts && device.openPorts.isEmpty) return false;
    if (onlyOnline && !device.isOnline) return false;
    if (onlyRisky &&
        PortServiceMapper.assessDevice(device.openPorts).index <
            RiskLevel.medium.index) {
      return false;
    }
    if (classFilter != null &&
        device.classification.shownClass != classFilter) {
      return false;
    }
    if (query.isEmpty) return true;

    return device.ip.toLowerCase().contains(query) ||
        device.mac.toLowerCase().contains(query) ||
        device.vendor.toLowerCase().contains(query) ||
        (device.hostname?.toLowerCase().contains(query) ?? false) ||
        (device.label?.toLowerCase().contains(query) ?? false) ||
        (device.classification.model?.toLowerCase().contains(query) ?? false) ||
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

// --- Adres paneli -----------------------------------------------------------

/// Taranan aralıkların doluluk durumu; tarama sürerken dolar.
final addressPlanProvider = Provider<AddressPlan>((ref) {
  final config = ref.watch(scanConfigProvider);
  final progress = ref.watch(scanControllerProvider);
  final devices = ref.watch(scannedDevicesProvider);

  final int? tried = switch (progress.phase) {
    ScanPhase.idle || ScanPhase.preparing || ScanPhase.failed => 0,
    ScanPhase.discovering || ScanPhase.cancelled => progress.scannedHosts,
    _ => null,
  };
  return AddressPlan.build(
    ranges: config?.ranges ?? const [],
    devices: devices,
    scannedHosts: tried,
  );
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

/// Son taramada ilk kez görülen cihazların seçim kimlikleri.
///
/// İlk taramada karşılaştıracak kayıt olmadığı için boştur; her cihazı
/// "yeni" diye işaretlemek işareti anlamsızlaştırırdı.
final newDeviceKeysProvider = Provider<Set<String>>((ref) {
  final diff = ref.watch(scanDiffProvider).value;
  if (diff == null) return const {};
  return {
    for (final change in diff.appeared) deviceSelectionKey(change.device),
  };
});

// --- Kameralar --------------------------------------------------------------

/// "Artık yok" denen kameralar.
class RemovedCamerasController extends Notifier<Map<String, DateTime>> {
  @override
  Map<String, DateTime> build() =>
      ref.watch(settingsServiceProvider).value?.getRemovedCameras() ?? const {};

  Future<void> set(String key, DateTime? lastSeen) async {
    final settings = await ref.read(settingsServiceProvider.future);
    await settings.setCameraRemoved(key, lastSeen);
    state = settings.getRemovedCameras();
  }
}

final removedCamerasProvider =
    NotifierProvider<RemovedCamerasController, Map<String, DateTime>>(
      RemovedCamerasController.new,
    );

/// Son kaydedilen taramadaki kameralar ve kayıp olanlar.
final cameraReportProvider = Provider<CameraReport?>((ref) {
  final scans = ref.watch(scanHistoryProvider).value;
  if (scans == null) return null;
  return CameraReport.build(
    scans,
    dismissed: ref.watch(removedCamerasProvider),
  );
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
  final history = ref.watch(scanHistoryProvider).value;
  final diff = ref.watch(scanDiffProvider).value;

  final classCounts = <DeviceClass, int>{};
  for (final device in devices) {
    final deviceClass = device.classification.shownClass;
    if (deviceClass == DeviceClass.unknown) continue;
    classCounts[deviceClass] = (classCounts[deviceClass] ?? 0) + 1;
  }

  return NetworkStats(
    classCounts: classCounts,
    totalDevices: devices.length,
    onlineDevices: devices.where((d) => d.isOnline).length,
    riskyDevices: devices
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
