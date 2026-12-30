import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/legacy_settings.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('nettara_legacy'));
  tearDown(() => root.deleteSync(recursive: true));

  File settings(Directory dir) =>
      File(p.join(dir.path, 'shared_preferences.json'));

  for (final windows in [true, false]) {
    test('eski ayarlar yeni klasöre kopyalanır (windows: $windows)', () async {
      final current = Directory(
        windows
            ? p.join(root.path, 'Mehmet Kuru', 'NetTara')
            : p.join(root.path, 'com.nettara.app'),
      );
      final old = LegacySettings.legacyDirectory(current, windows: windows);
      settings(old)
        ..createSync(recursive: true)
        ..writeAsStringSync('{"eski":1}');

      expect(await LegacySettings.migrateFrom(old, current), isTrue);
      expect(settings(current).readAsStringSync(), '{"eski":1}');
      expect(settings(old).existsSync(), isTrue);
    });
  }

  test('yeni ayarların üstüne yazılmaz', () async {
    final old = Directory(p.join(root.path, 'eski'));
    final current = Directory(p.join(root.path, 'yeni'));
    for (final (dir, text) in [(old, 'eski'), (current, 'yeni')]) {
      settings(dir)
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
    }
    expect(await LegacySettings.migrateFrom(old, current), isFalse);
    expect(settings(current).readAsStringSync(), 'yeni');
  });

  test('eski ayar yoksa bir şey oluşturulmaz', () async {
    final current = Directory(p.join(root.path, 'yeni'));
    expect(
      await LegacySettings.migrateFrom(
        Directory(p.join(root.path, 'x')),
        current,
      ),
      isFalse,
    );
    expect(current.existsSync(), isFalse);
  });
}
