import 'package:flutter/foundation.dart';

import '../utils/ip_utils.dart';
import 'device_model.dart';

/// Adres panelindeki bir karenin durumu.
enum AddressState {
  /// Bir cihaz bu adreste.
  taken,

  /// Denendi, yanıt gelmedi. Boş olduğu kesin değildir: kapalı bir cihaz ya
  /// da bağlantıyı sessizce düşüren bir güvenlik duvarı da böyle görünür.
  silent,

  /// Tarama aralığında ama henüz denenmedi.
  pending,

  /// Tarama aralığının dışında.
  outside,

  /// Ağ adresi (cihaza verilmez).
  network,

  /// Yayın adresi (cihaza verilmez).
  broadcast,
}

/// Birbirini izleyen, yanıt vermemiş adresler.
@immutable
class FreeRun {
  const FreeRun(this.first, this.last);

  /// Son hane (0–255).
  final int first;
  final int last;

  int get length => last - first + 1;

  @override
  bool operator ==(Object other) =>
      other is FreeRun && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);

  @override
  String toString() => 'FreeRun($first-$last)';
}

/// 256 adreslik tek bir blok (`192.168.1.x`): hangi adres dolu, hangisi boş.
///
/// Teknisyenin kurulumdan önceki ilk sorusu "hangi IP boş"tur; cihaz listesi
/// bunu yalnızca dolaylı söyler.
@immutable
class AddressBlock {
  const AddressBlock({
    required this.base,
    required this.states,
    required this.devices,
  });

  /// Bloğun ilk adresi, sayısal (`192.168.1.0`).
  final int base;

  /// Son haneye göre 256 durum.
  final List<AddressState> states;

  /// Son hane -> cihaz.
  final Map<int, Device> devices;

  /// `192.168.1.`
  String get prefix {
    final text = IpUtils.formatIpv4(base);
    return text.substring(0, text.lastIndexOf('.') + 1);
  }

  /// `192.168.1.x`
  String get label => '${prefix}x';

  String addressAt(int octet) => IpUtils.formatIpv4(base + octet);

  int get takenCount => devices.length;

  bool get hasPending => states.contains(AddressState.pending);

  /// En uzun boş aralık; eşitlikte düşük adresli olan. Boş adres yoksa null.
  FreeRun? get longestFreeRun {
    FreeRun? best;
    int? start;
    for (var octet = 0; octet <= 256; octet++) {
      final silent = octet < 256 && states[octet] == AddressState.silent;
      if (silent) {
        start ??= octet;
        continue;
      }
      if (start != null) {
        final run = FreeRun(start, octet - 1);
        if (best == null || run.length > best.length) best = run;
        start = null;
      }
    }
    return best;
  }
}

/// Taranan aralıkların adres panelleri.
@immutable
class AddressPlan {
  const AddressPlan(this.blocks);

  static const empty = AddressPlan([]);

  final List<AddressBlock> blocks;

  /// Aralıklardan ve bulunan cihazlardan panelleri kurar.
  ///
  /// [scannedHosts] sıradaki kaç adresin denendiğidir; adresler aralık
  /// sırasıyla denendiği için ilk [scannedHosts] adres "denenmiş" sayılır.
  /// Null ise tarama bitmiştir, hepsi denenmiştir.
  ///
  /// Aralık dışında bulunan cihazlar (ONVIF başka alt ağdaki kamerayı da
  /// gösterir) kendi bloklarıyla sona eklenir.
  factory AddressPlan.build({
    required List<CidrRange> ranges,
    required List<Device> devices,
    int? scannedHosts,
  }) {
    final states = <int, List<AddressState>>{};
    final byBlock = <int, Map<int, Device>>{};

    List<AddressState> blockOf(int base) =>
        states.putIfAbsent(base, () => List.filled(256, AddressState.outside));

    var tried = 0;
    for (final range in ranges) {
      for (var value = range.firstHost; value <= range.lastHost; value++) {
        final isTried = scannedHosts == null || tried < scannedHosts;
        tried++;
        blockOf(value & ~0xFF)[value & 0xFF] = isTried
            ? AddressState.silent
            : AddressState.pending;
      }
      if (range.prefixLength < 31) {
        final network = range.network;
        final broadcast = range.lastHost + 1;
        blockOf(network & ~0xFF)[network & 0xFF] = AddressState.network;
        blockOf(broadcast & ~0xFF)[broadcast & 0xFF] = AddressState.broadcast;
      }
    }

    for (final device in devices) {
      final value = IpUtils.tryParseIpv4(device.ip);
      if (value == null) continue;
      final base = value & ~0xFF;
      blockOf(base)[value & 0xFF] = AddressState.taken;
      byBlock.putIfAbsent(base, () => {})[value & 0xFF] = device;
    }

    return AddressPlan([
      for (final MapEntry(key: base, value: blockStates) in states.entries)
        AddressBlock(
          base: base,
          states: List.unmodifiable(blockStates),
          devices: Map.unmodifiable(byBlock[base] ?? const <int, Device>{}),
        ),
    ]);
  }

  /// Gösterilecek ilk blok: cihaz bulunan ilk blok, yoksa ilk blok.
  int get initialIndex {
    final index = blocks.indexWhere((b) => b.takenCount > 0);
    return index < 0 ? 0 : index;
  }
}
