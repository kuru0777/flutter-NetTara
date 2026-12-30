import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/scan_progress.dart';
import 'providers.dart';

/// Düzenli taramanın durumu.
@immutable
class WatchState {
  const WatchState({this.minutes = 0, this.nextRun});

  /// Tarama aralığı (dakika). 0 ise düzenli tarama kapalıdır.
  final int minutes;

  /// Sıradaki taramanın zamanı; kapalıyken null.
  final DateTime? nextRun;

  bool get isOn => minutes > 0;
}

/// Uygulama açıkken ağı aralıklarla yeniden tarar.
///
/// Sonuç normal tarama gibi geçmişe yazılır; "yeni cihaz", "cihaz ayrıldı"
/// uyarısını var olan karşılaştırma üretir. İşletim sistemi arka plan
/// servisi kullanılmaz: uygulama kapanınca durur ve arayüz bunu söyler.
class WatchController extends Notifier<WatchState> {
  Timer? _timer;

  static const choices = [0, 15, 30, 60, 180];

  @override
  WatchState build() {
    ref.onDispose(() => _timer?.cancel());
    final minutes =
        ref.watch(settingsServiceProvider).value?.getWatchMinutes() ?? 0;
    return _schedule(minutes);
  }

  Future<void> setMinutes(int minutes) async {
    final settings = await ref.read(settingsServiceProvider.future);
    await settings.setWatchMinutes(minutes);
    state = _schedule(minutes);
  }

  WatchState _schedule(int minutes) {
    _timer?.cancel();
    _timer = null;
    if (minutes <= 0) return const WatchState();

    final interval = Duration(minutes: minutes);
    _timer = Timer(interval, _run);
    return WatchState(minutes: minutes, nextRun: DateTime.now().add(interval));
  }

  void _run() {
    // Kullanıcının başlattığı tarama sürüyorsa üstüne yenisi açılmaz;
    // o tarama zaten güncel sonucu verecektir.
    if (!ref.read(scanControllerProvider).phase.isRunning) {
      unawaited(ref.read(scanControllerProvider.notifier).start());
    }
    state = _schedule(state.minutes);
  }
}

final watchProvider = NotifierProvider<WatchController, WatchState>(
  WatchController.new,
);
