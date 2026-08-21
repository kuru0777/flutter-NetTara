import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog_service.dart';

void main() {
  String catalogJson(int version, List<String> ids) => jsonEncode({
    'version': version,
    'classes':
        ids
            .map(
              (id) => {
                'id': id,
                'rules': [
                  {
                    'type': 'portAny',
                    'values': [80],
                    'score': 10,
                    'reason': 'x',
                  },
                ],
              },
            )
            .toList(),
  });

  FingerprintCatalog cat(int version, List<String> ids) =>
      FingerprintCatalog.parse(catalogJson(version, ids));

  // Ürünün ana kullanım senaryosu; kabul için gerekli çekirdek sınıflar.
  const core = ['ip_camera', 'managed_switch'];

  group('FingerprintCatalogService.shouldAccept', () {
    test('daha yüksek sürümlü ve çekirdek sınıflı kataloğu kabul eder', () {
      expect(FingerprintCatalogService.shouldAccept(cat(2, core), 1), isTrue);
    });

    test('daha zengin ve yeni katalog kabul edilir', () {
      expect(
        FingerprintCatalogService.shouldAccept(
          cat(3, [...core, 'printer', 'nas']),
          2,
        ),
        isTrue,
      );
    });

    test('aynı veya düşük sürümü reddeder (downgrade koruması)', () {
      expect(FingerprintCatalogService.shouldAccept(cat(1, core), 1), isFalse);
      expect(FingerprintCatalogService.shouldAccept(cat(1, core), 2), isFalse);
    });

    test('boş ya da bozuk kataloğu reddeder', () {
      expect(
        FingerprintCatalogService.shouldAccept(FingerprintCatalog.empty, 0),
        isFalse,
      );
      // Bozuk JSON → boş katalog → reddedilir (istisna fırlatmaz).
      expect(
        FingerprintCatalogService.shouldAccept(
          FingerprintCatalog.parse('{bozuk json'),
          0,
        ),
        isFalse,
      );
    });

    test('çekirdek sınıf (kamera/switch) eksikse reddeder', () {
      expect(
        FingerprintCatalogService.shouldAccept(cat(9, ['ip_camera']), 1),
        isFalse,
      );
      expect(
        FingerprintCatalogService.shouldAccept(cat(9, ['managed_switch']), 1),
        isFalse,
      );
      expect(
        FingerprintCatalogService.shouldAccept(cat(9, ['printer']), 1),
        isFalse,
      );
    });
  });

  group('katalog sürüm alanı türden bağımsız okunur', () {
    // Uzaktan gelen JSON'da version int/ondalık/string olabilir; `as int`
    // cast'i throttle'ı kırıp tüm güncellemeleri bloklardı.
    int parsedVersion(Object version) =>
        FingerprintCatalog.parse(
          jsonEncode({
            'version': version,
            'classes': [
              {
                'id': 'ip_camera',
                'rules': [
                  {
                    'type': 'portAny',
                    'values': [80],
                    'score': 10,
                    'reason': 'x',
                  },
                ],
              },
            ],
          }),
        ).version;

    test('int, ondalık ve string sürümler çözülür', () {
      expect(parsedVersion(10), 10);
      expect(parsedVersion(10.0), 10);
      expect(parsedVersion('7'), 7);
    });

    test('geçersiz sürüm istisna fırlatmadan 0 olur', () {
      expect(parsedVersion('abc'), 0);
      expect(parsedVersion(true), 0);
    });
  });
}
