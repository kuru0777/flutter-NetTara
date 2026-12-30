import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/models/ip_history_model.dart';

void main() {
  final t = AppLocalizationsTr();

  final now = DateTime(2026, 8, 7, 12);

  IpInfo record(
    String ip, {
    required int daysAgo,
    int? firstSeenDaysAgo,
    int observations = 1,
  }) {
    return IpInfo(
      ip: ip,
      lastSeen: now.subtract(Duration(days: daysAgo)),
      firstSeen: now.subtract(Duration(days: firstSeenDaysAgo ?? daysAgo)),
      observationCount: observations,
    );
  }

  group('IpTypeAssessment', () {
    test('kayıt yoksa belirsiz döner', () {
      final assessment = IpTypeAssessment.evaluate([]);

      expect(assessment.type, IpAddressType.unknown);
      expect(assessment.confidence, IpTypeConfidence.low);
    });

    test('son dönemde birden fazla IP kullanılmışsa dinamiktir', () {
      final assessment = IpTypeAssessment.evaluate([
        record('192.168.1.50', daysAgo: 0),
        record('192.168.1.51', daysAgo: 3),
      ]);

      expect(assessment.type, IpAddressType.dynamic);
      expect(assessment.confidence, IpTypeConfidence.high);
    });

    test(
      'geçmişte değişip son dönemde sabitlenen cihaz düşük güvenle statiktir',
      () {
        // Eski kural bunu sonsuza kadar "dinamik" sayıyordu.
        final assessment = IpTypeAssessment.evaluate([
          record(
            '192.168.1.50',
            daysAgo: 0,
            firstSeenDaysAgo: 40,
            observations: 30,
          ),
          record('192.168.1.99', daysAgo: 120, firstSeenDaysAgo: 200),
        ]);

        expect(assessment.type, IpAddressType.static);
        expect(assessment.confidence, IpTypeConfidence.low);
      },
    );

    test('kısa gözlem süresi statik kararı için yetersizdir', () {
      // Tek bir taramada görülen cihaz "statik" ilan edilmemeli.
      final assessment = IpTypeAssessment.evaluate([
        record('192.168.1.50', daysAgo: 0, observations: 1),
      ]);

      expect(assessment.type, IpAddressType.unknown);
    });

    test('uzun süre tek IP kullanan cihaz yüksek güvenle statiktir', () {
      final assessment = IpTypeAssessment.evaluate([
        record(
          '192.168.1.64',
          daysAgo: 0,
          firstSeenDaysAgo: 60,
          observations: 120,
        ),
      ]);

      expect(assessment.type, IpAddressType.static);
      expect(assessment.confidence, IpTypeConfidence.high);
    });

    test('orta uzunlukta gözlem orta güven verir', () {
      final assessment = IpTypeAssessment.evaluate([
        record(
          '192.168.1.64',
          daysAgo: 0,
          firstSeenDaysAgo: 10,
          observations: 20,
        ),
      ]);

      expect(assessment.type, IpAddressType.static);
      expect(assessment.confidence, IpTypeConfidence.medium);
    });
  });

  group('IpHistory serileştirme', () {
    test('eski kayıtlarda eksik alanları tolere eder', () {
      // v1.0 formatı: firstSeen ve observationCount yoktu.
      final history = IpHistory.fromMap('a0:b1:c2:d3:e4:f5', {
        'vendor': 'Hikvision',
        'records': [
          {'ip': '192.168.1.64', 'lastSeen': now.toIso8601String()},
        ],
      });

      expect(history.vendor, 'Hikvision');
      expect(history.ipRecords.single.observationCount, 1);
      expect(history.ipRecords.single.firstSeen, now);
    });

    test('kayıtları en yeniden eskiye sıralar', () {
      final history = IpHistory.fromMap('a0:b1:c2:d3:e4:f5', {
        'vendor': 'Test',
        'records': [
          record('192.168.1.10', daysAgo: 30).toMap(),
          record('192.168.1.20', daysAgo: 1).toMap(),
          record('192.168.1.30', daysAgo: 60).toMap(),
        ],
      });

      expect(history.currentIp, '192.168.1.20');
      expect(history.distinctIpCount, 3);
    });

    test('vendor eksikse Bilinmiyor kullanır', () {
      final history = IpHistory.fromMap('a0:b1:c2:d3:e4:f5', {
        'records': <Map<String, dynamic>>[],
      });

      expect(history.vendor, 'Bilinmiyor');
    });

    test('görünen ad etiket > hostname > vendor önceliğini uygular', () {
      final base = {
        'vendor': 'Hikvision',
        'records': [record('192.168.1.64', daysAgo: 0).toMap()],
      };

      expect(IpHistory.fromMap('mac', base).titleOf(t), 'Hikvision');
      expect(
        IpHistory.fromMap('mac', {...base, 'hostname': 'cam-01'}).titleOf(t),
        'cam-01',
      );
      expect(
        IpHistory.fromMap('mac', {
          ...base,
          'hostname': 'cam-01',
          'label': 'Otopark Kamerası',
        }).titleOf(t),
        'Otopark Kamerası',
      );
    });
  });
}
