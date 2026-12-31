import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/models/poe_calculator.dart';

void main() {
  const calculator = PoeCalculator();
  final t = AppLocalizationsTr();

  PoeBudgetResult calc(List<PoeLoad> loads, double budget) =>
      calculator.calculate(loads: loads, switchBudgetWatts: budget);

  PoeLoad load(PoeCamera camera, int count) =>
      PoeLoad(camera: camera, count: count);

  group('PoE bütçe hesabı', () {
    test('toplam yükü doğru hesaplar', () {
      final result = calc([
        load(PoeCamera.fixed, 4),
        load(PoeCamera.infrared, 2),
      ], 65);

      // 4*7 + 2*12 = 28 + 24 = 52
      expect(result.totalLoadWatts, 52);
    });

    test('güvenli sınır bütçenin %80\'idir', () {
      final result = calc([load(PoeCamera.fixed, 1)], 100);

      expect(result.usableBudgetWatts, 80);
    });

    test('yük güvenli sınırın altındaysa "yeterli"', () {
      // 4 sabit kamera = 28 W, 65 W switch'in %80'i = 52 W.
      final result = calc([load(PoeCamera.fixed, 4)], 65);

      expect(result.status, PoeBudgetStatus.ok);
      expect(result.fitsWithinHeadroom, isTrue);
    });

    test('yük %80 ile ham bütçe arasındaysa "sınırda"', () {
      // 55 W yük, 65 W bütçe → güvenli sınır 52 W'ı aşıyor ama 65 W'ı değil.
      final result = calc([
        load(PoeCamera.ptz, 1),
        load(PoeCamera.heated, 1),
      ], 65);

      expect(result.status, PoeBudgetStatus.tight);
      expect(result.fitsWithinHeadroom, isFalse);
      expect(result.exceedsRawBudget, isFalse);
    });

    test('yük ham bütçeyi aşıyorsa "yetersiz"', () {
      // 8 IR kamera = 96 W, 65 W bütçeyi aşıyor.
      final result = calc([load(PoeCamera.infrared, 8)], 65);

      expect(result.status, PoeBudgetStatus.overBudget);
      expect(result.exceedsRawBudget, isTrue);
    });

    test('kalan güç negatif olabilir', () {
      final result = calc([load(PoeCamera.infrared, 10)], 65);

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
        expect(status.labelOf(t), isNotEmpty);
        expect(status.adviceOf(t), isNotEmpty);
      }
    });

    test('sınır durumu: yük tam güvenli sınırda', () {
      // 48 W yük, 60 W switch'in güvenli sınırı tam 48 W.
      final result = calc([load(PoeCamera.infrared, 4)], 60);

      expect(result.fitsWithinHeadroom, isTrue);
      expect(result.status, PoeBudgetStatus.ok);
    });
  });

  group('Kamera tipleri', () {
    test('her tip güç çeker ve adı vardır', () {
      for (final camera in PoeCamera.values) {
        expect(camera.watts, greaterThan(0));
        expect(camera.labelOf(t), isNotEmpty);
      }
    });

    test('PTZ sabit kameradan fazla güç çeker', () {
      expect(PoeCamera.ptz.watts, greaterThan(PoeCamera.fixed.watts));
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
