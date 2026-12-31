import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../utils/mac_text.dart';
import 'udp_query.dart';

/// Bir Ubiquiti cihazının keşif yanıtı.
@immutable
class UbiquitiDevice {
  const UbiquitiDevice({this.name, this.model, this.mac});

  final String? mac;

  /// Cihaza verilen ad.
  final String? name;

  /// Model (`LiteBeam 5AC` ya da kısa kodu `LBE-5AC-Gen2`).
  final String? model;

  static final _switch = RegExp(
    r'^(us|usw|usl|es|tsw)\b',
    caseSensitive: false,
  );
  static final _router = RegExp(
    r'^(er|usg|udm|udr|uxg|ucg|edgerouter|unifi security gateway|dream)',
    caseSensitive: false,
  );
  static final _camera = RegExp(r'^uv[cp]\b', caseSensitive: false);

  /// Katalogdaki protokol etiketi. Ubiquiti'nin kalan ürünleri telsizdir.
  String get protocol {
    final text = model ?? '';
    if (_switch.hasMatch(text) || text.toLowerCase().contains('switch')) {
      return 'ubnt_switch';
    }
    if (_router.hasMatch(text)) return 'ubnt_router';
    if (_camera.hasMatch(text)) return 'ubnt_camera';
    return 'ubnt_radio';
  }
}

/// Ubiquiti cihazlarına modelini sorar (UDP 10001).
///
/// Üreticinin kendi bulma aracının sorduğu sorudur; airMAX, UniFi ve EdgeMAX
/// oturum açmadan yanıt verir. Telsiz köprüler web arayüzünde yalnız sunucu
/// yazılımını gösterdiği için başka yoldan tanınmıyor.
class UbiquitiProbe {
  const UbiquitiProbe({
    this.timeout = const Duration(milliseconds: 1500),
    this.port = 10001,
  });

  final Duration timeout;
  final int port;

  @visibleForTesting
  static final query = Uint8List.fromList(const [1, 0, 0, 0]);

  Future<Map<String, UbiquitiDevice>> devicesOf(
    Iterable<String> ips, {
    bool Function()? isCancelled,
  }) => askEach(
    ips,
    port: port,
    query: query,
    parse: parse,
    timeout: timeout,
    isCancelled: isCancelled,
  );

  static const _mac = 0x01;
  static const _macAndIp = 0x02;
  static const _name = 0x0B;
  static const _shortModel = 0x0C;
  static const _fullModel = 0x14;

  /// Yanıt: sürüm, komut, uzunluk (2) ve ardından tür, uzunluk (2), değer.
  @visibleForTesting
  static UbiquitiDevice? parse(Uint8List data) {
    if (data.length < 7 || (data[0] != 1 && data[0] != 2)) return null;
    String? name;
    String? shortModel;
    String? fullModel;
    String? mac;
    var offset = 4;
    while (offset + 3 <= data.length) {
      final type = data[offset];
      final length = data[offset + 1] << 8 | data[offset + 2];
      offset += 3;
      if (offset + length > data.length) break;
      final value = Uint8List.sublistView(data, offset, offset + length);
      offset += length;
      switch (type) {
        case _mac when length == 6:
          mac ??= macFromBytes(value);
        case _macAndIp when length == 10:
          mac ??= macFromBytes(value.sublist(0, 6));
        case _name:
          name = _text(value);
        case _shortModel:
          shortModel = _text(value);
        case _fullModel:
          fullModel = _text(value);
      }
    }
    if (name == null && shortModel == null && fullModel == null) return null;
    return UbiquitiDevice(name: name, model: fullModel ?? shortModel, mac: mac);
  }

  static String? _text(Uint8List value) {
    final text = utf8
        .decode(value, allowMalformed: true)
        .replaceAll(RegExp(r'[\x00-\x1F]'), '')
        .trim();
    return text.isEmpty || text.length > 64 ? null : text;
  }
}
