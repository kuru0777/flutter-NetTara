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

  /// Yüklenecek kılavuz dosyaları.
  static const List<String> guideAssets = [
    'assets/guides/camera.json',
    'assets/guides/switch.json',
  ];

  List<Guide>? _cache;

  /// Tüm kılavuzları yükler. Sonuç önbelleğe alınır.
  Future<List<Guide>> loadAll() async {
    if (_cache != null) return _cache!;

    final guides = <Guide>[];
    for (final asset in guideAssets) {
      final guide = await _loadOne(asset);
      if (guide != null) guides.add(guide);
    }

    _cache = List.unmodifiable(guides);
    return _cache!;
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

  /// Verilen cihaz sınıfıyla ilgili kılavuzu döndürür.
  ///
  /// Cihaz detay panelinden "bunu nasıl doğrularım" bağlantısı için.
  Future<Guide?> forDeviceClass(DeviceClass deviceClass) async {
    final guides = await loadAll();
    for (final guide in guides) {
      if (guide.relatedClasses.contains(deviceClass)) return guide;
    }
    return null;
  }

  Future<Guide?> byId(String id) async {
    final guides = await loadAll();
    for (final guide in guides) {
      if (guide.id == id) return guide;
    }
    return null;
  }
}
