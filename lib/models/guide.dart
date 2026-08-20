import 'package:flutter/foundation.dart';

import 'device_class.dart';

/// Bir kılavuz adımının sonucu ne anlama gelir.
enum StepOutcome {
  /// Beklenen sonuç alındı, sonraki adıma geçilir.
  success,

  /// Sonuç alınamadı; sorun giderme dalına gidilir.
  failure,
}

/// Kılavuzdaki tek bir adım.
///
/// Yalnızca metin değil yapılandırılmış veri: `beklenen sonuç` ve
/// `başarısızsa ne yap` alanları sayesinde ileride uygulama adımı
/// otomatik çalıştırıp sonucu kendisi değerlendirebilir.
@immutable
class GuideStep {
  const GuideStep({
    required this.id,
    required this.title,
    required this.body,
    this.expectedResult,
    this.onFailure,
    this.tip,
    this.action,
  });

  final String id;
  final String title;

  /// Adımın açıklaması (Markdown alt kümesi: paragraf ve `-` listeler).
  final String body;

  /// Bu adım doğru yapıldığında ne görülmeli.
  final String? expectedResult;

  /// Beklenen sonuç alınamazsa ne yapılmalı.
  final String? onFailure;

  /// Sahadan gelen pratik ipucu.
  final String? tip;

  /// Uygulamanın bu adım için sunabileceği kısayol.
  final GuideAction? action;

  /// Adımın arama sorgusuyla eşleşip eşleşmediği.
  ///
  /// Başlık, gövde ve tüm yardımcı alanlar taranır; teknisyen "554" veya
  /// "PoE" yazınca ilgili adımı bulabilmeli.
  bool matches(String lowerQuery) {
    if (lowerQuery.isEmpty) return true;
    return title.toLowerCase().contains(lowerQuery) ||
        body.toLowerCase().contains(lowerQuery) ||
        (expectedResult?.toLowerCase().contains(lowerQuery) ?? false) ||
        (onFailure?.toLowerCase().contains(lowerQuery) ?? false) ||
        (tip?.toLowerCase().contains(lowerQuery) ?? false);
  }

  factory GuideStep.fromMap(Map<String, dynamic> map) {
    return GuideStep(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      expectedResult: map['expectedResult'] as String?,
      onFailure: map['onFailure'] as String?,
      tip: map['tip'] as String?,
      action:
          map['action'] == null
              ? null
              : GuideAction.fromMap(
                Map<String, dynamic>.from(map['action'] as Map),
              ),
    );
  }
}

/// Uygulamanın bir kılavuz adımından tetikleyebileceği eylem.
enum GuideActionType {
  /// Belirtilen modda tarama başlat.
  startScan,

  /// Ayarlar ekranını aç.
  openSettings,

  /// Rapor dışa aktarma sayfasını aç.
  exportReport,

  /// Bilinen varsayılan kamera adreslerini özel aralık olarak ekle.
  addDefaultCameraRanges,

  /// PoE bütçe hesaplayıcısını aç.
  openPoeCalculator,

  /// Yalnızca bilgi; eylem yok.
  none,
}

@immutable
class GuideAction {
  const GuideAction({required this.type, required this.label, this.value});

  final GuideActionType type;
  final String label;

  /// Eyleme özel parametre (tarama modu, CIDR listesi vb.).
  final String? value;

  factory GuideAction.fromMap(Map<String, dynamic> map) {
    final rawType = map['type'] as String? ?? 'none';
    return GuideAction(
      type: GuideActionType.values.firstWhere(
        (t) => t.name == rawType,
        orElse: () => GuideActionType.none,
      ),
      label: map['label'] as String? ?? '',
      value: map['value'] as String?,
    );
  }
}

/// Kılavuzun bir bölümü (adım grubu).
@immutable
class GuideSection {
  const GuideSection({
    required this.id,
    required this.title,
    required this.steps,
    this.summary,
  });

  final String id;
  final String title;

  /// Bölümün ne işe yaradığını anlatan kısa özet.
  final String? summary;

  final List<GuideStep> steps;

  /// Arama sorgusuyla eşleşen adımları içeren yeni bir bölüm; hiç adım
  /// eşleşmezse null döner (bölüm gizlenmeli).
  ///
  /// Bölüm başlığının kendisi sorguyla eşleşirse tüm adımları korunur —
  /// "2. Kamerayı Bulma" araması o bölümün tamamını göstermeli.
  GuideSection? filter(String lowerQuery) {
    if (lowerQuery.isEmpty) return this;
    if (title.toLowerCase().contains(lowerQuery)) return this;

    final matched = steps.where((s) => s.matches(lowerQuery)).toList();
    if (matched.isEmpty) return null;
    return GuideSection(id: id, title: title, summary: summary, steps: matched);
  }

  factory GuideSection.fromMap(Map<String, dynamic> map) {
    return GuideSection(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      summary: map['summary'] as String?,
      steps: (map['steps'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => GuideStep.fromMap(Map<String, dynamic>.from(s)))
          .toList(growable: false),
    );
  }
}

/// Teknisyen kılavuzu.
@immutable
class Guide {
  const Guide({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.sections,
    this.relatedClasses = const [],
    this.keyFact,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Kılavuzun en başında vurgulanan, yanlış anlaşılmayı önleyen gerçek.
  ///
  /// Örneğin switch kılavuzunda "yönetilemeyen switch ağ taramasıyla
  /// bulunamaz" bilgisi burada durur; teknisyen bunu okumadan aramaya
  /// başlarsa programda hata var sanır.
  final String? keyFact;

  /// Bu kılavuzun ilgili olduğu cihaz sınıfları.
  ///
  /// Cihaz detay panelinden ilgili kılavuza atlamak için kullanılır.
  final List<DeviceClass> relatedClasses;

  final List<GuideSection> sections;

  int get stepCount =>
      sections.fold<int>(0, (sum, section) => sum + section.steps.length);

  /// Arama sorgusuna göre süzülmüş bölümler. Boş sorgu tüm bölümleri döner.
  List<GuideSection> filteredSections(String query) {
    final lower = query.trim().toLowerCase();
    if (lower.isEmpty) return sections;
    return sections
        .map((s) => s.filter(lower))
        .whereType<GuideSection>()
        .toList(growable: false);
  }

  factory Guide.fromMap(Map<String, dynamic> map) {
    return Guide(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
      keyFact: map['keyFact'] as String?,
      relatedClasses: (map['relatedClasses'] as List? ?? const [])
          .map((e) => DeviceClassMeta.fromId(e.toString()))
          .where((c) => c != DeviceClass.unknown)
          .toList(growable: false),
      sections: (map['sections'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => GuideSection.fromMap(Map<String, dynamic>.from(s)))
          .toList(growable: false),
    );
  }
}
