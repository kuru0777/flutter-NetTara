import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/ping_probe.dart';

void main() {
  test('yanıt süresi her dilde okunur', () {
    expect(
      PingProbe.parse(
        'Pinging 192.168.50.7 with 32 bytes of data:\r\n'
        'Reply from 192.168.50.7: bytes=32 time=14ms TTL=64\r\n',
      ),
      14,
    );
    expect(
      PingProbe.parse('192.168.50.7 cevabı: bayt=32 süre<1ms TTL=128\r\n'),
      1,
    );
    expect(
      PingProbe.parse(
        '64 bytes from 192.168.50.7: icmp_seq=1 ttl=64 time=3.42 ms',
      ),
      4,
    );
  });

  test('ulaşılamadı ve zaman aşımı yanıt sayılmaz', () {
    // Windows bu durumda da 0 koduyla çıkar.
    expect(
      PingProbe.parse('Reply from 192.168.50.5: Destination host unreachable.'),
      isNull,
    );
    expect(PingProbe.parse('İstek zaman aşımına uğradı.'), isNull);
    expect(PingProbe.parse(''), isNull);
  });

  test(
    'sistemin komutu gerçekten çalışır',
    () async {
      final answers = await const PingProbe().ping(['127.0.0.1', 'değil']);
      expect(answers.keys, ['127.0.0.1']);
    },
    skip: Platform.isWindows
        ? false
        : 'asıl hedef Windows; diğerlerinde kurulu olmayabilir',
  );
}
