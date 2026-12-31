import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import '../../models/l2_neighbor.dart';
import 'l2_discovery_parser.dart';

/// Bir L2 yakalama denemesinin sonucu.
enum L2CaptureStatus {
  /// Dinleme yapıldı (komşu bulunmuş ya da bulunmamış olabilir).
  ok,

  /// Paket yakalama kütüphanesi (Windows'ta Npcap) kurulu değil.
  libraryMissing,

  /// Uygun bir ağ arayüzü bulunamadı.
  noDevice,

  /// Yakalama sırasında hata (izin yok, arayüz açılamadı vb.).
  error,

  /// Bu platform ham yakalamayı desteklemiyor (mobil/web).
  unsupported,
}

@immutable
class L2CaptureOutcome {
  const L2CaptureOutcome({
    required this.status,
    this.neighbors = const [],
    this.framesSeen = 0,
    this.message,
  });

  final L2CaptureStatus status;
  final List<L2Neighbor> neighbors;

  /// Filtreyi geçip yakalanan toplam çerçeve sayısı. Tanılama için: `> 0`
  /// ama komşu yoksa çerçeveler çözülemedi; `0` ise bu linkte hiç eşleşen
  /// çerçeve yok (WiFi / yönetilemez port / yanlış arayüz).
  final int framesSeen;

  final String? message;

  bool get isOk => status == L2CaptureStatus.ok;
}

/// LLDP/CDP çerçevelerini ham paket yakalama ile pasif olarak dinleyip
/// [L2Neighbor] listesine çeviren soyutlama.
///
/// Yakalama libpcap (Linux/macOS) / Npcap (Windows) üzerinden `dart:ffi` ile
/// yapılır ve engelleyici olduğu için ayrı bir isolate'te çalışır. Mobil/web
/// desteklenmez. [ArpTableReader] deseniyle aynı: [forCurrentPlatform] doğru
/// implementasyonu seçer, başarısızlıkta uygulamayı çökertmez.
abstract class L2CaptureReader {
  const L2CaptureReader();

  factory L2CaptureReader.forCurrentPlatform() {
    if (kIsWeb) return const _UnsupportedL2Capture();
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      return const PcapL2Capture();
    }
    return const _UnsupportedL2Capture();
  }

  /// Bu platformda ham yakalama teorik olarak mümkün mü (mobil/web değil).
  bool get isSupported;

  /// LLDP/CDP çerçevelerini [timeout] boyunca dinler.
  ///
  /// [localIp] verilirse o IP'ye sahip arayüzde dinlenir; yoksa IPv4'ü olan
  /// ilk arayüz seçilir. Dinleme pasiftir: switch'ler LLDP'yi ~30 sn, CDP'yi
  /// ~60 sn'de bir yaydığı için anlamlı bir sonuç için timeout ≥ ~65 sn olmalı.
  Future<L2CaptureOutcome> listen({
    String? localIp,
    Duration timeout = const Duration(seconds: 65),
    String? bpfFilter,
  });
}

/// Mobil/web: ham L2 yakalama mümkün değil.
class _UnsupportedL2Capture extends L2CaptureReader {
  const _UnsupportedL2Capture();

  @override
  bool get isSupported => false;

  @override
  Future<L2CaptureOutcome> listen({
    String? localIp,
    Duration timeout = const Duration(seconds: 65),
    String? bpfFilter,
  }) async {
    return const L2CaptureOutcome(
      status: L2CaptureStatus.unsupported,
      message:
          'Bu platform ham paket yakalamayı desteklemiyor; LLDP/CDP keşfi '
          'yalnızca masaüstünde çalışır.',
    );
  }
}

/// libpcap/Npcap üzerinden masaüstü yakalama.
class PcapL2Capture extends L2CaptureReader {
  const PcapL2Capture();

  @override
  bool get isSupported => true;

  @override
  Future<L2CaptureOutcome> listen({
    String? localIp,
    Duration timeout = const Duration(seconds: 65),
    String? bpfFilter,
  }) async {
    // Kütüphane var mı? Ana isolate'te hızlı kontrol (yakalama başlatmadan).
    if (PcapBindings.tryOpen() == null) {
      return const L2CaptureOutcome(
        status: L2CaptureStatus.libraryMissing,
        message:
            'Paket yakalama sürücüsü bulunamadı. Windows\'ta LLDP/CDP keşfi '
            'için Npcap kurulmalı (npcap.com), "WinPcap uyumlu mod" seçili. '
            'Linux/macOS\'ta libpcap gerekir.',
      );
    }

    try {
      // Yakalama engelleyicidir → ayrı isolate.
      return await Isolate.run(
        () => _captureInIsolate(localIp, timeout.inMilliseconds, bpfFilter),
      );
    } catch (e) {
      return L2CaptureOutcome(
        status: L2CaptureStatus.error,
        message: 'Yakalama başarısız: $e',
      );
    }
  }
}

/// Isolate içinde çalışan gerçek yakalama döngüsü.
///
/// Kendi içinde kütüphaneyi açar (Pointer'lar isolate'ler arası taşınamaz),
/// arayüzü seçer, BPF filtresi kurar ve süre dolana kadar çerçeve toplar.
L2CaptureOutcome _captureInIsolate(
  String? localIp,
  int timeoutMs,
  String? bpfFilter,
) {
  final bindings = PcapBindings.tryOpen();
  if (bindings == null) {
    return const L2CaptureOutcome(status: L2CaptureStatus.libraryMissing);
  }
  return bindings.capture(
    localIp: localIp,
    timeoutMs: timeoutMs,
    bpfFilter: bpfFilter,
  );
}

/// libpcap/Npcap FFI bağlamaları. Yalnızca ihtiyaç duyulan çağrılar.
class PcapBindings {
  PcapBindings._(this._lib);

  final DynamicLibrary _lib;

  /// Kütüphaneyi açmayı dener; kurulu değilse `null`.
  static PcapBindings? tryOpen() {
    final lib = _openLibrary();
    return lib == null ? null : PcapBindings._(lib);
  }

  static DynamicLibrary? _openLibrary() {
    final candidates = Platform.isWindows
        ? const ['wpcap.dll']
        : Platform.isMacOS
        ? const ['libpcap.dylib', '/usr/lib/libpcap.A.dylib']
        : const ['libpcap.so.1', 'libpcap.so'];
    for (final name in candidates) {
      try {
        return DynamicLibrary.open(name);
      } catch (_) {
        // sıradaki adayı dene
      }
    }
    return null;
  }

  // pcap_pkthdr içinde caplen ofseti: ts (struct timeval) boyutuna bağlı.
  // Windows'ta long 32-bit → timeval 8 bayt → caplen@8; 64-bit POSIX'te
  // timeval 16 bayt → caplen@16.
  static final int _capLenOffset = Platform.isWindows ? 8 : 16;

  static const int _snapLen = 65536;
  static const int _promisc = 1;
  static const int _readTimeoutMs = 1000;
  static const int _netmaskUnknown = 0xFFFFFFFF;

  // LLDP (ether proto 0x88cc) + CDP (ether dst 01:00:0c:cc:cc:cc).
  static const String _filter =
      'ether proto 0x88cc or ether dst 01:00:0c:cc:cc:cc';

  /// pcap'in gördüğü arayüzleri (ad + IPv4 adresleri) listeler. Tanılama ve
  /// (ileride) kullanıcıya arayüz seçtirmek için. Ana isolate'te güvenli
  /// (engelleyici değil).
  List<({String name, List<String> ips})> listDevices() {
    final findAllDevs = _lib
        .lookupFunction<
          Int32 Function(Pointer<Pointer<Void>>, Pointer<Uint8>),
          int Function(Pointer<Pointer<Void>>, Pointer<Uint8>)
        >('pcap_findalldevs');
    final freeAllDevs = _lib
        .lookupFunction<
          Void Function(Pointer<Void>),
          void Function(Pointer<Void>)
        >('pcap_freealldevs');

    final errbuf = calloc<Uint8>(256);
    final alldevsPP = calloc<Pointer<Void>>();
    final devices = <({String name, List<String> ips})>[];
    try {
      if (findAllDevs(alldevsPP, errbuf) != 0) return devices;
      var devAddr = alldevsPP.value.address;
      while (devAddr != 0) {
        final nameAddr = _ptrField(devAddr, 8);
        var name = '?';
        if (nameAddr != 0) {
          try {
            name = Pointer<Utf8>.fromAddress(nameAddr).toDartString();
          } catch (_) {}
        }
        final ips = <String>[];
        var addrAddr = _ptrField(devAddr, 24);
        while (addrAddr != 0) {
          final sa = _ptrField(addrAddr, 8);
          if (sa != 0) {
            final ip = _readIpv4(sa);
            if (ip != null) ips.add(ip);
          }
          addrAddr = _ptrField(addrAddr, 0);
        }
        devices.add((name: name, ips: ips));
        devAddr = _ptrField(devAddr, 0);
      }
      freeAllDevs(alldevsPP.value);
    } finally {
      calloc.free(errbuf);
      calloc.free(alldevsPP);
    }
    return devices;
  }

  L2CaptureOutcome capture({
    String? localIp,
    required int timeoutMs,
    String? bpfFilter,
  }) {
    final findAllDevs = _lib
        .lookupFunction<
          Int32 Function(Pointer<Pointer<Void>>, Pointer<Uint8>),
          int Function(Pointer<Pointer<Void>>, Pointer<Uint8>)
        >('pcap_findalldevs');
    final freeAllDevs = _lib
        .lookupFunction<
          Void Function(Pointer<Void>),
          void Function(Pointer<Void>)
        >('pcap_freealldevs');
    final openLive = _lib
        .lookupFunction<
          Pointer<Void> Function(
            Pointer<Utf8>,
            Int32,
            Int32,
            Int32,
            Pointer<Uint8>,
          ),
          Pointer<Void> Function(Pointer<Utf8>, int, int, int, Pointer<Uint8>)
        >('pcap_open_live');
    final compile = _lib
        .lookupFunction<
          Int32 Function(
            Pointer<Void>,
            Pointer<Void>,
            Pointer<Utf8>,
            Int32,
            Uint32,
          ),
          int Function(Pointer<Void>, Pointer<Void>, Pointer<Utf8>, int, int)
        >('pcap_compile');
    final setFilter = _lib
        .lookupFunction<
          Int32 Function(Pointer<Void>, Pointer<Void>),
          int Function(Pointer<Void>, Pointer<Void>)
        >('pcap_setfilter');
    final freeCode = _lib
        .lookupFunction<
          Void Function(Pointer<Void>),
          void Function(Pointer<Void>)
        >('pcap_freecode');
    final nextEx = _lib
        .lookupFunction<
          Int32 Function(
            Pointer<Void>,
            Pointer<Pointer<Void>>,
            Pointer<Pointer<Uint8>>,
          ),
          int Function(
            Pointer<Void>,
            Pointer<Pointer<Void>>,
            Pointer<Pointer<Uint8>>,
          )
        >('pcap_next_ex');
    final close = _lib
        .lookupFunction<
          Void Function(Pointer<Void>),
          void Function(Pointer<Void>)
        >('pcap_close');

    final errbuf = calloc<Uint8>(256);
    final alldevsPP = calloc<Pointer<Void>>();

    try {
      if (findAllDevs(alldevsPP, errbuf) != 0) {
        return L2CaptureOutcome(
          status: L2CaptureStatus.error,
          message: 'Arayüzler listelenemedi: ${_readErr(errbuf)}',
        );
      }

      final deviceAddr = _selectDevice(alldevsPP.value.address, localIp);
      if (deviceAddr == 0) {
        freeAllDevs(alldevsPP.value);
        return const L2CaptureOutcome(status: L2CaptureStatus.noDevice);
      }

      final namePtr = Pointer<Utf8>.fromAddress(_ptrField(deviceAddr, 8));
      final handle = openLive(
        namePtr,
        _snapLen,
        _promisc,
        _readTimeoutMs,
        errbuf,
      );
      if (handle == nullptr) {
        freeAllDevs(alldevsPP.value);
        return L2CaptureOutcome(
          status: L2CaptureStatus.error,
          message: 'Arayüz açılamadı (izin?): ${_readErr(errbuf)}',
        );
      }

      // BPF filtresini derle ve uygula (başarısız olsa da dinlemeye devam).
      // bpfFilter '' verilirse tüm çerçeveler geçer (tanılama).
      final bpf = calloc<Uint8>(32); // struct bpf_program (≥16 bayt)
      final filterStr = (bpfFilter ?? _filter).toNativeUtf8();
      if (compile(handle, bpf.cast(), filterStr, 1, _netmaskUnknown) == 0) {
        setFilter(handle, bpf.cast());
      }

      final neighbors = <String, L2Neighbor>{};
      var framesSeen = 0;
      final hdrPP = calloc<Pointer<Void>>();
      final dataPP = calloc<Pointer<Uint8>>();
      final deadline = DateTime.now().add(Duration(milliseconds: timeoutMs));

      try {
        while (DateTime.now().isBefore(deadline)) {
          final rc = nextEx(handle, hdrPP, dataPP);
          if (rc == 1) {
            framesSeen++;
            final caplen = _u32Field(hdrPP.value.address, _capLenOffset);
            if (caplen > 0 && caplen <= _snapLen) {
              final frame = Uint8List(caplen)
                ..setAll(0, dataPP.value.asTypedList(caplen));
              final neighbor = L2DiscoveryParser.parse(frame);
              if (neighbor != null) neighbors[_key(neighbor)] = neighbor;
            }
          } else if (rc == 0) {
            continue; // zaman aşımı — döngü süresi kontrol edilir
          } else {
            break; // hata / dosya sonu
          }
        }
      } finally {
        freeCode(bpf.cast());
        calloc.free(bpf);
        malloc.free(filterStr);
        calloc.free(hdrPP);
        calloc.free(dataPP);
        close(handle);
        freeAllDevs(alldevsPP.value);
      }

      return L2CaptureOutcome(
        status: L2CaptureStatus.ok,
        neighbors: neighbors.values.toList(),
        framesSeen: framesSeen,
      );
    } finally {
      calloc.free(errbuf);
      calloc.free(alldevsPP);
    }
  }

  /// [localIp]'ye sahip arayüzü, yoksa IPv4'ü olan ilk (loopback olmayan)
  /// arayüzü seçer. `pcap_if` bağlı listesini yürür. Adres 0 ise null.
  static int _selectDevice(int firstDevAddr, String? localIp) {
    var devAddr = firstDevAddr;
    var fallback = 0;
    while (devAddr != 0) {
      var addrAddr = _ptrField(devAddr, 24); // pcap_if.addresses
      while (addrAddr != 0) {
        final sockaddrAddr = _ptrField(addrAddr, 8); // pcap_addr.addr
        if (sockaddrAddr != 0) {
          final ip = _readIpv4(sockaddrAddr);
          if (ip != null) {
            if (localIp != null && ip == localIp) return devAddr;
            if (fallback == 0 && !ip.startsWith('127.')) fallback = devAddr;
          }
        }
        addrAddr = _ptrField(addrAddr, 0); // pcap_addr.next
      }
      devAddr = _ptrField(devAddr, 0); // pcap_if.next
    }
    return fallback;
  }

  /// sockaddr(_in) içinden IPv4 dizesi. AF_INET=2; adres offset 4'te.
  static String? _readIpv4(int sockaddrAddr) {
    final fam0 = _u8Field(sockaddrAddr, 0);
    final fam1 = _u8Field(sockaddrAddr, 1);
    // AF_INET Linux/Windows'ta offset 0'da, BSD/macOS'ta offset 1'de (sa_len).
    final isInet = fam0 == 2 || fam1 == 2;
    if (!isInet) return null;
    final a = _u8Field(sockaddrAddr, 4);
    final b = _u8Field(sockaddrAddr, 5);
    final c = _u8Field(sockaddrAddr, 6);
    final d = _u8Field(sockaddrAddr, 7);
    return '$a.$b.$c.$d';
  }

  static int _ptrField(int base, int offset) =>
      Pointer<IntPtr>.fromAddress(base + offset).value;

  static int _u32Field(int base, int offset) =>
      Pointer<Uint32>.fromAddress(base + offset).value;

  static int _u8Field(int base, int offset) =>
      Pointer<Uint8>.fromAddress(base + offset).value;

  static String _readErr(Pointer<Uint8> errbuf) {
    try {
      return errbuf.cast<Utf8>().toDartString();
    } catch (_) {
      return 'bilinmeyen hata';
    }
  }

  static String _key(L2Neighbor n) =>
      '${n.protocol.name}|${n.chassisId}|${n.portId}|${n.systemName}';
}
