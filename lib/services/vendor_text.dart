/// MAC üretici adı normalizasyonu — Flutter'dan bağımsız saf Dart.
///
/// Hem çalışma zamanı ([MacVendorService]) hem de üretim aracı
/// (`tool/build_vendor_db.dart`) bu iki fonksiyonu kullanır. Tek kaynak
/// olmaları kritik: aksi halde pakete gömülü asset ile indirilen veri
/// farklı biçimde üretilir ve kompakt satır biçimi bozulabilir.
library;

final _whitespaceRegex = RegExp(r'[\t\r\n]');

/// Üretici adındaki tab/CR/LF karakterlerini boşluğa çevirir ve kırpar.
///
/// Kompakt biçim `PREFIX<TAB>VENDOR\n` satır tabanlı olduğu için üretici
/// adında ham bir tab veya satır sonu, kaydı ikiye bölüp sessizce
/// bozardı.
String sanitizeVendor(String raw) =>
    raw.replaceAll(_whitespaceRegex, ' ').trim();

/// Üreticinin gerçek bir cihaz üreticisi olup olmadığı.
///
/// IEEE, bir 24-bit bloğu daha küçük tahsislere böldüğünde ana bloğun
/// üreticisini "IEEE Registration Authority" olarak işaretler; gizli
/// tahsisler ise "Private" olur. Bunları bir cihazın üreticisi gibi
/// göstermek yanıltıcıdır — kullanıcıya "Bilinmiyor" demek daha dürüst.
bool isMeaningfulVendor(String vendor) {
  if (vendor.isEmpty) return false;
  final lower = vendor.toLowerCase();
  return lower != 'private' && lower != 'ieee registration authority';
}
