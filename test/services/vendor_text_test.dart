import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/vendor_text.dart';

void main() {
  group('sanitizeVendor', () {
    test('normal adı olduğu gibi bırakır', () {
      expect(sanitizeVendor('Cisco Systems Inc'), 'Cisco Systems Inc');
    });

    test('tab/CR/LF karakterlerini boşluğa çevirir', () {
      // Kompakt satır biçimini bozacak karakterler; bunlar olmadan
      // indirme yolu kaydı ikiye böler.
      expect(sanitizeVendor('Foo\nBar'), 'Foo Bar');
      expect(sanitizeVendor('Foo\tBar'), 'Foo Bar');
      expect(sanitizeVendor('Foo\r\nBar'), 'Foo  Bar');
    });

    test('baştan ve sondan boşlukları kırpar', () {
      expect(sanitizeVendor('  Acme  '), 'Acme');
      expect(sanitizeVendor('\tAcme\n'), 'Acme');
    });
  });

  group('isMeaningfulVendor', () {
    test('gerçek üreticiyi kabul eder', () {
      expect(isMeaningfulVendor('Hikvision'), isTrue);
    });

    test('boş adı reddeder', () {
      expect(isMeaningfulVendor(''), isFalse);
    });

    test('IEEE placeholder\'ını reddeder (büyük/küçük harf duyarsız)', () {
      expect(isMeaningfulVendor('IEEE Registration Authority'), isFalse);
      expect(isMeaningfulVendor('ieee registration authority'), isFalse);
    });

    test('Private placeholder\'ını reddeder', () {
      expect(isMeaningfulVendor('Private'), isFalse);
      expect(isMeaningfulVendor('PRIVATE'), isFalse);
    });
  });
}
