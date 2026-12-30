import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/device_model.dart' show kUnknownVendor;
import 'vendor_text.dart';

/// MAC adresi öneklerini üretici adlarına eşler.
///
/// Pakete gömülü veri kompakt satır biçimindedir (`assets/mac-vendors.compact`,
/// ~1.6 MB). Kaynak IEEE JSON'u (~11 MB) yalnızca `private`, `blockType`,
/// `lastUpdate` gibi kullanılmayan alanları da taşıdığı için `tool/
/// build_vendor_db.dart` ile bu kompakt biçime dönüştürülür; JSON depoda
/// kalır (uzaktan güncelleme URL'si ona işaret eder) ama artık APK'ya
/// paketlenmez. Asıl kazanç **açılış parse süresi** ve **60 günlük güncelleme
/// indirmesidir**; APK asset'leri zaten sıkıştırdığı için APK boyutuna etkisi
/// küçüktür (~0.3 MB).
///
/// Ek olarak burada MA-M (28-bit) ve MA-S (36-bit) blokları **doğru**
/// çözümlenir. Eski sürüm bu 17.000+ uzun öneki belleğe alıyor ama
/// aramada yalnızca ilk 6 haneye baktığı için hiç kullanmıyordu; artık
/// en-uzun-önek eşlemesi yapılıyor.
class MacVendorService {
  MacVendorService({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const _bundledAssetPath = 'assets/mac-vendors.compact';

  /// Yerel önbellek dosyası. Biçim değiştiği için sürüm eki bumplandı;
  /// eski JSON önbellekleri (v1) yok sayılıp pakete gömülü kompakt listeye
  /// düşülür.
  static const _localVendorFileName = 'mac-vendors-v2.compact';
  static const _legacyLocalFileName = 'updated-mac-vendors.json';

  static const _lastUpdatedKey = 'mac_vendors_last_updated';
  static const _updateInterval = Duration(days: 60);

  /// İndirilen listenin geçerli sayılması için gereken minimum kayıt sayısı.
  static const _minimumExpectedEntries = 10000;

  /// En-uzun-önek eşlemesinde denenecek önek uzunlukları (hex hane):
  /// MA-S (36-bit) → MA-M (28-bit) → MA-L (24-bit).
  static const List<int> _prefixLengths = [9, 7, 6];

  static final _vendorListUrl = Uri.parse(
    'https://raw.githubusercontent.com/kuru0777/flutter-NetTara/main/assets/mac-vendors-export.json',
  );

  static final _separatorRegex = RegExp('[:-]');

  final http.Client _httpClient;

  Map<String, String> _vendorMap = const {};

  /// Aynı anda gelen birden fazla `initialize` çağrısının aynı yüklemeyi
  /// paylaşmasını sağlar.
  Future<void>? _initialization;

  bool get isLoaded => _vendorMap.isNotEmpty;

  int get entryCount => _vendorMap.length;

  Future<void> initialize() {
    return _initialization ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    try {
      await _updateDatabaseIfNeeded();
      await _loadVendors();
    } catch (e, stack) {
      debugPrint('Üretici listesi başlatılamadı: $e\n$stack');
      // Başarısız olursa bir sonraki çağrıda tekrar denensin.
      _initialization = null;
    }
  }

  /// MAC adresinin üreticisini döndürür. Bulunamazsa [kUnknownVendor].
  Future<String> getVendor(String mac) async {
    if (!isLoaded) await initialize();
    return lookup(mac);
  }

  /// Yükleme tamamlanmışsa eşzamanlı arama yapar.
  String lookup(String mac) => lookupIn(_vendorMap, mac);

  /// [vendorMap] içinde en-uzun-önek eşlemesiyle üretici arar.
  ///
  /// MAC "0050C2ABCDEF" için sırasıyla "0050C2ABC" (MA-S), "0050C2A"
  /// (MA-M), "0050C2" (MA-L) denenir; ilk eşleşen döner. Bu, IEEE'nin bir
  /// 24-bit OUI'yi daha küçük bloklara böldüğü durumlarda doğru üreticiyi
  /// verir.
  @visibleForTesting
  static String lookupIn(Map<String, String> vendorMap, String mac) {
    final normalized = mac.replaceAll(_separatorRegex, '').toUpperCase();
    if (normalized.length < 6) return kUnknownVendor;

    for (final length in _prefixLengths) {
      if (normalized.length < length) continue;
      final hit = vendorMap[normalized.substring(0, length)];
      if (hit != null) return hit;
    }
    return kUnknownVendor;
  }

  Future<String> _localFilePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$_localVendorFileName';
  }

  Future<void> _updateDatabaseIfNeeded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdatedMillis = prefs.getInt(_lastUpdatedKey) ?? 0;
      final lastUpdated = DateTime.fromMillisecondsSinceEpoch(
        lastUpdatedMillis,
      );

      if (DateTime.now().difference(lastUpdated) < _updateInterval) return;

      debugPrint('Güncel MAC üretici listesi indiriliyor...');
      final response = await _httpClient
          .get(_vendorListUrl)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        debugPrint('Üretici listesi indirilemedi: ${response.statusCode}');
        return;
      }

      final body = utf8.decode(response.bodyBytes);

      // Uzaktaki dosya hâlâ JSON'dur; kompakt biçime dönüştür. Dönüşüm
      // ~11 MB'lık JSON'u ayrıştırdığı için arka plan izleğinde yapılır.
      final compact = await compute(_jsonToCompact, body);

      // İçeriği yazmadan önce doğrula. Sunucu hata sayfası veya kesik yanıt
      // döndürürse liste sessizce bozulmasın.
      if (_countLines(compact) < _minimumExpectedEntries) {
        debugPrint('İndirilen üretici listesi geçersiz, yok sayıldı.');
        return;
      }

      // Atomik yazma: önce geçici dosyaya yaz, sonra yerine taşı. Aksi
      // halde yazma yarıda kesilirse (uygulama öldürülür, disk dolar)
      // geriye kısmi ama boş olmayan bir önbellek kalır ve eksik
      // üreticilerle kullanılır.
      final target = File(await _localFilePath());
      final temp = File('${target.path}.tmp');
      await temp.writeAsString(compact, flush: true);
      await temp.rename(target.path);

      await prefs.setInt(
        _lastUpdatedKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      debugPrint('MAC üretici listesi güncellendi.');
    } on TimeoutException {
      debugPrint('Üretici listesi indirme zaman aşımına uğradı.');
    } catch (e) {
      debugPrint('Üretici listesi güncellenirken hata: $e');
    }
  }

  Future<void> _loadVendors() async {
    if (isLoaded) return;

    // Eski JSON önbelleğini temizle (biçim değişti, artık okunmuyor).
    unawaited(_deleteLegacyCache());

    final localFile = File(await _localFilePath());
    final String data;
    if (await localFile.exists()) {
      data = await localFile.readAsString();
    } else {
      data = await rootBundle.loadString(_bundledAssetPath);
    }

    _vendorMap = await compute(_parseVendorData, data);
    debugPrint('${_vendorMap.length} üretici kaydı yüklendi.');

    // Yerel dosya bozulmuşsa pakete gömülü listeye geri dön.
    if (_vendorMap.isEmpty && await localFile.exists()) {
      debugPrint(
        'Yerel üretici dosyası bozuk; pakete gömülü liste kullanılıyor.',
      );
      await localFile.delete();
      final fallback = await rootBundle.loadString(_bundledAssetPath);
      _vendorMap = await compute(_parseVendorData, fallback);
    }
  }

  Future<void> _deleteLegacyCache() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final legacy = File('${directory.path}/$_legacyLocalFileName');
      if (await legacy.exists()) await legacy.delete();
    } catch (_) {
      // Temizlik başarısız olsa da uygulama çalışmaya devam eder.
    }
  }

  static int _countLines(String content) {
    if (content.isEmpty) return 0;
    return '\n'.allMatches(content).length;
  }

  /// Test edilebilirlik için: ham içeriği (kompakt veya JSON) ayrıştırır.
  @visibleForTesting
  static Map<String, String> debugParse(String content) =>
      _parseVendorData(content);

  /// Test edilebilirlik için: JSON'u kompakt biçime dönüştürür (indirme
  /// yolunun ürettiği çıktı).
  @visibleForTesting
  static String debugJsonToCompact(String json) => _jsonToCompact(json);

  void dispose() => _httpClient.close();
}

// --- Arka plan izleği fonksiyonları ----------------------------------------
// [compute] ile çağrılır; üst düzey (top-level) olmalıdırlar.

/// Ham içeriği biçimine göre ayrıştırır.
///
/// Pakete gömülü ve yerel önbellek kompakttır; ancak uzaktan indirilip
/// dönüştürülmemiş eski bir yanıt gelirse JSON da desteklenir.
Map<String, String> _parseVendorData(String content) {
  final start = content.indexOf(RegExp(r'\S'));
  if (start != -1 && content[start] == '[') {
    return _parseVendorJson(content);
  }
  return _parseVendorCompact(content);
}

/// Kompakt biçim: her satır `PREFIX<TAB>VENDOR`.
Map<String, String> _parseVendorCompact(String content) {
  final map = <String, String>{};
  for (final line in const LineSplitter().convert(content)) {
    final tab = line.indexOf('\t');
    if (tab <= 0) continue;
    final prefix = line.substring(0, tab);
    // Temizleme/filtreleme, asset üreticisiyle (tool/build_vendor_db.dart)
    // paylaşılan tek kaynaktan gelir; elle düzenlenmiş bir dosyaya karşı da
    // savunma sağlar.
    final vendor = sanitizeVendor(line.substring(tab + 1));
    if (!isMeaningfulVendor(vendor)) continue;
    map[prefix] = vendor;
  }
  return map;
}

/// IEEE JSON biçimi (uzaktan kaynak).
Map<String, String> _parseVendorJson(String jsonString) {
  try {
    final decoded = jsonDecode(jsonString);
    if (decoded is! List) return const {};

    final map = <String, String>{};
    for (final item in decoded) {
      if (item is! Map) continue;
      final rawPrefix = item['macPrefix'];
      final rawVendor = item['vendorName'];
      if (rawPrefix is! String || rawVendor is! String) continue;
      final normalized = rawPrefix.replaceAll(RegExp('[:-]'), '').toUpperCase();
      // Asset üreticisiyle aynı temizleme/filtreleme; böylece indirilen veri
      // pakete gömülü asset ile birebir aynı biçimde üretilir.
      final vendor = sanitizeVendor(rawVendor);
      if (normalized.isEmpty || !isMeaningfulVendor(vendor)) continue;
      map[normalized] = vendor;
    }
    return map;
  } catch (e) {
    debugPrint('Üretici JSON listesi ayrıştırılamadı: $e');
    return const {};
  }
}

/// Uzaktan gelen JSON'u kompakt satır biçimine dönüştürür.
///
/// [_parseVendorJson] üzerinden aynı temizleme (`sanitizeVendor`) ve
/// filtrelemeyi (`isMeaningfulVendor`) uygular; asset üreticisi de aynı
/// `vendor_text.dart` fonksiyonlarını kullandığı için indirilen veri
/// pakete gömülü asset ile birebir aynı biçimde saklanır.
String _jsonToCompact(String jsonString) {
  final map = _parseVendorJson(jsonString);
  if (map.isEmpty) return '';
  final buffer = StringBuffer();
  map.forEach((prefix, vendor) {
    buffer
      ..write(prefix)
      ..write('\t')
      ..write(vendor)
      ..write('\n');
  });
  return buffer.toString();
}
