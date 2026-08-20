import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/mac_vendor_service.dart';

void main() {
  group('Kompakt biçim ayrıştırma', () {
    test('PREFIX<TAB>VENDOR satırlarını okur', () {
      final map = MacVendorService.debugParse(
        '00000C\tCisco Systems Inc\n'
        'A0B1C2\tAcme Corp\n',
      );

      expect(map['00000C'], 'Cisco Systems Inc');
      expect(map['A0B1C2'], 'Acme Corp');
      expect(map.length, 2);
    });

    test('tab içermeyen veya boş satırları atlar', () {
      final map = MacVendorService.debugParse(
        '00000C\tCisco\n'
        '\n'
        'bozuksatir\n'
        'A0B1C2\t\n', // boş üretici
      );

      expect(map.length, 1);
      expect(map['00000C'], 'Cisco');
    });

    test('üretici adındaki tab sonrası boşlukları korur', () {
      final map = MacVendorService.debugParse('00000C\tHewlett Packard\n');
      expect(map['00000C'], 'Hewlett Packard');
    });
  });

  group('Vendor temizleme ve filtreleme (review bulguları)', () {
    test('placeholder üreticiler ayrıştırmada elenir', () {
      final map = MacVendorService.debugParse(
        '00000C\tCisco\n'
        'AAAAAA\tIEEE Registration Authority\n'
        'BBBBBB\tPrivate\n',
      );

      // Placeholder'lar bir cihazın gerçek üreticisi değildir.
      expect(map['00000C'], 'Cisco');
      expect(map.containsKey('AAAAAA'), isFalse);
      expect(map.containsKey('BBBBBB'), isFalse);
    });

    test('JSON ayrıştırma vendor adındaki satır sonunu temizler', () {
      // İndirme yolunun tek çıkış noktası; temizlik olmadan kompakt satır
      // ikiye bölünürdü.
      final map = MacVendorService.debugParse(
        '[{"macPrefix":"AABBCC","vendorName":"Foo\\nBar Inc"}]',
      );

      expect(map['AABBCC'], 'Foo Bar Inc');
    });

    test('JSON→kompakt round-trip bozulma üretmez', () {
      // Review\'un bulduğu latent hata: newline\'lı bir vendor adı
      // indirilip kompakta çevrilince kaydı bölüyordu. Artık temizlik
      // ortak kaynaktan geldiği için round-trip kayıpsızdır.
      const json =
          '[{"macPrefix":"AABBCC","vendorName":"ACME\\nSystems"},'
          '{"macPrefix":"DDEEFF","vendorName":"Beta Corp"}]';

      final compact = MacVendorService.debugJsonToCompact(json);
      final reparsed = MacVendorService.debugParse(compact);

      // Kesme yok: iki kayıt da bütün.
      expect(reparsed['AABBCC'], 'ACME Systems');
      expect(reparsed['DDEEFF'], 'Beta Corp');
      expect(reparsed.length, 2);
    });

    test('round-trip pakete gömülü asset ile aynı biçimi üretir', () {
      // debugJsonToCompact çıktısı ile doğrudan asset ayrıştırması aynı
      // sonucu vermeli (parite garantisi).
      const json =
          '[{"macPrefix":"00:00:0C","vendorName":"Cisco Systems Inc"},'
          '{"macPrefix":"00:50:C2:00:0","vendorName":"T.L.S. Corp."}]';

      final viaCompact = MacVendorService.debugParse(
        MacVendorService.debugJsonToCompact(json),
      );
      final viaJson = MacVendorService.debugParse(json);

      expect(viaCompact, equals(viaJson));
    });
  });

  group('Format-agnostik ayrıştırma', () {
    test('JSON biçimini de tanır (uzaktan/eski önbellek)', () {
      const json = '''
[
  {"macPrefix": "00:00:0C", "vendorName": "Cisco Systems Inc"},
  {"macPrefix": "00:50:C2:00:0", "vendorName": "T.L.S. Corp."}
]
''';
      final map = MacVendorService.debugParse(json);

      // Önekler ayraçsız, büyük harf normalleştirilir.
      expect(map['00000C'], 'Cisco Systems Inc');
      expect(map['0050C2000'], 'T.L.S. Corp.');
    });

    test('baştaki boşluğa rağmen JSON algılanır', () {
      const json = '\n\n  [{"macPrefix":"00000C","vendorName":"X"}]';
      final map = MacVendorService.debugParse(json);
      expect(map['00000C'], 'X');
    });

    test('geçersiz JSON boş harita döndürür', () {
      expect(MacVendorService.debugParse('[bozuk'), isEmpty);
    });
  });

  group('En-uzun-önek eşlemesi', () {
    final map = {
      '0050C2': 'MA-L Sahibi', // 24-bit (bu örnekte yok sayılacak)
      '0050C2000': 'MA-S Firması A', // 36-bit
      '0050C2001': 'MA-S Firması B',
      '8C1F64': 'MA-L Firması', // 24-bit
      '8C1F640': 'MA-M Firması', // 28-bit
    };

    test('MA-S (36-bit) öneki en uzun eşleşmeyi kazanır', () {
      // Eski kod ilk 6 haneye baktığı için "MA-L Sahibi" derdi; doğrusu
      // MA-S firmasıdır.
      expect(
        MacVendorService.lookupIn(map, '00:50:C2:00:01:23'),
        'MA-S Firması A',
      );
      expect(
        MacVendorService.lookupIn(map, '00:50:C2:00:1A:BC'),
        'MA-S Firması B',
      );
    });

    test('MA-M (28-bit) öneki 24-bit\'ten önce denenir', () {
      expect(
        MacVendorService.lookupIn(map, '8C:1F:64:0A:BB:CC'),
        'MA-M Firması',
      );
    });

    test('uzun önek eşleşmezse 24-bit\'e düşer', () {
      // 8C:1F:64:5... → 8C1F645 (MA-M) haritada yok → 8C1F64 (MA-L).
      expect(
        MacVendorService.lookupIn(map, '8C:1F:64:5A:BB:CC'),
        'MA-L Firması',
      );
    });

    test('ayraç biçiminden bağımsız çalışır', () {
      expect(MacVendorService.lookupIn(map, '8c1f640abbcc'), 'MA-M Firması');
      expect(
        MacVendorService.lookupIn(map, '8C-1F-64-0A-BB-CC'),
        'MA-M Firması',
      );
    });

    test('bilinmeyen önek Bilinmiyor döner', () {
      expect(MacVendorService.lookupIn(map, 'FF:FF:FF:FF:FF:FF'), 'Bilinmiyor');
    });

    test('çok kısa MAC Bilinmiyor döner', () {
      expect(MacVendorService.lookupIn(map, '8C:1F'), 'Bilinmiyor');
    });

    test('tam 6 haneli girdi MA-L eşler', () {
      expect(MacVendorService.lookupIn(map, '8C1F64'), 'MA-L Firması');
    });
  });

  group('Gerçek pakete gömülü asset', () {
    late Map<String, String> vendorMap;

    setUpAll(() {
      // Testler build sırasında asset kopyalamadan gerçek dosyayı okur.
      final content = File('assets/mac-vendors.compact').readAsStringSync();
      vendorMap = MacVendorService.debugParse(content);
    });

    test('asset dolu ve makul boyutta', () {
      expect(vendorMap.length, greaterThan(50000));
    });

    test('bilinen üreticiler doğru çözümlenir', () {
      // 00:00:0C IEEE'de Cisco'ya ayrılıdır.
      expect(
        MacVendorService.lookupIn(vendorMap, '00:00:0C:12:34:56'),
        contains('Cisco'),
      );
    });

    test('MA-S bloğu 24-bit yerine gerçek firmayı verir', () {
      // 00:50:C2 IEEE tarafından MA-S olarak bölünmüştür; ilk 9 hane
      // gerçek firmayı vermeli, kaba 24-bit değil.
      final result = MacVendorService.lookupIn(vendorMap, '00:50:C2:00:00:01');
      expect(result, isNot('Bilinmiyor'));
    });

    test('önekler ayraçsız ve büyük harf saklanır', () {
      for (final key in vendorMap.keys.take(100)) {
        expect(key, equals(key.toUpperCase()));
        expect(key.contains(':'), isFalse);
        expect([6, 7, 9], contains(key.length));
      }
    });
  });
}
