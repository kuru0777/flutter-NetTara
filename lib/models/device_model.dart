import 'package:flutter/foundation.dart';

import 'device_class.dart';

/// Üreticisi bulunamayan cihazların kayıtlardaki işareti.
///
/// Eski veritabanı kayıtlarıyla uyum için sabit kalır; ekranda dile göre
/// gösterilir, bu metin kullanıcıya hiç yazılmaz.
const kUnknownVendor = 'Bilinmiyor';

/// ARP tablosundan okunan adres tahsis tipi.
///
/// Bu, cihazın DHCP mi statik IP mi kullandığını *kesin* olarak söylemez;
/// yalnızca işletim sisteminin ARP girdisini nasıl tuttuğunu belirtir.
/// Gerçek statik/dinamik analizi için [IpHistory] kullanılır.
enum ArpEntryType { dynamic, static, unknown }

/// Bir cihazın açık portlarına bakılarak hesaplanan kaba risk seviyesi.
enum RiskLevel { none, low, medium, high }

@immutable
class Device {
  const Device({
    required this.ip,
    required this.mac,
    required this.vendor,
    required this.arpType,
    this.openPorts = const [],
    this.hostname,
    this.label,
    this.note,
    this.firstSeen,
    this.lastSeen,
    this.isOnline = true,
    this.responseTimeMs,
    this.classification = DeviceClassification.unknown,
  });

  final String ip;
  final String mac;
  final String vendor;

  /// ARP tablosundaki girdi tipi (Windows'ta `dynamic`/`static` sütunu).
  final ArpEntryType arpType;

  final List<int> openPorts;

  /// Ters DNS / mDNS ile çözümlenen ağ adı. Çözümlenemezse null.
  final String? hostname;

  /// Kullanıcının cihaza verdiği isim ("Kamera 1 - Giriş Kapısı").
  final String? label;

  /// Kullanıcı notu (kurulum tarihi, kablo etiketi vb.).
  final String? note;

  /// Cihazın ilk kez görüldüğü an (geçmişten doldurulur).
  final DateTime? firstSeen;

  /// Cihazın en son görüldüğü an.
  final DateTime? lastSeen;

  /// Bu tarama turunda yanıt verdi mi. Geçmişten gelen ama artık
  /// yanıt vermeyen cihazlar için false olur.
  final bool isOnline;

  /// Keşif probe'unun yanıt süresi (ms). Ölçülemezse null.
  final int? responseTimeMs;

  /// Parmak izi kataloğuna göre cihaz sınıfı ve güven seviyesi.
  final DeviceClassification classification;

  bool get hasKnownVendor =>
      vendor.trim().isNotEmpty && vendor != kUnknownVendor;

  Device copyWith({
    String? ip,
    String? mac,
    String? vendor,
    ArpEntryType? arpType,
    List<int>? openPorts,
    String? hostname,
    String? label,
    String? note,
    DateTime? firstSeen,
    DateTime? lastSeen,
    bool? isOnline,
    int? responseTimeMs,
    DeviceClassification? classification,
  }) {
    return Device(
      ip: ip ?? this.ip,
      mac: mac ?? this.mac,
      vendor: vendor ?? this.vendor,
      arpType: arpType ?? this.arpType,
      openPorts: openPorts ?? this.openPorts,
      hostname: hostname ?? this.hostname,
      label: label ?? this.label,
      note: note ?? this.note,
      firstSeen: firstSeen ?? this.firstSeen,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
      responseTimeMs: responseTimeMs ?? this.responseTimeMs,
      classification: classification ?? this.classification,
    );
  }

  /// Etiketi ve notu değiştirir; boş metin siler.
  ///
  /// [copyWith] null'ı "değiştirme" saydığı için silme onunla yapılamaz.
  Device withLabel({String? label, String? note}) {
    String? clean(String? value) {
      final trimmed = value?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    }

    return Device(
      ip: ip,
      mac: mac,
      vendor: vendor,
      arpType: arpType,
      openPorts: openPorts,
      hostname: hostname,
      label: clean(label),
      note: clean(note),
      firstSeen: firstSeen,
      lastSeen: lastSeen,
      isOnline: isOnline,
      responseTimeMs: responseTimeMs,
      classification: classification,
    );
  }

  /// MAC adresini karşılaştırma için normalize eder (ayraçsız, büyük harf).
  String get normalizedMac => mac.replaceAll(RegExp(r'[:-]'), '').toUpperCase();

  /// Ekranda görünen her alan karşılaştırılır. Yalnız adres ve portlara
  /// bakınca türü sonradan bulunan cihaz "aynı" sayılıyor, ekran eski
  /// halinde kalıyordu.
  @override
  bool operator ==(Object other) =>
      other is Device &&
      other.normalizedMac == normalizedMac &&
      other.ip == ip &&
      other.vendor == vendor &&
      other.hostname == hostname &&
      other.label == label &&
      other.note == note &&
      other.isOnline == isOnline &&
      other.responseTimeMs == responseTimeMs &&
      other.lastSeen == lastSeen &&
      other.classification.deviceClass == classification.deviceClass &&
      other.classification.score == classification.score &&
      other.classification.model == classification.model &&
      listEquals(other.openPorts, openPorts);

  @override
  int get hashCode => Object.hash(normalizedMac, ip, Object.hashAll(openPorts));
}

enum ScanType { simple, advanced, extreme }

/// Sembast'a yazma / okuma dönüşümleri.
///
/// Eski sürümlerde `type` alanı String olarak ('dynamic'/'static') saklanıyordu;
/// [fromMap] geriye dönük uyumluluk için bu formatı da okur.
class SerializableDevice {
  const SerializableDevice._();

  static Map<String, dynamic> toMap(Device device) {
    return {
      'ip': device.ip,
      'mac': device.mac,
      'vendor': device.vendor,
      'type': device.arpType.name,
      'openPorts': device.openPorts,
      'hostname': device.hostname,
      'label': device.label,
      'note': device.note,
      'firstSeen': device.firstSeen?.toIso8601String(),
      'lastSeen': device.lastSeen?.toIso8601String(),
      'isOnline': device.isOnline,
      'responseTimeMs': device.responseTimeMs,
      'classification': device.classification.toMap(),
    };
  }

  static Device fromMap(Map<String, dynamic> map) {
    return Device(
      ip: map['ip'] as String? ?? '',
      mac: map['mac'] as String? ?? '',
      vendor: map['vendor'] as String? ?? kUnknownVendor,
      arpType: _parseArpType(map['type']),
      openPorts:
          (map['openPorts'] as List?)?.map((e) => e as int).toList() ??
          const [],
      hostname: map['hostname'] as String?,
      label: map['label'] as String?,
      note: map['note'] as String?,
      firstSeen: _parseDate(map['firstSeen']),
      lastSeen: _parseDate(map['lastSeen']),
      isOnline: map['isOnline'] as bool? ?? true,
      responseTimeMs: map['responseTimeMs'] as int?,
      classification: _parseClassification(map['classification']),
    );
  }

  static ArpEntryType _parseArpType(Object? raw) {
    if (raw is! String) return ArpEntryType.unknown;
    switch (raw.toLowerCase()) {
      case 'dynamic':
        return ArpEntryType.dynamic;
      case 'static':
        return ArpEntryType.static;
      default:
        return ArpEntryType.unknown;
    }
  }

  /// Eski kayıtlarda sınıflandırma alanı bulunmaz.
  static DeviceClassification _parseClassification(Object? raw) {
    if (raw is! Map) return DeviceClassification.unknown;
    return DeviceClassification.fromMap(Map<String, dynamic>.from(raw));
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}
