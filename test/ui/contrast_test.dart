import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/ui/design/nt_colors.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

/// Merdiven üstünde, güneşte okunacak: metinler WCAG AA'yı (4,5:1) geçmeli.
void main() {
  test('her cihaz türünün rengi üstünde koyu yazı okunur', () {
    for (final type in DeviceClass.values) {
      expect(
        _contrast(Color(type.argb), NtColors.ink),
        greaterThanOrEqualTo(4.5),
        reason: type.name,
      );
    }
  });

  for (final (mode, c) in [
    ('açık', NtColors.light()),
    ('koyu', NtColors.dark()),
  ]) {
    test('$mode tema: yazılar zemininde okunur', () {
      final pairs = {
        'başlık': (c.fieldHeadline, c.field),
        'alan yazısı': (c.onField, c.field),
        'alan ikinci yazı': (c.onFieldSoft, c.field),
        'alan düğmesi': (c.onFieldAction, c.fieldAction),
        'metin': (c.text, c.surface),
        'metin, sayfa': (c.text, c.page),
        'ikinci metin': (c.textSoft, c.surface),
        'ikinci metin, sayfa': (c.textSoft, c.page),
        'ikinci metin, ipucu': (c.textSoft, c.tint),
        'tehlike, dolgusunda': (c.danger, c.dangerFill),
        'iyi, dolgusunda': (c.good, c.goodFill),
        'ana düğme': (c.onAccent, c.accent),
        'tehlike': (c.danger, c.surface),
        'ipucu dolgusu': (c.text, c.tint),
        'uyarı dolgusu': (c.text, c.warningFill),
        'tehlike dolgusu': (c.text, c.dangerFill),
        'iyi dolgusu': (c.text, c.goodFill),
      };
      for (final MapEntry(:key, value: (a, b)) in pairs.entries) {
        expect(_contrast(a, b), greaterThanOrEqualTo(4.5), reason: key);
      }
    });
  }
}
