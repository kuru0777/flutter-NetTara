import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/models/scan_progress.dart';
import 'package:nettara/providers/watch_provider.dart';

import '../support/demo.dart';
import '../support/harness.dart';

/// Süreler sahte saatte ilerler; test beklemez.
void main() {
  Future<void> elapse(WidgetTester tester, int minutes) =>
      tester.pump(Duration(minutes: minutes));

  testWidgets('kapalıyken tarama başlatmaz', (tester) async {
    final app = await TestApp.create();
    expect(app.container.read(watchProvider).isOn, isFalse);
    await elapse(tester, 360);
    expect(app.controller.startCount, 0);
  });

  testWidgets('seçilen aralıkta tarar, kapatılınca durur', (tester) async {
    final app = await TestApp.create();
    final watch = app.container.read(watchProvider.notifier);
    await watch.setMinutes(15);
    expect(app.container.read(watchProvider).nextRun, isNotNull);

    await elapse(tester, 14);
    expect(app.controller.startCount, 0);
    await elapse(tester, 1);
    expect(app.controller.startCount, 1);
    await elapse(tester, 15);
    await elapse(tester, 15);
    expect(app.controller.startCount, 3);

    await watch.setMinutes(0);
    await elapse(tester, 120);
    expect(app.controller.startCount, 3);
    expect(app.container.read(watchProvider).nextRun, isNull);
  });

  testWidgets('süren taramanın üstüne yenisini başlatmaz', (tester) async {
    final app = await TestApp.create(progress: demoRunning);
    final watch = app.container.read(watchProvider.notifier);
    await watch.setMinutes(15);
    await elapse(tester, 15);
    expect(app.controller.startCount, 0);

    app.controller.emit(const ScanProgress(phase: ScanPhase.completed));
    await elapse(tester, 15);
    expect(app.controller.startCount, 1);
    await watch.setMinutes(0);
  });

  testWidgets('seçim sonraki açılışta sürer', (tester) async {
    final app = await TestApp.create(settings: {'watch_minutes': 60});
    expect(app.container.read(watchProvider).minutes, 60);
    await app.container.read(watchProvider.notifier).setMinutes(0);
  });
}
