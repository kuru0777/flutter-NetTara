import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/address_plan.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/utils/ip_utils.dart';

import '../support/demo.dart';

void main() {
  AddressPlan plan(
    List<String> ranges, {
    List<Device> devices = const [],
    int? scanned,
  }) => AddressPlan.build(
    ranges: [for (final r in ranges) IpUtils.tryParseCidr(r)!],
    devices: devices,
    scannedHosts: scanned,
  );

  test('biten taramada dolu, sessiz ve verilmeyen adresler ayrılır', () {
    final block = plan(
      ['192.168.50.0/24'],
      devices: [demoDevice(1), demoDevice(64)],
    ).blocks.single;

    expect(block.label, '192.168.50.x');
    expect(block.takenCount, 2);
    expect(block.states[0], AddressState.network);
    expect(block.states[1], AddressState.taken);
    expect(block.states[2], AddressState.silent);
    expect(block.states[255], AddressState.broadcast);
    expect(block.hasPending, isFalse);
    expect(block.longestFreeRun, const FreeRun(65, 254));
  });

  test('sürerken yalnız denenen adresler sessiz sayılır', () {
    final block = plan(['192.168.50.0/24'], scanned: 100).blocks.single;
    expect(block.states[100], AddressState.silent);
    expect(block.states[101], AddressState.pending);
  });

  test('ikinci aralığın adresleri birincisi bitmeden denenmiş sayılmaz', () {
    final blocks = plan(['10.0.0.0/24', '10.0.1.0/24'], scanned: 254).blocks;
    expect(blocks[0].hasPending, isFalse);
    expect(blocks[1].states[1], AddressState.pending);
  });

  test('küçük alt ağın dışı taranmamış görünür', () {
    final block = plan(['192.168.50.64/26']).blocks.single;
    expect(block.states[63], AddressState.outside);
    expect(block.states[64], AddressState.network);
    expect(block.states[127], AddressState.broadcast);
    expect(block.states[128], AddressState.outside);
  });

  test('/22 dört bloğa bölünür; ağ ve yayın adresi yalnız uçlardadır', () {
    final blocks = plan(['10.0.0.0/22']).blocks;
    expect(blocks.length, 4);
    expect(blocks[0].states[0], AddressState.network);
    expect(blocks[1].states[0], AddressState.silent);
    expect(blocks[0].states[255], AddressState.silent);
    expect(blocks[3].states[255], AddressState.broadcast);
  });

  test('aralık dışında bulunan kamera kendi bloğuyla görünür', () {
    final result = plan(
      ['192.168.50.0/24'],
      devices: [demoDevice(64, prefix: '192.168.1.')],
    );
    expect(result.blocks.last.label, '192.168.1.x');
    expect(result.blocks.last.states[65], AddressState.outside);
    expect(result.initialIndex, 1, reason: 'cihaz bulunan blok önce açılır');
  });

  test('boş yer yoksa öneri yapılmaz', () {
    final block = plan(
      ['192.168.50.0/30'],
      devices: [demoDevice(1), demoDevice(2)],
    ).blocks.single;
    expect(block.longestFreeRun, isNull);
  });
}
