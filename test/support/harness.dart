import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nettara/l10n/app_localizations.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/ip_history_model.dart';
import 'package:nettara/models/scan_history_model.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/camera/camera_address_service.dart';
import 'package:nettara/services/camera/camera_http.dart';
import 'package:nettara/services/history_service.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/services/settings_service.dart';
import 'package:nettara/theme/app_theme.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo.dart';

/// Tarama yapmayan denetleyici: verilen durumu gösterir.
class FakeScanController extends ScanController {
  FakeScanController(this._initial);

  final ScanProgress _initial;
  var startCount = 0;

  @override
  ScanProgress build() => _initial;

  @override
  Future<void> start() async => startCount++;

  void emit(ScanProgress progress) => state = progress;
}

/// Gerçek veritabanı davranışını sınayan testler için bellekteki geçmiş.
HistoryService memoryHistory() => HistoryService(
  databaseFactory: newDatabaseFactoryMemory(),
  databasePath: 'test.db',
);

/// Ekran testleri için hazır listeler döndüren geçmiş. Widget testlerinin
/// sahte saatinde veritabanının beklemeleri hiç bitmez, bu yüzden DB yoktur.
class FakeHistory extends HistoryService {
  FakeHistory({this.scans = const [], this.ips = const []});

  List<ScanHistoryEntry> scans;
  List<IpHistory> ips;
  final deleted = <int>[];
  final labels = <String, (String?, String?)>{};

  @override
  Future<List<ScanHistoryEntry>> getScanHistory({int? limit}) async => scans;

  @override
  Future<List<IpHistory>> getIpHistory() async => [...ips];

  @override
  Future<HistoryStats> getStats() async => HistoryStats(
    scanCount: scans.length,
    trackedDeviceCount: ips.length,
    oldestScan: scans.isEmpty ? null : scans.last.scanDate,
  );

  @override
  Future<void> setDeviceLabel(
    String mac, {
    String? label,
    String? note,
  }) async => labels[mac] = (label, note);

  @override
  Future<void> labelInLatestScan(
    Device device, {
    String? label,
    String? note,
  }) async {}

  @override
  Future<void> deleteScan(int id) async {
    deleted.add(id);
    scans = scans.where((s) => s.id != id).toList();
  }

  @override
  Future<int> deleteScansBefore(DateTime cutoff) async {
    final before = scans.length;
    scans = scans.where((s) => !s.scanDate.isBefore(cutoff)).toList();
    return before - scans.length;
  }

  @override
  Future<void> pruneIpHistory({
    Duration retention = HistoryService.defaultIpRetention,
  }) async {}

  @override
  Future<void> clearAllHistory() async {
    scans = const [];
    ips = const [];
  }
}

/// Gerçek yazı tiplerini yükler. Yüklenmezse testler her harfi kare çizer ve
/// taşma denetimi gerçek genişliği ölçmez.
Future<void> loadAppFonts() async {
  const fonts = {
    'Sora': ['Sora-Regular', 'Sora-SemiBold', 'Sora-Bold'],
    'NetTaraIcons': ['NetTaraIcons'],
  };
  for (final MapEntry(key: family, value: files) in fonts.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Kameraya bağlanmaz; isteği saklar, verilen sonucu döner.
class FakeCameraAddress extends CameraAddressService {
  FakeCameraAddress({
    this.route = CameraRouteKind.direct,
    this.error,
    this.found = true,
  });

  CameraRouteKind route;
  CameraException? error;
  bool found;
  AddressChangeRequest? request;

  /// Verilirse iş bu adımda bekler.
  AddressChangeStep? stopAt;

  @override
  Future<CameraRoute> routeTo(Device device) async => switch (route) {
    CameraRouteKind.direct => const CameraRoute.direct(null),
    CameraRouteKind.borrow => CameraRoute.borrow(demoInterface.address),
    CameraRouteKind.none => const CameraRoute.none(),
  };

  @override
  Future<bool> change(
    AddressChangeRequest request, {
    String? helperAddress,
    void Function(AddressChangeStep step)? onStep,
  }) async {
    this.request = request;
    if (stopAt case final step?) {
      onStep?.call(step);
      return Completer<bool>().future;
    }
    if (error case final error?) throw error;
    return found;
  }
}

/// Ekran testleri için bütün sağlayıcıları uydurma veriyle kurar.
class TestApp {
  TestApp._(this.container, this.controller, this.history, this.cameraAddress);

  final ProviderContainer container;
  final FakeScanController controller;
  final HistoryService history;
  final FakeCameraAddress cameraAddress;

  static Future<TestApp> create({
    ScanProgress progress = const ScanProgress.idle(),
    PlatformCapabilities? capabilities,
    ScanType scanType = ScanType.simple,
    Map<String, Object> settings = const {},
    HistoryService? history,
    bool withNetwork = true,
  }) async {
    SharedPreferences.setMockInitialValues(settings);
    final caps = capabilities ?? PlatformCapabilities.desktop;
    final service = SettingsService(
      preferences: await SharedPreferences.getInstance(),
      capabilities: caps,
    );
    await service.init();
    final controller = FakeScanController(progress);
    final db = history ?? FakeHistory();
    final cameraAddress = FakeCameraAddress();

    final container = ProviderContainer(
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(caps),
        settingsServiceProvider.overrideWith((ref) => service),
        historyServiceProvider.overrideWithValue(db),
        networkInterfacesProvider.overrideWith(
          (ref) => withNetwork ? const [demoInterface] : const [],
        ),
        scanControllerProvider.overrideWith(() => controller),
        cameraAddressServiceProvider.overrideWithValue(cameraAddress),
        scanTypeProvider.overrideWith(() => ValueController(scanType)),
      ],
    );
    addTearDown(container.dispose);
    // İlk karede ayarlar ve ağ hazır olsun; bekleme ekranı ayrıca sınanır.
    await container.read(settingsServiceProvider.future);
    await container.read(networkInterfacesProvider.future);
    container.read(scanControllerProvider);
    return TestApp._(container, controller, db, cameraAddress);
  }

  Widget wrap(
    Widget home, {
    String language = 'tr',
    ThemeMode theme = ThemeMode.light,
  }) => UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

extension TestScreen on WidgetTester {
  /// Ekran boyutunu ayarlar; test bitince geri alınır.
  void setScreen(Size size, {double textScale = 1, double pixelRatio = 1}) {
    view
      ..physicalSize = size * pixelRatio
      ..devicePixelRatio = pixelRatio;
    platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      view.reset();
      platformDispatcher.clearTextScaleFactorTestValue();
    });
  }
}
