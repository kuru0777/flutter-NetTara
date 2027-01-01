import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nettara/main.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/ip_history_model.dart';
import 'package:nettara/models/scan_history_model.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/models/topology_graph.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/camera/camera_address_service.dart';
import 'package:nettara/services/camera/camera_http.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/ui/design/device_visuals.dart';
import 'package:nettara/ui/design/nt_icons.dart';
import 'package:nettara/ui/design/nt_widgets.dart';
import 'package:nettara/ui/home_screen.dart';
import 'package:nettara/ui/screens/camera_address_screen.dart';
import 'package:nettara/ui/screens/cameras_screen.dart';
import 'package:nettara/ui/screens/comparison_screen.dart';
import 'package:nettara/ui/screens/history_detail_screen.dart';
import 'package:nettara/ui/screens/poe_calculator_screen.dart';
import 'package:nettara/ui/screens/topology_screen.dart';
import 'package:nettara/ui/widgets/address_panel.dart';
import 'package:nettara/ui/widgets/change_list.dart';
import 'package:nettara/ui/widgets/device_detail.dart';
import 'package:nettara/ui/widgets/device_list.dart';
import 'package:nettara/ui/widgets/link_tree.dart';
import 'package:nettara/ui/widgets/network_map.dart';

import '../support/demo.dart';
import '../support/harness.dart';

void main() {
  setUpAll(loadAppFonts);

  const phone = Size(400, 860);
  const tall = Size(420, 3200);
  const desktop = Size(1400, 900);

  Future<TestApp> pump(
    WidgetTester tester,
    Widget screen, {
    ScanProgress progress = const ScanProgress.idle(),
    Size size = phone,
    PlatformCapabilities? capabilities,
    FakeHistory? history,
    Map<String, Object> settings = const {},
    bool withNetwork = true,
    String language = 'tr',
  }) async {
    tester.setScreen(size);
    final app = await TestApp.create(
      progress: progress,
      capabilities: capabilities,
      history: history,
      settings: settings,
      withNetwork: withNetwork,
    );
    await tester.pumpWidget(app.wrap(screen, language: language));
    await tester.pumpAndSettle();
    return app;
  }

  /// Harita bölümünün "Bağlantılar" görünümüne geçer.
  Future<void> showLinks(WidgetTester tester) async {
    await tester.tap(find.text('Bağlantılar'));
    await tester.pumpAndSettle();
  }

  Widget detail(Device device, {bool readOnly = false}) => Scaffold(
    body: DeviceDetailView(device: device, readOnly: readOnly),
  );

  /// Pano kanalını dinler; son kopyalanan metni döndürür.
  String? Function() watchClipboard(WidgetTester tester) {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return () => copied;
  }

  void mockLauncher(WidgetTester tester, bool Function(String url) onLaunch) {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'launch'
          ? onLaunch((call.arguments as Map)['url'] as String)
          : true,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  group('Açılış', () {
    testWidgets('uygulama iki dilde açılır, bilinmeyen dilde İngilizce', (
      tester,
    ) async {
      tester.setScreen(phone);
      for (final (locale, text) in [
        (const Locale('tr', 'TR'), 'Ağı tara'),
        (const Locale('en', 'GB'), 'Scan network'),
        (const Locale('de'), 'Scan network'),
      ]) {
        tester.platformDispatcher.localesTestValue = [locale];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        final app = await TestApp.create();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            key: ValueKey(locale),
            container: app.container,
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget, reason: '$locale');
      }
    });

    testWidgets('Ayarlardan seçilen dil sistem dilini ezer', (tester) async {
      tester.setScreen(phone);
      tester.platformDispatcher.localesTestValue = [const Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      final app = await TestApp.create(settings: {'language': 'tr'});
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: app.container,
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ağı tara'), findsOneWidget);
    });
  });

  group('Tarama ekranı', () {
    testWidgets('başlamadan kaç adresin taranacağını söyler', (tester) async {
      final app = await pump(tester, const HomeScreen());
      expect(find.text('254 adres taranacak'), findsOneWidget);

      await tester.tap(find.text('Ağı tara'));
      await tester.pump();
      expect(app.controller.startCount, 1);
    });

    testWidgets('ağ yoksa ne yapılacağını söyler', (tester) async {
      await pump(tester, const HomeScreen(), withNetwork: false);
      expect(find.text('Ağ bulunamadı'), findsOneWidget);
      expect(find.textContaining('Bir ağa bağlan'), findsOneWidget);
    });

    testWidgets('sürerken yüzde ve bulunanlar görünür, durdurulabilir', (
      tester,
    ) async {
      await pump(tester, const HomeScreen(), progress: demoRunning);
      expect(find.text('%52'), findsOneWidget);
      expect(find.text('Durdur'), findsOneWidget);
      expect(find.byType(DeviceRow), findsWidgets);
    });

    testWidgets('hata kodu değil açıklama gösterir', (tester) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: const ScanProgress(
          phase: ScanPhase.failed,
          error: ScanError.noNetwork(),
        ),
      );
      expect(find.text('Tarama yapılamadı'), findsOneWidget);
      expect(find.textContaining('Taranacak ağ bulunamadı'), findsOneWidget);
    });

    testWidgets('Npcap eksikse sessiz kalmaz', (tester) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: ScanProgress(
          phase: ScanPhase.completed,
          devices: demoDevices,
          notices: const [ScanNotice(ScanNoticeKind.captureDriverMissing)],
        ),
      );
      expect(find.textContaining('Npcap'), findsOneWidget);
    });

    testWidgets('boş adrese dokununca boş, dolu adreste cihazı söyler', (
      tester,
    ) async {
      await pump(tester, const HomeScreen(), progress: demoResult);
      await tester.ensureVisible(find.text('Boş adresler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Boş adresler'));
      await tester.pumpAndSettle();
      expect(find.textContaining('En uzun boş aralık .138'), findsOneWidget);

      final grid = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.size.height > 200,
      );
      final box = tester.getRect(grid);
      Offset cell(int octet) => Offset(
        box.left + box.width * ((octet % 16) + 0.5) / 16,
        box.top + box.height * ((octet ~/ 16) + 0.5) / 16,
      );

      await tester.tapAt(cell(40));
      await tester.pump();
      expect(
        find.text('192.168.50.40 yanıt vermedi, boş olabilir'),
        findsOneWidget,
      );

      await tester.tapAt(cell(13));
      await tester.pump();
      expect(
        find.textContaining('Kamera 3, otopark girişi', findRichText: true),
        findsOneWidget,
      );

      await tester.tapAt(cell(255));
      await tester.pump();
      expect(find.textContaining('yayın adresi'), findsOneWidget);
    });

    testWidgets('arama ve tür filtresi listeyi süzer, temizlenir', (
      tester,
    ) async {
      await pump(tester, const HomeScreen(), progress: demoResult, size: tall);
      expect(find.byType(DeviceRow), findsNWidgets(demoDevices.length));

      await tester.enterText(find.byType(TextField), 'otopark');
      await tester.pumpAndSettle();
      expect(find.byType(DeviceRow), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'yok böyle bir şey');
      await tester.pumpAndSettle();
      expect(find.text('Eşleşen cihaz yok'), findsOneWidget);
      await tester.tap(find.text('Filtreleri temizle'));
      await tester.pumpAndSettle();
      expect(find.byType(DeviceRow), findsNWidgets(demoDevices.length));

      await tester.tap(find.text('IP kamera'));
      await tester.pumpAndSettle();
      expect(find.byType(DeviceRow), findsNWidgets(7));
    });

    testWidgets('önceki taramada olmayan cihaz "Yeni" işareti alır', (
      tester,
    ) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: demoResult,
        size: tall,
        history: FakeHistory(scans: demoScans),
      );
      expect(find.text('Yeni'), findsOneWidget);
      expect(find.text('1 yeni cihaz'), findsOneWidget);
      await tester.tap(find.text('1 yeni cihaz'));
      await tester.pumpAndSettle();
      expect(find.byType(ChangeRow), findsOneWidget);
    });

    testWidgets('telefonda MAC kısıtı açıklanır ve kapatılabilir', (
      tester,
    ) async {
      await pump(
        tester,
        const HomeScreen(),
        capabilities: PlatformCapabilities.mobile,
      );
      expect(find.text('Telefonda çoğu MAC adresi görünmez'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Kapat'));
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Telefonda çoğu MAC adresi görünmez'), findsNothing);
    });

    testWidgets('bilgisayarda satıra tıklayınca ayrıntı yanda açılır', (
      tester,
    ) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: demoResult,
        size: desktop,
      );
      expect(find.byType(DeviceDetailView), findsNothing);
      await tester.tap(find.byType(DeviceRow).first);
      await tester.pumpAndSettle();
      expect(find.byType(DeviceDetailView), findsOneWidget);
      expect(find.byType(DeviceRow), findsWidgets);
    });

    testWidgets('birden çok blokta satırlar bloğa göre ayrılır', (
      tester,
    ) async {
      await pump(
        tester,
        const HomeScreen(),
        size: tall,
        progress: ScanProgress(
          phase: ScanPhase.completed,
          devices: [
            demoDevice(5),
            demoDevice(5, prefix: '192.168.1.', withMac: false),
          ],
        ),
      );
      expect(find.text('192.168.50.x'), findsWidgets);
      expect(find.text('192.168.1.x'), findsWidgets);
    });

    testWidgets('geri tuşu önce Ağ bölümüne döner', (tester) async {
      final app = await pump(tester, const HomeScreen());
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      expect(app.container.read(navIndexProvider), NavTab.settings);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(app.container.read(navIndexProvider), NavTab.scan);
    });
  });

  group('Cihaz ayrıntısı', () {
    testWidgets('etiket kaydedilince listede ve veritabanında görünür', (
      tester,
    ) async {
      final history = FakeHistory();
      final app = await pump(
        tester,
        detail(demoDevices[8]),
        progress: demoResult,
        size: tall,
        history: history,
      );
      await tester.enterText(find.byType(TextField).first, 'Kamera 5, arka');
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(find.text('Kaydedildi'), findsOneWidget);
      expect(history.labels[demoDevices[8].mac]?.$1, 'Kamera 5, arka');
      expect(
        app.container.read(scannedDevicesProvider)[8].label,
        'Kamera 5, arka',
      );
    });

    testWidgets('RTSP adresi kopyalanır', (tester) async {
      final copied = watchClipboard(tester);
      await pump(tester, detail(demoDevices[5]), size: tall);
      await tester.tap(find.text('RTSP adresini kopyala'));
      await tester.pumpAndSettle();
      expect(copied(), 'rtsp://192.168.50.13:554/');
    });

    testWidgets('web arayüzü bilinen en güvenli porttan açılır', (
      tester,
    ) async {
      final opened = <String>[];
      mockLauncher(tester, (url) {
        opened.add(url);
        return true;
      });
      await pump(tester, detail(demoDevices[3]), size: tall);
      await tester.tap(find.text('Web arayüzünü aç'));
      await tester.pumpAndSettle();
      expect(opened.single, startsWith('https://192.168.50.11'));
    });

    testWidgets('web portu görülmeyen cihazda düğme çıkmaz', (tester) async {
      await pump(tester, detail(demoDevice(9, ports: [22])), size: tall);
      expect(find.text('Web arayüzünü aç'), findsNothing);
      expect(find.text('RTSP adresini kopyala'), findsNothing);
    });

    testWidgets('LLDP komşusuysa port ve ad görünür, değilse bölüm yok', (
      tester,
    ) async {
      await pump(
        tester,
        detail(demoDevices[1]),
        progress: demoResult,
        size: tall,
      );
      expect(find.text('Gi1/0/7'), findsOneWidget);
      expect(find.text('kat1-poe'), findsOneWidget);

      await pump(
        tester,
        detail(demoDevices[0]),
        progress: demoResult,
        size: tall,
      );
      expect(find.text('Gi1/0/7'), findsNothing);
    });

    testWidgets('geçmiş kaydı değiştirilemez', (tester) async {
      await pump(tester, detail(demoDevices[3], readOnly: true), size: tall);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Fotoğraf ekle'), findsNothing);
    });

    testWidgets('gerekçe seçilen dilde yazılır', (tester) async {
      await pump(tester, detail(demoDevices[3]), size: tall, language: 'en');
      expect(find.text('RTSP video port (554) is open'), findsOneWidget);
    });
  });

  group('Karşılaştırma', () {
    ScanHistoryEntry entry(int id, int day, List<Device> devices) =>
        ScanHistoryEntry(
          id: id,
          scanDate: DateTime(2026, 8, day, 10),
          devices: devices,
        );

    testWidgets('iki kayıttan az varsa bunu söyler', (tester) async {
      await pump(
        tester,
        const ComparisonScreen(),
        history: FakeHistory(scans: [entry(1, 1, const [])]),
      );
      expect(find.textContaining('iki tarama gerekir'), findsOneWidget);
    });

    testWidgets('değişiklik yoksa bunu söyler', (tester) async {
      await pump(
        tester,
        const ComparisonScreen(),
        history: FakeHistory(
          scans: [
            entry(2, 8, [demoDevice(10)]),
            entry(1, 1, [demoDevice(10)]),
          ],
        ),
      );
      expect(find.textContaining('değişiklik yok'), findsOneWidget);
    });

    testWidgets('seçim sırası ne olursa olsun fark eskiden yeniye okunur', (
      tester,
    ) async {
      await pump(
        tester,
        const ComparisonScreen(),
        size: const Size(700, 1200),
        history: FakeHistory(
          scans: [
            entry(2, 8, [
              demoDevice(10, ports: [80, 554]),
              demoDevice(20),
            ]),
            entry(1, 1, [
              demoDevice(10, ports: [80]),
              demoDevice(30),
            ]),
          ],
        ),
      );

      void expectForward() {
        expect(find.text('Yeni (1)'), findsOneWidget);
        expect(find.text('Ayrılan (1)'), findsOneWidget);
        expect(find.text('Port açılan (1)'), findsOneWidget);
        expect(
          find.textContaining('192.168.50.20) ağa katıldı'),
          findsOneWidget,
        );
      }

      expectForward();

      Future<void> choose(String picker, String scan) async {
        await tester.tap(find.byTooltip(picker));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('$scan, ').last);
        await tester.pumpAndSettle();
      }

      await choose('Tarama A', '08.08.2026 10:00');
      expect(find.textContaining('Aynı tarama'), findsOneWidget);
      await choose('Tarama B', '01.08.2026 10:00');
      expectForward();
    });
  });

  group('Geçmiş', () {
    testWidgets('kayıt haritasıyla açılır, dört görünümü de gösterir', (
      tester,
    ) async {
      await pump(
        tester,
        HistoryDetailScreen(scan: demoScans.first),
        size: tall,
      );
      expect(find.byType(NetworkMap), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NetworkMap),
          matching: find.byIcon(DeviceClass.printer.icon),
        ),
        findsOneWidget,
      );

      Future<void> show(String view) async {
        final chip = find.byWidgetPredicate(
          (w) => w is NtChip && w.label == view,
        );
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }

      await show('Cihazlar');
      expect(find.byType(DeviceRow), findsWidgets);
      await show('Bağlantılar');
      expect(find.byType(LinkTree), findsOneWidget);
      // Switch'in o gün bildirdiği port kayıttan okunur.
      expect(find.textContaining(demoNeighbor.portId!), findsWidgets);
      await show('Adresler');
      expect(find.byType(AddressPanel), findsOneWidget);
      expect(find.textContaining('.138'), findsWidgets);
    });

    testWidgets('eski kayıt (ağ geçidi yazılmamış) da haritayla açılır', (
      tester,
    ) async {
      await pump(tester, HistoryDetailScreen(scan: demoScans.last), size: tall);
      expect(find.byType(NetworkMap), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kayıt silmeden önce sorar', (tester) async {
      final history = FakeHistory(scans: demoScans);
      await pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HistoryDetailScreen(scan: demoScans[1]),
              ),
            ),
            child: const Text('aç'),
          ),
        ),
        history: history,
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bu taramayı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(history.deleted, isEmpty);

      await tester.tap(find.byTooltip('Bu taramayı sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(history.deleted, [2]);
      expect(find.byType(HistoryDetailScreen), findsNothing);
    });

    testWidgets('cihazın kullandığı IP\'ler açılır', (tester) async {
      final app = await pump(
        tester,
        const HomeScreen(),
        history: FakeHistory(ips: List<IpHistory>.of(demoIpHistory)),
      );
      app.container.read(navIndexProvider.notifier).set(NavTab.history);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cihazlar'));
      await tester.pumpAndSettle();
      expect(find.text('2 farklı IP'), findsOneWidget);
      await tester.tap(find.text('2 farklı IP'));
      await tester.pumpAndSettle();
      expect(find.text('192.168.50.126'), findsOneWidget);
    });
  });

  group('Türler tarama biterken gelince', () {
    // Gerçek telefonda görüldü: başlık "1 switch, 1 yazıcı" derken harita
    // bütün cihazları soru işaretiyle çizmeye devam ediyordu.
    ScanProgress at(ScanPhase phase, List<Device> devices) =>
        ScanProgress(phase: phase, devices: devices);
    final bare = [
      for (final d in demoDevices)
        d.copyWith(classification: DeviceClassification.unknown),
    ];

    testWidgets('harita simgeleri yenilenir', (tester) async {
      final app = await pump(
        tester,
        const HomeScreen(),
        progress: at(ScanPhase.discovering, bare),
      );
      Finder onMap(IconData icon) => find.descendant(
        of: find.byType(NetworkMap),
        matching: find.byIcon(icon),
      );
      expect(onMap(DeviceClass.printer.icon), findsNothing);
      app.controller.emit(at(ScanPhase.completed, demoDevices));
      await tester.pumpAndSettle();
      expect(onMap(DeviceClass.printer.icon), findsOneWidget);
      expect(onMap(DeviceClass.managedSwitch.icon), findsOneWidget);
    });

    testWidgets('bilgisayarda açık duran ayrıntı yenilenir', (tester) async {
      final app = await pump(
        tester,
        const HomeScreen(),
        size: const Size(1366, 768),
        progress: at(ScanPhase.discovering, bare),
      );
      app.container
          .read(selectedDeviceKeyProvider.notifier)
          .set(deviceSelectionKey(bare[5]));
      await tester.pumpAndSettle();
      Finder inDetail(String text) => find.descendant(
        of: find.byType(DeviceDetailView),
        matching: find.textContaining(text),
      );
      expect(inDetail('IP kamera'), findsNothing);
      app.controller.emit(at(ScanPhase.completed, demoDevices));
      await tester.pumpAndSettle();
      expect(inDetail('IP kamera'), findsWidgets);
    });
  });

  testWidgets('tanınmayan cihaz nedenini söyler, bildiği adı gösterir', (
    tester,
  ) async {
    final device = demoDevice(77, withMac: false).copyWith(
      classification: DeviceClassification.unknown.copyWith(model: 'DVR-04'),
    );
    await pump(
      tester,
      detail(device),
      capabilities: PlatformCapabilities.mobile,
      size: tall,
    );
    expect(find.text('DVR-04'), findsWidgets);
    expect(find.textContaining('kendini tanıtmadı'), findsOneWidget);
    expect(find.textContaining('bilgisayardan tararsan'), findsOneWidget);
  });

  testWidgets('başka ağın adresindeki cihaz bunu söyler', (tester) async {
    final far = demoDevice(111, prefix: '10.9.9.', type: DeviceClass.ipCamera);
    await pump(tester, detail(far), size: tall);
    expect(find.textContaining('taranan ağa ait değil'), findsOneWidget);
    await pump(tester, detail(demoDevices[3]), size: tall);
    expect(find.textContaining('taranan ağa ait değil'), findsNothing);
  });

  group('Kameranın adresini değiştirme', () {
    final camera = demoFreshCamera(201);
    Finder field(String label) => find.widgetWithText(TextField, label);
    FilledButton button(WidgetTester tester) =>
        tester.widget(find.widgetWithText(FilledButton, 'Adresini değiştir'));

    Future<TestApp> open(
      WidgetTester tester, {
      CameraRouteKind route = CameraRouteKind.direct,
      List<Device>? devices,
    }) async {
      tester.setScreen(const Size(420, 1400));
      final app = await TestApp.create(
        history: FakeHistory(
          scans: [
            ScanHistoryEntry(
              id: 1,
              scanDate: demoDate,
              devices: devices ?? [...demoDevices, camera],
              ranges: const ['192.168.50.0/24'],
            ),
          ],
        ),
      );
      app.cameraAddress.route = route;
      await app.container.read(scanHistoryProvider.future);
      await tester.pumpWidget(app.wrap(CameraAddressScreen(device: camera)));
      await tester.pumpAndSettle();
      return app;
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.enterText(field('Şifre'), 'x');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Adresini değiştir'));
      await tester.pumpAndSettle();
    }

    testWidgets('boş adres önerir, onay alır, yazar', (tester) async {
      final app = await open(tester);
      final suggested = tester
          .widget<TextField>(field('Yeni adres'))
          .controller!
          .text;
      expect(suggested, startsWith('192.168.50.'));
      expect(demoDevices.map((d) => d.ip), isNot(contains(suggested)));
      expect(button(tester).onPressed, isNull, reason: 'şifre yazılmadı');

      await submit(tester);
      expect(
        find.text('${camera.ip} yerine $suggested yazılsın mı?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(app.cameraAddress.request, isNull);

      await submit(tester);
      await tester.tap(find.text('Değiştir'));
      await tester.pumpAndSettle();
      final request = app.cameraAddress.request!;
      expect(request.address.ip, suggested);
      expect(request.address.gateway, '192.168.50.1');
      expect(request.address.prefixLength, 24);
      expect(request.user, 'admin');
      expect(find.text('Kamera artık $suggested adresinde'), findsOneWidget);

      await tester.tap(find.text('Yeniden tara'));
      expect(app.controller.startCount, 1);
    });

    testWidgets('dolu adres onaya gitmez', (tester) async {
      final app = await open(tester);
      await tester.enterText(field('Yeni adres'), demoDevices[1].ip);
      await submit(tester);
      expect(find.textContaining('başka bir cihaz vardı'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(app.cameraAddress.request, isNull);
    });

    testWidgets('hata nedenini söyler, yazılanlar durur', (tester) async {
      final app = await open(tester);
      app.cameraAddress.error = const CameraException(
        CameraErrorKind.wrongPassword,
      );
      await submit(tester);
      await tester.tap(find.text('Değiştir'));
      await tester.pumpAndSettle();
      expect(find.textContaining('kabul etmedi'), findsOneWidget);
      expect(button(tester).onPressed, isNotNull);
    });

    testWidgets('yazarken adımı gösterir, geri çıkılmaz', (tester) async {
      final app = await open(tester, route: CameraRouteKind.borrow);
      expect(find.textContaining('yönetici izni soracak'), findsOneWidget);
      app.cameraAddress.stopAt = AddressChangeStep.writing;
      await tester.enterText(field('Şifre'), 'x');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Adresini değiştir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Değiştir'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Yeni adres yazılıyor'), findsOneWidget);
      expect(find.text('Bilgisayara geçici adres veriliyor'), findsOneWidget);
      expect(tester.widget<PopScope>(find.byType(PopScope)).canPop, isFalse);
    });

    testWidgets('ulaşılamayan ya da adresi paylaşılan kamerada düğme kapalı', (
      tester,
    ) async {
      await open(tester, route: CameraRouteKind.none);
      await tester.enterText(field('Şifre'), 'x');
      await tester.pump();
      expect(find.textContaining('192.168.1.250'), findsOneWidget);
      expect(button(tester).onPressed, isNull);

      await tester.pumpWidget(const SizedBox());
      await open(tester, devices: [camera, demoFreshCamera(202)]);
      await tester.enterText(field('Şifre'), 'x');
      await tester.pump();
      expect(find.textContaining('hangisine yazılacağı'), findsOneWidget);
      expect(button(tester).onPressed, isNull);
    });

    testWidgets('yalnız kamerada ve canlı ayrıntıda sunulur', (tester) async {
      final open = find.text('Adresini değiştir');
      await pump(tester, detail(demoDevices[5], readOnly: true));
      expect(open, findsNothing);
      final recorder = demoDevices.firstWhere(
        (d) => d.classification.deviceClass == DeviceClass.nvr,
      );
      await pump(tester, detail(recorder));
      expect(open, findsNothing);
      await pump(tester, detail(camera));
      await tester.ensureVisible(open);
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byType(CameraAddressScreen), findsOneWidget);
    });
  });

  group('Kameralar', () {
    testWidgets('ana ekran sorunları sayar, dokununca ne yapılacağı açılır', (
      tester,
    ) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: demoResult,
        size: tall,
        history: FakeHistory(scans: demoCameraScans),
      );
      final summary = find.text('1 kayıp, 2 yanlış ağda, 1 yanıt vermiyor');
      expect(summary, findsOneWidget);
      await tester.tap(summary);
      await tester.pumpAndSettle();

      expect(find.text('Kayıp (1)'), findsOneWidget);
      expect(find.text('Kamera 7, arka kapı'), findsOneWidget);
      expect(find.textContaining('En son 12.08.2026 16:40'), findsOneWidget);
      expect(find.text('Yanlış ağda (2)'), findsOneWidget);
      // İki kamera da aynı durumda: ne yapılacağı bir kez, MAC'ler ayrı ayrı.
      expect(find.textContaining('192.168.1.250 adresini ver'), findsOneWidget);
      expect(
        find.textContaining('birden çok cihaz kullanıyor'),
        findsOneWidget,
      );
      expect(find.text('00:00:5E:00:53:C9'), findsOneWidget);
      expect(find.text('00:00:5E:00:53:CA'), findsOneWidget);
      expect(find.text('Adresi değişti (1)'), findsOneWidget);
      expect(find.textContaining('192.168.50.65'), findsOneWidget);
    });

    testWidgets('listeden çıkarılan kamera gider, geri alınır', (tester) async {
      final app = await pump(
        tester,
        const CamerasScreen(),
        size: tall,
        history: FakeHistory(scans: demoCameraScans),
      );
      await tester.tap(find.text('Listeden çıkar'));
      await tester.pumpAndSettle();
      expect(find.text('Kayıp (1)'), findsNothing);
      final settings = await app.container.read(settingsServiceProvider.future);
      expect(settings.getRemovedCameras(), {
        '00005E005311': DateTime(2026, 8, 12, 16, 40),
      });

      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();
      expect(find.text('Kayıp (1)'), findsOneWidget);
      expect(settings.getRemovedCameras(), isEmpty);
    });

    testWidgets('sorun yoksa hepsinin yerinde olduğunu, ilk kayıtsa '
        'kaybolanın sonra yazacağını söyler', (tester) async {
      final only = ScanHistoryEntry(
        id: 1,
        scanDate: demoDate,
        devices: demoDevices.take(5).toList(),
        ranges: const ['192.168.50.0/24'],
      );
      await pump(
        tester,
        const HomeScreen(),
        progress: demoResult,
        size: tall,
        history: FakeHistory(scans: [only]),
      );
      await tester.tap(find.text('2 kamera ve kayıt cihazı yerinde'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bu ağın ilk kaydı'), findsOneWidget);
    });

    testWidgets('kamerası olmayan ağda özet çıkmaz', (tester) async {
      await pump(
        tester,
        const HomeScreen(),
        progress: demoResult,
        history: FakeHistory(
          scans: [
            ScanHistoryEntry(
              id: 1,
              scanDate: demoDate,
              devices: demoDevices.take(3).toList(),
            ),
          ],
        ),
      );
      expect(find.text('Kameralar'), findsNothing);
    });

    testWidgets('aynı adresteki iki kamera haritada iki düğümdür', (
      tester,
    ) async {
      final devices = [demoFreshCamera(201), demoFreshCamera(202)];
      await pump(
        tester,
        Scaffold(
          body: NetworkMap(devices: devices, onOpenDevice: (_) {}),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('.108'), findsNWidgets(2));
      final graph = TopologyBuilder.build(
        devices: devices,
        neighbors: const [],
      );
      expect(graph.nodes.where((n) => n.device != null), hasLength(2));
    });
  });

  group('Harita', () {
    testWidgets('tarama yoksa taramaya götürür', (tester) async {
      final app = await pump(tester, const Scaffold(body: TopologyScreen()));
      expect(find.text('Şema taramadan çizilir'), findsOneWidget);
      app.container.read(navIndexProvider.notifier).set(NavTab.map);
      await tester.tap(find.text('Ağı tara'));
      expect(app.container.read(navIndexProvider), NavTab.scan);
    });

    testWidgets('bilgisayar, switch\'in bildirdiği porta bağlı görünür', (
      tester,
    ) async {
      await pump(
        tester,
        const Scaffold(body: TopologyScreen()),
        progress: demoResult,
        size: tall,
      );
      await showLinks(tester);
      expect(find.text('Bu bilgisayar'), findsOneWidget);
      expect(find.text('192.168.50.20, Port Gi1/0/7'), findsOneWidget);
      expect(find.text('7 IP kamera'), findsOneWidget);
    });

    testWidgets('router bulunmasa da şema çizilir', (tester) async {
      await pump(
        tester,
        const Scaffold(body: TopologyScreen()),
        withNetwork: false,
        progress: ScanProgress(
          phase: ScanPhase.completed,
          devices: [demoDevice(50, type: DeviceClass.computer)],
        ),
      );
      await showLinks(tester);
      expect(find.text('Ağ geçidi'), findsOneWidget);
      expect(find.text('1 bilgisayar'), findsOneWidget);
    });

    testWidgets('canlı haritada cihaza dokununca ayrıntısı açılır', (
      tester,
    ) async {
      await pump(
        tester,
        const Scaffold(body: TopologyScreen()),
        progress: demoResult,
      );
      await tester.tap(find.text('.110'));
      await tester.pumpAndSettle();
      expect(find.text('Cihaz bilgileri'), findsOneWidget);
    });

    testWidgets('kümeye dokununca liste o türe süzülür', (tester) async {
      final app = await pump(
        tester,
        const Scaffold(body: TopologyScreen()),
        progress: demoResult,
      );
      app.container.read(navIndexProvider.notifier).set(NavTab.map);
      await tester.tap(find.text('7'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(deviceClassFilterProvider),
        DeviceClass.ipCamera,
      );
      expect(app.container.read(navIndexProvider), NavTab.scan);
    });

    testWidgets('yakınlaştırılan harita tek dokunuşla eski haline döner', (
      tester,
    ) async {
      await pump(
        tester,
        const Scaffold(body: TopologyScreen()),
        progress: demoResult,
      );
      expect(find.text('Tamamını göster'), findsNothing);
      final center = tester.getCenter(find.byType(InteractiveViewer));
      final a = await tester.startGesture(center - const Offset(30, 0));
      final b = await tester.startGesture(center + const Offset(30, 0));
      await a.moveBy(const Offset(-80, 0));
      await b.moveBy(const Offset(80, 0));
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tamamını göster'));
      await tester.pumpAndSettle();
      expect(find.text('Tamamını göster'), findsNothing);
    });
  });

  group('Ayarlar', () {
    Future<TestApp> openSettings(
      WidgetTester tester, {
      Map<String, Object> settings = const {},
    }) async {
      final app = await pump(
        tester,
        const HomeScreen(),
        size: tall,
        settings: settings,
      );
      app.container.read(navIndexProvider.notifier).set(NavTab.settings);
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('SNMP uyarı okunup onaylanmadan açılmaz', (tester) async {
      final app = await openSettings(tester);
      final settings = app.container.read(settingsServiceProvider).value!;

      await tester.tap(
        find.text('SNMP ile switch modelini ve MAC listesini oku'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('izinsiz erişim'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(settings.getQuerySnmp(), isFalse);

      await tester.tap(
        find.text('SNMP ile switch modelini ve MAC listesini oku'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("SNMP'yi aç"));
      await tester.pumpAndSettle();
      expect(settings.getQuerySnmp(), isTrue);
      expect(app.container.read(scanConfigProvider)!.querySnmp, isTrue);
    });

    testWidgets('özel aralık denetlenir, eklenir ve kaldırılır', (
      tester,
    ) async {
      final app = await openSettings(tester);
      final field = find.widgetWithText(TextField, '192.168.50.0/24');

      await tester.enterText(field, '10.0.0.1');
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();
      expect(find.textContaining('biçiminde yaz'), findsOneWidget);

      await tester.enterText(field, '10.0.0.0/24');
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(scanConfigProvider)!.ranges.map((r) => r.label),
        ['10.0.0.0/24'],
      );

      await tester.tap(find.byTooltip('Kaldır: 10.0.0.0/24'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(scanConfigProvider)!.ranges.map((r) => r.label),
        ['192.168.50.0/24'],
      );
    });

    testWidgets('bekleme süresi değişince sıradaki tarama onu kullanır', (
      tester,
    ) async {
      // Eskiden değer kaydediliyor ama yapılandırma yenilenmiyordu.
      final app = await openSettings(tester);
      final before = app.container.read(scanConfigProvider)!.probeTimeout;
      await tester.drag(find.byType(Slider).first, const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(
        app.container.read(scanConfigProvider)!.probeTimeout,
        greaterThan(before),
      );
    });

    testWidgets('web sitesi açılamazsa adres kopyalanır ve söylenir', (
      tester,
    ) async {
      final copied = watchClipboard(tester);
      for (final launch in <bool Function(String)>[
        (_) => false,
        (_) => throw PlatformException(code: 'x'),
      ]) {
        mockLauncher(tester, launch);
        await openSettings(tester);
        await tester.tap(find.text('mehmetkuru.org.tr'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Tarayıcı açılamadı'), findsOneWidget);
        expect(copied(), startsWith('https://'));
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }
    });
  });

  group('Kılavuz', () {
    testWidgets('adım işaretlenir, sayaç artar, fabrika aralığı eklenir', (
      tester,
    ) async {
      final app = await pump(tester, const HomeScreen(), size: tall);
      app.container.read(navIndexProvider.notifier).set(NavTab.guide);
      await tester.runAsync(
        () => app.container.read(guidesProvider('tr').future),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 / 12 adım bitti'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Bitti olarak işaretle').first);
      await tester.pumpAndSettle();
      expect(find.text('1 / 12 adım bitti'), findsOneWidget);

      await tester.tap(find.text('Fabrika adreslerini tara'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fabrika aralıklarını ekle'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(scanConfigProvider)!.ranges.map((r) => r.label),
        ['192.168.1.0/24', '192.168.0.0/24'],
      );
    });
  });

  testWidgets('PoE hesabı bütçe aşılınca uyarır', (tester) async {
    await pump(tester, const PoeCalculatorScreen(), size: tall);
    expect(find.text('Kamera ekle'), findsOneWidget);
    final add = find.byIcon(NtIcons.plus);
    for (var i = 0; i < 6; i++) {
      await tester.tap(add.at(1));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('72 / 65 W'), findsOneWidget);
    expect(find.text('Bütçe yetmiyor'), findsOneWidget);

    await tester.tap(find.text('120 W'));
    await tester.pumpAndSettle();
    expect(find.text('Bütçe yeterli'), findsOneWidget);
  });
}
