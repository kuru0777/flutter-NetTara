import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsService> makeSettings([
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    final service = SettingsService(
      preferences: await SharedPreferences.getInstance(),
      capabilities: PlatformCapabilities.desktop,
    );
    await service.init();
    return service;
  }

  group('Kılavuz adım tamamlama', () {
    test('başlangıçta hiçbir adım tamamlanmamış', () async {
      final settings = await makeSettings();
      expect(settings.getCompletedSteps(), isEmpty);
    });

    test('adım işaretleme kalıcıdır', () async {
      final settings = await makeSettings();

      await settings.setStepCompleted('baseline_scan', true);
      await settings.setStepCompleted('onvif_scan', true);

      expect(
        settings.getCompletedSteps(),
        containsAll(['baseline_scan', 'onvif_scan']),
      );
    });

    test('işareti kaldırma çalışır', () async {
      final settings = await makeSettings({
        'completed_guide_steps': ['a', 'b'],
      });

      await settings.setStepCompleted('a', false);

      expect(settings.getCompletedSteps(), {'b'});
    });

    test('aynı adımı iki kez işaretlemek tekrar üretmez', () async {
      final settings = await makeSettings();

      await settings.setStepCompleted('x', true);
      await settings.setStepCompleted('x', true);

      expect(settings.getCompletedSteps(), {'x'});
    });

    test('kılavuz sıfırlama yalnızca verilen adımları temizler', () async {
      final settings = await makeSettings({
        'completed_guide_steps': ['cam1', 'cam2', 'sw1'],
      });

      // Yalnızca kamera kılavuzu adımlarını sıfırla; switch'inki kalsın.
      await settings.clearCompletedSteps(['cam1', 'cam2']);

      expect(settings.getCompletedSteps(), {'sw1'});
    });

    test('kayıtlı durum yeni oturumda okunur', () async {
      // İlk oturum: işaretle.
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final first = SettingsService(
        preferences: prefs,
        capabilities: PlatformCapabilities.desktop,
      );
      await first.init();
      await first.setStepCompleted('handover', true);

      // İkinci oturum: aynı depodan oku.
      final second = SettingsService(
        preferences: prefs,
        capabilities: PlatformCapabilities.desktop,
      );
      await second.init();

      expect(second.getCompletedSteps(), contains('handover'));
    });
  });
}
