import 'package:flutter/foundation.dart';

import '../../models/device_class.dart';
import '../../models/device_model.dart';
import 'fingerprint_catalog.dart';

/// Sınıflandırmaya girdi olan, tarama sırasında toplanmış sinyaller.
///
/// [Device] üzerindeki bilgilere ek olarak protokol probe'larından gelen
/// banner ve doğrulama sonuçlarını taşır.
@immutable
class DeviceSignals {
  const DeviceSignals({
    this.banners = const [],
    this.confirmedProtocols = const {},
    this.model,
    this.software,
    this.hostname,
    this.mac,
    this.possibleMac,
    this.isGateway = false,
  });

  /// HTTP/RTSP/SNMP probe'larından toplanan ham metinler.
  final List<String> banners;

  /// Cihazı doğrulayan protokoller (`onvif`, `snmp_switch`, `mdns_printer`…).
  final Set<String> confirmedProtocols;

  /// Protokol yanıtından okunabilmişse model adı.
  final String? model;

  /// Modeli söylemeyen genel yazılım adı (`lighttpd/1.4`); ancak cihaz
  /// hakkında başka hiçbir şey bilinmiyorsa gösterilir.
  final String? software;

  /// Cihazın kendi söylediği adı (NetBIOS, UPnP ya da mDNS).
  final String? hostname;

  /// Cihazın kendi söylediği MAC adresi.
  final String? mac;

  /// Cihaz kimliğinden çıkarılan MAC; ancak üreticisi biliniyorsa kullanılır.
  final String? possibleMac;

  /// Cihaz ağ geçidi adresinde mi.
  final bool isGateway;

  /// İlk söylenen model geçerlidir: keşif yanıtları web sayfasından önce
  /// toplanır ve ondan güvenilirdir.
  DeviceSignals merge(DeviceSignals other) {
    return DeviceSignals(
      banners: [...banners, ...other.banners],
      confirmedProtocols: {...confirmedProtocols, ...other.confirmedProtocols},
      model: model ?? other.model,
      software: software ?? other.software,
      hostname: hostname ?? other.hostname,
      mac: mac ?? other.mac,
      possibleMac: possibleMac ?? other.possibleMac,
      isGateway: isGateway || other.isGateway,
    );
  }
}

/// Cihazları parmak izi kataloğuna göre sınıflandırır.
///
/// Puanlama **toplamalıdır**: her eşleşen kural puanını ekler. Bu, eski
/// `DeviceIconResolver` mantığındaki "ilk eşleşmede dur" davranışının
/// ürettiği yanlış sınıflandırmaları önler — örneğin 9100 portu açık bir
/// Hikvision cihazı hem kamera hem yazıcı sinyali taşıyorsa, kazanan
/// toplam puanı yüksek olandır, ilk sıradaki değil.
class DeviceClassifier {
  const DeviceClassifier(this._catalog);

  final FingerprintCatalog _catalog;

  /// Puanın üst sınırı. Yalnızca protokol doğrulaması bu değere ulaştırır.
  static const int maxScore = 100;

  bool get isReady => !_catalog.isEmpty;

  /// Tek bir cihazı sınıflandırır.
  DeviceClassification classify(
    Device device, {
    DeviceSignals signals = const DeviceSignals(),
  }) {
    if (_catalog.isEmpty) return DeviceClassification.unknown;

    final vendor = device.vendor.toLowerCase();
    final normalizedMac = device.normalizedMac;
    final hostname = device.hostname?.toLowerCase() ?? '';
    final ports = device.openPorts.toSet();
    final bannerText = signals.banners.join('\n').toLowerCase();

    DeviceClassification? best;

    for (final entry in _catalog.classes) {
      final evidence = <ClassificationEvidence>[];
      var total = 0;

      for (final rule in entry.rules) {
        final matched = _matches(
          rule,
          vendor: vendor,
          normalizedMac: normalizedMac,
          hostname: hostname,
          ports: ports,
          bannerText: bannerText,
          signals: signals,
        );
        if (!matched) continue;

        total += rule.score;
        evidence.add(
          ClassificationEvidence(
            reason: rule.reason,
            reasonEn: rule.reasonEn,
            score: rule.score,
            detail: rule.type == FingerprintRuleType.banner
                ? signals.model
                : null,
          ),
        );
      }

      if (total == 0) continue;

      final capped = total > maxScore ? maxScore : total;
      evidence.sort((a, b) => b.score.compareTo(a.score));

      final candidate = DeviceClassification(
        deviceClass: entry.deviceClass,
        score: capped,
        evidence: List.unmodifiable(evidence),
        model: signals.model,
      );

      if (best == null || candidate.score > best.score) {
        best = candidate;
      }
    }

    if (best != null && !best.isUnknown) return best;
    // Tür çıkmasa da cihazın söylediği ad gösterilir.
    final said = signals.model ?? (hostname.isEmpty ? signals.software : null);
    return said == null
        ? best ?? DeviceClassification.unknown
        : (best ?? DeviceClassification.unknown).copyWith(model: said);
  }

  /// Cihaz listesini toplu sınıflandırır.
  List<Device> classifyAll(
    List<Device> devices, {
    Map<String, DeviceSignals> signalsByIp = const {},
    DeviceSignals? Function(Device device)? signalsOf,
  }) {
    return devices.map((device) {
      final signals =
          signalsOf?.call(device) ??
          signalsByIp[device.ip] ??
          const DeviceSignals();
      final named = device.hostname == null && signals.hostname != null
          ? device.copyWith(hostname: signals.hostname)
          : device;
      return named.copyWith(classification: classify(named, signals: signals));
    }).toList();
  }

  bool _matches(
    FingerprintRule rule, {
    required String vendor,
    required String normalizedMac,
    required String hostname,
    required Set<int> ports,
    required String bannerText,
    required DeviceSignals signals,
  }) {
    switch (rule.type) {
      case FingerprintRuleType.vendor:
        if (vendor.isEmpty || vendor == 'bilinmiyor') return false;
        return rule.values.any(vendor.contains);

      case FingerprintRuleType.oui:
        if (normalizedMac.length < 6) return false;
        final prefix = normalizedMac.substring(0, 6).toLowerCase();
        return rule.values.contains(prefix);

      case FingerprintRuleType.portAny:
        return rule.ports.any(ports.contains);

      case FingerprintRuleType.portAll:
        final required = rule.ports;
        // Boş liste her cihazla eşleşirdi; anlamsız kuralı reddet.
        if (required.isEmpty) return false;
        return required.every(ports.contains);

      case FingerprintRuleType.hostname:
        if (hostname.isEmpty) return false;
        return rule.patterns.any((p) => p.hasMatch(hostname));

      case FingerprintRuleType.banner:
        if (bannerText.isEmpty) return false;
        return rule.patterns.any((p) => p.hasMatch(bannerText));

      case FingerprintRuleType.protocol:
        return rule.values.any(signals.confirmedProtocols.contains);

      case FingerprintRuleType.gateway:
        return signals.isGateway;

      case FingerprintRuleType.noOpenPorts:
        return ports.isEmpty;

      case FingerprintRuleType.randomMac:
        if (ports.isNotEmpty || normalizedMac.length != 12) return false;
        final first = int.tryParse(normalizedMac.substring(0, 2), radix: 16);
        return first != null && first & 0x03 == 0x02;
    }
  }
}
