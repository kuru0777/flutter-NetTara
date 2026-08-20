import 'package:flutter/foundation.dart';

/// Bir cihazın IP adresi tahsis biçimi hakkındaki değerlendirme.
enum IpAddressType {
  /// Gözlem süresi boyunca hep aynı IP'de görüldü.
  static,

  /// IP adresi değişiyor.
  dynamic,

  /// Karar verecek kadar veri yok.
  unknown,
}

extension IpAddressTypeLabel on IpAddressType {
  String get label {
    switch (this) {
      case IpAddressType.static:
        return 'Statik';
      case IpAddressType.dynamic:
        return 'Dinamik';
      case IpAddressType.unknown:
        return 'Belirsiz';
    }
  }
}

/// Değerlendirmenin ne kadar güvenilir olduğu.
enum IpTypeConfidence { low, medium, high }

extension IpTypeConfidenceLabel on IpTypeConfidence {
  String get label {
    switch (this) {
      case IpTypeConfidence.low:
        return 'Düşük güven';
      case IpTypeConfidence.medium:
        return 'Orta güven';
      case IpTypeConfidence.high:
        return 'Yüksek güven';
    }
  }
}

@immutable
class IpHistory {
  const IpHistory({
    required this.macAddress,
    required this.vendor,
    required this.ipRecords,
    required this.type,
    required this.confidence,
    required this.observationWindow,
    this.hostname,
    this.label,
  });

  final String macAddress;
  final String vendor;

  /// En yeniden en eskiye sıralı IP kayıtları.
  final List<IpInfo> ipRecords;

  final IpAddressType type;
  final IpTypeConfidence confidence;

  /// İlk ve son gözlem arasındaki süre.
  final Duration observationWindow;

  final String? hostname;
  final String? label;

  /// Şu anda geçerli olan (en son görülen) IP.
  String? get currentIp => ipRecords.isEmpty ? null : ipRecords.first.ip;

  /// Cihazın kaç farklı IP aldığı.
  int get distinctIpCount => ipRecords.map((r) => r.ip).toSet().length;

  DateTime? get firstSeen =>
      ipRecords.isEmpty
          ? null
          : ipRecords
              .map((r) => r.firstSeen)
              .reduce((a, b) => a.isBefore(b) ? a : b);

  DateTime? get lastSeen => ipRecords.isEmpty ? null : ipRecords.first.lastSeen;

  String get displayName {
    if (label != null && label!.trim().isNotEmpty) return label!;
    if (hostname != null && hostname!.trim().isNotEmpty) return hostname!;
    return vendor;
  }

  factory IpHistory.fromMap(String mac, Map<String, dynamic> map) {
    final records =
        (map['records'] as List? ?? const [])
            .map((e) => IpInfo.fromMap(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

    final assessment = IpTypeAssessment.evaluate(records);

    return IpHistory(
      macAddress: mac,
      vendor: map['vendor'] as String? ?? 'Bilinmiyor',
      ipRecords: records,
      type: assessment.type,
      confidence: assessment.confidence,
      observationWindow: assessment.observationWindow,
      hostname: map['hostname'] as String?,
      label: map['label'] as String?,
    );
  }
}

/// IP kayıtlarından statik/dinamik değerlendirmesi üretir.
///
/// Eski kural şuydu: *"birden fazla IP görüldüyse dinamik"*. Bu iki yönde
/// de yanılıyordu:
/// * DHCP rezervasyonu olan bir cihaz hep aynı IP'yi aldığı için "statik"
///   görünüyordu — oysa rezervasyon kaldırılırsa IP'si değişir.
/// * Aylar önce bir kez IP değiştirmiş cihaz sonsuza kadar "dinamik"
///   kalıyordu.
///
/// Yeni değerlendirme gözlem penceresini ve son dönemdeki davranışı dikkate
/// alır.
@immutable
class IpTypeAssessment {
  const IpTypeAssessment({
    required this.type,
    required this.confidence,
    required this.observationWindow,
  });

  final IpAddressType type;
  final IpTypeConfidence confidence;
  final Duration observationWindow;

  /// Son dönem değerlendirmesinde dikkate alınan pencere.
  static const recentWindow = Duration(days: 14);

  /// Güvenilir bir "statik" kararı için gereken minimum gözlem süresi.
  static const minWindowForStatic = Duration(days: 3);

  static IpTypeAssessment evaluate(List<IpInfo> records) {
    if (records.isEmpty) {
      return const IpTypeAssessment(
        type: IpAddressType.unknown,
        confidence: IpTypeConfidence.low,
        observationWindow: Duration.zero,
      );
    }

    final firstSeen = records
        .map((r) => r.firstSeen)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final lastSeen = records
        .map((r) => r.lastSeen)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final window = lastSeen.difference(firstSeen);

    final distinctIps = records.map((r) => r.ip).toSet();

    // Son dönemde birden fazla IP kullanıldıysa cihaz kesinlikle dinamiktir.
    final recentCutoff = lastSeen.subtract(recentWindow);
    final recentIps =
        records
            .where((r) => r.lastSeen.isAfter(recentCutoff))
            .map((r) => r.ip)
            .toSet();

    if (recentIps.length > 1) {
      return IpTypeAssessment(
        type: IpAddressType.dynamic,
        confidence: IpTypeConfidence.high,
        observationWindow: window,
      );
    }

    if (distinctIps.length > 1) {
      // Geçmişte değişmiş ama son dönemde sabit. Muhtemelen DHCP
      // rezervasyonu eklendi ya da statiğe alındı.
      return IpTypeAssessment(
        type: IpAddressType.static,
        confidence: IpTypeConfidence.low,
        observationWindow: window,
      );
    }

    // Tek IP görülmüş. Ne kadar uzun süredir izlendiğine bağlı olarak
    // "statik" kararının güveni değişir.
    final totalObservations = records.fold<int>(
      0,
      (sum, r) => sum + r.observationCount,
    );

    if (window < minWindowForStatic || totalObservations < 3) {
      return IpTypeAssessment(
        type: IpAddressType.unknown,
        confidence: IpTypeConfidence.low,
        observationWindow: window,
      );
    }

    return IpTypeAssessment(
      type: IpAddressType.static,
      confidence:
          window > const Duration(days: 30)
              ? IpTypeConfidence.high
              : IpTypeConfidence.medium,
      observationWindow: window,
    );
  }
}

/// Bir MAC adresinin belirli bir IP'de görüldüğü dönem.
@immutable
class IpInfo {
  const IpInfo({
    required this.ip,
    required this.lastSeen,
    DateTime? firstSeen,
    this.observationCount = 1,
  }) : _firstSeen = firstSeen;

  final String ip;
  final DateTime lastSeen;
  final DateTime? _firstSeen;

  /// Bu IP'de kaç taramada görüldüğü.
  ///
  /// "Tek seferlik gözlem" ile "yüz kez doğrulanmış gözlem" arasındaki
  /// farkı ayırt etmek için kullanılır.
  final int observationCount;

  /// Bu IP'de ilk görüldüğü an. Eski kayıtlarda yoksa [lastSeen] varsayılır.
  DateTime get firstSeen => _firstSeen ?? lastSeen;

  Map<String, dynamic> toMap() {
    return {
      'ip': ip,
      'lastSeen': lastSeen.toIso8601String(),
      'firstSeen': firstSeen.toIso8601String(),
      'observationCount': observationCount,
    };
  }

  factory IpInfo.fromMap(Map<String, dynamic> map) {
    final lastSeen = DateTime.parse(map['lastSeen'] as String);
    final rawFirstSeen = map['firstSeen'] as String?;
    return IpInfo(
      ip: map['ip'] as String,
      lastSeen: lastSeen,
      firstSeen:
          rawFirstSeen == null ? lastSeen : DateTime.tryParse(rawFirstSeen),
      observationCount: map['observationCount'] as int? ?? 1,
    );
  }

  IpInfo copyWith({
    DateTime? lastSeen,
    DateTime? firstSeen,
    int? observationCount,
  }) {
    return IpInfo(
      ip: ip,
      lastSeen: lastSeen ?? this.lastSeen,
      firstSeen: firstSeen ?? this.firstSeen,
      observationCount: observationCount ?? this.observationCount,
    );
  }
}
