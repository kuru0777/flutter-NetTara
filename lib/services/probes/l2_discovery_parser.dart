import 'dart:typed_data';

import '../../models/l2_neighbor.dart';
import 'cdp_parser.dart';
import 'lldp_parser.dart';

/// Ham bir Ethernet çerçevesini önce LLDP, sonra CDP olarak çözmeyi dener.
///
/// Yakalama katmanı (Aşama 2, pcap) her çerçeveyi buraya verir; hiçbiri
/// eşleşmezse `null` döner.
class L2DiscoveryParser {
  const L2DiscoveryParser._();

  static L2Neighbor? parse(Uint8List frame) =>
      LldpParser.parse(frame) ?? CdpParser.parse(frame);
}
