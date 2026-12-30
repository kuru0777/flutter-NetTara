import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/ui/screens/settings_screen.dart';

void main() {
  test('Ayarlar\'da yazan sürüm pubspec ile aynı', () {
    final version = RegExp(
      r'^version:\s*([\d.]+)\+',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(kAppVersion, version);
  });
}
