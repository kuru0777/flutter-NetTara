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
///
/// [port] verilirse o portta bütün adresler dinlenir: gruba yayınlanan
/// yanıt, tek bir adrese bağlı sokete Linux ve Android'de ulaşmaz.
Future<RawDatagramSocket> bindMulticastSocket({
  String? localIp,
  required int hops,
  int port = 0,
}) async {
  final address = localIp == null ? null : InternetAddress.tryParse(localIp);
  RawDatagramSocket socket;
  try {
    socket = await RawDatagramSocket.bind(
      port == 0 && address != null ? address : InternetAddress.anyIPv4,
      port,
      reuseAddress: true,
    );
  } on SocketException catch (e) {
    if (address == null || port != 0) rethrow;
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

/// [localIp] adresini taşıyan ağ arayüzü; bulunamazsa null.
Future<NetworkInterface?> interfaceOf(String? localIp) async {
  if (localIp == null) return null;
  for (final interface in await NetworkInterface.list(
    includeLoopback: true,
    type: InternetAddressType.IPv4,
  )) {
    if (interface.addresses.any((a) => a.address == localIp)) return interface;
  }
  return null;
}
