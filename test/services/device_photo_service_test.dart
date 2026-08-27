import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/services/device_photo_service.dart';

void main() {
  group('DevicePhotoService.fileNameFor', () {
    test('MAC ayraçlarını temizler ve küçük harfe çevirir', () {
      expect(
        DevicePhotoService.fileNameFor('AA:BB:CC:DD:EE:FF'),
        'aabbccddeeff',
      );
      expect(
        DevicePhotoService.fileNameFor('aa-bb-cc-dd-ee-ff'),
        'aabbccddeeff',
      );
    });

    test('geçersiz/eksik MAC boş döner', () {
      expect(DevicePhotoService.fileNameFor(''), '');
      expect(DevicePhotoService.fileNameFor('aa:bb:cc'), '');
      expect(DevicePhotoService.fileNameFor('zz:zz:zz:zz:zz:zz'), '');
    });
  });

  group('DevicePhotoService dosya işlemleri', () {
    late Directory tempDir;
    late DevicePhotoService service;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('nettara_photo_test');
      service = DevicePhotoService(baseDirectory: tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    const mac = 'aa:bb:cc:dd:ee:ff';
    final bytes = <int>[1, 2, 3, 4, 5];

    test('başlangıçta fotoğraf yok', () async {
      expect(await service.photoFor(mac), isNull);
    });

    test('kaydeder, okur ve siler (round-trip)', () async {
      final saved = await service.savePhoto(mac, bytes);
      expect(await saved.exists(), isTrue);
      expect(await saved.readAsBytes(), bytes);

      final found = await service.photoFor(mac);
      expect(found, isNotNull);
      expect(found!.path, saved.path);

      await service.deletePhoto(mac);
      expect(await service.photoFor(mac), isNull);
    });

    test('aynı MAC farklı ayraçla da aynı dosyaya erişir', () async {
      await service.savePhoto('AA:BB:CC:DD:EE:FF', bytes);
      expect(await service.photoFor('aa-bb-cc-dd-ee-ff'), isNotNull);
    });

    test('üzerine yazma eski fotoğrafı değiştirir', () async {
      await service.savePhoto(mac, [1, 1, 1]);
      await service.savePhoto(mac, [9, 9, 9, 9]);
      final found = await service.photoFor(mac);
      expect(await found!.readAsBytes(), [9, 9, 9, 9]);
    });

    test('geçersiz MAC savePhoto ArgumentError fırlatır', () {
      expect(service.savePhoto('bad', bytes), throwsArgumentError);
    });

    test('olmayan fotoğrafı silmek hata vermez', () async {
      await service.deletePhoto(mac);
    });
  });
}
