import 'package:flutter/foundation.dart';

/// PoE (Power over Ethernet) standartları ve tipik güç tüketimleri.
///
/// Kamera kılavuzu PoE bütçesini kontrol etmeyi anlatıyor; bu hesaplayıcı
/// o kontrolü sayısal hale getirir. Amaç, switch'in PoE bütçesinin
/// kameraları besleyip beslemeyeceğini kurulumdan önce görmek.
enum PoeClass {
  af('802.3af (PoE)', 15.4, 12.95),
  at('802.3at (PoE+)', 30.0, 25.5),
  bt60('802.3bt Tip 3 (PoE++)', 60.0, 51.0),
  bt90('802.3bt Tip 4 (PoE++)', 90.0, 71.0);

  const PoeClass(this.label, this.portWatts, this.deviceWatts);

  /// Standardın okunabilir adı.
  final String label;

  /// Standardın port başına sağladığı güç (switch tarafı).
  final double portWatts;

  /// Kablo kaybından sonra cihaza ulaşan güç.
  final double deviceWatts;
}

/// Tek bir PoE yükü kalemi (ör. "4 × sabit kamera").
@immutable
class PoeLoad {
  const PoeLoad({
    required this.label,
    required this.count,
    required this.wattsEach,
  });

  final String label;
  final int count;
  final double wattsEach;

  double get totalWatts => count * wattsEach;

  PoeLoad copyWith({String? label, int? count, double? wattsEach}) {
    return PoeLoad(
      label: label ?? this.label,
      count: count ?? this.count,
      wattsEach: wattsEach ?? this.wattsEach,
    );
  }
}

/// Sahada sık karşılaşılan kamera tiplerinin tipik güç tüketimleri.
///
/// Kesin değer üreticiye göre değişir; bunlar planlama için güvenli
/// üst-orta tahminlerdir.
class PoePresets {
  PoePresets._();

  static const List<PoeLoad> cameraTypes = [
    PoeLoad(label: 'Sabit kamera (bullet/dome)', count: 1, wattsEach: 7),
    PoeLoad(label: 'IR gece görüşlü kamera', count: 1, wattsEach: 12),
    PoeLoad(label: 'PTZ / motorlu kamera', count: 1, wattsEach: 25),
    PoeLoad(label: 'Isıtıcılı dış mekan kamerası', count: 1, wattsEach: 30),
  ];
}

/// PoE bütçe hesaplama sonucu.
@immutable
class PoeBudgetResult {
  const PoeBudgetResult({
    required this.totalLoadWatts,
    required this.switchBudgetWatts,
    required this.headroomFactor,
  });

  /// Tüm cihazların toplam tüketimi.
  final double totalLoadWatts;

  /// Switch'in bildirdiği toplam PoE bütçesi.
  final double switchBudgetWatts;

  /// Bütçenin ne kadarının kullanılmadan bırakılması istendiği.
  ///
  /// 0.8 → bütçenin en fazla %80'i kullanılmalı. Güç kaynakları sürekli
  /// tepe yükte çalıştırılmaz; kablo kaybı ve açılış akımı için pay bırakılır.
  final double headroomFactor;

  /// Emniyet payı düşülmüş kullanılabilir güç.
  double get usableBudgetWatts => switchBudgetWatts * headroomFactor;

  /// Yükün kullanılabilir bütçeye oranı (1.0 = tam sınırda).
  double get utilization =>
      usableBudgetWatts <= 0
          ? double.infinity
          : totalLoadWatts / usableBudgetWatts;

  /// Emniyet payı içinde kalıyor mu.
  bool get fitsWithinHeadroom => totalLoadWatts <= usableBudgetWatts;

  /// Ham bütçeyi aşıyor mu (bu durumda kesinlikle çalışmaz).
  bool get exceedsRawBudget => totalLoadWatts > switchBudgetWatts;

  /// Kalan kullanılabilir güç (negatif olabilir).
  double get remainingWatts => usableBudgetWatts - totalLoadWatts;

  PoeBudgetStatus get status {
    if (exceedsRawBudget) return PoeBudgetStatus.overBudget;
    if (!fitsWithinHeadroom) return PoeBudgetStatus.tight;
    return PoeBudgetStatus.ok;
  }
}

enum PoeBudgetStatus { ok, tight, overBudget }

extension PoeBudgetStatusMeta on PoeBudgetStatus {
  String get label {
    switch (this) {
      case PoeBudgetStatus.ok:
        return 'Bütçe yeterli';
      case PoeBudgetStatus.tight:
        return 'Sınırda — emniyet payı yok';
      case PoeBudgetStatus.overBudget:
        return 'Bütçe yetersiz';
    }
  }

  String get advice {
    switch (this) {
      case PoeBudgetStatus.ok:
        return 'Kameralar bu switch ile güvenle beslenebilir.';
      case PoeBudgetStatus.tight:
        return 'Toplam yük bütçenin %80\'ini aşıyor. Kameralar açılış '
            'anında veya IR devreye girince güç dalgalanması yaşayabilir. '
            'Bir üst model switch veya ek PoE enjektör önerilir.';
      case PoeBudgetStatus.overBudget:
        return 'Toplam yük switch bütçesini aşıyor. Kameralar bir görünüp '
            'bir kaybolur. Yükü iki switch\'e bölün veya daha yüksek '
            'bütçeli bir switch kullanın.';
    }
  }
}

/// PoE bütçe hesaplayıcısı.
class PoeCalculator {
  const PoeCalculator({this.headroomFactor = 0.8});

  /// Bütçenin güvenle kullanılabilir oranı. Varsayılan %80.
  final double headroomFactor;

  PoeBudgetResult calculate({
    required List<PoeLoad> loads,
    required double switchBudgetWatts,
  }) {
    final total = loads.fold<double>(0, (sum, load) => sum + load.totalWatts);
    return PoeBudgetResult(
      totalLoadWatts: total,
      switchBudgetWatts: switchBudgetWatts,
      headroomFactor: headroomFactor,
    );
  }
}
