import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_class.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/guide.dart';
import 'package:nettara/services/fingerprint/device_classifier.dart';
import 'package:nettara/services/fingerprint/fingerprint_catalog.dart';
import 'package:nettara/services/guide_service.dart';
import 'package:nettara/services/probes/mdns_discovery.dart';

/// Asset dosyalarının gerçek içeriğini doğrular.
///
/// Bu testler veri ile kod arasındaki sözleşmeyi korur: katalogda yazım
/// hatası olan bir sınıf kimliği veya kılavuzda eksik alan, uygulamada
/// sessiz bir davranış bozukluğuna dönüşür.
void main() {
  String readAsset(String path) => File(path).readAsStringSync();

  group('Parmak izi kataloğu', () {
    late FingerprintCatalog catalog;
    late Map<String, dynamic> raw;

    setUpAll(() {
      final json = readAsset('assets/fingerprints.json');
      raw = jsonDecode(json) as Map<String, dynamic>;
      catalog = FingerprintCatalog.parse(json);
    });

    test('katalog boş değil ve sürüm taşır', () {
      expect(catalog.isEmpty, isFalse);
      expect(catalog.version, greaterThan(0));
    });

    test('her sınıf kimliği DeviceClass enum karşılığına sahip', () {
      // Katalogda enum'da olmayan bir id yazılırsa o sınıf sessizce
      // atlanır; bu test yazım hatalarını yakalar.
      final rawIds = (raw['classes'] as List)
          .map((c) => (c as Map)['id'] as String)
          .toList();

      for (final id in rawIds) {
        expect(
          DeviceClassMeta.fromId(id),
          isNot(DeviceClass.unknown),
          reason: 'Katalogdaki "$id" DeviceClass enum\'unda tanımlı değil',
        );
      }

      expect(catalog.classes.length, rawIds.length);
    });

    test('kamera ve switch sınıfları tanımlı', () {
      // Ürünün ana kullanım senaryosu bunlara dayanıyor.
      expect(catalog.definedClasses, contains(DeviceClass.ipCamera));
      expect(catalog.definedClasses, contains(DeviceClass.managedSwitch));
      expect(catalog.definedClasses, contains(DeviceClass.nvr));
    });

    test('her kuralın pozitif puanı ve gerekçesi var', () {
      for (final entry in catalog.classes) {
        for (final rule in entry.rules) {
          expect(
            rule.score,
            greaterThan(0),
            reason: '${entry.deviceClass.id} sınıfında puansız kural var',
          );
          expect(
            rule.reason,
            isNotEmpty,
            reason:
                '${entry.deviceClass.id} sınıfında gerekçesiz kural var — '
                'kullanıcıya neden bu sınıfa atandığı gösterilemez',
          );
        }
      }
    });

    test('kesin kimlik 100 puan, dolaylı duyuru daha az verir', () {
      // 100 "doğrulandı" diye gösterilir: yalnız cihazın türünü kendisinin
      // söylediği protokoller alır. Dosya paylaşımı ya da UPnP hizmeti türü
      // düşündürür ama kanıtlamaz.
      const indirect = {
        'netbios',
        'mdns_computer',
        'mdns_apple_mobile',
        'mdns_homekit',
        'mdns_axis',
        'ssdp_router',
        'ssdp_media',
        'ssdp_printer',
        'ubnt_switch',
        'ubnt_router',
        'ubnt_camera',
        'ubnt_radio',
      };
      for (final entry in catalog.classes) {
        for (final rule in entry.rules) {
          if (rule.type != FingerprintRuleType.protocol) continue;
          final weak = rule.values.any(indirect.contains);
          expect(
            rule.score,
            weak ? lessThan(100) : 100,
            reason: '${entry.deviceClass.id}: ${rule.values}',
          );
        }
      }
    });

    test('port kuralları boş port listesi taşımaz', () {
      // Boş liste her cihazla eşleşirdi.
      for (final entry in catalog.classes) {
        for (final rule in entry.rules) {
          if (rule.type != FingerprintRuleType.portAll &&
              rule.type != FingerprintRuleType.portAny) {
            continue;
          }
          expect(rule.ports, isNotEmpty);
        }
      }
    });

    test('mDNS probe protokol etiketleri katalogda tanımlı', () {
      // Sözleşme testi: mDNS probe'unun ürettiği her protokol etiketi
      // (`mdns_printer` vb.) kataloğun bir protokol kuralında karşılık
      // bulmalı. Biri diğerinden kayarsa keşif sessizce sınıflandırma
      // üretmez — cihaz "Bilinmiyor" kalır.
      final catalogProtocols = catalog.classes
          .expand((c) => c.rules)
          .where((r) => r.type == FingerprintRuleType.protocol)
          .expand((r) => r.values)
          .toSet();

      expect(
        catalogProtocols,
        containsAll({
          ...MdnsDiscovery.serviceProtocols.values,
          'ssdp_router',
          'ssdp_media',
          'ssdp_printer',
          'netbios',
          'self_mobile',
          'self_computer',
          'ubnt_switch',
          'ubnt_router',
          'ubnt_camera',
          'ubnt_radio',
        }),
        reason: 'keşif etiketi katalogda tanımsız',
      );
    });

    test('mDNS sinyalleri gerçek katalogla doğru sınıflandırılır', () {
      final classifier = DeviceClassifier(catalog);
      Device device(String ip) => Device(
        ip: ip,
        mac: '',
        vendor: 'Bilinmiyor',
        arpType: ArpEntryType.dynamic,
      );

      final printer = classifier.classify(
        device('192.168.1.50'),
        signals: const DeviceSignals(confirmedProtocols: {'mdns_printer'}),
      );
      expect(printer.deviceClass, DeviceClass.printer);

      final media = classifier.classify(
        device('192.168.1.60'),
        signals: const DeviceSignals(confirmedProtocols: {'mdns_googlecast'}),
      );
      expect(media.deviceClass, DeviceClass.mediaDevice);
    });

    test('telefonda, MAC olmadan kendini tanıtanlar tür alır', () {
      final classifier = DeviceClassifier(catalog);
      DeviceClass shown(DeviceSignals signals, {List<int> ports = const []}) =>
          classifier
              .classifyAll(
                [
                  Device(
                    ip: '192.168.50.9',
                    mac: '',
                    vendor: 'Bilinmiyor',
                    arpType: ArpEntryType.unknown,
                    openPorts: ports,
                  ),
                ],
                signalsByIp: {'192.168.50.9': signals},
              )
              .single
              .classification
              .shownClass;

      DeviceSignals said(String protocol, {String? name, String text = ''}) =>
          DeviceSignals(
            confirmedProtocols: {protocol},
            hostname: name,
            banners: [text],
          );
      expect(shown(said('self_mobile')), DeviceClass.mobileDevice);
      expect(shown(said('self_computer')), DeviceClass.computer);
      expect(shown(said('netbios', name: 'KASA-1')), DeviceClass.computer);
      expect(shown(said('ssdp_media')), DeviceClass.mediaDevice);
      expect(shown(said('ssdp_router')), DeviceClass.router);
      // Paylaşımlı yazıcı ve depolama da NetBIOS yanıtı verir.
      expect(
        shown(said('netbios', name: 'BRN001'), ports: [80, 9100]),
        DeviceClass.printer,
      );
      expect(
        shown(said('netbios', name: 'YEDEK', text: 'Synology DiskStation')),
        DeviceClass.nas,
      );
      // Hiçbir şey söylemeyene tür uydurulmaz.
      expect(shown(const DeviceSignals()), DeviceClass.unknown);
      expect(
        shown(const DeviceSignals(banners: ['Server: nginx']), ports: [80]),
        DeviceClass.unknown,
      );
    });

    test('adından belli olan cihaz türünü alır', () {
      final classifier = DeviceClassifier(catalog);
      DeviceClassification of(
        String name, {
        List<int> ports = const [80, 443],
        Set<String> protocols = const {},
        bool isGateway = false,
      }) => classifier
          .classifyAll(
            [
              Device(
                ip: '192.168.50.9',
                mac: '',
                vendor: 'Bilinmiyor',
                arpType: ArpEntryType.unknown,
                openPorts: ports,
              ),
            ],
            signalsByIp: {
              '192.168.50.9': DeviceSignals(
                hostname: name,
                confirmedProtocols: protocols,
                isGateway: isGateway,
                software: 'lighttpd/1.4',
              ),
            },
          )
          .single
          .classification;

      expect(
        of('NBS3200-24GT4XS-000001').shownClass,
        DeviceClass.managedSwitch,
      );
      expect(of('RAP2200F-000001').shownClass, DeviceClass.accessPoint);
      expect(of('TL-SG2210P').shownClass, DeviceClass.managedSwitch);
      expect(
        of('Deneme-adli-kisiye-ait-A34', ports: []).shownClass,
        DeviceClass.mobileDevice,
      );
      expect(
        of('HUAWEI_Y6_2019-000001', ports: []).shownClass,
        DeviceClass.mobileDevice,
      );
      // Modemlerin dosya paylaşımı da Windows gibi ad söyler.
      expect(
        of(
          'EconetAPS',
          ports: [22, 80, 443, 445],
          protocols: {'netbios'},
        ).shownClass,
        DeviceClass.router,
      );
      // Ağ geçidi olan telsiz köprü modem olarak kalır.
      expect(
        of('LiteBeam 5AC', protocols: {'ubnt_radio'}).shownClass,
        DeviceClass.accessPoint,
      );
      expect(
        of('Ofis', protocols: {'ubnt_radio'}, isGateway: true).shownClass,
        DeviceClass.router,
      );
      // Adı bilinen cihazda sunucu yazılımı model diye gösterilmez.
      expect(of('RAP2200F-000001').model, isNull);
      expect(of('KUTU').model, isNull);
    });

    test('Windows taramasında yanlış çıkan türler', () {
      DeviceClass of({
        String? name,
        String mac = '00:00:5e:00:53:01',
        String vendor = 'Bilinmiyor',
        List<int> ports = const [],
        Set<String> protocols = const {},
      }) => DeviceClassifier(catalog)
          .classify(
            Device(
              ip: '192.168.50.9',
              mac: mac,
              vendor: vendor,
              arpType: ArpEntryType.dynamic,
              openPorts: ports,
              hostname: name,
            ),
            signals: DeviceSignals(confirmedProtocols: protocols),
          )
          .shownClass;

      // HP hem yazıcı hem bilgisayar üretir; ayıran açık porttur.
      const hp = 'Hewlett Packard';
      expect(of(vendor: hp, ports: [445]), DeviceClass.computer);
      expect(of(vendor: hp, ports: [80, 445, 9100]), DeviceClass.printer);
      // Ağ yazıcısı da dosya paylaşır ve Windows gibi ad söyler.
      expect(
        of(vendor: hp, ports: [80, 445, 9100], protocols: {'netbios'}),
        DeviceClass.printer,
      );
      expect(of(name: 'DESKTOP-01', ports: [22, 445]), DeviceClass.computer);
      expect(
        of(
          name: 'RAP2200F-000001',
          vendor: 'Ruijie Networks',
          ports: [80, 443],
        ),
        DeviceClass.accessPoint,
      );
      // Rastgele MAC ve kapalı portlar: telefon.
      const random = '02:00:5e:00:53:01';
      expect(of(mac: random), DeviceClass.mobileDevice);
      expect(of(mac: random, ports: [80]), DeviceClass.unknown);
      expect(of(mac: random, name: 'DESKTOP-01'), DeviceClass.computer);
      expect(of(), DeviceClass.unknown);
    });

    test('hiçbir şey bilinmiyorsa sunucu yazılımı gösterilir', () {
      final result = DeviceClassifier(catalog).classify(
        const Device(
          ip: '192.168.50.9',
          mac: '',
          vendor: 'Bilinmiyor',
          arpType: ArpEntryType.unknown,
          openPorts: [80],
        ),
        signals: const DeviceSignals(software: 'lighttpd/1.4'),
      );
      expect(result.isUnknown, isTrue);
      expect(result.model, 'lighttpd/1.4');
    });

    test('keşifte söylenen model web sayfasınınkiyle ezilmez', () {
      const onvif = DeviceSignals(model: 'IPC-1');
      expect(onvif.merge(const DeviceSignals(model: 'WEB')).model, 'IPC-1');
    });

    test('regex desenleri derlenebilir', () {
      // FingerprintRule.tryParse derlenemeyen deseni fırlatır;
      // parse başarılıysa tüm desenler geçerlidir.
      final patternCount = catalog.classes
          .expand((c) => c.rules)
          .fold<int>(0, (sum, r) => sum + r.patterns.length);

      expect(patternCount, greaterThan(0));
    });
  });

  for (final language in GuideService.languages) {
    group('Kılavuzlar ($language)', () {
      late List<Guide> guides;

      setUpAll(() {
        guides = GuideService.guideIds
            .map(
              (id) => GuideService.parse(
                readAsset(GuideService.assetFor(id, language)),
              ),
            )
            .whereType<Guide>()
            .toList();
      });

      test('tüm kılavuz dosyaları ayrıştırılabiliyor', () {
        expect(guides.length, GuideService.guideIds.length);
      });

      test('kamera ve switch kılavuzları mevcut', () {
        final ids = guides.map((g) => g.id).toSet();
        expect(ids, containsAll(['camera', 'switch']));
      });

      test('her kılavuzun başlığı, alt başlığı ve bölümü var', () {
        for (final guide in guides) {
          expect(guide.title, isNotEmpty, reason: '${guide.id}: başlık yok');
          expect(
            guide.subtitle,
            isNotEmpty,
            reason: '${guide.id}: alt başlık yok',
          );
          expect(guide.sections, isNotEmpty, reason: '${guide.id}: bölüm yok');
          expect(guide.stepCount, greaterThan(0));
        }
      });

      test('her adımın kimliği, başlığı ve gövdesi var', () {
        for (final guide in guides) {
          for (final section in guide.sections) {
            for (final step in section.steps) {
              expect(
                step.id,
                isNotEmpty,
                reason: '${guide.id}: kimliksiz adım',
              );
              expect(step.title, isNotEmpty, reason: '${guide.id}/${step.id}');
              expect(step.body, isNotEmpty, reason: '${guide.id}/${step.id}');
            }
          }
        }
      });

      test('adım kimlikleri kılavuz içinde benzersiz', () {
        for (final guide in guides) {
          final ids = <String>[];
          for (final section in guide.sections) {
            ids.addAll(section.steps.map((s) => s.id));
          }
          expect(
            ids.toSet().length,
            ids.length,
            reason: '${guide.id}: yinelenen adım kimliği var',
          );
        }
      });

      test('switch kılavuzu yönetilemeyen switch gerçeğini vurguluyor', () {
        // Bu bilgi olmadan teknisyen "program switch bulamıyor" diye
        // yanlış sonuca varır.
        final switchGuide = guides.firstWhere((g) => g.id == 'switch');

        expect(switchGuide.keyFact, isNotNull);
        expect(
          switchGuide.keyFact,
          contains(
            language == 'tr' ? 'hiçbir taramada çıkmaz' : 'never shows up',
          ),
        );
      });

      test('kamera kılavuzu fabrika adresi tuzağını anlatıyor', () {
        final cameraGuide = guides.firstWhere((g) => g.id == 'camera');

        expect(cameraGuide.keyFact, isNotNull);
        expect(cameraGuide.keyFact, contains('192.168.1.64'));
      });

      test('kılavuzlar cihaz sınıflarıyla ilişkilendirilmiş', () {
        // Cihaz detayından kılavuza atlama bu eşlemeye dayanıyor.
        final cameraGuide = guides.firstWhere((g) => g.id == 'camera');
        expect(cameraGuide.relatedClasses, contains(DeviceClass.ipCamera));

        final switchGuide = guides.firstWhere((g) => g.id == 'switch');
        expect(switchGuide.relatedClasses, contains(DeviceClass.managedSwitch));
      });

      test('eylem tanımlı adımlarda etiket var', () {
        for (final guide in guides) {
          for (final section in guide.sections) {
            for (final step in section.steps) {
              final action = step.action;
              if (action == null) continue;
              expect(
                action.label,
                isNotEmpty,
                reason: '${guide.id}/${step.id}: etiketsiz eylem butonu',
              );
            }
          }
        }
      });

      test('tanınmayan eylem tipi none olarak ele alınır', () {
        final guide = GuideService.parse('''
{
  "id": "t", "title": "T", "subtitle": "S",
  "sections": [{"id": "s", "title": "S", "steps": [
    {"id": "x", "title": "X", "body": "B",
     "action": {"type": "uydurma_tip", "label": "L"}}
  ]}]
}
''');

        final action = guide!.sections.single.steps.single.action!;
        expect(action.type, GuideActionType.none);
      });
    });
  }

  test('iki dildeki kılavuzlar aynı adımları ve eylemleri taşır', () {
    // İşaretlenen adımlar kimlikle saklanır; dil değişince kaybolmamalı.
    List<Object?> shape(String id, String language) {
      final guide = GuideService.parse(
        readAsset(GuideService.assetFor(id, language)),
      )!;
      return [
        for (final section in guide.sections) ...[
          section.id,
          for (final step in section.steps) ...[
            step.id,
            step.action?.type,
            step.action?.value,
            step.onFailure == null,
            step.tip == null,
          ],
        ],
      ];
    }

    for (final id in GuideService.guideIds) {
      expect(shape(id, 'en'), shape(id, 'tr'), reason: id);
    }
  });

  test('katalogdaki her gerekçe iki dilde yazılı', () {
    final raw = jsonDecode(readAsset('assets/fingerprints.json')) as Map;
    for (final entry in raw['classes'] as List) {
      for (final rule in (entry as Map)['rules'] as List) {
        expect((rule as Map)['reason'], isNotEmpty);
        expect(rule['reasonEn'], isNotEmpty, reason: '${rule['reason']}');
      }
    }
  });
}
