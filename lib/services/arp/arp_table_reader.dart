import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:process_run/process_run.dart';

import '../../models/device_model.dart';
import 'arp_entry.dart';

/// İşletim sisteminin ARP tablosunu okuyup [ArpEntry] listesine çeviren
/// soyutlama.
///
/// Her platformun `arp` çıktısı farklı olduğu için ayrıştırma işi
/// platforma özel alt sınıflara devredilir. [ArpTableReader.forCurrentPlatform]
/// doğru implementasyonu seçer.
abstract class ArpTableReader {
  const ArpTableReader();

  /// Çalışılan platform için uygun okuyucuyu döndürür.
  factory ArpTableReader.forCurrentPlatform() {
    if (Platform.isWindows) return const WindowsArpTableReader();
    if (Platform.isMacOS || Platform.isIOS) return const BsdArpTableReader();
    if (Platform.isLinux || Platform.isAndroid) {
      return const LinuxArpTableReader();
    }
    return const UnsupportedArpTableReader();
  }

  /// Bu platformda ARP tablosu okunabiliyor mu.
  ///
  /// Android'de `arp` komutu genellikle erişilebilir değildir; bu durumda
  /// tarama ARP'sız (yalnızca TCP probe) moda düşer.
  bool get isSupported => true;

  /// Kullanıcıya gösterilecek, neden desteklenmediğini açıklayan mesaj.
  String? get unsupportedReason => null;

  /// Çalıştırılacak komut ve argümanları.
  @protected
  List<String> get command;

  /// Komut çıktısını ayrıştırır. Test edilebilirlik için public.
  @visibleForTesting
  List<ArpEntry> parse(String output);

  /// ARP tablosunu okur. Komut çalışmazsa boş liste döner — ARP
  /// zenginleştirmesi opsiyoneldir, taramayı çökertmemelidir.
  Future<List<ArpEntry>> read() async {
    if (!isSupported) return const [];
    try {
      final shell = Shell(verbose: false, throwOnError: false);
      final results = await shell.run(command.join(' '));
      final output = results.map((r) => r.outText).join('\n');
      return parse(output).where((e) => e.isReal).toList();
    } catch (e) {
      debugPrint('ARP tablosu okunamadı (${Platform.operatingSystem}): $e');
      return const [];
    }
  }

  /// MAC adresini `aa:bb:cc:dd:ee:ff` formatına getirir.
  ///
  /// BSD/macOS `arp` çıktısı baştaki sıfırları atar (`0:1e:c9:...`),
  /// bu yüzden her sekizli ayrıca sıfırla doldurulur.
  @protected
  static String normalizeMac(String raw) {
    final parts = raw.split(RegExp(r'[:-]'));
    if (parts.length != 6) return raw.toLowerCase();
    return parts.map((p) => p.padLeft(2, '0')).join(':').toLowerCase();
  }
}

/// Windows `arp -a` çıktısı:
/// ```
/// Arayüz: 192.168.1.34 --- 0x5
///   Internet Adresi       Fiziksel Adres        Tür
///   192.168.1.1           a0-b1-c2-d3-e4-f5     dinamik
/// ```
///
/// Türkçe Windows'ta son sütun `dinamik`/`statik` olarak yerelleştirilir,
/// bu yüzden tip sütunu her iki dilde de tanınır ve tanınmazsa
/// [ArpEntryType.unknown] olur — satır yine de kabul edilir.
class WindowsArpTableReader extends ArpTableReader {
  const WindowsArpTableReader();

  @override
  List<String> get command => ['arp', '-a'];

  static final _lineRegex = RegExp(
    r'^\s*(\d{1,3}(?:\.\d{1,3}){3})\s+'
    r'([0-9a-fA-F]{2}(?:[:-][0-9a-fA-F]{2}){5})'
    r'(?:\s+(\S+))?\s*$',
  );

  @override
  List<ArpEntry> parse(String output) {
    final entries = <ArpEntry>[];
    for (final line in _splitLines(output)) {
      final match = _lineRegex.firstMatch(line);
      if (match == null) continue;
      entries.add(
        ArpEntry(
          ip: match.group(1)!,
          mac: ArpTableReader.normalizeMac(match.group(2)!),
          type: _parseType(match.group(3)),
        ),
      );
    }
    return entries;
  }

  static ArpEntryType _parseType(String? raw) {
    if (raw == null) return ArpEntryType.unknown;
    final value = raw.toLowerCase();
    // İngilizce ve Türkçe Windows yerelleştirmeleri.
    if (value.startsWith('dynamic') || value.startsWith('dinamik')) {
      return ArpEntryType.dynamic;
    }
    if (value.startsWith('static') || value.startsWith('statik')) {
      return ArpEntryType.static;
    }
    return ArpEntryType.unknown;
  }
}

/// macOS / iOS / BSD `arp -an` çıktısı:
/// ```
/// ? (192.168.1.1) at a0:b1:c2:d3:e4:f5 on en0 ifscope [ethernet]
/// ? (192.168.1.55) at 0:1e:c9:1:2:3 on en0 permanent [ethernet]
/// ```
class BsdArpTableReader extends ArpTableReader {
  const BsdArpTableReader();

  @override
  List<String> get command => ['arp', '-an'];

  static final _lineRegex = RegExp(
    r'\((\d{1,3}(?:\.\d{1,3}){3})\)\s+at\s+'
    r'([0-9a-fA-F]{1,2}(?::[0-9a-fA-F]{1,2}){5})',
  );

  @override
  List<ArpEntry> parse(String output) {
    final entries = <ArpEntry>[];
    for (final line in _splitLines(output)) {
      final match = _lineRegex.firstMatch(line);
      if (match == null) continue;
      entries.add(
        ArpEntry(
          ip: match.group(1)!,
          mac: ArpTableReader.normalizeMac(match.group(2)!),
          // BSD'de kalıcı girdiler `permanent` olarak işaretlenir.
          type:
              line.contains('permanent')
                  ? ArpEntryType.static
                  : ArpEntryType.dynamic,
        ),
      );
    }
    return entries;
  }
}

/// Linux / Android. Modern dağıtımlarda `arp` yerine `ip neigh` bulunur;
/// ikisinin de çıktısı ayrıştırılır.
///
/// `ip neigh show`:
/// ```
/// 192.168.1.1 dev eth0 lladdr a0:b1:c2:d3:e4:f5 REACHABLE
/// ```
/// `arp -an`:
/// ```
/// ? (192.168.1.1) at a0:b1:c2:d3:e4:f5 [ether] on eth0
/// ```
class LinuxArpTableReader extends ArpTableReader {
  const LinuxArpTableReader();

  @override
  List<String> get command => ['ip', 'neigh', 'show'];

  static final _ipNeighRegex = RegExp(
    r'^(\d{1,3}(?:\.\d{1,3}){3})\s+.*?lladdr\s+'
    r'([0-9a-fA-F]{2}(?::[0-9a-fA-F]{2}){5})\s*(\S+)?',
  );

  static final _arpFallbackRegex = RegExp(
    r'\((\d{1,3}(?:\.\d{1,3}){3})\)\s+at\s+'
    r'([0-9a-fA-F]{1,2}(?::[0-9a-fA-F]{1,2}){5})',
  );

  @override
  List<ArpEntry> parse(String output) {
    final entries = <ArpEntry>[];
    for (final line in _splitLines(output)) {
      final neigh = _ipNeighRegex.firstMatch(line);
      if (neigh != null) {
        final state = neigh.group(3)?.toUpperCase();
        // FAILED / INCOMPLETE girdileri yanıt vermeyen adreslerdir.
        if (state == 'FAILED' || state == 'INCOMPLETE') continue;
        entries.add(
          ArpEntry(
            ip: neigh.group(1)!,
            mac: ArpTableReader.normalizeMac(neigh.group(2)!),
            type:
                state == 'PERMANENT'
                    ? ArpEntryType.static
                    : ArpEntryType.dynamic,
          ),
        );
        continue;
      }

      final arp = _arpFallbackRegex.firstMatch(line);
      if (arp != null) {
        entries.add(
          ArpEntry(
            ip: arp.group(1)!,
            mac: ArpTableReader.normalizeMac(arp.group(2)!),
            type:
                line.contains('PERM')
                    ? ArpEntryType.static
                    : ArpEntryType.dynamic,
          ),
        );
      }
    }
    return entries;
  }

  /// `ip neigh` yoksa `arp -an` ile tekrar dener.
  @override
  Future<List<ArpEntry>> read() async {
    final primary = await super.read();
    if (primary.isNotEmpty) return primary;

    try {
      final shell = Shell(verbose: false, throwOnError: false);
      final results = await shell.run('arp -an');
      final output = results.map((r) => r.outText).join('\n');
      return parse(output).where((e) => e.isReal).toList();
    } catch (e) {
      debugPrint('arp -an yedek komutu da başarısız: $e');
      return const [];
    }
  }
}

/// Web gibi ARP tablosuna hiç erişilemeyen platformlar için boş implementasyon.
class UnsupportedArpTableReader extends ArpTableReader {
  const UnsupportedArpTableReader();

  @override
  bool get isSupported => false;

  @override
  String? get unsupportedReason =>
      'Bu platformda ARP tablosu okunamıyor. Cihazlar yalnızca '
      'TCP yanıtlarına göre listelenecek, MAC adresi ve üretici '
      'bilgisi gösterilemeyecek.';

  @override
  List<String> get command => const [];

  @override
  List<ArpEntry> parse(String output) => const [];
}

/// Satır sonu karakteri platforma göre `\r\n` veya `\n` olabilir.
List<String> _splitLines(String input) => input.split(RegExp(r'\r?\n'));
