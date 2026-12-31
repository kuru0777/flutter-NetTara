import 'package:flutter/foundation.dart';

import 'device_model.dart';
import 'l2_neighbor.dart';

/// Taramanın hangi aşamada olduğu.
enum ScanPhase {
  /// Henüz başlamadı.
  idle,

  /// Ağ arayüzü ve aralıklar hazırlanıyor.
  preparing,

  /// Adreslere TCP probe gönderiliyor.
  discovering,

  /// ARP tablosu okunup MAC/üretici eşleniyor.
  resolvingArp,

  /// Cihaz adları çözümleniyor.
  resolvingHostnames,

  /// Portlar taranıyor.
  scanningPorts,

  /// Cihaz türleri belirleniyor (banner, ONVIF, SNMP).
  identifying,

  /// Sonuçlar kaydediliyor.
  saving,

  /// Tamamlandı.
  completed,

  /// Kullanıcı iptal etti.
  cancelled,

  /// Hata ile sonlandı.
  failed,
}

extension ScanPhaseMeta on ScanPhase {
  bool get isTerminal =>
      this == ScanPhase.completed ||
      this == ScanPhase.cancelled ||
      this == ScanPhase.failed;

  bool get isRunning => this != ScanPhase.idle && !isTerminal;
}

enum ScanErrorKind {
  /// Taranacak ağ yok: bağlantı kesik ve özel aralık tanımlı değil.
  noNetwork,
  unexpected,
}

/// Taramayı durduran hata. Metni arayüz dile göre yazar.
@immutable
class ScanError {
  const ScanError(this.kind, [this.detail]);

  const ScanError.noNetwork() : this(ScanErrorKind.noNetwork);

  final ScanErrorKind kind;
  final String? detail;
}

enum ScanNoticeKind {
  /// LLDP/CDP açık ama Npcap/libpcap kurulu değil.
  captureDriverMissing,

  /// LLDP/CDP dinlemesi başlatılamadı.
  captureFailed,

  /// Kamera, yazıcı, modem aramalarının hiçbirine yanıt gelmedi.
  discoverySilent,
}

/// Tarama tamamlandı ama kullanıcının istediği bir adım atlandı.
///
/// Npcap eksikken LLDP/CDP adımı yalnızca günlüğe yazılıyordu; kullanıcı
/// özelliği açıyor, 0 komşu görüyor ve nedenini öğrenemiyordu.
@immutable
class ScanNotice {
  const ScanNotice(this.kind, [this.detail]);

  final ScanNoticeKind kind;
  final String? detail;
}

/// Tarama sırasında UI'a akan anlık durum.
///
/// Eski sürümde tarama tek bir `Future` idi: ne ilerleme gösterilebiliyor
/// ne de iptal edilebiliyordu. Bu model taramayı bir akışa (stream) çevirir.
@immutable
class ScanProgress {
  const ScanProgress({
    required this.phase,
    this.scannedHosts = 0,
    this.totalHosts = 0,
    this.scannedPorts = 0,
    this.totalPorts = 0,
    this.devices = const [],
    this.l2Neighbors = const [],
    this.currentTarget,
    this.elapsed = Duration.zero,
    this.error,
    this.notices = const [],
  });

  const ScanProgress.idle() : this(phase: ScanPhase.idle);

  final ScanPhase phase;

  /// Keşif aşamasında denenmiş adres sayısı.
  final int scannedHosts;
  final int totalHosts;

  /// Port taraması aşamasında denenmiş (cihaz × port) sayısı.
  final int scannedPorts;
  final int totalPorts;

  /// O ana kadar bulunmuş cihazlar. Tarama ilerledikçe büyür.
  final List<Device> devices;

  /// LLDP/CDP ile bulunan L2 komşuları (yalnızca `discoverLldp` açıksa; tarama
  /// sonunda dolar). Detay paneli ve topoloji görünümü bunu kullanır.
  final List<L2Neighbor> l2Neighbors;

  /// Şu an işlenen adres — kullanıcıya "192.168.1.42 deneniyor" göstermek için.
  final String? currentTarget;

  final Duration elapsed;

  /// [ScanPhase.failed] durumunda hata.
  final ScanError? error;

  /// Tarama sonunda gösterilecek uyarılar.
  final List<ScanNotice> notices;

  /// 0.0 – 1.0 arası toplam ilerleme.
  ///
  /// Keşif toplam işin %70'i, port taraması %30'u kabul edilir; port
  /// taraması yoksa keşif %100'ü temsil eder.
  double get fraction {
    if (phase == ScanPhase.completed) return 1.0;
    if (totalHosts == 0) return 0.0;

    final discovery = (scannedHosts / totalHosts).clamp(0.0, 1.0);
    if (totalPorts == 0) {
      // Port taraması yapılmayacaksa keşif tüm ilerlemeyi temsil eder.
      return phase == ScanPhase.discovering ? discovery : discovery * 0.95;
    }

    final ports = (scannedPorts / totalPorts).clamp(0.0, 1.0);
    return (discovery * 0.7 + ports * 0.3).clamp(0.0, 1.0);
  }

  int get percent => (fraction * 100).round();

  /// Kalan süre tahmini. Yeterli veri yoksa null.
  Duration? get estimatedRemaining {
    final done = fraction;
    if (done <= 0.02 || elapsed.inMilliseconds < 1000) return null;
    if (phase.isTerminal) return null;

    final totalEstimate = elapsed.inMilliseconds / done;
    final remaining = totalEstimate - elapsed.inMilliseconds;
    if (remaining <= 0) return Duration.zero;
    return Duration(milliseconds: remaining.round());
  }

  ScanProgress copyWith({
    ScanPhase? phase,
    int? scannedHosts,
    int? totalHosts,
    int? scannedPorts,
    int? totalPorts,
    List<Device>? devices,
    List<L2Neighbor>? l2Neighbors,
    String? currentTarget,
    Duration? elapsed,
    ScanError? error,
    List<ScanNotice>? notices,
  }) {
    return ScanProgress(
      phase: phase ?? this.phase,
      scannedHosts: scannedHosts ?? this.scannedHosts,
      totalHosts: totalHosts ?? this.totalHosts,
      scannedPorts: scannedPorts ?? this.scannedPorts,
      totalPorts: totalPorts ?? this.totalPorts,
      devices: devices ?? this.devices,
      l2Neighbors: l2Neighbors ?? this.l2Neighbors,
      currentTarget: currentTarget ?? this.currentTarget,
      elapsed: elapsed ?? this.elapsed,
      error: error ?? this.error,
      notices: notices ?? this.notices,
    );
  }
}
