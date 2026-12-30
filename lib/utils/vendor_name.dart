/// IEEE kayıtlarındaki tüzel adı listede okunacak kısa ada indirir.
///
/// "Hangzhou Hikvision Digital Technology Co.,Ltd." teknisyen için
/// "Hikvision"dır; uzun ad telefonda satırı doldurup markayı gizliyordu.
/// Cihaz ayrıntısında tam ad olduğu gibi gösterilir.
String shortVendorName(String vendor) {
  final lower = vendor.toLowerCase();
  for (final (needle, brand) in _brands) {
    if (lower.contains(needle)) return brand;
  }

  var name = vendor.trim();
  String previous;
  do {
    previous = name;
    name = name.replaceFirst(_suffix, '').trim();
    name = name.replaceFirst(RegExp(r'[,.\s]+$'), '');
  } while (name != previous && name.isNotEmpty);

  return name.isEmpty ? vendor.trim() : name;
}

/// Tüzel adında marka başta olmayan üreticiler. Sahada sık görülenler.
const _brands = <(String, String)>[
  ('hikvision', 'Hikvision'),
  ('dahua', 'Dahua'),
  ('uniview', 'Uniview'),
  ('xiongmai', 'Xiongmai'),
  ('tiandy', 'Tiandy'),
  ('milesight', 'Milesight'),
  ('axis communications', 'Axis'),
  ('hanwha', 'Hanwha'),
  ('reolink', 'Reolink'),
  ('tp-link', 'TP-Link'),
  ('ubiquiti', 'Ubiquiti'),
  ('zyxel', 'Zyxel'),
  ('mikrotik', 'MikroTik'),
  ('routerboard', 'MikroTik'),
  ('hewlett packard', 'HP'),
  ('cisco', 'Cisco'),
  ('synology', 'Synology'),
  ('samsung', 'Samsung'),
  ('huawei', 'Huawei'),
];

final _suffix = RegExp(
  r'[\s,.]*\b(co\.?,?\s*ltd|co|ltd|limited|inc|incorporated|corp|corporation|'
  r'company|gmbh|ag|s\.?a|s\.?r\.?l|llc|b\.?v|a/s|ab|oy|plc|pte|'
  r'technology|technologies|electronics|communications?|international|'
  r'digital|systems?|networks?)\.?\s*$',
  caseSensitive: false,
);
