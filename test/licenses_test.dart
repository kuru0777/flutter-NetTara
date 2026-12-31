import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/main.dart';

void main() {
  testWidgets('NetTara, yazı tipi ve ikon lisansları pakette', (tester) async {
    final entries = (await tester.runAsync(() => bundledLicenses().toList()))!;
    expect(entries.map((e) => e.packages.single), [
      'NetTara',
      'Sora',
      'Tabler Icons',
    ]);
    final own = entries.first.paragraphs.map((p) => p.text).join(' ');
    expect(own, contains('Kimler ücretsiz kullanabilir'));
    expect(own, contains('fewer than 10 employees'));
  });
}
