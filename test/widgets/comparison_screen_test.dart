import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/device_model.dart';
import 'package:nettara/models/scan_history_model.dart';
import 'package:nettara/providers/providers.dart';
import 'package:nettara/ui/screens/comparison_screen.dart';
import 'package:nettara/ui/widgets/diff_change_tile.dart';

void main() {
  Device device(String ip, String mac, {List<int> ports = const []}) {
    return Device(
      ip: ip,
      mac: mac,
      vendor: 'Test',
      arpType: ArpEntryType.dynamic,
      openPorts: ports,
    );
  }

  ScanHistoryEntry entry(int id, DateTime date, List<Device> devices) {
    return ScanHistoryEntry(id: id, scanDate: date, devices: devices);
  }

  Widget wrap(List<ScanHistoryEntry> history) {
    return ProviderScope(
      overrides: [scanHistoryProvider.overrideWith((ref) async => history)],
      child: const MaterialApp(home: ComparisonScreen()),
    );
  }

  final t1 = DateTime(2026, 8, 1, 10);
  final t2 = DateTime(2026, 8, 8, 10);

  testWidgets('iki taramadan az varsa yetersiz durumu gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap([
        entry(1, t1, [device('192.168.1.10', 'aa:bb:cc:dd:ee:01')]),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Yetersiz'), findsOneWidget);
  });

  testWidgets('iki tarama arasındaki değişiklikleri listeler', (tester) async {
    // Önceki: cihaz A. Sonraki: cihaz A + yeni cihaz B.
    final previous = entry(1, t1, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01'),
    ]);
    final current = entry(2, t2, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01'),
      device('192.168.1.20', 'aa:bb:cc:dd:ee:02'),
    ]);

    // scanHistoryProvider en yeniden eskiye sıralar.
    await tester.pumpWidget(wrap([current, previous]));
    await tester.pumpAndSettle();

    // Bir değişiklik kartı (yeni cihaz) görünmeli.
    expect(find.byType(DiffChangeTile), findsWidgets);
    expect(find.textContaining('ağa katıldı'), findsOneWidget);
  });

  testWidgets('değişiklik yoksa bilgi notu gösterir', (tester) async {
    final devices = [device('192.168.1.10', 'aa:bb:cc:dd:ee:01')];
    final a = entry(1, t1, devices);
    final b = entry(2, t2, devices);

    await tester.pumpWidget(wrap([b, a]));
    await tester.pumpAndSettle();

    expect(find.textContaining('değişiklik yok'), findsOneWidget);
    expect(find.byType(DiffChangeTile), findsNothing);
  });

  testWidgets('özet kartı yeni/ayrılan sayılarını gösterir', (tester) async {
    final previous = entry(1, t1, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01'),
      device('192.168.1.30', 'aa:bb:cc:dd:ee:03'),
    ]);
    final current = entry(2, t2, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01'),
      device('192.168.1.20', 'aa:bb:cc:dd:ee:02'),
    ]);

    await tester.pumpWidget(wrap([current, previous]));
    await tester.pumpAndSettle();

    // 1 yeni (B), 1 ayrılan (device .30). Özet etiketleri görünmeli.
    expect(find.text('Yeni'), findsOneWidget);
    expect(find.text('Ayrılan'), findsOneWidget);
    expect(find.text('IP değişen'), findsOneWidget);
  });

  testWidgets('kutu sırası ne olursa olsun yön kronolojik kalır', (
    tester,
  ) async {
    // Cihaz B yalnızca YENİ taramada var → kronolojik olarak "ağa katıldı".
    final older = entry(1, t1, [device('192.168.1.10', 'aa:bb:cc:dd:ee:01')]);
    final newer = entry(2, t2, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01'),
      device('192.168.1.20', 'aa:bb:cc:dd:ee:02'),
    ]);

    // Provider en yeniden eskiye sıralar → varsayılan A=eski, B=yeni.
    await tester.pumpWidget(wrap([newer, older]));
    await tester.pumpAndSettle();

    expect(find.textContaining('ağa katıldı'), findsOneWidget);
    expect(find.textContaining('artık yanıt vermiyor'), findsNothing);

    // Kutuları tersine çevir: A=yeni, B=eski. Kutu sırası yönü belirlemediği
    // için diff hâlâ eski → yeni hesaplanmalı; B cihazı yine "ağa katıldı".
    Future<void> selectIn(String pickerKey, String itemText) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(ValueKey(pickerKey)),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(itemText).last);
      await tester.pumpAndSettle();
    }

    await selectIn('scanPickerA', '08.08.2026 10:00 · 2 cihaz'); // A=yeni
    await selectIn('scanPickerB', '01.08.2026 10:00 · 1 cihaz'); // B=eski

    expect(find.textContaining('ağa katıldı'), findsOneWidget);
    expect(find.textContaining('artık yanıt vermiyor'), findsNothing);
  });

  testWidgets('özet kartı açılan portları sayar', (tester) async {
    // Aynı cihaz, önceki [80], sonraki [80, 554] → 554 portu açıldı.
    final previous = entry(1, t1, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01', ports: [80]),
    ]);
    final current = entry(2, t2, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01', ports: [80, 554]),
    ]);

    await tester.pumpWidget(wrap([current, previous]));
    await tester.pumpAndSettle();

    expect(find.text('Port açılan'), findsOneWidget);
    expect(find.textContaining('portu açıldı'), findsOneWidget);
  });

  testWidgets('koyu temada değişiklikler istisnasız render edilir', (
    tester,
  ) async {
    final previous = entry(1, t1, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01', ports: [80]),
    ]);
    final current = entry(2, t2, [
      device('192.168.1.10', 'aa:bb:cc:dd:ee:01', ports: [80, 554]),
      device('192.168.1.20', 'aa:bb:cc:dd:ee:02'),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scanHistoryProvider.overrideWith((ref) async => [current, previous]),
        ],
        child: MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: const ComparisonScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Koyu temada diff satırları (DiffChangeTile) ve özet kartı, açık renk
    // metinlerin ambient varsayılana bağlı kalmadan render edilmesiyle
    // sorunsuz görünmeli.
    expect(tester.takeException(), isNull);
    expect(find.byType(DiffChangeTile), findsWidgets);
  });
}
