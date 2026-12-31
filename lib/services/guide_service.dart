import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/device_class.dart';
import '../models/guide.dart';

/// Teknisyen kılavuzlarını asset'lerden yükler.
///
/// Kılavuzlar koda gömülü değil veri olarak tutulur; içerik güncellemek
/// için uygulama mantığına dokunmak gerekmez.
class GuideService {
  GuideService();

  static const languages = ['tr', 'en'];
  static const guideIds = ['camera', 'switch'];

  /// Bir kılavuzun dosyası: `assets/guides/camera_en.json`.
  static String assetFor(String id, String language) =>
      'assets/guides/${id}_$language.json';

  final _cache = <String, List<Guide>>{};

  /// Verilen dildeki kılavuzları yükler. Dil desteklenmiyorsa İngilizce.
  Future<List<Guide>> loadAll(String language) async {
    final lang = languages.contains(language) ? language : 'en';
    if (_cache[lang] case final cached?) return cached;

    final guides = <Guide>[];
    for (final id in guideIds) {
      final guide = await _loadOne(assetFor(id, lang));
      if (guide != null) guides.add(guide);
    }
    return _cache[lang] = List.unmodifiable(guides);
  }

  Future<Guide?> _loadOne(String assetPath) async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      return parse(raw);
    } catch (e) {
      debugPrint('Kılavuz yüklenemedi ($assetPath): $e');
      return null;
    }
  }

  /// JSON metnini kılavuza çevirir. Test edilebilirlik için public.
  @visibleForTesting
  static Guide? parse(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) return null;
    final guide = Guide.fromMap(decoded);
    // Bölümü olmayan kılavuz gösterilecek bir şey taşımaz.
    return guide.sections.isEmpty ? null : guide;
  }

  /// Cihaz sınıfıyla ilgili kılavuz; yoksa null.
  static Guide? forDeviceClass(List<Guide> guides, DeviceClass deviceClass) {
    for (final guide in guides) {
      if (guide.relatedClasses.contains(deviceClass)) return guide;
    }
    return null;
  }
}
