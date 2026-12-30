import 'package:flutter/foundation.dart';

/// Ağda bulunabilecek cihaz türleri.
///
/// Katalog ([assets/fingerprints.json]) bu kimliklere `id` alanıyla atıf
/// yapar. Enum kullanılmasının sebebi arayüzün her sınıfı eksiksiz ele
/// almasını derleyicinin zorlaması; katalogda tanınmayan bir `id` geçerse
/// o kural sessizce atlanır.
enum DeviceClass {
  ipCamera,
  nvr,
  managedSwitch,
  router,
  accessPoint,
  printer,
  nas,
  voipPhone,
  computer,
  mobileDevice,
  mediaDevice,
  smartHome,
  ups,
  industrial,
  virtualMachine,
  unknown,
}

extension DeviceClassMeta on DeviceClass {
  /// Katalogdaki `id` değeri.
  String get id {
    switch (this) {
      case DeviceClass.ipCamera:
        return 'ip_camera';
      case DeviceClass.nvr:
        return 'nvr';
      case DeviceClass.managedSwitch:
        return 'managed_switch';
      case DeviceClass.router:
        return 'router';
      case DeviceClass.accessPoint:
        return 'access_point';
      case DeviceClass.printer:
        return 'printer';
      case DeviceClass.nas:
        return 'nas';
      case DeviceClass.voipPhone:
        return 'voip_phone';
      case DeviceClass.computer:
        return 'computer';
      case DeviceClass.mobileDevice:
        return 'mobile_device';
      case DeviceClass.mediaDevice:
        return 'media_device';
      case DeviceClass.smartHome:
        return 'smart_home';
      case DeviceClass.ups:
        return 'ups';
      case DeviceClass.industrial:
        return 'industrial';
      case DeviceClass.virtualMachine:
        return 'virtual_machine';
      case DeviceClass.unknown:
        return 'unknown';
    }
  }

  /// Sınıfın rengi; kablo kılıfı gibi, uzaktan türü ele verir.
  ///
  /// Ekran, adres paneli ve PDF raporu aynı renkleri kullansın diye burada
  /// durur. Hepsinin üstünde beyaz yazı en az 4,5:1 karşıtlık verir
  /// (`test/ui/contrast_test.dart`).
  int get argb => switch (this) {
    DeviceClass.ipCamera => 0xFF1257D6,
    DeviceClass.nvr => 0xFF6B2FC9,
    DeviceClass.managedSwitch => 0xFF0A7A43,
    DeviceClass.router => 0xFFC2410C,
    DeviceClass.accessPoint => 0xFF00758A,
    DeviceClass.printer => 0xFFB3246B,
    DeviceClass.nas => 0xFF7A5312,
    DeviceClass.voipPhone => 0xFF3F6212,
    DeviceClass.computer => 0xFF455A64,
    DeviceClass.mobileDevice => 0xFF56657A,
    DeviceClass.mediaDevice => 0xFF9A3412,
    DeviceClass.smartHome => 0xFF0F766E,
    DeviceClass.ups => 0xFF854D0E,
    DeviceClass.industrial => 0xFF57534E,
    DeviceClass.virtualMachine => 0xFF4338CA,
    DeviceClass.unknown => 0xFF3A4347,
  };

  /// Kamera montajcısının işiyle doğrudan ilgili sınıflar.
  ///
  /// Tarama özetinde ve filtrelerde öne çıkarılır.
  bool get isSurveillanceRelated =>
      this == DeviceClass.ipCamera ||
      this == DeviceClass.nvr ||
      this == DeviceClass.managedSwitch;

  static DeviceClass fromId(String id) {
    for (final value in DeviceClass.values) {
      if (value.id == id) return value;
    }
    return DeviceClass.unknown;
  }
}

/// Sınıflandırmanın ne kadar güvenilir olduğu.
///
/// Puanlama toplamalıdır: tek sinyal (yalnız üretici adı) "olası",
/// birden çok bağımsız sinyal (üretici + RTSP portu + ONVIF yanıtı)
/// "kesine yakın" demektir.
enum ClassificationConfidence { none, low, medium, high, confirmed }

extension ClassificationConfidenceMeta on ClassificationConfidence {
  /// Cihazın protokol düzeyinde kendini tanıttığı durum.
  ///
  /// ONVIF yanıtı veya RTSP banner'ı gibi kanıtlar tahmini kesinliğe
  /// çevirir; bu seviyedeki sonuçlar kullanıcıya "olası" diye sunulmamalı.
  bool get isEvidenceBased => this == ClassificationConfidence.confirmed;

  static ClassificationConfidence fromScore(int score) {
    if (score >= 100) return ClassificationConfidence.confirmed;
    if (score >= 70) return ClassificationConfidence.high;
    if (score >= 40) return ClassificationConfidence.medium;
    if (score >= 20) return ClassificationConfidence.low;
    return ClassificationConfidence.none;
  }
}

/// Sınıflandırmaya katkıda bulunan tek bir kanıt.
@immutable
class ClassificationEvidence {
  const ClassificationEvidence({
    required this.reason,
    required this.score,
    this.reasonEn,
    this.detail,
  });

  /// Kullanıcıya gösterilecek gerekçe ("RTSP portu (554) açık").
  final String reason;

  /// Gerekçenin İngilizcesi. Eski kayıtlarda bulunmaz.
  final String? reasonEn;

  /// Bu kanıtın puana katkısı.
  final int score;

  /// Ham veri (banner metni, ONVIF model adı vb.).
  final String? detail;

  Map<String, dynamic> toMap() => {
    'reason': reason,
    'reasonEn': ?reasonEn,
    'score': score,
    if (detail != null) 'detail': detail,
  };

  factory ClassificationEvidence.fromMap(Map<String, dynamic> map) {
    return ClassificationEvidence(
      reason: map['reason'] as String? ?? '',
      reasonEn: map['reasonEn'] as String?,
      score: map['score'] as int? ?? 0,
      detail: map['detail'] as String?,
    );
  }
}

/// Bir cihazın sınıflandırma sonucu.
@immutable
class DeviceClassification {
  const DeviceClassification({
    required this.deviceClass,
    required this.score,
    required this.evidence,
    this.model,
  });

  static const unknown = DeviceClassification(
    deviceClass: DeviceClass.unknown,
    score: 0,
    evidence: [],
  );

  final DeviceClass deviceClass;

  /// 0–100 arası toplam puan.
  final int score;

  /// Puana katkıda bulunan kanıtlar; en yüksek puanlı önce.
  final List<ClassificationEvidence> evidence;

  /// Protokol yanıtından okunabilmişse cihaz modeli
  /// ("DS-2CD2143G0-I", "Cisco IE-2000").
  final String? model;

  ClassificationConfidence get confidence =>
      ClassificationConfidenceMeta.fromScore(score);

  bool get isUnknown => deviceClass == DeviceClass.unknown || score < 20;

  /// Gösterilecek ve sayılacak tür: puanı yetmeyen tahmin "tanınmayan"dır.
  ///
  /// [deviceClass] ham tahmini taşır; sayaç ve filtre onu kullanınca listede
  /// "tanınmayan" görünen cihaz özette "telefon" diye sayılıyordu.
  DeviceClass get shownClass => isUnknown ? DeviceClass.unknown : deviceClass;

  DeviceClassification copyWith({
    DeviceClass? deviceClass,
    int? score,
    List<ClassificationEvidence>? evidence,
    String? model,
  }) {
    return DeviceClassification(
      deviceClass: deviceClass ?? this.deviceClass,
      score: score ?? this.score,
      evidence: evidence ?? this.evidence,
      model: model ?? this.model,
    );
  }

  Map<String, dynamic> toMap() => {
    'class': deviceClass.id,
    'score': score,
    'model': model,
    'evidence': evidence.map((e) => e.toMap()).toList(),
  };

  factory DeviceClassification.fromMap(Map<String, dynamic> map) {
    return DeviceClassification(
      deviceClass: DeviceClassMeta.fromId(map['class'] as String? ?? 'unknown'),
      score: map['score'] as int? ?? 0,
      model: map['model'] as String?,
      evidence: (map['evidence'] as List? ?? const [])
          .map(
            (e) => ClassificationEvidence.fromMap(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
    );
  }
}
