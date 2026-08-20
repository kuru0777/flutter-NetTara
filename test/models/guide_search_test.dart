import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/guide.dart';

void main() {
  const guide = Guide(
    id: 'camera',
    title: 'IP Kamera Bulma',
    subtitle: 'Test kılavuzu',
    sections: [
      GuideSection(
        id: 'discovery',
        title: 'Kamerayı Bulma',
        steps: [
          GuideStep(
            id: 'onvif',
            title: 'ONVIF taraması',
            body: 'Kameralar kendini tanıtır.',
            tip: 'Multicast gerekir.',
          ),
          GuideStep(
            id: 'ports',
            title: 'Port taraması',
            body: 'RTSP portu 554 aranır.',
          ),
        ],
      ),
      GuideSection(
        id: 'verify',
        title: 'Doğrulama',
        steps: [
          GuideStep(
            id: 'rtsp',
            title: 'Akış kontrolü',
            body: 'VLC ile açın.',
            expectedResult: 'Canlı görüntü gelir.',
          ),
        ],
      ),
    ],
  );

  group('Kılavuz araması', () {
    test('boş sorgu tüm bölümleri döndürür', () {
      expect(guide.filteredSections(''), hasLength(2));
      expect(guide.filteredSections('   '), hasLength(2));
    });

    test('adım gövdesinde arar', () {
      final result = guide.filteredSections('554');

      expect(result, hasLength(1));
      expect(result.single.steps.single.id, 'ports');
    });

    test('adım başlığında arar', () {
      final result = guide.filteredSections('ONVIF');

      expect(result.single.steps.single.id, 'onvif');
    });

    test('ipucu alanında arar', () {
      final result = guide.filteredSections('multicast');

      expect(result.single.steps.single.id, 'onvif');
    });

    test('beklenen sonuç alanında arar', () {
      final result = guide.filteredSections('canlı görüntü');

      expect(result.single.steps.single.id, 'rtsp');
    });

    test('büyük/küçük harf duyarsız', () {
      expect(guide.filteredSections('rtsp'), isNotEmpty);
      expect(guide.filteredSections('RTSP'), isNotEmpty);
    });

    test('bölüm başlığı eşleşirse tüm adımları döner', () {
      // "Bulma" bölüm başlığında; iki adımı da korunmalı.
      final result = guide.filteredSections('Bulma');

      expect(result, hasLength(1));
      expect(result.single.steps, hasLength(2));
    });

    test('eşleşme yoksa boş liste', () {
      expect(guide.filteredSections('bulunmayan kelime'), isEmpty);
    });

    test('yalnızca eşleşen adımlar korunur', () {
      // "ONVIF" yalnızca ilk adımda; ikinci adım süzülmeli.
      final result = guide.filteredSections('tanıtır');

      expect(result.single.steps, hasLength(1));
      expect(result.single.steps.single.id, 'onvif');
    });
  });
}
