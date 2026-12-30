import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/l10n/app_localizations_en.dart';
import 'package:nettara/l10n/app_localizations_tr.dart';
import 'package:nettara/l10n/labels.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/scan_config.dart';
import 'package:nettara/utils/port_service_mapper.dart';

void main() {
  group('Servis eşleme', () {
    test('bilinen portları isimlendirir', () {
      expect(PortServiceMapper.serviceName(80), 'HTTP');
      expect(PortServiceMapper.serviceName(554), 'RTSP');
      expect(PortServiceMapper.serviceName(8899), 'ONVIF');
      expect(PortServiceMapper.serviceName(9100), 'JetDirect');
    });

    test('bilinmeyen port için ad uydurmaz', () {
      expect(PortServiceMapper.serviceName(12345), isNull);
    });

    test('port listesini okunabilir metne çevirir', () {
      expect(PortServiceMapper.formatPorts([]), '');
      expect(PortServiceMapper.formatPorts([80]), '80 (HTTP)');
      expect(PortServiceMapper.formatPorts([80, 554]), '80 (HTTP), 554 (RTSP)');
      expect(PortServiceMapper.formatPorts([9999]), '9999');
    });
  });

  group('Risk değerlendirmesi', () {
    test('açık port yoksa risk yoktur', () {
      expect(PortServiceMapper.assessDevice([]), RiskLevel.none);
    });

    test('yalnızca şifreli servisler düşük risktir', () {
      expect(PortServiceMapper.assessDevice([443]), RiskLevel.none);
      expect(PortServiceMapper.assessDevice([22]), RiskLevel.low);
    });

    test('şifresiz kimlik doğrulama yüksek risktir', () {
      expect(PortServiceMapper.assessDevice([23]), RiskLevel.high);
      expect(PortServiceMapper.assessDevice([21]), RiskLevel.high);
      expect(PortServiceMapper.assessDevice([445]), RiskLevel.high);
      expect(PortServiceMapper.assessDevice([3389]), RiskLevel.high);
    });

    test('en yüksek riskli port genel seviyeyi belirler', () {
      // 443 tek başına risksiz, 23 ise yüksek riskli.
      expect(PortServiceMapper.assessDevice([443, 23]), RiskLevel.high);
      expect(PortServiceMapper.assessDevice([443, 80]), RiskLevel.medium);
    });

    test('bilinmeyen portlar riski yükseltmez', () {
      expect(PortServiceMapper.assessDevice([12345]), RiskLevel.none);
    });
  });

  group('Güvenlik bulguları', () {
    test('yalnızca orta ve üzeri riskleri raporlar', () {
      final findings = PortServiceMapper.findingsFor([443, 631, 23, 80]);

      final ports = findings.map((f) => f.port).toList();
      expect(ports, containsAll([23, 80]));
      // 443 (HTTPS) ve 631 (IPP) bilgilendirme seviyesindedir.
      expect(ports, isNot(contains(443)));
      expect(ports, isNot(contains(631)));
    });

    test('bulguları riske göre azalan sıralar', () {
      final findings = PortServiceMapper.findingsFor([80, 23]);

      // Telnet (yüksek) HTTP'den (orta) önce gelmeli.
      expect(findings.first.port, 23);
    });

    test('riskli bulgular açıklama içerir', () {
      // Orta ve yüksek riskli her port neden riskli olduğunu iki dilde söyler.
      for (final t in [AppLocalizationsTr(), AppLocalizationsEn()]) {
        for (final info in PortServiceMapper.findingsFor(
          List.generate(65536, (port) => port),
        )) {
          expect(
            portDescription(t, info.port),
            isNotEmpty,
            reason: '${info.port} açıklamasız',
          );
        }
      }
    });
  });

  group('Tarama yapılandırması tutarlılığı', () {
    test('varsayılan port listesindeki her port tanımlıdır', () {
      // Eski sürümde mapper 631 ve 9100'ü biliyordu ama tarayıcı bu
      // portları hiç denemiyordu; yazıcılar asla bulunamıyordu.
      for (final port in ScanConfig.defaultPorts) {
        expect(
          PortServiceMapper.lookup(port),
          isNotNull,
          reason: 'Port $port taranıyor ama PortServiceMapper tanımı yok',
        );
      }
    });

    test('kamera portları taranan listede yer alır', () {
      expect(ScanConfig.defaultPorts, contains(554)); // RTSP
      expect(ScanConfig.defaultPorts, contains(8899)); // ONVIF
    });

    test('yazıcı portları taranan listede yer alır', () {
      expect(ScanConfig.defaultPorts, contains(631)); // IPP
      expect(ScanConfig.defaultPorts, contains(9100)); // JetDirect
    });
  });
}
