import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/services/fingerprint/device_classifier.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog.dart';

void main() {
  // Testler gerçek katalogdan bağımsız olsun diye küçük bir katalog kullanılır;
  // gerçek katalogla tutarlılık ayrı bir testte doğrulanır.
  const catalogJson = '''
{
  "version": 1,
  "classes": [
    {
      "id": "ip_camera",
      "rules": [
        {"type": "protocol", "values": ["onvif"], "score": 100, "reason": "ONVIF yanıtı"},
        {"type": "banner", "patterns": ["rtsp/1\\\\.0"], "score": 90, "reason": "RTSP banner"},
        {"type": "vendor", "values": ["hikvision", "dahua"], "score": 55, "reason": "Kamera üreticisi"},
        {"type": "portAny", "values": [554], "score": 40, "reason": "RTSP portu"},
        {"type": "hostname", "patterns": ["^ipc"], "score": 30, "reason": "Kamera adı"}
      ]
    },
    {
      "id": "printer",
      "rules": [
        {"type": "portAny", "values": [9100, 631], "score": 55, "reason": "Yazdırma portu"},
        {"type": "vendor", "values": ["canon", "brother"], "score": 35, "reason": "Yazıcı üreticisi"}
      ]
    },
    {
      "id": "managed_switch",
      "rules": [
        {"type": "portAny", "values": [161], "score": 40, "reason": "SNMP portu"},
        {"type": "portAll", "values": [22, 443], "score": 20, "reason": "SSH+HTTPS"},
        {"type": "protocol", "values": ["snmp_switch"], "score": 100, "reason": "SNMP doğruladı"}
      ]
    },
    {
      "id": "router",
      "rules": [
        {"type": "gateway", "score": 60, "reason": "Ağ geçidi adresinde"}
      ]
    },
    {
      "id": "mobile_device",
      "rules": [
        {"type": "noOpenPorts", "score": 15, "reason": "Açık port yok"}
      ]
    },
    {
      "id": "virtual_machine",
      "rules": [
        {"type": "oui", "values": ["005056", "080027"], "score": 85, "reason": "Sanallaştırma MAC"}
      ]
    }
  ]
}
''';

  late DeviceClassifier classifier;

  setUp(() {
    classifier = DeviceClassifier(FingerprintCatalog.parse(catalogJson));
  });

  Device device({
    String ip = '192.168.1.10',
    String mac = 'a0:b1:c2:d3:e4:f5',
    String vendor = 'Bilinmiyor',
    List<int> ports = const [],
    String? hostname,
  }) {
    return Device(
      ip: ip,
      mac: mac,
      vendor: vendor,
      arpType: ArpEntryType.dynamic,
      openPorts: ports,
      hostname: hostname,
    );
  }

  group('Toplamalı puanlama', () {
    test('tek sinyal düşük güven verir', () {
      final result = classifier.classify(device(ports: [554]));

      expect(result.deviceClass, DeviceClass.ipCamera);
      expect(result.score, 40);
      expect(result.confidence, ClassificationConfidence.medium);
    });

    test('birden çok sinyal puanı toplar', () {
      // Üretici (55) + RTSP portu (40) + hostname (30) = 100
      final result = classifier.classify(
        device(vendor: 'Hangzhou Hikvision', ports: [554], hostname: 'ipc-01'),
      );

      expect(result.deviceClass, DeviceClass.ipCamera);
      expect(result.score, 100);
      expect(result.evidence.length, 3);
    });

    test('puan 100 ile sınırlanır', () {
      final result = classifier.classify(
        device(vendor: 'Dahua', ports: [554], hostname: 'ipc-99'),
        signals: const DeviceSignals(confirmedProtocols: {'onvif'}),
      );

      expect(result.score, DeviceClassifier.maxScore);
    });

    test('gerekçeler puana göre azalan sıralanır', () {
      final result = classifier.classify(
        device(vendor: 'Hikvision', ports: [554]),
      );

      expect(result.evidence.first.score, 55);
      expect(result.evidence.last.score, 40);
    });
  });

  group('Sınıf çakışması', () {
    test('en yüksek puanlı sınıf kazanır, ilk eşleşen değil', () {
      // Eski "ilk eşleşmede dur" mantığı bu cihazı yanlış sınıflandırırdı:
      // hem kamera üreticisi hem yazdırma portu sinyali var.
      // Kamera: 55 (vendor) + 40 (554) = 95
      // Yazıcı: 55 (9100)
      final result = classifier.classify(
        device(vendor: 'Hikvision', ports: [554, 9100]),
      );

      expect(result.deviceClass, DeviceClass.ipCamera);
      expect(result.score, 95);
    });

    test('yazıcı sinyali baskınsa yazıcı seçilir', () {
      // Yazıcı: 55 (9100) + 35 (vendor) = 90, kamera sinyali yok.
      final result = classifier.classify(
        device(vendor: 'Canon Inc', ports: [9100]),
      );

      expect(result.deviceClass, DeviceClass.printer);
    });
  });

  group('Protokol doğrulaması', () {
    test('ONVIF yanıtı sonucu doğrulanmış yapar', () {
      final result = classifier.classify(
        device(),
        signals: const DeviceSignals(
          confirmedProtocols: {'onvif'},
          model: 'DS-2CD2143G0',
        ),
      );

      expect(result.deviceClass, DeviceClass.ipCamera);
      expect(result.confidence, ClassificationConfidence.confirmed);
      expect(result.confidence.isEvidenceBased, isTrue);
      expect(result.model, 'DS-2CD2143G0');
    });

    test('RTSP banner kamera kanıtıdır', () {
      final result = classifier.classify(
        device(),
        signals: const DeviceSignals(
          banners: ['RTSP/1.0 200 OK\nServer: Hipcam'],
        ),
      );

      expect(result.deviceClass, DeviceClass.ipCamera);
      expect(result.score, 90);
    });

    test('SNMP switch doğrulaması', () {
      final result = classifier.classify(
        device(ports: [161]),
        signals: const DeviceSignals(confirmedProtocols: {'snmp_switch'}),
      );

      expect(result.deviceClass, DeviceClass.managedSwitch);
      expect(result.confidence, ClassificationConfidence.confirmed);
    });
  });

  group('Kural tipleri', () {
    test('portAll tüm portlar açıkken eşleşir', () {
      expect(classifier.classify(device(ports: [22])).isUnknown, isTrue);

      final both = classifier.classify(device(ports: [22, 443]));
      expect(both.deviceClass, DeviceClass.managedSwitch);
      expect(both.score, 20);
    });

    test('gateway kuralı yalnızca ağ geçidinde eşleşir', () {
      final normal = classifier.classify(device());
      expect(normal.deviceClass, isNot(DeviceClass.router));

      final gateway = classifier.classify(
        device(ip: '192.168.1.1'),
        signals: const DeviceSignals(isGateway: true),
      );
      expect(gateway.deviceClass, DeviceClass.router);
    });

    test('OUI kuralı sanal makineyi tanır', () {
      final result = classifier.classify(device(mac: '00:50:56:c0:00:08'));

      expect(result.deviceClass, DeviceClass.virtualMachine);
      expect(result.score, 85);
    });

    test('vendor "Bilinmiyor" ise üretici kuralı eşleşmez', () {
      // 'bilinmiyor' gerçek bir üretici adı değil; eşleşirse her
      // tanımlanamayan cihaz yanlış sınıflandırılırdı.
      final result = classifier.classify(device(vendor: 'Bilinmiyor'));

      expect(result.isUnknown, isTrue);
    });

    test('hostname yoksa hostname kuralı eşleşmez', () {
      final result = classifier.classify(device(hostname: null));
      expect(result.isUnknown, isTrue);
    });
  });

  group('Bilinmeyen cihaz', () {
    test('hiç sinyal yoksa unknown döner', () {
      // noOpenPorts kuralı 15 puan verir ama eşik 20; unknown kalır.
      final result = classifier.classify(device());

      expect(result.isUnknown, isTrue);
      expect(result.summary, DeviceClass.unknown.label);
    });

    test('boş katalog her zaman unknown döner', () {
      const emptyClassifier = DeviceClassifier(FingerprintCatalog.empty);

      final result = emptyClassifier.classify(
        device(vendor: 'Hikvision', ports: [554]),
      );

      expect(result, DeviceClassification.unknown);
      expect(emptyClassifier.isReady, isFalse);
    });
  });

  group('classifyAll', () {
    test('cihaz listesini sınıflandırır ve sinyalleri eşler', () {
      final devices = [
        device(ip: '192.168.1.10', vendor: 'Hikvision', ports: [554]),
        device(ip: '192.168.1.20', vendor: 'Canon', ports: [9100]),
      ];

      final result = classifier.classifyAll(
        devices,
        signalsByIp: {
          '192.168.1.10': const DeviceSignals(confirmedProtocols: {'onvif'}),
        },
      );

      expect(result[0].classification.deviceClass, DeviceClass.ipCamera);
      expect(
        result[0].classification.confidence,
        ClassificationConfidence.confirmed,
      );
      expect(result[1].classification.deviceClass, DeviceClass.printer);
    });
  });

  group('DeviceSignals.merge', () {
    test('banner ve protokolleri birleştirir', () {
      const a = DeviceSignals(banners: ['a'], confirmedProtocols: {'onvif'});
      const b = DeviceSignals(
        banners: ['b'],
        confirmedProtocols: {'rtsp'},
        model: 'X',
        isGateway: true,
      );

      final merged = a.merge(b);

      expect(merged.banners, ['a', 'b']);
      expect(merged.confirmedProtocols, {'onvif', 'rtsp'});
      expect(merged.model, 'X');
      expect(merged.isGateway, isTrue);
    });
  });
}
