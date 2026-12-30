import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/utils/vendor_name.dart';

void main() {
  test('tüzel ad markaya iner', () {
    const names = {
      'Hangzhou Hikvision Digital Technology Co.,Ltd.': 'Hikvision',
      'Zhejiang Dahua Technology Co., Ltd.': 'Dahua',
      'Routerboard.com': 'MikroTik',
      'Zyxel Communications Corporation': 'Zyxel',
      'Dell Inc.': 'Dell',
      'Apple, Inc.': 'Apple',
      'Espressif Inc.': 'Espressif',
      'Brother Industries, LTD.': 'Brother Industries',
    };
    for (final MapEntry(key: full, value: short) in names.entries) {
      expect(shortVendorName(full), short);
    }
  });

  test('yalnız ekten oluşan ad boşalmaz', () {
    expect(shortVendorName('Systems Inc.'), isNotEmpty);
  });
}
