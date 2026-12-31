import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../models/device_class.dart';

/// Bir kuralın hangi sinyale baktığı.
enum FingerprintRuleType {
  /// Üretici adında geçen anahtar kelimeler.
  vendor,

  /// MAC adresinin ilk 6 hanesi.
  oui,

  /// Listedeki portlardan en az biri açık.
  portAny,

  /// Listedeki portların tamamı açık.
  portAll,

  /// Cihaz adına uygulanan regex desenleri.
  hostname,

  /// Toplanan banner metnine uygulanan regex desenleri.
  banner,

  /// Bir keşif protokolünün cihazı doğruladığı durum.
  protocol,

  /// Cihazın ağ geçidi adresinde olması.
  gateway,

  /// Hiç açık port bulunmaması.
  noOpenPorts,

  /// Açık portu olmayan cihazın MAC'i yazılımca üretilmiş; telefonlar
  /// izlenmemek için böyle yapar.
  randomMac,
}

FingerprintRuleType? _parseRuleType(String raw) {
  for (final type in FingerprintRuleType.values) {
    if (type.name == raw) return type;
  }
  return null;
}

/// Katalogdaki tek bir eşleşme kuralı.
@immutable
class FingerprintRule {
  const FingerprintRule({
    required this.type,
    required this.score,
    required this.reason,
    this.reasonEn,
    this.values = const [],
    this.patterns = const [],
  });

  final FingerprintRuleType type;

  /// Eşleşirse toplam puana eklenecek değer.
  final int score;

  /// Kullanıcıya gösterilecek gerekçe.
  final String reason;

  /// Gerekçenin İngilizcesi; yoksa arayüz [reason] gösterir.
  final String? reasonEn;

  /// [vendor], [oui], [protocol] için metin listesi;
  /// [portAny], [portAll] için port numaraları.
  final List<String> values;

  /// [hostname] ve [banner] için önceden derlenmiş regex'ler.
  final List<RegExp> patterns;

  List<int> get ports =>
      values.map(int.tryParse).whereType<int>().toList(growable: false);

  static FingerprintRule? tryParse(Map<String, dynamic> map) {
    final rawType = map['type'] as String?;
    if (rawType == null) return null;

    final type = _parseRuleType(rawType);
    if (type == null) {
      debugPrint('Bilinmeyen parmak izi kural tipi atlandı: $rawType');
      return null;
    }

    final score = map['score'] as int?;
    if (score == null || score <= 0) return null;

    return FingerprintRule(
      type: type,
      score: score,
      reason: map['reason'] as String? ?? '',
      reasonEn: map['reasonEn'] as String?,
      values: (map['values'] as List? ?? const [])
          .map((e) => e.toString().toLowerCase())
          .toList(growable: false),
      patterns: (map['patterns'] as List? ?? const [])
          .map((e) => RegExp(e.toString(), caseSensitive: false))
          .toList(growable: false),
    );
  }
}

/// Bir cihaz sınıfının tüm kuralları.
@immutable
class FingerprintClass {
  const FingerprintClass({required this.deviceClass, required this.rules});

  final DeviceClass deviceClass;
  final List<FingerprintRule> rules;
}

/// `assets/fingerprints.json` dosyasından yüklenen kural kataloğu.
///
/// Katalog veri olarak tutulur; yeni bir üretici veya port imzası eklemek
/// için kod değiştirmek gerekmez. Eski sürümde bu bilgi
/// `DeviceIconResolver` içine gömülüydü ve yalnızca ikon seçmeye yarıyordu.
class FingerprintCatalog {
  const FingerprintCatalog({required this.version, required this.classes});

  static const assetPath = 'assets/fingerprints.json';

  static const empty = FingerprintCatalog(version: 0, classes: []);

  final int version;
  final List<FingerprintClass> classes;

  bool get isEmpty => classes.isEmpty;

  /// Katalogda tanımlı olan cihaz sınıfları.
  Set<DeviceClass> get definedClasses =>
      classes.map((c) => c.deviceClass).toSet();

  static Future<FingerprintCatalog> load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      return parse(raw);
    } catch (e) {
      debugPrint('Parmak izi kataloğu yüklenemedi: $e');
      return empty;
    }
  }

  /// JSON metnini kataloğa çevirir.
  ///
  /// Pakete gömülü asset, uzaktan indirilen içerik ve yerel önbellek bu
  /// yöntemle ayrıştırılır. Bozuk/geçersiz JSON'da (ör. sunucu hata sayfası)
  /// istisna fırlatmak yerine boş katalog döner; çağıranlar [isEmpty] ile
  /// kontrol eder.
  static FingerprintCatalog parse(String jsonString) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (e) {
      debugPrint('Parmak izi kataloğu ayrıştırılamadı: $e');
      return empty;
    }
    if (decoded is! Map<String, dynamic>) return empty;

    final classes = <FingerprintClass>[];

    for (final entry in (decoded['classes'] as List? ?? const [])) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);

      final id = map['id'] as String?;
      if (id == null) continue;

      final deviceClass = DeviceClassMeta.fromId(id);
      if (deviceClass == DeviceClass.unknown) {
        // Katalogda enum'da karşılığı olmayan bir sınıf tanımlanmış.
        debugPrint('Bilinmeyen cihaz sınıfı atlandı: $id');
        continue;
      }

      final rules = (map['rules'] as List? ?? const [])
          .whereType<Map>()
          .map((r) => FingerprintRule.tryParse(Map<String, dynamic>.from(r)))
          .whereType<FingerprintRule>()
          .toList(growable: false);

      if (rules.isEmpty) continue;
      classes.add(FingerprintClass(deviceClass: deviceClass, rules: rules));
    }

    return FingerprintCatalog(
      version: _readVersion(decoded['version']),
      classes: classes,
    );
  }

  /// Sürüm alanını türden bağımsız okur.
  ///
  /// JSON `version` alanı int (`10`), ondalık (`10.0`, `1e1`) ya da string
  /// (`"10"`) gelebilir; `as int` cast'i son ikisinde `TypeError` fırlatır ve
  /// bu, jsonDecode try/catch'inin dışında olduğu için tüm güncellemeyi
  /// bloklardı. Tanınmayan bir değer 0 kabul edilir.
  static int _readVersion(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim()) ?? 0;
    return 0;
  }
}
