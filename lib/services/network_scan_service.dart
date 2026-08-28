import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/device_model.dart';
import '../models/l2_neighbor.dart';
import '../models/scan_config.dart';
import '../models/scan_progress.dart';
import '../utils/ip_utils.dart';
import 'arp/arp_entry.dart';
import 'arp/arp_table_reader.dart';
import 'fingerprint/device_classifier.dart';
import 'fingerprint/fingerprint_catalog_service.dart';
import 'history_service.dart';
import 'mac_vendor_service.dart';
import 'probes/device_enrichment_service.dart';
import 'probes/snmp_probe.dart';

/// Ağ taramasını yürüten servis.
///
/// Eski sürümden farkları:
/// * Tarama bir [Stream<ScanProgress>] olarak akar — ilerleme gösterilebilir.
/// * [cancel] ile her an durdurulabilir.
/// * ARP okuma platforma özel [ArpTableReader]'a devredilmiştir.
/// * Eşzamanlılık sınırlıdır; eskiden 3000+ soket aynı anda açılıyordu.
/// * Keşif tek porta değil, birden çok yaygın porta bakar.
class NetworkScanService {
  NetworkScanService({
    required MacVendorService macVendorService,
    required HistoryService historyService,
    ArpTableReader? arpTableReader,
    DeviceEnrichmentService? enrichmentService,
    FingerprintCatalogService? catalogService,
  }) : _macVendorService = macVendorService,
       _historyService = historyService,
       _arpReader = arpTableReader ?? ArpTableReader.forCurrentPlatform(),
       _enrichmentService = enrichmentService,
       _catalogService = catalogService;

  final MacVendorService _macVendorService;
  final HistoryService _historyService;
  final ArpTableReader _arpReader;
  final DeviceEnrichmentService? _enrichmentService;

  /// Katalog kaynağı. Test için enjekte edilebilir; null ise ilk yüklemede
  /// yerel bir örnek oluşturulup kullanıldıktan sonra kapatılır.
  final FingerprintCatalogService? _catalogService;

  /// Parmak izi kataloğu ilk taramada yüklenip saklanır.
  DeviceClassifier? _classifier;

  /// Aktif taramanın iptal bayrağı. `null` ise tarama çalışmıyordur.
  _CancellationToken? _activeToken;

  bool get isScanning => _activeToken?.isCancelled == false;

  /// Çalışan taramayı iptal eder. Tarama yoksa hiçbir şey yapmaz.
  void cancel() => _activeToken?.cancel();

  /// Taramayı başlatır ve ilerlemeyi akış olarak döndürür.
  ///
  /// Akış her zaman sonlu bir durumla (`completed`, `cancelled` veya
  /// `failed`) biter; hata fırlatmaz.
  Stream<ScanProgress> scan(ScanConfig config) async* {
    final token = _CancellationToken();
    _activeToken = token;
    final stopwatch = Stopwatch()..start();

    try {
      yield* _runScan(config, token, stopwatch);
    } catch (e, stack) {
      debugPrint('Tarama beklenmedik şekilde başarısız oldu: $e\n$stack');
      yield ScanProgress(
        phase: ScanPhase.failed,
        elapsed: stopwatch.elapsed,
        error: e.toString(),
      );
    } finally {
      stopwatch.stop();
      if (identical(_activeToken, token)) _activeToken = null;
    }
  }

  Stream<ScanProgress> _runScan(
    ScanConfig config,
    _CancellationToken token,
    Stopwatch stopwatch,
  ) async* {
    if (config.ranges.isEmpty) {
      yield ScanProgress(
        phase: ScanPhase.failed,
        elapsed: stopwatch.elapsed,
        error:
            'Taranacak ağ aralığı belirlenemedi. Aktif bir ağ bağlantınız '
            'olduğundan emin olun veya Ayarlar\'dan özel bir aralık girin.',
      );
      return;
    }

    final totalHosts = config.totalHosts;
    yield ScanProgress(
      phase: ScanPhase.preparing,
      totalHosts: totalHosts,
      elapsed: stopwatch.elapsed,
    );

    // Üretici veritabanı taramadan önce hazır olmalı.
    await _macVendorService.initialize();
    if (token.isCancelled) {
      yield _cancelled(stopwatch, totalHosts);
      return;
    }

    // --- 1. Aşama: Host keşfi -------------------------------------------
    final aliveHosts = <String, int>{}; // ip -> yanıt süresi (ms)
    var scanned = 0;

    final allHosts = <String>[
      for (final range in config.ranges) ...range.hosts(),
    ];

    await for (final result in _probeHosts(allHosts, config, token)) {
      scanned++;
      if (result.isAlive) {
        aliveHosts[result.ip] = result.responseTimeMs;
      }

      // Her adreste bir event yaymak UI'ı boğar; 25 adreste bir yayınla.
      if (scanned % 25 == 0 || scanned == allHosts.length) {
        yield ScanProgress(
          phase: ScanPhase.discovering,
          scannedHosts: scanned,
          totalHosts: totalHosts,
          currentTarget: result.ip,
          devices: const [],
          elapsed: stopwatch.elapsed,
        );
      }

      if (token.isCancelled) {
        yield _cancelled(stopwatch, totalHosts, scannedHosts: scanned);
        return;
      }
    }

    // --- 2. Aşama: ARP tablosundan MAC eşleme ----------------------------
    yield ScanProgress(
      phase: ScanPhase.resolvingArp,
      scannedHosts: scanned,
      totalHosts: totalHosts,
      elapsed: stopwatch.elapsed,
    );

    final arpEntries = await _arpReader.read();
    final arpByIp = <String, ArpEntry>{
      for (final entry in arpEntries) entry.ip: entry,
    };

    var devices = await _buildDevices(aliveHosts, arpByIp, config);

    if (token.isCancelled) {
      yield _cancelled(stopwatch, totalHosts, scannedHosts: scanned);
      return;
    }

    // --- 3. Aşama: Hostname çözümleme ------------------------------------
    if (config.resolveHostnames && devices.isNotEmpty) {
      yield ScanProgress(
        phase: ScanPhase.resolvingHostnames,
        scannedHosts: scanned,
        totalHosts: totalHosts,
        devices: devices,
        elapsed: stopwatch.elapsed,
      );
      devices = await _resolveHostnames(devices, token);
    }

    // --- 4. Aşama: Port taraması -----------------------------------------
    if (config.scansPorts && devices.isNotEmpty) {
      final totalPorts = devices.length * config.ports.length;
      var scannedPorts = 0;
      final withPorts = <Device>[];

      for (final device in devices) {
        if (token.isCancelled) {
          yield _cancelled(
            stopwatch,
            totalHosts,
            scannedHosts: scanned,
            devices: [...withPorts, ...devices.skip(withPorts.length)],
          );
          return;
        }

        final openPorts = await _scanPorts(device.ip, config, token);
        scannedPorts += config.ports.length;
        withPorts.add(device.copyWith(openPorts: openPorts));

        yield ScanProgress(
          phase: ScanPhase.scanningPorts,
          scannedHosts: scanned,
          totalHosts: totalHosts,
          scannedPorts: scannedPorts,
          totalPorts: totalPorts,
          currentTarget: device.ip,
          devices: List.unmodifiable(withPorts),
          elapsed: stopwatch.elapsed,
        );
      }
      devices = withPorts;
    }

    // --- 5. Aşama: Cihaz türü tespiti --------------------------------------
    //
    // Port açık olması cihazın ne olduğunu söylemez; banner ve ONVIF
    // yanıtları tahmini kanıta çevirir.
    var l2Neighbors = const <L2Neighbor>[];
    if (config.identifyDevices && devices.isNotEmpty) {
      yield ScanProgress(
        phase: ScanPhase.identifying,
        scannedHosts: scanned,
        totalHosts: totalHosts,
        devices: devices,
        elapsed: stopwatch.elapsed,
      );

      final identified = await _identifyDevices(devices, config, token);
      devices = identified.devices;
      l2Neighbors = identified.neighbors;

      if (token.isCancelled) {
        yield _cancelled(
          stopwatch,
          totalHosts,
          scannedHosts: scanned,
          devices: devices,
        );
        return;
      }
    }

    // --- 6. Aşama: Kaydet -------------------------------------------------
    yield ScanProgress(
      phase: ScanPhase.saving,
      scannedHosts: scanned,
      totalHosts: totalHosts,
      devices: devices,
      elapsed: stopwatch.elapsed,
    );

    devices = await _historyService.saveScan(
      devices,
      scanType: config.scanType,
      duration: stopwatch.elapsed,
      maxScans: config.maxStoredScans,
    );

    yield ScanProgress(
      phase: ScanPhase.completed,
      scannedHosts: scanned,
      totalHosts: totalHosts,
      devices: devices,
      l2Neighbors: l2Neighbors,
      elapsed: stopwatch.elapsed,
    );
  }

  /// Cihazları protokol probe'larıyla zenginleştirip sınıflandırır.
  ///
  /// Sınıflandırılmış cihazlarla birlikte (varsa) LLDP/CDP ile bulunan L2
  /// komşularını da döndürür.
  Future<({List<Device> devices, List<L2Neighbor> neighbors})> _identifyDevices(
    List<Device> devices,
    ScanConfig config,
    _CancellationToken token,
  ) async {
    final classifier = await _ensureClassifier();
    if (classifier == null) {
      return (devices: devices, neighbors: const <L2Neighbor>[]);
    }

    final enrichment =
        _enrichmentService ??
        DeviceEnrichmentService(
          snmpProbe:
              config.querySnmp
                  ? SnmpProbe(community: config.snmpCommunity)
                  : null,
        );

    var neighbors = const <L2Neighbor>[];
    final signals = await enrichment.collectSignals(
      devices,
      options: EnrichmentOptions(
        discoverOnvif: config.discoverOnvif,
        discoverMdns: config.discoverMdns,
        querySnmp: config.querySnmp,
        discoverLldp: config.discoverLldp,
        snmpCommunity: config.snmpCommunity,
        gatewayIp: config.gatewayIp,
        localIp: config.localIp,
      ),
      isCancelled: () => token.isCancelled,
      onL2Neighbors: (found) => neighbors = found,
    );

    return (
      devices: classifier.classifyAll(devices, signalsByIp: signals),
      neighbors: neighbors,
    );
  }

  /// Parmak izi kataloğunu bir kez yükleyip saklar.
  ///
  /// Katalog kaynağı uzaktan güncellenebilir; enjekte edilmemişse yerel bir
  /// örnek oluşturulur ve tek kullanımdan sonra http istemcisi kapatılır.
  Future<DeviceClassifier?> _ensureClassifier() async {
    if (_classifier != null) return _classifier;

    final injected = _catalogService;
    final service = injected ?? FingerprintCatalogService();
    try {
      final catalog = await service.load();
      if (catalog.isEmpty) {
        debugPrint('Parmak izi kataloğu boş; cihaz türü tespiti atlanıyor.');
        return null;
      }
      _classifier = DeviceClassifier(catalog);
      return _classifier;
    } finally {
      // Yalnızca kendi oluşturduğumuz örneği kapat; enjekte edileni sahibi yönetir.
      if (injected == null) service.dispose();
    }
  }

  ScanProgress _cancelled(
    Stopwatch stopwatch,
    int totalHosts, {
    int scannedHosts = 0,
    List<Device> devices = const [],
  }) {
    return ScanProgress(
      phase: ScanPhase.cancelled,
      scannedHosts: scannedHosts,
      totalHosts: totalHosts,
      devices: devices,
      elapsed: stopwatch.elapsed,
    );
  }

  /// Adres listesini sınırlı eşzamanlılıkla tarar.
  ///
  /// Eski sürüm tüm adresler için aynı anda soket açıyordu (12 subnet ×
  /// 254 = 3048 soket). Bu, işletim sisteminin fd limitine takılıp
  /// cihazların "yanıt vermiyor" görünmesine yol açıyordu.
  Stream<_ProbeResult> _probeHosts(
    List<String> hosts,
    ScanConfig config,
    _CancellationToken token,
  ) async* {
    final queue = StreamController<_ProbeResult>();
    var index = 0;
    var active = 0;
    var completed = 0;

    void startNext() {
      while (active < config.concurrency && index < hosts.length) {
        if (token.isCancelled) break;
        final ip = hosts[index++];
        active++;
        _probeHost(ip, config).then((result) {
          active--;
          completed++;
          if (!queue.isClosed) queue.add(result);
          if (completed >= hosts.length || token.isCancelled) {
            if (!queue.isClosed) queue.close();
          } else {
            startNext();
          }
        });
      }
    }

    startNext();
    yield* queue.stream;
  }

  /// Tek bir adresin canlı olup olmadığını TCP bağlantı denemeleriyle ölçer.
  ///
  /// Bir porttan yanıt gelmesi yeterlidir. Bağlantı reddedilmesi
  /// (`connection refused`) de cihazın var olduğunu kanıtlar — port kapalıdır
  /// ama makine oradadır.
  Future<_ProbeResult> _probeHost(String ip, ScanConfig config) async {
    final stopwatch = Stopwatch()..start();

    for (final port in ScanConfig.discoveryPorts) {
      try {
        final socket = await Socket.connect(
          ip,
          port,
          timeout: config.probeTimeout,
        );
        socket.destroy();
        stopwatch.stop();
        return _ProbeResult(
          ip: ip,
          isAlive: true,
          responseTimeMs: stopwatch.elapsedMilliseconds,
        );
      } on SocketException catch (e) {
        // "Connection refused" => host var, port kapalı. Bu bir keşiftir.
        if (_isConnectionRefused(e)) {
          stopwatch.stop();
          return _ProbeResult(
            ip: ip,
            isAlive: true,
            responseTimeMs: stopwatch.elapsedMilliseconds,
          );
        }
        // Timeout / unreachable => sıradaki portu dene.
      } catch (_) {
        // Beklenmedik hata; sıradaki portu dene.
      }
    }

    stopwatch.stop();
    return _ProbeResult(ip: ip, isAlive: false, responseTimeMs: 0);
  }

  static bool _isConnectionRefused(SocketException e) {
    // errno 111 (Linux), 61 (macOS), 10061 (Windows) = ECONNREFUSED
    final code = e.osError?.errorCode;
    if (code == 111 || code == 61 || code == 10061) return true;
    return e.osError?.message.toLowerCase().contains('refused') ?? false;
  }

  /// Canlı adresleri ARP verisiyle birleştirip [Device] listesi üretir.
  Future<List<Device>> _buildDevices(
    Map<String, int> aliveHosts,
    Map<String, ArpEntry> arpByIp,
    ScanConfig config,
  ) async {
    final now = DateTime.now();
    final devices = <Device>[];
    final seenMacs = <String>{};

    // Canlı bulunan adresler.
    for (final entry in aliveHosts.entries) {
      final arp = arpByIp[entry.key];
      final mac = arp?.mac ?? '';
      // Aynı MAC birden fazla IP'de görünüyorsa (çok arayüzlü cihaz)
      // yalnızca ilki listelenir.
      if (mac.isNotEmpty && !seenMacs.add(mac)) continue;

      devices.add(
        Device(
          ip: entry.key,
          mac: mac,
          vendor:
              mac.isEmpty
                  ? 'Bilinmiyor'
                  : await _macVendorService.getVendor(mac),
          arpType: arp?.type ?? ArpEntryType.unknown,
          isOnline: true,
          lastSeen: now,
          responseTimeMs: entry.value,
        ),
      );
    }

    // ARP tablosunda olup probe'a yanıt vermeyen cihazlar.
    //
    // Güvenlik duvarı tüm TCP'yi kapatmış olabilir; ARP girdisi varsa
    // cihaz ağda gerçekten mevcuttur. Bunlar "çevrimdışı" değil,
    // "yanıt vermiyor" olarak eklenir.
    for (final arp in arpByIp.values) {
      if (aliveHosts.containsKey(arp.ip)) continue;
      if (!_isInScannedRanges(arp.ip, config)) continue;
      if (!seenMacs.add(arp.mac)) continue;

      devices.add(
        Device(
          ip: arp.ip,
          mac: arp.mac,
          vendor: await _macVendorService.getVendor(arp.mac),
          arpType: arp.type,
          isOnline: false,
          lastSeen: now,
        ),
      );
    }

    devices.sort((a, b) => IpUtils.compareIps(a.ip, b.ip));
    return devices;
  }

  static bool _isInScannedRanges(String ip, ScanConfig config) {
    return config.ranges.any((range) => range.contains(ip));
  }

  /// Cihaz adlarını ters DNS ile çözümler.
  ///
  /// Çözümleme başarısız olursa cihaz hostname'siz kalır — bu normaldir,
  /// çoğu IoT cihazının PTR kaydı yoktur.
  Future<List<Device>> _resolveHostnames(
    List<Device> devices,
    _CancellationToken token,
  ) async {
    final results = await Future.wait(
      devices.map((device) async {
        if (token.isCancelled) return device;
        try {
          final addresses = await InternetAddress(
            device.ip,
          ).reverse().timeout(const Duration(milliseconds: 1200));
          final host = addresses.host;
          // Çözümlenemeyen adresler IP'nin kendisini döndürür.
          if (host.isEmpty || host == device.ip) return device;
          return device.copyWith(hostname: host);
        } catch (_) {
          return device;
        }
      }),
    );
    return results;
  }

  /// Tek bir cihazın portlarını tarar.
  Future<List<int>> _scanPorts(
    String ip,
    ScanConfig config,
    _CancellationToken token,
  ) async {
    final openPorts = <int>[];

    await Future.wait(
      config.ports.map((port) async {
        if (token.isCancelled) return;
        try {
          final socket = await Socket.connect(
            ip,
            port,
            timeout: config.portTimeout,
          );
          socket.destroy();
          openPorts.add(port);
        } catch (_) {
          // Kapalı veya filtrelenmiş port.
        }
      }),
    );

    openPorts.sort();
    return openPorts;
  }
}

/// Keşif probe'unun sonucu.
@immutable
class _ProbeResult {
  const _ProbeResult({
    required this.ip,
    required this.isAlive,
    required this.responseTimeMs,
  });

  final String ip;
  final bool isAlive;
  final int responseTimeMs;
}

/// Basit iptal bayrağı.
class _CancellationToken {
  var _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}
