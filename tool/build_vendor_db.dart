// MAC üretici veritabanını kompakt biçime dönüştürür.
//
// Kaynak `assets/mac-vendors-export.json` (~11 MB) her kayıt için beş alan
// taşır ama uygulama yalnızca `macPrefix` ve `vendorName` kullanır. Bu araç
// gereksiz alanları ve JSON söz dizimini atarak satır tabanlı, ~1.5 MB'lık
// `assets/mac-vendors.compact` dosyasını üretir.
//
// Kaynak JSON depoda kalır (uzaktan güncelleme URL'si ona işaret eder) ama
// artık APK'ya paketlenmez.
//
// Çalıştırma:
//   dart run tool/build_vendor_db.dart
//
// Biçim: her satır `PREFIX<TAB>VENDOR`. PREFIX, ayraçsız büyük harf hex
// önektir (6, 7 veya 9 hane — sırasıyla MA-L, MA-M, MA-S bloklarına karşılık
// gelir). Uzun önekler korunur; çalışma zamanı en-uzun-önek eşlemesi yapar.

import 'dart:convert';
import 'dart:io';

// Temizleme/filtreleme çalışma zamanıyla PAYLAŞILIR; asset ile runtime
// aynı biçimi üretsin diye tek kaynaktan gelir (Flutter'dan bağımsız).
import 'package:nettara/services/vendor_text.dart';

const _sourcePath = 'assets/mac-vendors-export.json';
const _outputPath = 'assets/mac-vendors.compact';

void main() {
  final sourceFile = File(_sourcePath);
  if (!sourceFile.existsSync()) {
    stderr.writeln('Kaynak bulunamadı: $_sourcePath');
    exitCode = 1;
    return;
  }

  final decoded = jsonDecode(sourceFile.readAsStringSync());
  if (decoded is! List) {
    stderr.writeln('Beklenen JSON dizisi değil.');
    exitCode = 1;
    return;
  }

  final lines = <String>[];
  var skipped = 0;

  for (final item in decoded) {
    if (item is! Map) {
      skipped++;
      continue;
    }
    final rawPrefix = item['macPrefix'];
    final rawVendor = item['vendorName'];
    if (rawPrefix is! String || rawVendor is! String) {
      skipped++;
      continue;
    }

    final prefix = rawPrefix.replaceAll(RegExp('[:-]'), '').toUpperCase();
    final vendor = sanitizeVendor(rawVendor);

    // isMeaningfulVendor: boş, "Private" ve "IEEE Registration Authority"
    // gibi placeholder'ları eler — runtime ile aynı kaynak.
    if (prefix.isEmpty || !isMeaningfulVendor(vendor)) {
      skipped++;
      continue;
    }
    lines.add('$prefix\t$vendor');
  }

  // Kararlı çıktı için sırala (git diff'leri anlamlı olsun).
  lines.sort();

  final output = '${lines.join('\n')}\n';
  File(_outputPath).writeAsStringSync(output);

  final sourceKb = sourceFile.lengthSync() / 1024;
  final outputKb = File(_outputPath).lengthSync() / 1024;
  stdout.writeln('Kaynak : ${sourceKb.toStringAsFixed(0)} KB');
  stdout.writeln(
    'Çıktı  : ${outputKb.toStringAsFixed(0)} KB '
    '(${lines.length} kayıt, $skipped atlandı)',
  );
  stdout.writeln(
    'Küçülme: %${(100 * (1 - outputKb / sourceKb)).toStringAsFixed(1)}',
  );
}
