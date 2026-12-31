import 'dart:io';

import 'package:flutter/foundation.dart';

/// Çok noktaya yayın keşfi (ONVIF, mDNS) için UDP soketi açar.
///
/// [localIp] verilirse paketler o arayüzden çıkar. Verilmezse işletim
/// sistemi varsayılan yolu seçer: Wi-Fi ve kablo aynı anda bağlıyken ya da
/// VPN açıkken sorgu kameraların olmadığı ağa gidiyor, keşif boş dönüyordu.
///
/// Arayüze bağlanılamazsa (adres az önce değişmiş olabilir) varsayılan
/// yola düşülür; keşif tamamlayıcıdır, taramayı durdurmamalıdır.
Future<RawDatagramSocket> bindMulticastSocket({
  String? localIp,
  required int hops,
}) async {
  final address = localIp == null ? null : InternetAddress.tryParse(localIp);
  RawDatagramSocket socket;
  try {
    socket = await RawDatagramSocket.bind(
      address ?? InternetAddress.anyIPv4,
      0,
      reuseAddress: true,
    );
  } on SocketException catch (e) {
    if (address == null) rethrow;
    debugPrint('$localIp adresine bağlanılamadı, varsayılan yol: $e');
    socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      0,
      reuseAddress: true,
    );
  }

  if (address != null) {
    try {
      // Linux'ta yalnızca bind etmek giden arayüzü belirlemez.
      socket.setRawOption(
        RawSocketOption(
          RawSocketOption.levelIPv4,
          RawSocketOption.IPv4MulticastInterface,
          address.rawAddress,
        ),
      );
    } catch (e) {
      debugPrint('Çok noktaya yayın arayüzü seçilemedi: $e');
    }
  }

  socket.multicastHops = hops;
  socket.broadcastEnabled = true;
  return socket;
}
