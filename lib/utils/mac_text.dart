/// Metinden ya da bayttan `aa:bb:cc:dd:ee:ff` üretir; tek bir cihaza ait
/// olamayacak adreslerde (boş, yayın, yazılımın uydurduğu) null döner.
String? macFromBytes(List<int> bytes) {
  if (bytes.length != 6) return null;
  // En düşük bit yayın, ikincisi "yerel olarak verildi" demektir: üreticiyi
  // göstermez ve her bağlantıda değişebilir.
  if (bytes[0] & 0x03 != 0 || bytes.every((b) => b == 0)) return null;
  return [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join(':');
}

final _separators = RegExp('[:.-]');
final _twelveHex = RegExp(r'^[0-9a-fA-F]{12}$');

/// `A1B2C3D4E5F6`, `a1:b2:…` ya da `a1-b2-…` yazımını okur.
String? macFromText(String text) {
  final hex = text.replaceAll(_separators, '');
  if (!_twelveHex.hasMatch(hex)) return null;
  return macFromBytes([
    for (var i = 0; i < 12; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}

final _uuid = RegExp(
  r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-([0-9a-fA-F]{12})',
);

/// UUID'nin son hanesi. Kamera ve modemler kimliğini çoğu zaman MAC'ten
/// üretir ama rastgele de olabilir; ancak üreticisi biliniyorsa güvenilir.
String? macFromUuid(String text) {
  final tail = _uuid.firstMatch(text)?.group(1);
  return tail == null ? null : macFromText(tail);
}

/// Yazımı farklı iki MAC aynı mı (`A1-B2…` ve `a1:b2…`).
bool sameMac(String a, String b) =>
    a.replaceAll(_separators, '').toLowerCase() ==
    b.replaceAll(_separators, '').toLowerCase();
