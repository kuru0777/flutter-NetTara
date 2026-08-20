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

  String get label {
    switch (this) {
      case DeviceClass.ipCamera:
        return 'IP Kamera';
      case DeviceClass.nvr:
        return 'Kayıt Cihazı (NVR/DVR)';
      case DeviceClass.managedSwitch:
        return 'Yönetilebilir Switch';
      case DeviceClass.router:
        return 'Router / Modem';
      case DeviceClass.accessPoint:
        return 'Kablosuz Erişim Noktası';
      case DeviceClass.printer:
        return 'Yazıcı';
      case DeviceClass.nas:
        return 'Depolama (NAS)';
      case DeviceClass.voipPhone:
        return 'IP Telefon';
      case DeviceClass.computer:
        return 'Bilgisayar';
      case DeviceClass.mobileDevice:
        return 'Mobil Cihaz';
      case DeviceClass.mediaDevice:
        return 'Medya Cihazı';
      case DeviceClass.smartHome:
        return 'Akıllı Ev Cihazı';
      case DeviceClass.ups:
        return 'Kesintisiz Güç Kaynağı';
      case DeviceClass.industrial:
        return 'Endüstriyel Cihaz';
      case DeviceClass.virtualMachine:
        return 'Sanal Makine';
      case DeviceClass.unknown:
        return 'Bilinmeyen Cihaz';
    }
  }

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
  String get label {
    switch (this) {
      case ClassificationConfidence.none:
        return 'Belirsiz';
      case ClassificationConfidence.low:
        return 'Olası';
      case ClassificationConfidence.medium:
        return 'Muhtemel';
      case ClassificationConfidence.high:
        return 'Yüksek olasılık';
      case ClassificationConfidence.confirmed:
        return 'Doğrulandı';
    }
  }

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
    this.detail,
  });

  /// Kullanıcıya gösterilecek gerekçe ("RTSP portu (554) açık").
  final String reason;

  /// Bu kanıtın puana katkısı.
  final int score;

  /// Ham veri (banner metni, ONVIF model adı vb.).
  final String? detail;

  Map<String, dynamic> toMap() => {
    'reason': reason,
    'score': score,
    if (detail != null) 'detail': detail,
  };

  factory ClassificationEvidence.fromMap(Map<String, dynamic> map) {
    return ClassificationEvidence(
      reason: map['reason'] as String? ?? '',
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

  /// Kullanıcıya tek satırlık özet.
  String get summary =>
      isUnknown
          ? DeviceClass.unknown.label
          : '${deviceClass.label} · ${confidence.label}';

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
      evidence:
          (map['evidence'] as List? ?? const [])
              .map(
                (e) => ClassificationEvidence.fromMap(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList(),
    );
  }
}
