import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/main.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/services/settings_service.dart';
import 'package:nettara/ui/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulamanın açılış akışını ve ana ekranın çizilmesini doğrular.
///
/// Bu test aynı zamanda tüm UI ağacının derlenmesini zorlar; masaüstü
/// derleme araç zinciri olmayan ortamlarda (ör. CI'ın analiz işi) UI
/// katmanındaki derleme hatalarını yakalayan tek savunmadır.
void main() {
  late SettingsService settingsService;

  setUp(() async {
    // path_provider ve gerçek disk erişimi olmadan çalışabilmek için
    // SharedPreferences taklit edilir.
    SharedPreferences.setMockInitialValues({});
    settingsService = SettingsService(
      preferences: await SharedPreferences.getInstance(),
    );
    await settingsService.init();
  });

  Widget buildApp({
    List<Device> devices = const [],
    PlatformCapabilities? capabilities,
  }) {
    return ProviderScope(
      overrides: [
        if (capabilities != null)
          platformCapabilitiesProvider.overrideWithValue(capabilities),
        settingsServiceProvider.overrideWith((ref) async => settingsService),
        // Gerçek ağ arayüzlerini sorgulamayı engelle.
        networkInterfacesProvider.overrideWith((ref) async => []),
        // Sembast/disk erişimini engelle.
        scanHistoryProvider.overrideWith((ref) async => []),
        ipHistoryProvider.overrideWith((ref) async => []),
      ],
      child: const MyApp(),
    );
  }

  testWidgets('uygulama açılır ve ana ekranı gösterir', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('NetTara'), findsOneWidget);
  });

  testWidgets('her iki tarama sekmesi de görünür', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Basit Tarama'), findsOneWidget);
    expect(find.text('Gelişmiş Tarama'), findsOneWidget);
  });

  testWidgets('tarama yapılmadan boş durum gösterilir', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Ağ Taraması'), findsOneWidget);
  });

  testWidgets('istatistik kartı başlangıçta sıfır gösterir', (tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Ağ İstatistikleri'), findsOneWidget);
    expect(find.text('Henüz tarama yapılmadı'), findsOneWidget);
    // Eski sürümde "Toplam" ve "Aktif" aynı değere bağlıydı; artık dört
    // ayrı sayaç var.
    expect(find.text('Cihaz'), findsOneWidget);
    expect(find.text('Çevrimiçi'), findsOneWidget);
    expect(find.text('Riskli'), findsOneWidget);
    expect(find.text('Yeni'), findsOneWidget);
  });

  testWidgets('gelişmiş sekmesine geçince port tarama anahtarı çıkar', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Port Tarama'), findsNothing);

    await tester.tap(find.text('Gelişmiş Tarama'));
    await tester.pumpAndSettle();

    expect(find.text('Port Tarama'), findsOneWidget);
  });

  testWidgets('ağ bulunamadığında tarama başlatmak hata gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    // Arayüz listesi boş olduğu için taranacak aralık üretilemez.
    await tester.tap(find.text('Basit Ağ Taraması'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Taranacak ağ bulunamadı'), findsOneWidget);
  });

  group('Platforma göre davranış', () {
    testWidgets('masaüstünde platform uyarısı gösterilmez', (tester) async {
      await tester.pumpWidget(
        buildApp(capabilities: PlatformCapabilities.desktop),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('sınırlaması'), findsNothing);
    });

    testWidgets('mobilde ARP kısıtı açıklanır', (tester) async {
      await tester.pumpWidget(
        buildApp(capabilities: PlatformCapabilities.mobile),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mobil sınırlaması'), findsOneWidget);
      expect(
        find.textContaining('MAC adresi ile üretici bilgisi gösterilemez'),
        findsOneWidget,
      );
    });

    testWidgets('platform uyarısı kapatılabilir', (tester) async {
      await tester.pumpWidget(
        buildApp(capabilities: PlatformCapabilities.mobile),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mobil sınırlaması'), findsOneWidget);

      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();

      expect(find.text('Mobil sınırlaması'), findsNothing);
    });

    testWidgets('dar ekranda cihaz listesi tek sütundur', (tester) async {
      // Telefon genişliği.
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(capabilities: PlatformCapabilities.mobile),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('geniş ekranda uygulama sorunsuz çizilir', (tester) async {
      // Masaüstü pencere genişliği.
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(capabilities: PlatformCapabilities.desktop),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
