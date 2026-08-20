import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/poe_calculator.dart';

void main() {
  const calculator = PoeCalculator();

  PoeBudgetResult calc(List<PoeLoad> loads, double budget) =>
      calculator.calculate(loads: loads, switchBudgetWatts: budget);

  PoeLoad camera(int count, double watts) =>
      PoeLoad(label: 'Kamera', count: count, wattsEach: watts);

  group('PoE bütçe hesabı', () {
    test('toplam yükü doğru hesaplar', () {
      final result = calc([camera(4, 7), camera(2, 12)], 65);

      // 4*7 + 2*12 = 28 + 24 = 52
      expect(result.totalLoadWatts, 52);
    });

    test('güvenli sınır bütçenin %80\'idir', () {
      final result = calc([camera(1, 7)], 100);

      expect(result.usableBudgetWatts, 80);
    });

    test('yük güvenli sınırın altındaysa "yeterli"', () {
      // 4 sabit kamera = 28 W, 65 W switch'in %80'i = 52 W.
      final result = calc([camera(4, 7)], 65);

      expect(result.status, PoeBudgetStatus.ok);
      expect(result.fitsWithinHeadroom, isTrue);
    });

    test('yük %80 ile ham bütçe arasındaysa "sınırda"', () {
      // 55 W yük, 65 W bütçe → güvenli sınır 52 W'ı aşıyor ama 65 W'ı değil.
      final result = calc([camera(1, 55)], 65);

      expect(result.status, PoeBudgetStatus.tight);
      expect(result.fitsWithinHeadroom, isFalse);
      expect(result.exceedsRawBudget, isFalse);
    });

    test('yük ham bütçeyi aşıyorsa "yetersiz"', () {
      // 8 IR kamera = 96 W, 65 W bütçeyi aşıyor.
      final result = calc([camera(8, 12)], 65);

      expect(result.status, PoeBudgetStatus.overBudget);
      expect(result.exceedsRawBudget, isTrue);
    });

    test('kalan güç negatif olabilir', () {
      final result = calc([camera(10, 12)], 65);

      // 120 W yük, güvenli sınır 52 W → kalan negatif.
      expect(result.remainingWatts, lessThan(0));
    });

    test('yük yoksa toplam sıfır', () {
      final result = calc([], 65);

      expect(result.totalLoadWatts, 0);
      expect(result.status, PoeBudgetStatus.ok);
    });

    test('her durumun tavsiye metni var', () {
      for (final status in PoeBudgetStatus.values) {
        expect(status.label, isNotEmpty);
        expect(status.advice, isNotEmpty);
      }
    });

    test('sınır durumu: yük tam güvenli sınırda', () {
      // 52 W yük, güvenli sınır tam 52 W.
      final result = calc([camera(1, 52)], 65);

      expect(result.fitsWithinHeadroom, isTrue);
      expect(result.status, PoeBudgetStatus.ok);
    });
  });

  group('Kamera ön ayarları', () {
    test('tüm kamera tipleri pozitif güç taşır', () {
      for (final preset in PoePresets.cameraTypes) {
        expect(preset.wattsEach, greaterThan(0));
        expect(preset.label, isNotEmpty);
      }
    });

    test('PTZ kamera sabit kameradan fazla güç çeker', () {
      final fixed = PoePresets.cameraTypes.first;
      final ptz = PoePresets.cameraTypes.firstWhere(
        (p) => p.label.contains('PTZ'),
      );

      expect(ptz.wattsEach, greaterThan(fixed.wattsEach));
    });
  });

  group('PoE standartları', () {
    test('daha yüksek sınıf daha çok güç sağlar', () {
      expect(PoeClass.at.portWatts, greaterThan(PoeClass.af.portWatts));
      expect(PoeClass.bt90.portWatts, greaterThan(PoeClass.bt60.portWatts));
    });

    test('cihaza ulaşan güç port gücünden düşüktür (kablo kaybı)', () {
      for (final poeClass in PoeClass.values) {
        expect(poeClass.deviceWatts, lessThan(poeClass.portWatts));
      }
    });
  });
}
