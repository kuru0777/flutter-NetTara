import 'dart:io';

import 'package:flutter/foundation.dart';

/// Uygulamanın üzerinde çalıştığı platformun ağ tarama yetenekleri ve
/// o platforma uygun varsayılanlar.
///
/// NetTara masaüstü için yazıldı ama mobilde de çalışıyor. Aradaki fark
/// kozmetik değil, **işlevsel**: Android'de ARP tablosu root olmadan
/// okunamaz, yani MAC adresi ve üretici bilgisi elde edilemez. Uygulamanın
/// bu farkı sessizce yutup eksik sonuç göstermesi yerine, açılışta
/// platformunu tanıyıp hem davranışını hem de kullanıcıya söylediklerini
/// buna göre ayarlaması gerekir.
///
/// [PlatformCapabilities.detect] uygulama açılışında bir kez çözülür ve
/// `platformCapabilitiesProvider` üzerinden dağıtılır.
@immutable
class PlatformCapabilities {
  const PlatformCapabilities({
    required this.formFactor,
    required this.canReadArpTable,
    required this.usesSaveDialog,
    required this.defaultConcurrency,
    required this.defaultProbeTimeout,
    required this.defaultPortTimeout,
    required this.scansCommonSubnetsByDefault,
    required this.resolvesHostnamesByDefault,
    this.arpLimitationNotice,
  });

  final PlatformFormFactor formFactor;

  /// ARP tablosu okunabiliyor mu.
  ///
  /// False ise cihazlar yalnızca TCP yanıtlarıyla bulunur; MAC adresi,
  /// üretici adı ve statik/dinamik analizi kullanılamaz.
  final bool canReadArpTable;

  /// Rapor dışa aktarılırken kaydetme diyaloğu mu (masaüstü), yoksa
  /// paylaşım sayfası mı (mobil) açılacak.
  final bool usesSaveDialog;

  /// Aynı anda açılacak soket sayısı.
  ///
  /// Mobil cihazlarda soket limitleri daha dar ve pil tüketimi önemli
  /// olduğu için masaüstünden belirgin şekilde düşük tutulur.
  final int defaultConcurrency;

  final Duration defaultProbeTimeout;
  final Duration defaultPortTimeout;

  /// Gelişmiş modda yaygın subnet listesinin de taranıp taranmayacağı.
  ///
  /// Mobilde 12 ek subnet taramak (3000+ adres) hem çok uzun sürer hem de
  /// pili hızla tüketir; varsayılan olarak kapalıdır.
  final bool scansCommonSubnetsByDefault;

  final bool resolvesHostnamesByDefault;

  /// ARP kullanılamıyorsa kullanıcıya gösterilecek açıklama.
  final String? arpLimitationNotice;

  bool get isMobile => formFactor == PlatformFormFactor.mobile;
  bool get isDesktop => formFactor == PlatformFormFactor.desktop;

  /// Üretici/MAC bilgisine dayanan özellikler (Ağ Gözlemi ekranı,
  /// statik/dinamik analizi, cihaz etiketleme) kullanılabilir mi.
  ///
  /// Bunların hepsi MAC adresini anahtar olarak kullanır; MAC yoksa
  /// çalışamazlar.
  bool get supportsDeviceIdentity => canReadArpTable;

  /// Çalışılan platformu tespit eder.
  factory PlatformCapabilities.detect() {
    if (kIsWeb) return _web;
    if (Platform.isAndroid || Platform.isIOS) return _mobile;
    return _desktop;
  }

  static const _desktop = PlatformCapabilities(
    formFactor: PlatformFormFactor.desktop,
    canReadArpTable: true,
    usesSaveDialog: true,
    defaultConcurrency: 256,
    defaultProbeTimeout: Duration(milliseconds: 500),
    defaultPortTimeout: Duration(milliseconds: 800),
    scansCommonSubnetsByDefault: true,
    resolvesHostnamesByDefault: true,
  );

  static const _mobile = PlatformCapabilities(
    formFactor: PlatformFormFactor.mobile,
    // Android'de `arp`/`ip neigh` root olmadan okunamaz; iOS'ta sandbox
    // dışında komut çalıştırmak zaten mümkün değildir.
    canReadArpTable: false,
    usesSaveDialog: false,
    defaultConcurrency: 64,
    // Mobil Wi-Fi gecikmesi masaüstü Ethernet'ten yüksektir.
    defaultProbeTimeout: Duration(milliseconds: 800),
    defaultPortTimeout: Duration(milliseconds: 1200),
    scansCommonSubnetsByDefault: false,
    resolvesHostnamesByDefault: true,
    arpLimitationNotice:
        'Bu cihazda işletim sistemi ARP tablosuna erişime izin vermiyor. '
        'Cihazlar bulunur ve portları taranır, ancak MAC adresi ile '
        'üretici bilgisi gösterilemez.',
  );

  static const _web = PlatformCapabilities(
    formFactor: PlatformFormFactor.web,
    canReadArpTable: false,
    usesSaveDialog: false,
    defaultConcurrency: 16,
    defaultProbeTimeout: Duration(milliseconds: 800),
    defaultPortTimeout: Duration(milliseconds: 1200),
    scansCommonSubnetsByDefault: false,
    resolvesHostnamesByDefault: false,
    arpLimitationNotice:
        'Tarayıcı ortamında ham ağ erişimi mümkün değildir; NetTara bu '
        'platformda ağ taraması yapamaz.',
  );

  /// Testlerde belirli bir platformu taklit etmek için.
  @visibleForTesting
  static const desktop = _desktop;

  @visibleForTesting
  static const mobile = _mobile;
}

enum PlatformFormFactor { desktop, mobile, web }

extension PlatformFormFactorLabel on PlatformFormFactor {
  String get label {
    switch (this) {
      case PlatformFormFactor.desktop:
        return 'Masaüstü';
      case PlatformFormFactor.mobile:
        return 'Mobil';
      case PlatformFormFactor.web:
        return 'Web';
    }
  }
}
