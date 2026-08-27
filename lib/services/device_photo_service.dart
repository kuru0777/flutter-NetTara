import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Cihazlara iliştirilen fotoğrafları yerel dosya olarak saklar.
///
/// Kamera montajcıları için, bir cihazın (kameranın) fiziksel montaj
/// konumunu fotoğraflamak müşteri teslimi ve bakım kayıtları açısından
/// değerlidir. Fotoğraf, cihazın MAC adresinden türetilen **deterministik**
/// bir yolda tutulur; uzantı saklanmaz — görüntü codec'i formatı dosya
/// içeriğinden algıladığı için gerekmez ve böylece yol veritabanında
/// izlenmek zorunda kalmaz.
class DevicePhotoService {
  DevicePhotoService({Directory? baseDirectory}) : _override = baseDirectory;

  static const _subdir = 'device_photos';

  /// Testlerde kök dizini geçersiz kılmak için.
  final Directory? _override;

  Future<Directory> _dir() async {
    final base = _override ?? await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _subdir));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// MAC'ten türetilen dosya adı (normalize edilmiş 12 hane hex).
  ///
  /// Geçersiz/eksik MAC'te boş döner. Test edilebilirlik için public.
  @visibleForTesting
  static String fileNameFor(String mac) {
    final normalized = mac.replaceAll(RegExp('[^0-9a-fA-F]'), '').toLowerCase();
    return normalized.length == 12 ? normalized : '';
  }

  /// Cihazın fotoğrafı varsa dosyasını, yoksa null döner.
  Future<File?> photoFor(String mac) async {
    final name = fileNameFor(mac);
    if (name.isEmpty) return null;
    final file = File(p.join((await _dir()).path, name));
    return await file.exists() ? file : null;
  }

  /// Fotoğrafı kaydeder (varsa üzerine yazar) ve dosyayı döndürür.
  ///
  /// Atomik yazma: önce geçici dosyaya, sonra yerine taşınır; yazma yarıda
  /// kesilirse geriye bozuk bir görüntü kalmasın.
  Future<File> savePhoto(String mac, List<int> bytes) async {
    final name = fileNameFor(mac);
    if (name.isEmpty) {
      throw ArgumentError('Geçersiz MAC; fotoğraf saklanamaz: $mac');
    }
    final file = File(p.join((await _dir()).path, name));
    final temp = File('${file.path}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename(file.path);
    } catch (e) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {
        // Temizlik başarısız olsa da uygulama çalışmaya devam eder.
      }
      rethrow;
    }
    return file;
  }

  /// Cihazın fotoğrafını siler (yoksa sessizce geçer).
  Future<void> deletePhoto(String mac) async {
    final photo = await photoFor(mac);
    if (photo != null) await photo.delete();
  }
}
