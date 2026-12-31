import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/utils/mac_text.dart';

void main() {
  test('bütün yazımlar tek biçime gelir', () {
    for (final text in [
      '00005E005301',
      '00:00:5e:00:53:01',
      '00-00-5E-00-53-01',
      '0000.5e00.5301',
    ]) {
      expect(macFromText(text), '00:00:5e:00:53:01', reason: text);
    }
  });

  test('tek cihaza ait olamayan adres atılır', () {
    expect(macFromText('000000000000'), isNull);
    expect(macFromText('ffffffffffff'), isNull);
    expect(macFromText('01005e000001'), isNull, reason: 'çok noktaya yayın');
    expect(macFromText('02005e005301'), isNull, reason: 'rastgele MAC');
    expect(macFromText('kamera'), isNull);
    expect(macFromText(''), isNull);
  });

  test('kimliğin sonundaki adres okunur', () {
    expect(
      macFromUuid('urn:uuid:12345678-1234-1234-1234-00005e005301'),
      '00:00:5e:00:53:01',
    );
    expect(macFromUuid('urn:uuid:yok'), isNull);
  });
}
