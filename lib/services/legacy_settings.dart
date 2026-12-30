import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 2.0 öncesinin ayarlarını yeni klasöre taşır.
///
/// Ayar dosyasının yeri Windows'ta şirket adına, Linux'ta uygulama kimliğine
/// bağlıdır. İkisi de `com.example` kalmıştı; ad düzelince eski ayarlar ve
/// cihaz adları görünmez olurdu. Eski dosya silinmez, kopyalanır.
class LegacySettings {
  static const _file = 'shared_preferences.json';

  /// İlk ayar okumasından önce çağrılmalıdır.
  static Future<void> migrate() async {
    if (kIsWeb || !(Platform.isWindows || Platform.isLinux)) return;
    try {
      final current = await getApplicationSupportDirectory();
      await migrateFrom(
        legacyDirectory(current, windows: Platform.isWindows),
        current,
      );
    } catch (e) {
      // Taşınamazsa uygulama varsayılan ayarlarla açılır.
      debugPrint('Eski ayarlar taşınamadı: $e');
    }
  }

  @visibleForTesting
  static Directory legacyDirectory(Directory current, {required bool windows}) {
    return windows
        // …\Roaming\<şirket>\<ürün>
        ? Directory(
            p.join(current.parent.parent.path, 'com.example', 'NetTara'),
          )
        : Directory(p.join(current.parent.path, 'com.example.ip_scanner_app'));
  }

  @visibleForTesting
  static Future<bool> migrateFrom(Directory old, Directory current) async {
    final target = File(p.join(current.path, _file));
    final source = File(p.join(old.path, _file));
    if (await target.exists() || !await source.exists()) return false;
    await current.create(recursive: true);
    await source.copy(target.path);
    return true;
  }
}
