import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/services/export_service.dart';
import 'package:nettara/services/platform_capabilities.dart';
import 'package:nettara/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final t = AppLocalizationsTr();

  Future<SettingsService> makeSettings(
    PlatformCapabilities capabilities, {
    Map<String, Object> initial = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initial);
    final service = SettingsService(
      preferences: await SharedPreferences.getInstance(),
      capabilities: capabilities,
    );
    await service.init();
    return service;
  }

  group('Platform yetenekleri', () {
    test('masaüstü ARP okuyabilir, mobil okuyamaz', () {
      expect(PlatformCapabilities.desktop.canReadArpTable, isTrue);
      expect(PlatformCapabilities.mobile.canReadArpTable, isFalse);
    });

    test('ARP okunamayan platform kullanıcıya açıklama sunar', () {
      // Kısıtı sessizce yutmak, kullanıcının sonucu yanlış yorumlamasına
      // yol açar; nedeni mutlaka söylenmeli.
      expect(PlatformCapabilities.mobile.limitationOf(t), isNotNull);
      expect(PlatformCapabilities.desktop.limitationOf(t), isNull);
    });

    test('MAC tabanlı özellikler ARP yeteneğine bağlıdır', () {
      // Etiketleme, IP geçmişi ve statik/dinamik analizi MAC adresini
      // anahtar olarak kullanır.
      expect(PlatformCapabilities.desktop.supportsDeviceIdentity, isTrue);
      expect(PlatformCapabilities.mobile.supportsDeviceIdentity, isFalse);
    });

    test('mobil daha düşük eşzamanlılık kullanır', () {
      expect(
        PlatformCapabilities.mobile.defaultConcurrency,
        lessThan(PlatformCapabilities.desktop.defaultConcurrency),
      );
    });

    test('mobil daha uzun zaman aşımı kullanır', () {
      // Mobil Wi-Fi gecikmesi masaüstü Ethernet'ten yüksektir.
      expect(
        PlatformCapabilities.mobile.defaultProbeTimeout,
        greaterThan(PlatformCapabilities.desktop.defaultProbeTimeout),
      );
    });

    test('mobil yaygın subnet taramasını varsayılan olarak kapatır', () {
      // 12 ek subnet = 3000+ adres; telefonda pili hızla tüketir.
      expect(PlatformCapabilities.mobile.scansCommonSubnetsByDefault, isFalse);
      expect(PlatformCapabilities.desktop.scansCommonSubnetsByDefault, isTrue);
    });

    test('masaüstü kaydetme diyaloğu, mobil paylaşım sayfası kullanır', () {
      expect(PlatformCapabilities.desktop.usesSaveDialog, isTrue);
      expect(PlatformCapabilities.mobile.usesSaveDialog, isFalse);
    });
  });

  group('Ayarlar platform varsayılanlarını devralır', () {
    test('kayıtlı değer yoksa platform varsayılanı kullanılır', () async {
      final desktop = await makeSettings(PlatformCapabilities.desktop);
      final mobile = await makeSettings(PlatformCapabilities.mobile);

      expect(desktop.getConcurrency(), 256);
      expect(mobile.getConcurrency(), 64);

      expect(desktop.getProbeTimeout(), 500);
      expect(mobile.getProbeTimeout(), 800);

      expect(desktop.getScanCommonSubnets(), isTrue);
      expect(mobile.getScanCommonSubnets(), isFalse);
    });

    test('kullanıcı ayarı platform varsayılanını ezer', () async {
      final mobile = await makeSettings(
        PlatformCapabilities.mobile,
        initial: {'scan_concurrency': 128, 'scan_common_subnets': true},
      );

      expect(mobile.getConcurrency(), 128);
      expect(mobile.getScanCommonSubnets(), isTrue);
    });

    test('eski ping_timeout anahtarı devralınır', () async {
      // v1.0'da tek bir 'ping_timeout' ayarı vardı.
      final settings = await makeSettings(
        PlatformCapabilities.desktop,
        initial: {'ping_timeout': 1500},
      );

      expect(settings.getProbeTimeout(), 1500);
    });

    test('sınır dışı değerler kırpılır', () async {
      final settings = await makeSettings(
        PlatformCapabilities.desktop,
        initial: {'scan_concurrency': 99999, 'probe_timeout': 1},
      );

      expect(settings.getConcurrency(), SettingsService.maxConcurrency);
      expect(settings.getProbeTimeout(), SettingsService.minProbeTimeout);
    });
  });

  group('Dışa aktarma platformdan bağımsız içerik üretir', () {
    test('CSV içeriği her iki platformda aynıdır', () {
      final desktop = ExportService(capabilities: PlatformCapabilities.desktop);
      final mobile = ExportService(capabilities: PlatformCapabilities.mobile);

      final desktopCsv = desktop.serialize([], format: ExportFormat.csv, t: t);
      final mobileCsv = mobile.serialize([], format: ExportFormat.csv, t: t);

      expect(desktopCsv, mobileCsv);
      // Excel'in Türkçe karakterleri doğru okuması için BOM gerekli.
      expect(desktopCsv.codeUnitAt(0), 0xFEFF);
    });
  });
}
