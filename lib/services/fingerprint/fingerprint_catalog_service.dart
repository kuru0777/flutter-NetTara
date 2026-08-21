import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/device_class.dart';
import 'fingerprint_catalog.dart';

/// Parmak izi kataloğunu yükler ve uzaktan günceller.
///
/// Katalog (`assets/fingerprints.json`) pakete gömülü gelir; yeni cihaz
/// imzaları eklemek eskiden yeni bir uygulama sürümü gerektiriyordu. Bu
/// servis, MAC üretici veritabanıyla aynı deseni izleyerek kataloğu depodan
/// uzaktan günceller: yeni üreticiler/portlar tanıtmak için mağaza güncellemesi
/// beklemek gerekmez.
///
/// MAC listesinden farkı: katalog bir `version` alanı taşır ve yalnızca
/// **daha yüksek sürümlü** bir katalog kabul edilir. Böylece bozuk veya eski
/// bir yanıt, çalışan pakete gömülü/önbellekli kataloğun yerine geçemez.
class FingerprintCatalogService {
  FingerprintCatalogService({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const _cacheFileName = 'fingerprints-cache.json';
  static const _lastUpdatedKey = 'fingerprints_last_updated';
  static const _updateInterval = Duration(days: 14);

  static final _catalogUrl = Uri.parse(
    'https://raw.githubusercontent.com/kuru0777/flutter-NetTara/main/assets/fingerprints.json',
  );

  final http.Client _httpClient;

  /// Kataloğu yükler: gerekiyorsa uzaktan günceller, sonra en güncel yerel
  /// kaynağı (önbellek varsa o, yoksa pakete gömülü) okur.
  ///
  /// Güncelleme başarısız olsa dahi (ağ yok, sunucu hatası) her zaman
  /// çalışan bir katalog döner — güncelleme tamamlayıcıdır, taramayı
  /// engellememelidir.
  Future<FingerprintCatalog> load() async {
    try {
      await _updateIfNeeded();
    } catch (e) {
      debugPrint('Parmak izi kataloğu güncellenemedi: $e');
    }
    return _bestAvailable();
  }

  /// Diskteki en güncel geçerli kataloğu döndürür.
  ///
  /// Önbellek yalnızca pakete gömülüden **daha yüksek sürümlüyse** kullanılır;
  /// aksi halde (bozuk, eskimiş ya da uygulama güncellemesiyle geride kalmış)
  /// önbellek silinip pakete gömülü kullanılır. Sürüm ayrı bir yerde
  /// (SharedPreferences) tutulmaz — tek gerçek kaynak diskteki dosyanın
  /// kendisidir; böylece "kayıtlı sürüm" ile gerçek dosya asla diverge edip
  /// meşru güncellemeleri bloklayamaz.
  Future<FingerprintCatalog> _bestAvailable() async {
    final bundled = await FingerprintCatalog.load();
    try {
      final cacheFile = File(await _cacheFilePath());
      if (await cacheFile.exists()) {
        final cached = FingerprintCatalog.parse(await cacheFile.readAsString());
        if (!cached.isEmpty && cached.version > bundled.version) return cached;
        debugPrint(
          'Önbellekli katalog bozuk ya da eskimiş; pakete gömülü kullanılıyor.',
        );
        await cacheFile.delete();
      }
    } catch (e) {
      debugPrint('Önbellekli katalog okunamadı: $e');
    }
    return bundled;
  }

  Future<void> _updateIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final lastUpdated = DateTime.fromMillisecondsSinceEpoch(
      prefs.getInt(_lastUpdatedKey) ?? 0,
    );
    if (DateTime.now().difference(lastUpdated) < _updateInterval) return;

    debugPrint('Güncel parmak izi kataloğu kontrol ediliyor...');
    final response = await _httpClient
        .get(_catalogUrl)
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      // Geçici hata; zaman damgasını güncelleme ki sonraki taramada denensin.
      debugPrint('Katalog indirilemedi: ${response.statusCode}');
      return;
    }

    final body = utf8.decode(response.bodyBytes);
    final candidate = FingerprintCatalog.parse(body);
    if (candidate.isEmpty) {
      // Sunucu hata sayfası ya da kesik yanıt; zaman damgasını güncelleme.
      debugPrint('İndirilen katalog ayrıştırılamadı, yok sayıldı.');
      return;
    }

    // Etkin sürüm doğrudan diskten (pakete gömülü + önbellek) türetilir.
    final current = await _bestAvailable();
    if (shouldAccept(candidate, current.version)) {
      await _writeCache(body);
      debugPrint('Parmak izi kataloğu güncellendi (v${candidate.version}).');
    } else {
      debugPrint(
        'İndirilen katalog kabul edilmedi '
        '(v${candidate.version} <= v${current.version} ya da çekirdek sınıf eksik).',
      );
    }

    // Sunucuya ulaşıldı ve geçerli katalog geldi (kabul edildiyse yazma da
    // başarıyla tamamlandı — hata olsaydı fırlatıp buraya gelinmezdi). Daha
    // yeni sürüm olmasa bile "kontrol edildi" say; aksi halde sürüm eşitken
    // her tarama yeniden indirir.
    await prefs.setInt(_lastUpdatedKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Atomik yazma: önce geçici dosya, sonra yerine taşı. Yazma yarıda
  /// kesilirse geriye kısmi ama boş olmayan bir önbellek kalmasın diye
  /// geçici dosya temizlenir.
  Future<void> _writeCache(String body) async {
    final target = File(await _cacheFilePath());
    final temp = File('${target.path}.tmp');
    try {
      await temp.writeAsString(body, flush: true);
      await temp.rename(target.path);
    } catch (e) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {
        // Temizlik başarısız olsa da yükleme çalışmaya devam eder.
      }
      rethrow;
    }
  }

  /// İndirilen kataloğun mevcut olanın yerine geçip geçmeyeceği.
  ///
  /// Saf karar mantığı; test edilebilirlik için public. Kabul için katalog
  /// (1) boş olmamalı, (2) mevcuttan **daha yüksek sürümlü** olmalı ve
  /// (3) ürünün ana kullanım senaryosu olan kamera ve switch sınıflarını
  /// içermelidir — bunlar yoksa indirilen veri şüphelidir.
  @visibleForTesting
  static bool shouldAccept(FingerprintCatalog candidate, int currentVersion) {
    if (candidate.isEmpty) return false;
    if (candidate.version <= currentVersion) return false;
    final defined = candidate.definedClasses;
    if (!defined.contains(DeviceClass.ipCamera)) return false;
    if (!defined.contains(DeviceClass.managedSwitch)) return false;
    return true;
  }

  Future<String> _cacheFilePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$_cacheFileName';
  }

  void dispose() => _httpClient.close();
}
